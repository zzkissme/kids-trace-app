import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/cloud/sync_controller.dart';
import 'package:kids_trace_app/services/custom_words.dart';
import 'package:kids_trace_app/services/photo/child_photo_picker.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/theme/app_theme.dart';

import 'fake_cloud_client.dart';

/// 시험용 1×1 사진 (data URL 한 줄)
const String _photoA =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP435P6HwAHbgLwCVK09AAAAABJRU5ErkJggg==';

/// 사진 고르기를 흉내 내는 도우미 — 다음에 돌려줄 결과를 바꿔 가며 쓴다.
class _FakePicker {
  _FakePicker(this.result);

  ChildPhotoPick result;
  int calls = 0;

  Future<ChildPhotoPick> call() async {
    calls++;
    return result;
  }
}

void main() {
  Future<
      ({
        ProgressManager progress,
        CustomWordManager words,
        FakeCloudClient client,
        _FakePicker picker,
      })> pumpApp(
    WidgetTester tester, {
    Size size = const Size(1280, 900),
    _FakePicker? picker,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final progress = ProgressManager(store: MemoryProgressStore());
    await progress.load();
    final words = CustomWordManager(store: MemoryProgressStore());
    await words.load();
    final client = FakeCloudClient();
    final sync = SyncController(progress: progress, words: words, client: client);
    await sync.start();
    addTearDown(() {
      sync.dispose();
      client.close();
    });
    final fake = picker ?? _FakePicker(const ChildPhotoPick.picked(_photoA));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: TracingScreen(
          manager: progress,
          words: words,
          sync: sync,
          photoPicker: fake.call,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return (
      progress: progress,
      words: words,
      client: client,
      picker: fake,
    );
  }

  /// 글자 커서가 깜빡이는 동안에는 pumpAndSettle 이 끝나지 않으므로 손으로 넘긴다.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 200));
  }

  Future<void> openAccountSheet(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey<String>('account-chip')));
    await settle(tester);
  }

  Future<void> openChildSheet(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey<String>('child-pill')));
    await settle(tester);
  }

  testWidgets('아이 추가 창에서 사진을 골라 저장하면 그 아이의 사진이 된다',
      (tester) async {
    final app = await pumpApp(tester);
    await openAccountSheet(tester);
    await tester.tap(find.text('아이 추가'));
    await settle(tester);

    expect(find.text('아이 사진 · 이름 바꾸기'), findsNothing);
    expect(find.byKey(const ValueKey<String>('child-name')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('child-name')),
      '지우',
    );
    await tester.tap(find.byKey(const ValueKey<String>('child-photo-pick')));
    await settle(tester);

    expect(app.picker.calls, 1);
    expect(find.byKey(const ValueKey<String>('child-photo-preview')),
        findsOneWidget);
    expect(find.text('사진 지우기'), findsOneWidget);
    expect(find.text('사진 바꾸기'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('child-save')));
    await settle(tester);

    final added = app.progress.children.last;
    expect(app.progress.children, hasLength(2));
    expect(added.name, '지우');
    expect(added.avatarDataUrl, _photoA);
    expect(added.hasPhoto, isTrue);
    expect(app.progress.activeChildId, added.id);
    // 위쪽 막대의 동그라미가 새 아이의 사진으로 바뀐다.
    expect(
      find.byKey(const ValueKey<String>('child-photo-pill')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('사진 없이 이모지만 골라도 아이를 추가할 수 있다', (tester) async {
    final app = await pumpApp(tester);
    await openAccountSheet(tester);
    await tester.tap(find.text('아이 추가'));
    await settle(tester);

    await tester.enterText(
      find.byKey(const ValueKey<String>('child-name')),
      '둘째',
    );
    await tester.tap(find.byKey(const ValueKey<String>('child-emoji-🐼')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey<String>('child-save')));
    await settle(tester);

    final added = app.progress.children.last;
    expect(added.name, '둘째');
    expect(added.avatar, '🐼');
    expect(added.avatarDataUrl, isNull);
    expect(app.picker.calls, 0, reason: '사진을 고르지 않았으면 파일 창을 열지 않는다');
  });

  testWidgets('이름을 비우면 저장하지 않고 그 이유를 보여 준다', (tester) async {
    final app = await pumpApp(tester);
    await openAccountSheet(tester);
    await tester.tap(find.text('아이 추가'));
    await settle(tester);

    await tester.tap(find.byKey(const ValueKey<String>('child-save')));
    await settle(tester);

    expect(find.text('아이 이름을 적어 주세요'), findsOneWidget);
    expect(app.progress.children, hasLength(1));
  });

  testWidgets('기존 아이의 사진과 이름을 연필 단추로 바꾼다', (tester) async {
    final app = await pumpApp(tester);
    final child = await app.progress.addChild('지우', avatar: '🐰');
    await settle(tester);

    await openChildSheet(tester);
    await tester.tap(
      find.byKey(ValueKey<String>('child-edit-${child.id}')),
    );
    await settle(tester);

    expect(find.text('아이 사진 · 이름 바꾸기'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey<String>('child-name')),
        '지우니');
    await tester.tap(find.byKey(const ValueKey<String>('child-photo-pick')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey<String>('child-save')));
    await settle(tester);

    final updated = app.progress.children
        .firstWhere((item) => item.id == child.id);
    expect(updated.name, '지우니');
    expect(updated.avatarDataUrl, _photoA);
    // 열려 있던 아이 고르기 시트의 줄도 새 사진·이름으로 바뀐다.
    expect(
      find.byKey(ValueKey<String>('child-photo-row-${child.id}')),
      findsOneWidget,
    );
    expect(find.text('지우니'), findsWidgets);

    // 다시 열면 저장해 둔 사진이 먼저 보인다.
    await tester.tap(
      find.byKey(ValueKey<String>('child-edit-${child.id}')),
    );
    await settle(tester);
    expect(find.byKey(const ValueKey<String>('child-photo-preview')),
        findsOneWidget);
    expect(find.text('사진 지우기'), findsOneWidget);
  });

  testWidgets('기존 아이의 사진을 지우면 이모지로 돌아간다', (tester) async {
    final app = await pumpApp(tester);
    final child = await app.progress.addChild('지우',
        avatar: '🦊', avatarDataUrl: _photoA);
    await settle(tester);

    await openChildSheet(tester);
    await tester.tap(find.byKey(ValueKey<String>('child-edit-${child.id}')));
    await settle(tester);
    expect(find.text('사진 지우기'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('child-photo-clear')));
    await settle(tester);
    expect(find.byKey(const ValueKey<String>('child-photo-preview')),
        findsNothing);
    expect(find.byKey(const ValueKey<String>('child-photo-clear')), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('child-save')));
    await settle(tester);

    final updated =
        app.progress.children.firstWhere((item) => item.id == child.id);
    expect(updated.avatarDataUrl, isNull);
    expect(updated.avatar, '🦊');
    expect(
      find.byKey(ValueKey<String>('child-avatar-emoji-${child.id}')),
      findsWidgets,
      reason: '위쪽 막대와 시트의 줄이 모두 이모지로 돌아간다',
    );
  });

  testWidgets('사진이 없는 아이는 이모지 아바타로 보여 준다', (tester) async {
    await pumpApp(tester);
    expect(find.byKey(const ValueKey<String>('child-photo-pill')), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('child-avatar-emoji-child_default')),
      findsOneWidget,
    );

    await openChildSheet(tester);
    expect(
      find.byKey(const ValueKey<String>('child-avatar-emoji-child_default')),
      findsWidgets,
    );
  });

  testWidgets('계정 시트의 아이 줄에도 사진과 연필 단추가 있다', (tester) async {
    final app = await pumpApp(tester);
    final child = await app.progress.addChild('지우', avatarDataUrl: _photoA);
    await settle(tester);

    await openAccountSheet(tester);
    expect(
      find.byKey(ValueKey<String>('account-child-photo-${child.id}')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey<String>('account-child-edit-${child.id}')),
      findsOneWidget,
    );
  });

  testWidgets('사진 고르기를 쓸 수 없는 환경에서는 안내만 보여 준다', (tester) async {
    final picker = _FakePicker(const ChildPhotoPick.unsupported());
    final app = await pumpApp(tester, picker: picker);
    await openAccountSheet(tester);
    await tester.tap(find.text('아이 추가'));
    await settle(tester);

    await tester.enterText(
      find.byKey(const ValueKey<String>('child-name')),
      '지우',
    );
    await tester.tap(find.byKey(const ValueKey<String>('child-photo-pick')));
    await settle(tester);

    expect(
      find.byKey(const ValueKey<String>('child-photo-notice')),
      findsOneWidget,
    );
    expect(find.textContaining('사진을 고를 수 없어요'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('child-photo-preview')),
        findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('child-save')));
    await settle(tester);
    final added = app.progress.children.last;
    expect(added.name, '지우');
    expect(added.avatarDataUrl, isNull);
  });

  testWidgets('사진을 읽지 못하면 그 이유를 보여 주고 이모지를 그대로 둔다', (tester) async {
    final picker = _FakePicker(const ChildPhotoPick.failed());
    await pumpApp(tester, picker: picker);
    await openAccountSheet(tester);
    await tester.tap(find.text('아이 추가'));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey<String>('child-photo-pick')));
    await settle(tester);

    expect(find.textContaining('다른 사진으로 다시 해 주세요'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('child-photo-preview')),
        findsNothing);
  });

  testWidgets('폰 폭에서도 사진이 든 추가·편집 창이 넘치지 않는다', (tester) async {
    final app = await pumpApp(tester, size: const Size(390, 844));
    final child = await app.progress.addChild('지우', avatarDataUrl: _photoA);
    await settle(tester);

    await openAccountSheet(tester);
    await tester.tap(find.text('아이 추가'));
    await settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey<String>('child-name')),
      '둘째',
    );
    await tester.tap(find.byKey(const ValueKey<String>('child-photo-pick')));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey<String>('child-cancel')));
    await settle(tester);

    await openAccountSheet(tester);
    await tester.tap(
      find.byKey(ValueKey<String>('account-child-edit-${child.id}')),
    );
    await settle(tester);
    expect(find.text('아이 사진 · 이름 바꾸기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
