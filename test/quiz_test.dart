import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/quiz_data.dart';
import 'package:kids_trace_app/models/celebration.dart';
import 'package:kids_trace_app/data/quiz_variants.dart';
import 'package:kids_trace_app/models/learning.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/services/speech/letter_speaker.dart';
import 'package:kids_trace_app/theme/app_theme.dart';
import 'package:kids_trace_app/widgets/counting_view.dart';
import 'package:kids_trace_app/widgets/pattern_view.dart';
import 'package:kids_trace_app/widgets/quiz_shared.dart';
import 'package:kids_trace_app/widgets/sound_quiz_view.dart';

class RecordingSpeechEngine implements SpeechEngine {
  final List<({String text, String language, double rate})> spoken =
      <({String text, String language, double rate})>[];

  @override
  void speak(String text, {String language = 'ko-KR', double rate = 0.88}) {
    spoken.add((text: text, language: language, rate: rate));
  }

  @override
  void stop() {}
}

/// 지금 화면에 떠 있는 문제를 읽는다 (문제 순서가 매번 섞이므로 화면에서 확인).
T _currentOf<T>(WidgetTester tester, Type viewType) {
  final dynamic state = tester.state(find.byType(viewType));
  return state.current as T;
}

void main() {
  Future<ProgressManager> pumpApp(
    WidgetTester tester,
    Subject subject,
    String modeId, {
    Size size = const Size(1280, 900),
    LetterSpeaker? speaker,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final manager = ProgressManager(store: MemoryProgressStore());
    await manager.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: TracingScreen(
          manager: manager,
          initialSubject: subject,
          initialModeId: modeId,
          speaker: speaker,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return manager;
  }

  group('문제 데이터', () {
    test('수 세기 보기는 네 개이고 정답이 들어 있다', () {
      expect(QuizData.counting, hasLength(8));
      for (final activity in QuizData.counting) {
        expect(activity.choices, hasLength(4));
        expect(activity.choices.toSet().length, 4);
        expect(activity.choices, contains(activity.count));
        expect(activity.count, inInclusiveRange(1, 10));
      }
    });

    test('많고 적음 문제는 두 수가 다르다', () {
      expect(QuizData.compare, hasLength(6));
      for (final activity in QuizData.compare) {
        expect(activity.left, isNot(activity.right));
        expect(activity.leftIsMore, activity.left > activity.right);
      }
    });

    test('규칙 문제에는 빈칸이 하나 있고 정답이 보기에 있다', () {
      expect(QuizData.patterns, hasLength(6));
      for (final activity in QuizData.patterns) {
        expect(
          activity.sequence.where((kind) => kind == null).length,
          1,
          reason: activity.id,
        );
        expect(activity.choices, contains(activity.answer));
        expect(activity.choices.toSet().length, activity.choices.length);
      }
    });

    test('가르기·모으기 답은 0~10 안에 있고 보기에 들어 있다', () {
      expect(QuizData.arithmetic, hasLength(8));
      for (final activity in QuizData.arithmetic) {
        expect(activity.answer, inInclusiveRange(0, 10));
        expect(activity.choices, contains(activity.answer));
        expect(activity.choices, hasLength(4));
      }
    });

    test('소리 퀴즈는 정답 보기를 반드시 포함한다', () {
      expect(QuizData.soundQuiz, hasLength(10));
      for (final item in QuizData.soundQuiz) {
        expect(
          item.options.map((option) => option.id),
          contains(item.answerId),
          reason: item.id,
        );
        expect(item.options.length, inInclusiveRange(3, 4));
      }
    });
  });

  group('퀴즈 문제 풀', () {
    test('풀에는 손으로 고른 문제보다 더 많은 문제가 있다', () {
      expect(
        QuizVariants.countingPool.length,
        greaterThan(QuizData.counting.length),
      );
      expect(
        QuizVariants.comparePool.length,
        greaterThan(QuizData.compare.length),
      );
      expect(
        QuizVariants.patternPool.length,
        greaterThan(QuizData.patterns.length),
      );
      expect(
        QuizVariants.arithmeticPool.length,
        greaterThan(QuizData.arithmetic.length),
      );
      expect(
        QuizVariants.soundPool.length,
        greaterThan(QuizData.soundQuiz.length),
      );
    });

    test('풀 안에서 문제 id 는 서로 다르다', () {
      void expectUniqueIds(Iterable<String> ids, String label) {
        final list = ids.toList();
        expect(list.toSet().length, list.length, reason: label);
      }

      expectUniqueIds(QuizVariants.countingPool.map((e) => e.id), '세기');
      expectUniqueIds(QuizVariants.comparePool.map((e) => e.id), '비교');
      expectUniqueIds(QuizVariants.patternPool.map((e) => e.id), '규칙');
      expectUniqueIds(QuizVariants.arithmeticPool.map((e) => e.id), '더하기');
      expectUniqueIds(QuizVariants.soundPool.map((e) => e.id), '소리');
    });

    test('만들어 낸 수 세기 문제도 정답이 보기에 있다', () {
      for (final activity in QuizVariants.countingPool) {
        expect(activity.count, inInclusiveRange(1, 10), reason: activity.id);
        expect(activity.choices, hasLength(4), reason: activity.id);
        expect(activity.choices.toSet().length, 4, reason: activity.id);
        expect(activity.choices, contains(activity.count), reason: activity.id);
        expect(
          activity.choices.every((choice) => choice >= 1),
          isTrue,
          reason: '${activity.id} — 수 세기 보기에 0개는 넣지 않는다',
        );
      }
    });

    test('만들어 낸 비교 문제는 두 수가 다르고 차이가 작다', () {
      for (final activity in QuizVariants.comparePool) {
        expect(activity.left, isNot(activity.right), reason: activity.id);
        expect(activity.leftIsMore, activity.left > activity.right);
        if (activity.id.startsWith('cp_v_')) {
          expect(
            (activity.left - activity.right).abs(),
            lessThanOrEqualTo(4),
            reason: activity.id,
          );
        }
      }
    });

    test('만들어 낸 규칙 문제는 빈칸 하나에 정답이 보기에 있다', () {
      for (final activity in QuizVariants.patternPool) {
        expect(
          activity.sequence.where((kind) => kind == null).length,
          1,
          reason: activity.id,
        );
        expect(activity.choices, contains(activity.answer), reason: activity.id);
        expect(activity.choices.toSet().length, activity.choices.length,
            reason: activity.id);
        expect(activity.choices, hasLength(3), reason: activity.id);
      }
    });

    test('만들어 낸 더하기·빼기 문제의 답은 0~10 이고 보기에 있다', () {
      for (final activity in QuizVariants.arithmeticPool) {
        expect(activity.answer, inInclusiveRange(0, 10), reason: activity.id);
        expect(activity.choices, hasLength(4), reason: activity.id);
        expect(activity.choices.toSet().length, 4, reason: activity.id);
        expect(activity.choices, contains(activity.answer), reason: activity.id);
        if (!activity.addition) {
          expect(activity.a, greaterThanOrEqualTo(activity.b));
        }
      }
    });

    test('만들어 낸 소리 문제는 읽어 줄 말과 정답 보기를 갖는다', () {
      for (final item in QuizVariants.soundPool) {
        expect(item.spokenText.trim(), isNotEmpty, reason: item.id);
        expect(
          item.options.map((option) => option.id),
          contains(item.answerId),
          reason: item.id,
        );
        expect(item.options, hasLength(4), reason: item.id);
        expect(item.options.map((option) => option.id).toSet().length, 4,
            reason: item.id);
      }
    });

    test('한 판에 내는 문제 수는 그대로다', () {
      expect(QuizVariants.deck(QuizVariants.countingPool, size: 8), hasLength(8));
      expect(QuizVariants.deck(QuizVariants.comparePool, size: 6), hasLength(6));
      expect(QuizVariants.deck(QuizVariants.patternPool, size: 6), hasLength(6));
      expect(
        QuizVariants.deck(QuizVariants.arithmeticPool, size: 8),
        hasLength(8),
      );
      expect(QuizVariants.deck(QuizVariants.soundPool, size: 10), hasLength(10));
    });
  });

  group('퀴즈 무작위 출제', () {
    List<String> idsInOrder(dynamic state) {
      final items = state.items as List<dynamic>;
      return <String>[
        for (final index in state.order as List<int>) items[index].id as String,
      ];
    }

    Future<dynamic> openCounting(WidgetTester tester) async {
      // 이전 화면을 내려 State 를 버리고 완전히 새로 연다.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      final manager = ProgressManager(store: MemoryProgressStore());
      await manager.load();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(),
          home: Scaffold(
            body: CountingView(
              manager: manager,
              speaker: LetterSpeaker(),
              modeId: 'm_counting',
              onCelebrate: (CelebrationRequest request) {},
            ),
          ),
        ),
      );
      await tester.pump();
      return tester.state(find.byType(CountingView));
    }

    testWidgets('다시 열면 문제와 순서가 새로 섞인다', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final first = idsInOrder(await openCounting(tester));
      final second = idsInOrder(await openCounting(tester));

      expect(first, isNot(second), reason: '두 번 열면 문제·순서가 달라야 한다');
    });

    testWidgets('한 바퀴 다 돌면 새 판으로 문제가 바뀐다', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final state = await openCounting(tester);
      final firstRound = idsInOrder(state);
      expect(state.index, 0);

      for (var i = 0; i < 8; i++) {
        state.nextQuestion();
        await tester.pump();
      }

      expect(state.round, greaterThan(0));
      expect(state.index, 0);
      final nextRound = idsInOrder(state);
      expect(
        nextRound,
        isNot(firstRound),
        reason: '새 판에서는 문제·순서가 달라야 한다',
      );
    });

    testWidgets('같은 퀴즈를 다시 누르면 새 판으로 시작한다', (tester) async {
      await pumpApp(tester, Subject.math, 'm_counting');
      final dynamic state = tester.state(find.byType(CountingView));
      final firstRound = idsInOrder(state);

      await tester.tap(find.text('다음'));
      await tester.pump();
      expect(state.index, 1);

      await tester.tap(
        find.byKey(const ValueKey<String>('mode-tile-m_counting')),
      );
      await tester.pump();

      expect(state.index, 0, reason: '새 판은 첫 문제부터 시작한다');
      expect(
        idsInOrder(state),
        isNot(firstRound),
        reason: '다시 누르면 문제·순서가 새로 섞인다',
      );
    });
  });

  group('수 세기 화면', () {
    testWidgets('정답을 고르면 별을 받고 축하 팝업이 뜬다', (tester) async {
      final manager = await pumpApp(tester, Subject.math, 'm_counting');
      expect(find.text('그림이 몇 개일까요?'), findsOneWidget);

      final activity = _currentOf<CountingActivity>(tester, CountingView);
      await tester.tap(
        find.descendant(
          of: find.byType(ChoiceTile),
          matching: find.text('${activity.count}'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('참 잘했어요!'), findsOneWidget);
      expect(
        manager.starsFor(QuizData.progressId('m_counting', activity.id)),
        3,
      );

      // 다음 문제로 넘어가면 두 번째 문제가 나온다.
      await tester.tap(find.text('다음 문제'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('참 잘했어요!'), findsNothing);
      expect(find.text('2 / 8'), findsOneWidget);
    });

    testWidgets('틀리면 별이 없고 다시 고를 수 있다', (tester) async {
      final manager = await pumpApp(tester, Subject.math, 'm_counting');
      final activity = _currentOf<CountingActivity>(tester, CountingView);
      final wrong = activity.choices.firstWhere(
        (choice) => choice != activity.count,
      );

      await tester.tap(
        find.descendant(
          of: find.byType(ChoiceTile),
          matching: find.text('$wrong'),
        ),
      );
      await tester.pump();
      expect(find.text('참 잘했어요!'), findsNothing);
      expect(
        manager.starsFor(QuizData.progressId('m_counting', activity.id)),
        0,
      );

      await tester.tap(
        find.descendant(
          of: find.byType(ChoiceTile),
          matching: find.text('${activity.count}'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('참 잘했어요!'), findsOneWidget);
      expect(
        manager.starsFor(QuizData.progressId('m_counting', activity.id)),
        3,
      );
    });
  });

  group('많고 적음 화면', () {
    testWidgets('그림이 많은 쪽을 고르면 정답이 된다', (tester) async {
      final manager = await pumpApp(tester, Subject.math, 'm_compare');
      final activity = _currentOf<CompareActivity>(tester, CompareView);
      expect(find.text('어느 쪽이 더 많을까요?'), findsOneWidget);

      // 두 비교 패널은 각각 왼쪽 아래 손가락 아이콘을 갖는다.
      final panels = find.byIcon(Icons.touch_app_rounded);
      expect(panels, findsNWidgets(2));

      await tester.tap(panels.at(activity.leftIsMore ? 0 : 1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('참 잘했어요!'), findsOneWidget);
      expect(
        manager.starsFor(QuizData.progressId('m_compare', activity.id)),
        3,
      );
    });

    testWidgets('그림이 적은 쪽을 고르면 별을 받지 못한다', (tester) async {
      final manager = await pumpApp(tester, Subject.math, 'm_compare');
      final activity = _currentOf<CompareActivity>(tester, CompareView);
      final panels = find.byIcon(Icons.touch_app_rounded);

      await tester.tap(panels.at(activity.leftIsMore ? 1 : 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('참 잘했어요!'), findsNothing);
      expect(
        manager.starsFor(QuizData.progressId('m_compare', activity.id)),
        0,
      );
    });
  });

  group('규칙 찾기 화면', () {
    testWidgets('규칙에 맞는 모양을 고르면 별을 받는다', (tester) async {
      final manager = await pumpApp(tester, Subject.math, 'm_pattern');
      final activity = _currentOf<PatternActivity>(tester, PatternView);
      expect(find.text('다음에는 어떤 모양이 올까요?'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(ChoiceTile),
          matching: find.text(activity.answer.label),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('참 잘했어요!'), findsOneWidget);
      expect(
        manager.starsFor(QuizData.progressId('m_pattern', activity.id)),
        3,
      );
    });
  });

  group('가르기·모으기 화면', () {
    testWidgets('2 + 3 의 답을 고르면 별을 받는다', (tester) async {
      final manager = await pumpApp(tester, Subject.math, 'm_arithmetic');
      final activity = _currentOf<ArithmeticActivity>(tester, ArithmeticView);
      expect(
        find.byType(ChoiceTile),
        findsNWidgets(activity.choices.length),
      );
      expect(
        find.text(
          '${activity.a} ${activity.addition ? '+' : '\u2212'} '
          '${activity.b} = ?',
        ),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(
          of: find.byType(ChoiceTile),
          matching: find.text('${activity.answer}'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('참 잘했어요!'), findsOneWidget);
      expect(
        manager.starsFor(QuizData.progressId('m_arithmetic', activity.id)),
        3,
      );
    });
  });

  group('소리 퀴즈 화면', () {
    testWidgets('문제를 읽어 주고 정답 카드를 고르면 별을 받는다', (tester) async {
      final engine = RecordingSpeechEngine();
      final manager = await pumpApp(
        tester,
        Subject.korean,
        'k_sound_quiz',
        speaker: LetterSpeaker(engine: engine),
      );
      final item = _currentOf<SoundQuizItem>(tester, SoundQuizView);

      // 화면에 들어오면 첫 문제를 읽어 준다.
      expect(
        engine.spoken.map((entry) => entry.text),
        contains(item.spokenText),
      );

      final answer = item.options.firstWhere(
        (option) => option.id == item.answerId,
      );
      await tester.tap(
        find.descendant(
          of: find.byType(ChoiceTile),
          matching: find.text(answer.label),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('참 잘했어요!'), findsOneWidget);
      expect(
        manager.starsFor(QuizData.progressId('k_sound_quiz', item.id)),
        3,
      );

      await tester.tap(find.text('다음 문제'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      final nextItem = _currentOf<SoundQuizItem>(tester, SoundQuizView);
      expect(nextItem.id, isNot(item.id));
      expect(
        engine.spoken.map((entry) => entry.text),
        contains(nextItem.spokenText),
      );
    });
  });

  group('모든 세부 메뉴가 열린다', () {
    for (final size in <Size>[
      const Size(390, 844),
      const Size(800, 1280),
      const Size(1280, 800),
    ]) {
      testWidgets('${size.width.toInt()}x${size.height.toInt()} 에서 열두 메뉴',
          (tester) async {
        for (final mode in LearningModes.all) {
          await pumpApp(
            tester,
            mode.subject,
            mode.id,
            size: size,
          );
          expect(
            tester.takeException(),
            isNull,
            reason: '${mode.id} 화면이 넘치지 않는다',
          );
        }
      });
    }
  });
}
