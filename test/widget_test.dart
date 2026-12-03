import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/theme/app_theme.dart';

void main() {
  Future<ProgressManager> pumpApp(
    WidgetTester tester, {
    Size size = const Size(1280, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final manager = ProgressManager(store: MemoryProgressStore());
    await manager.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: TracingScreen(manager: manager),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return manager;
  }

  /// 과목 탭을 누르고 세부 메뉴를 고른다.
  Future<void> openMode(
    WidgetTester tester,
    String subjectLabel,
    String modeLabel,
  ) async {
    await tester.tap(find.text(subjectLabel));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(modeLabel));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('첫 화면에 국어 자음 ㄱ 따라쓰기가 열린다', (tester) async {
    await pumpApp(tester);
    expect(find.text('따라쓰기 놀이터'), findsOneWidget);
    expect(find.text('기역'), findsOneWidget);
    expect(find.text('1 / 1획'), findsOneWidget);
    expect(find.text('다시 쓰기'), findsOneWidget);
  });

  testWidgets('위쪽에 국어·영어·수학 과목 탭이 있다', (tester) async {
    await pumpApp(tester);
    for (final label in <String>['국어', '영어', '수학']) {
      expect(find.text(label), findsOneWidget, reason: '$label 과목 탭');
    }
    for (final key in <String>[
      'subject-tab-korean',
      'subject-tab-english',
      'subject-tab-math',
    ]) {
      expect(find.byKey(ValueKey<String>(key)), findsOneWidget);
    }
  });

  testWidgets('수학 과목의 숫자 메뉴로 바꾸면 1부터 시작한다', (tester) async {
    await pumpApp(tester);
    await openMode(tester, '수학', '숫자');
    expect(find.text('일'), findsOneWidget);
    expect(find.text('1 / 1획'), findsOneWidget);
    expect(find.text('위에서 아래로 곧게!'), findsOneWidget);
  });

  testWidgets('모음 메뉴로 바꾸면 ㅏ부터 시작한다', (tester) async {
    await pumpApp(tester);
    await openMode(tester, '국어', '모음');
    expect(find.text('아'), findsOneWidget);
    expect(find.text('1 / 2획'), findsOneWidget);
    expect(find.text('세로로 쭉, 오른쪽으로 짧게!'), findsOneWidget);
  });

  testWidgets('영어 알파벳 메뉴로 바꾸면 A부터 시작한다', (tester) async {
    await pumpApp(tester);
    await openMode(tester, '영어', '알파벳');
    expect(find.text('에이'), findsOneWidget);
    expect(find.text('1 / 3획'), findsOneWidget);
    expect(find.text('비스듬한 두 선을 세우고 가운데 가로!'), findsOneWidget);
  });

  testWidgets('과목과 메뉴를 오가도 각자의 첫 글자로 돌아온다', (tester) async {
    await pumpApp(tester);
    const expected = <(String, String, String)>[
      ('국어', '모음', '아'),
      ('수학', '숫자', '일'),
      ('국어', '자음', '기역'),
      ('영어', '알파벳', '에이'),
      ('수학', '도형', '동그라미'),
    ];
    for (final (subject, mode, firstGlyph) in expected) {
      await openMode(tester, subject, mode);
      expect(
        find.text(firstGlyph),
        findsOneWidget,
        reason: '$subject · $mode 의 첫 글자',
      );
    }
  });

  testWidgets('수학 도형 메뉴에는 동그라미·세모·네모·별이 있다', (tester) async {
    await pumpApp(tester);
    await openMode(tester, '수학', '도형');
    expect(find.text('동그라미'), findsOneWidget);
    expect(find.text('1 / 1획'), findsOneWidget);
    expect(find.text('0/4 글자 완성'), findsOneWidget);
  });

  testWidgets('글자를 고르면 그 글자로 바뀐다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('ㅁ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('미음'), findsOneWidget);
    expect(find.text('1 / 3획'), findsOneWidget);
  });

  testWidgets('다음 버튼으로 다음 글자로 넘어간다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('다음'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('니은'), findsOneWidget);
  });

  testWidgets('아이 추가 시트가 열린다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('우리 아이'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('아이 고르기'), findsOneWidget);
    expect(find.text('아이 추가'), findsOneWidget);
  });

  testWidgets('세로 화면에서도 레이아웃이 넘치지 않는다', (tester) async {
    await pumpApp(tester, size: const Size(800, 1280));
    expect(find.text('기역'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('세로 화면에서 모음 메뉴도 넘치지 않고 모음 진도를 보여 준다',
      (tester) async {
    await pumpApp(tester, size: const Size(800, 1280));
    await tester.tap(find.text('모음'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('아'), findsOneWidget);
    expect(find.text('0/10 글자 완성'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('작은 가로 화면에서도 레이아웃이 넘치지 않는다', (tester) async {
    await pumpApp(tester, size: const Size(1024, 768));
    expect(find.text('기역'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('과목 탭과 메뉴 아이콘', () {
    // (과목, 탭에 그릴 글자)
    const subjects = <(String, String)>[
      ('korean', '가'),
      ('english', 'A'),
      ('math', '123'),
    ];

    // (메뉴 id, 메뉴에 그릴 글자, 메뉴 이름)
    const modes = <(String, String, String)>[
      ('k_consonant', 'ㄱ', '자음'),
      ('k_vowel', 'ㅏ', '모음'),
      ('k_syllable', '가', '가나다'),
    ];

    testWidgets('과목 탭이 가·A·123 배지로 보인다', (tester) async {
      await pumpApp(tester);
      for (final (name, badge) in subjects) {
        final tab = find.byKey(ValueKey<String>('subject-tab-$name'));
        expect(tab, findsOneWidget, reason: '$name 과목 탭');
        expect(
          find.descendant(of: tab, matching: find.text(badge)),
          findsOneWidget,
          reason: '$name 과목 탭 배지',
        );
      }
      // 영문 기반 Material 아이콘은 쓰지 않는다.
      expect(find.byIcon(Icons.abc_rounded), findsNothing);
      expect(find.byIcon(Icons.text_fields_rounded), findsNothing);
    });

    testWidgets('국어 메뉴가 ㄱ·ㅏ·가 배지로 보인다', (tester) async {
      await pumpApp(tester);
      for (final (id, badge, label) in modes) {
        final tile = find.byKey(ValueKey<String>('mode-tile-$id'));
        expect(tile, findsOneWidget, reason: '$label 메뉴');
        expect(
          find.descendant(of: tile, matching: find.text(badge)),
          findsOneWidget,
          reason: '$label 메뉴 배지',
        );
        expect(find.text(label), findsOneWidget, reason: '$label 메뉴 이름');
      }
    });

    testWidgets('폰 폭에서도 과목 탭과 메뉴 이름이 잘리지 않고 보인다', (tester) async {
      await pumpApp(tester, size: const Size(390, 844));
      for (final (name, _) in subjects) {
        expect(
          find.byKey(ValueKey<String>('subject-tab-$name')),
          findsOneWidget,
        );
      }
      for (final (_, _, label) in modes) {
        expect(find.text(label), findsOneWidget, reason: '$label 메뉴 이름');
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('왼쪽 메뉴 패널에서도 이름이 그려진다', (tester) async {
      await pumpApp(tester, size: const Size(1280, 800));
      for (final (_, _, label) in modes) {
        final labelText = find.text(label);
        expect(labelText, findsOneWidget, reason: '$label 이름');
        final box = tester.renderObject<RenderBox>(labelText);
        expect(box.size.width, greaterThan(0), reason: '$label 이름이 그려진다');
      }
      expect(tester.takeException(), isNull);
    });
  });
}
