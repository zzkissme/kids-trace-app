import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/theme/app_theme.dart';

void main() {
  Future<ProgressManager> pumpApp(WidgetTester tester,
      {Size size = const Size(1280, 900)}) async {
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

  testWidgets('첫 화면에 ㄱ 따라쓰기가 열린다', (tester) async {
    await pumpApp(tester);
    expect(find.text('따라쓰기 놀이터'), findsOneWidget);
    expect(find.text('기역'), findsOneWidget);
    expect(find.text('1 / 1획'), findsOneWidget);
    expect(find.text('다시 쓰기'), findsOneWidget);
  });

  testWidgets('숫자 탭으로 바꾸면 1부터 시작한다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('숫자'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('일'), findsOneWidget);
    expect(find.text('1 / 1획'), findsOneWidget);
    expect(find.text('위에서 아래로 곧게!'), findsOneWidget);
  });

  testWidgets('모음 탭으로 바꾸면 ㅏ부터 시작한다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('모음'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('아'), findsOneWidget);
    expect(find.text('1 / 2획'), findsOneWidget);
    expect(find.text('세로로 쭉, 오른쪽으로 짧게!'), findsOneWidget);
  });

  testWidgets('자음·모음·숫자 탭을 오가도 각자의 첫 글자로 돌아온다', (tester) async {
    await pumpApp(tester);
    const expected = <(String, String)>[
      ('모음', '아'),
      ('숫자', '일'),
      ('자음', '기역'),
      ('모음', '아'),
      ('숫자', '일'),
    ];
    for (final (label, firstGlyph) in expected) {
      await tester.tap(find.text(label));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(firstGlyph), findsOneWidget, reason: '$label 탭의 첫 글자');
    }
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

  testWidgets('세로 화면에서 모음 탭도 넘치지 않고 모음 진도를 보여 준다', (tester) async {
    await pumpApp(tester, size: const Size(800, 1280));
    await tester.tap(find.text('한글 모음'));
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

  group('탭 아이콘', () {
    // (카테고리, 탭에 그릴 글자, 탭 이름)
    const expected = <(String, String, String)>[
      ('consonant', 'ㄱ', '자음'),
      ('vowel', 'ㅏ', '모음'),
      ('syllable', '가', '가나다'),
      ('number', '123', '숫자'),
    ];

    void expectTabGlyphs() {
      for (final (category, symbol, label) in expected) {
        final badge = find.byKey(ValueKey<String>('tab-glyph-$category'));
        expect(badge, findsOneWidget, reason: '$label 탭 아이콘');
        expect(
          find.descendant(of: badge, matching: find.text(symbol)),
          findsOneWidget,
          reason: '$label 탭은 $symbol 글자로 그린다',
        );
      }
      // 한글·숫자 아이콘으로 바꿨으니 영문 기반 Material 아이콘은 남지 않아야 한다.
      expect(find.byIcon(Icons.abc_rounded), findsNothing);
      expect(find.byIcon(Icons.text_fields_rounded), findsNothing);
      expect(find.byIcon(Icons.pin_rounded), findsNothing);
    }

    testWidgets('네 탭이 ㄱ·ㅏ·가·123 글자 아이콘으로 보인다', (tester) async {
      await pumpApp(tester);
      expectTabGlyphs();
    });

    testWidgets('폰 폭에서도 네 탭 아이콘과 이름이 잘리지 않고 보인다', (tester) async {
      await pumpApp(tester, size: const Size(390, 844));
      expectTabGlyphs();
      for (final (_, _, label) in expected) {
        expect(find.text(label), findsOneWidget, reason: '$label 탭 이름');
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('왼쪽 글자 고르기 패널에서도 탭 이름이 그려진다', (tester) async {
      await pumpApp(tester, size: const Size(1280, 800));
      // 246px 패널에서도 아이콘 아래에 이름이 보인다.
      for (final (_, _, label) in expected) {
        final labelText = find.text(label);
        expect(labelText, findsOneWidget, reason: '$label 탭 이름');
        final box = tester.renderObject<RenderBox>(labelText);
        expect(box.size.width, greaterThan(0), reason: '$label 이름이 그려진다');
      }
      expect(tester.takeException(), isNull);
    });
  });
}
