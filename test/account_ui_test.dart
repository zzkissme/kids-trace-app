import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/cloud/cloud_api.dart';
import 'package:kids_trace_app/services/cloud/sync_controller.dart';
import 'package:kids_trace_app/services/custom_words.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/theme/app_theme.dart';

import 'fake_cloud_client.dart';

void main() {
  Future<
      ({
        ProgressManager progress,
        CustomWordManager words,
        SyncController sync,
        FakeCloudClient client,
      })> pumpApp(
    WidgetTester tester, {
    Size size = const Size(1280, 900),
    bool withCloud = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final progress = ProgressManager(store: MemoryProgressStore());
    await progress.load();
    final words = CustomWordManager(store: MemoryProgressStore());
    await words.load();
    final client = FakeCloudClient();
    final sync = SyncController(
      progress: progress,
      words: words,
      client: withCloud ? client : null,
    );
    await sync.start();
    addTearDown(() {
      sync.dispose();
      client.close();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: TracingScreen(manager: progress, words: words, sync: sync),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return (progress: progress, words: words, sync: sync, client: client);
  }

  /// 글자 커서가 깜빡이는 동안에는 pumpAndSettle 이 끝나지 않으므로,
  /// 화면 전환 시간만큼만 손으로 넘긴다.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 200));
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey<String>('account-chip')));
    await settle(tester);
  }

  testWidgets('로그인 전에는 위쪽 막대에 로그인·동기화 단추가 있다', (tester) async {
    await pumpApp(tester);
    expect(find.text('로그인 · 동기화'), findsOneWidget);
    expect(find.text('따라쓰기 놀이터'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('로그인 단추를 누르면 Google·이메일 로그인과 아이 고르기가 열린다', (tester) async {
    await pumpApp(tester);
    await openSheet(tester);

    expect(find.text('계정 · 동기화'), findsOneWidget);
    expect(find.text('Google 계정으로 계속'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('account-email')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('account-password')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('account-submit')), findsOneWidget);
    expect(find.text('아이 고르기'), findsOneWidget);
    expect(find.text('아이 추가'), findsOneWidget);
    expect(find.text('우리 아이'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Google 로그인을 마치면 이름과 동기화됨이 보인다', (tester) async {
    final app = await pumpApp(tester);
    await openSheet(tester);
    await tester.tap(find.byKey(const ValueKey<String>('account-google')));
    await settle(tester);

    expect(app.sync.isSignedIn, isTrue);
    expect(find.text('학부모'), findsWidgets);
    expect(find.text('동기화됨'), findsOneWidget);
    // 시트에는 로그아웃과 동기화 상태가 있다.
    expect(find.byKey(const ValueKey<String>('account-signout')), findsOneWidget);
    expect(find.textContaining('클라우드 동기화됨'), findsWidgets);
  });

  testWidgets('이메일 로그인도 된다', (tester) async {
    final app = await pumpApp(tester);
    await openSheet(tester);
    await tester.enterText(
      find.byKey(const ValueKey<String>('account-email')),
      'parent@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('account-password')),
      'secret1',
    );
    await tester.tap(find.byKey(const ValueKey<String>('account-submit')));
    await settle(tester);

    expect(app.sync.isSignedIn, isTrue);
    expect(app.sync.user?.email, 'parent@example.com');
    expect(find.text('동기화됨'), findsOneWidget);
  });

  testWidgets('비밀번호가 틀리면 한국어로 그 이유를 보여 준다', (tester) async {
    final app = await pumpApp(tester);
    app.client.signInError = const CloudException(
      'wrong-password',
      '이메일 또는 비밀번호가 맞지 않아요.',
    );
    await openSheet(tester);
    await tester.enterText(
      find.byKey(const ValueKey<String>('account-email')),
      'parent@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('account-password')),
      'wrong',
    );
    await tester.tap(find.byKey(const ValueKey<String>('account-submit')));
    await settle(tester);

    expect(app.sync.isSignedIn, isFalse);
    expect(
      find.byKey(const ValueKey<String>('account-error')),
      findsOneWidget,
    );
    expect(find.text('이메일 또는 비밀번호가 맞지 않아요.'), findsOneWidget);
  });

  testWidgets('로그아웃하면 다시 로그인 단추로 돌아온다', (tester) async {
    final app = await pumpApp(tester);
    await openSheet(tester);
    await tester.tap(find.byKey(const ValueKey<String>('account-google')));
    await settle(tester);
    expect(app.sync.isSignedIn, isTrue);

    await tester.tap(find.byKey(const ValueKey<String>('account-signout')));
    await settle(tester);
    expect(app.sync.isSignedIn, isFalse);
    expect(find.text('로그인 · 동기화'), findsOneWidget);
  });

  testWidgets('클라우드가 없는 환경에서는 안내만 보여 준다', (tester) async {
    await pumpApp(tester, withCloud: false);
    await openSheet(tester);
    expect(find.textContaining('이 환경에서는 로그인을 쓸 수 없어요'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('account-google')), findsNothing);
    expect(find.text('이 기기에만 저장 중'), findsWidgets);
  });

  testWidgets('시트가 작은 화면에서도 넘치지 않는다', (tester) async {
    await pumpApp(tester, size: const Size(390, 844));
    await openSheet(tester);
    expect(find.text('계정 · 동기화'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
