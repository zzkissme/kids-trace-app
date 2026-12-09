import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/practice_input.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/theme/app_theme.dart';
import 'package:kids_trace_app/widgets/guide_trace_board.dart';
import 'package:kids_trace_app/widgets/korean_word_view.dart';
import 'package:kids_trace_app/widgets/practice_cell.dart';
import 'package:kids_trace_app/widgets/practice_pad.dart';

void main() {
  setUp(() {
    // 테스트 사이에 지난 입력이 남지 않게 한다.
    PracticeInput.lastInput = '가나다';
  });

  group('연습장 입력', () {
    test('완성형 한글을 글자마다 획으로 만든다', () {
      final chars = PracticeInput.parse('가나다');
      expect(chars, hasLength(3));
      expect(chars.map((char) => char.symbol).toList(), <String>['가', '나', '다']);
      // 가 = ㄱ(1획) + ㅏ(2획)
      expect(chars.first.strokeCount, 3);
      for (final char in chars) {
        expect(char.strokes, isNotEmpty, reason: char.symbol);
      }
    });

    test('받침과 겹모음도 획으로 만든다', () {
      // 강 = ㄱ(1) + ㅏ(2) + ㅇ(1)
      final gang = PracticeInput.parse('강').single;
      expect(gang.strokeCount, 4);
      // 과 = ㄱ(1) + ㅘ(4)
      final gwa = PracticeInput.parse('과').single;
      expect(gwa.strokeCount, 5);
      // 뷁 = ㅂ(4) + ㅞ(5) + ㄺ(2)
      final bwelk = PracticeInput.parse('뷁').single;
      expect(bwelk.strokeCount, greaterThan(8));
    });

    test('모든 획이 0~1 안에서 그려진다', () {
      for (final text in <String>['고양이', '한글', '뷁', '왜', '꿈']) {
        for (final char in PracticeInput.parse(text)) {
          expect(char.strokes, isNotEmpty, reason: char.symbol);
          for (final stroke in char.strokes) {
            final points = <Offset>[
              stroke.start,
              stroke.end,
            ];
            for (final point in points) {
              expect(point.dx, inInclusiveRange(-0.02, 1.02),
                  reason: '${char.symbol} x');
              expect(point.dy, inInclusiveRange(-0.02, 1.02),
                  reason: '${char.symbol} y');
            }
          }
        }
      }
    });

    test('영문 소문자는 대문자로, 숫자·낱자도 받는다', () {
      expect(
        PracticeInput.clean('abc'),
        'ABC',
      );
      final letters = PracticeInput.parse('abc');
      expect(letters.map((char) => char.symbol).toList(), <String>['A', 'B', 'C']);
      expect(letters.first.isEnglish, isTrue);
      expect(letters.first.strokeCount, 3);

      final numbers = PracticeInput.parse('123');
      expect(numbers.map((char) => char.symbol).toList(), <String>['1', '2', '3']);

      final jamo = PracticeInput.parse('ㄱㅏ');
      expect(jamo, hasLength(2));
      expect(jamo.first.strokeCount, 1);
    });

    test('띄어쓰기는 한 칸으로, 쓸 수 없는 글자는 뺀다', () {
      expect(PracticeInput.clean(' 사  과 '), '사 과');
      expect(PracticeInput.clean('사과!'), '사과');
      expect(PracticeInput.parse('사 과'), hasLength(2));
      expect(PracticeInput.clean('@#!'), '');
    });

    test('너무 길면 열두 글자까지만 남긴다', () {
      final long = '가' * 20;
      expect(PracticeInput.clean(long).length, PracticeInput.maxLength);
      expect(PracticeInput.parse(long), hasLength(PracticeInput.maxLength));
    });

    test('영문만 있으면 영어로 읽는다', () {
      expect(PracticeInput.languageOf('ABC'), 'en-US');
      expect(PracticeInput.languageOf('사과'), 'ko-KR');
    });
  });

  group('연습장 칸의 획', () {
    Future<PracticeCellState> pumpCell(WidgetTester tester) async {
      final char = PracticeInput.parse('가').single;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(),
          home: Scaffold(
            body: Center(
              child: PracticeCell(
                char: char,
                isGuide: true,
                penColor: AppTheme.coralDeep,
                showStrokeGuide: true,
                clearToken: 0,
                size: 240,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return tester.state<PracticeCellState>(find.byType(PracticeCell));
    }

    testWidgets('두 획을 이어 그어도 앞획이 지워지지 않는다', (tester) async {
      final state = await pumpCell(tester);
      final rect = tester.getRect(find.byType(PracticeCell));

      await tester.dragFrom(
        rect.center + const Offset(-50, -50),
        const Offset(70, 0),
      );
      await tester.pump();
      expect(state.strokeCount, 1);
      final firstPoints = state.inkPointCount;
      expect(firstPoints, greaterThan(0));

      await tester.dragFrom(
        rect.center + const Offset(-50, 40),
        const Offset(0, 70),
      );
      await tester.pump();

      // 앞획이 남고 새 획이 더해진다.
      expect(state.strokeCount, 2);
      expect(state.inkPointCount, greaterThan(firstPoints));

      // 화가에게도 획 두 개가 모두 전달되어 함께 그려진다.
      final painter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((paint) => paint.painter)
          .whereType<PracticeCellPainter>()
          .single;
      expect(painter.ink, hasLength(2));
      expect(painter.ink.every((stroke) => stroke.isNotEmpty), isTrue);
    });

    testWidgets('세 획까지 남고, 칸 지우기로 한 번에 지운다', (tester) async {
      final state = await pumpCell(tester);
      final rect = tester.getRect(find.byType(PracticeCell));

      for (var i = 0; i < 3; i++) {
        await tester.dragFrom(
          rect.center + Offset(-60 + i * 20, -20),
          const Offset(40, 30),
        );
        await tester.pump();
      }
      expect(state.strokeCount, 3);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();
      expect(state.strokeCount, 0);
      expect(state.hasInk, isFalse);
    });

    testWidgets('clearToken 이 바뀌면 획을 모두 지운다', (tester) async {
      final char = PracticeInput.parse('가').single;
      Widget build(int token) => MaterialApp(
            theme: AppTheme.build(),
            home: Scaffold(
              body: Center(
                child: PracticeCell(
                  char: char,
                  isGuide: true,
                  penColor: AppTheme.coralDeep,
                  showStrokeGuide: true,
                  clearToken: token,
                  size: 240,
                ),
              ),
            ),
          );

      await tester.pumpWidget(build(0));
      final state = tester.state<PracticeCellState>(find.byType(PracticeCell));
      final rect = tester.getRect(find.byType(PracticeCell));
      await tester.dragFrom(rect.center, const Offset(50, 20));
      await tester.pump();
      await tester.dragFrom(rect.center + const Offset(0, 40), const Offset(50, 0));
      await tester.pump();
      expect(state.strokeCount, 2);

      await tester.pumpWidget(build(1));
      await tester.pump();
      expect(state.strokeCount, 0);
    });
  });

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

  Future<void> openPractice(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey<String>('practice-pad-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  group('연습장 화면', () {
    testWidgets('위쪽 연습장 버튼으로 열리고 기본 글자 칸이 만들어진다', (tester) async {
      await pumpApp(tester);
      await openPractice(tester);

      expect(find.byType(PracticePadScreen), findsOneWidget);
      expect(find.text('무엇을 연습할까요?'), findsOneWidget);
      // 기본 입력 '가나다' · 따라 1 + 빈칸 2 → 글자 3개 × 3칸 = 9칸
      expect(find.byType(PracticeCell), findsNWidgets(9));
      expect(find.byKey(const ValueKey<String>('practice-가-guide-0')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('practice-다-blank-1')),
          findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('글자를 바꾸면 칸이 바로 바뀐다', (tester) async {
      await pumpApp(tester);
      await openPractice(tester);

      await tester.enterText(find.byType(TextField), '사과');
      await tester.pump();
      expect(find.byType(PracticeCell), findsNWidgets(6));
      expect(find.byKey(const ValueKey<String>('practice-사-guide-0')),
          findsOneWidget);

      // 예시 칩
      await tester.tap(find.text('고양이'));
      await tester.pump();
      expect(find.byType(PracticeCell), findsNWidgets(9));
    });

    testWidgets('칸 구성과 크기를 바꿀 수 있다', (tester) async {
      await pumpApp(tester);
      await openPractice(tester);

      await tester.tap(find.text('따라 1 · 빈칸 1'));
      await tester.pump();
      expect(find.byType(PracticeCell), findsNWidgets(6));

      // 다시 기본 구성(따라 1 · 빈칸 2)으로 돌아와 크기를 비교한다.
      await tester.tap(find.text('따라 1 · 빈칸 2'));
      await tester.pump();
      expect(find.byType(PracticeCell), findsNWidgets(9));

      final before = tester.getSize(
        find.byKey(const ValueKey<String>('practice-가-guide-0')),
      );
      await tester.tap(find.text('크게'));
      await tester.pump();
      final after = tester.getSize(
        find.byKey(const ValueKey<String>('practice-가-guide-0')),
      );
      expect(after.width, greaterThan(before.width));

      await tester.tap(find.text('작게'));
      await tester.pump();
      final small = tester.getSize(
        find.byKey(const ValueKey<String>('practice-가-guide-0')),
      );
      expect(small.width, lessThan(before.width));
    });

    testWidgets('칸 안에 쓰면 선이 그려지고 X 로 지운다', (tester) async {
      await pumpApp(tester);
      await openPractice(tester);

      final cell = find.byKey(const ValueKey<String>('practice-가-guide-0'));
      final center = tester.getCenter(cell);
      await tester.dragFrom(center, const Offset(20, 20));
      await tester.pump();

      final state = tester.state<PracticeCellState>(cell);
      expect(state.hasInk, isTrue);

      // 두 번째 획을 그어도 첫 획이 남아 있어야 한다.
      await tester.dragFrom(center + const Offset(-10, 14), const Offset(-14, 4));
      await tester.pump();
      expect(state.strokeCount, 2);

      await tester.tap(find.descendant(
        of: cell,
        matching: find.byIcon(Icons.close_rounded),
      ));
      await tester.pump();
      expect(state.hasInk, isFalse);
      expect(state.strokeCount, 0);
    });

    testWidgets('폰 폭에서도 넘치지 않는다', (tester) async {
      await pumpApp(tester, size: const Size(390, 844));
      await openPractice(tester);
      expect(find.byType(PracticeCell), findsNWidgets(9));
      expect(tester.takeException(), isNull);
    });
  });

  group('낱말 바탕글자 크기', () {
    testWidgets('낱말 화면에서 바탕글자를 크게 할 수 있다', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('단어'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(GuideSizeControl), findsOneWidget);
      final first = tester.widget<GuideTraceBoard>(find.byType(GuideTraceBoard));
      expect(first.guideScale, 1.0);

      await tester.tap(find.descendant(
        of: find.byType(GuideSizeControl),
        matching: find.text('크게'),
      ));
      await tester.pump();
      final bigger = tester.widget<GuideTraceBoard>(find.byType(GuideTraceBoard));
      expect(bigger.guideScale, greaterThan(first.guideScale));

      await tester.tap(find.descendant(
        of: find.byType(GuideSizeControl),
        matching: find.text('작게'),
      ));
      await tester.pump();
      final smaller =
          tester.widget<GuideTraceBoard>(find.byType(GuideTraceBoard));
      expect(smaller.guideScale, lessThan(first.guideScale));
    });
  });
}
