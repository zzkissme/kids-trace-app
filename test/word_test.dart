import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/word_data.dart';
import 'package:kids_trace_app/models/learning.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/services/speech/letter_speaker.dart';
import 'package:kids_trace_app/theme/app_theme.dart';
import 'package:kids_trace_app/widgets/guide_trace_board.dart';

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

void main() {
  Future<ProgressManager> pumpApp(
    WidgetTester tester,
    Subject subject,
    String modeId, {
    RecordingSpeechEngine? engine,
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
        home: TracingScreen(
          manager: manager,
          initialSubject: subject,
          initialModeId: modeId,
          speaker: LetterSpeaker(engine: engine ?? RecordingSpeechEngine()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return manager;
  }

  /// 안내 글씨 위에 손가락으로 한 줄 긋는다.
  Future<void> drawOnBoard(WidgetTester tester) async {
    final finder = find.byType(GuideTraceBoard);
    expect(finder, findsOneWidget);
    final box = tester.renderObject<RenderBox>(finder);
    final topLeft = box.localToGlobal(Offset.zero);
    final start = topLeft + Offset(box.size.width * 0.3, box.size.height * 0.55);
    final gesture = await tester.startGesture(start);
    for (var i = 1; i <= 20; i++) {
      await gesture.moveTo(start + Offset(i * 6.0, i * -1.0));
      await tester.pump(const Duration(milliseconds: 10));
    }
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('국어 낱말은 여덟 개이고 사과부터 시작한다', (tester) async {
    await pumpApp(tester, Subject.korean, 'k_word');
    expect(WordData.korean, hasLength(8));
    expect(find.text('사과'), findsWidgets);
    expect(find.text('2글자'), findsOneWidget);
    for (final word in WordData.korean) {
      expect(find.text(word.display), findsWidgets, reason: word.display);
    }
  });

  testWidgets('낱말을 고르면 그 낱말을 읽어 준다', (tester) async {
    final engine = RecordingSpeechEngine();
    await pumpApp(tester, Subject.korean, 'k_word', engine: engine);
    engine.spoken.clear();

    await tester.tap(find.text('공룡').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('공룡'), findsWidgets);
    expect(engine.spoken.map((entry) => entry.text).toList(), <String>['공룡']);
    expect(engine.spoken.single.language, 'ko-KR');
  });

  testWidgets('따라 쓰고 [다 썼어요]를 누르면 별을 받는다', (tester) async {
    final manager = await pumpApp(tester, Subject.korean, 'k_word');

    // 아직 아무것도 안 그렸으면 완료 버튼이 꺼져 있다.
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '다 썼어요'),
    );
    expect(button.onPressed, isNull);

    await drawOnBoard(tester);
    await tester.tap(find.text('다 썼어요'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('참 잘했어요!'), findsOneWidget);
    expect(find.text('사과, 잘 따라 썼어요!'), findsOneWidget);
    expect(manager.starsFor('w_apple'), 3);
  });

  testWidgets('다음 낱말 버튼으로 공룡에 넘어간다', (tester) async {
    await pumpApp(tester, Subject.korean, 'k_word');
    await drawOnBoard(tester);
    await tester.tap(find.text('다 썼어요'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.text('다음 낱말'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('참 잘했어요!'), findsNothing);
    expect(find.text('공룡'), findsWidgets);
  });

  testWidgets('영어 낱말은 영어 음성으로 읽고 화면 글씨는 대문자로 깔린다',
      (tester) async {
    final engine = RecordingSpeechEngine();
    await pumpApp(tester, Subject.english, 'e_word', engine: engine);

    expect(WordData.english, hasLength(6));
    expect(find.text('Apple'), findsWidgets);
    final board = tester.widget<GuideTraceBoard>(find.byType(GuideTraceBoard));
    expect(board.text, 'APPLE');

    engine.spoken.clear();
    await tester.tap(find.text('Dog').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(engine.spoken.map((entry) => entry.text).toList(), <String>['Dog']);
    expect(engine.spoken.single.language, 'en-US');
  });

  testWidgets('폰 폭에서도 낱말 화면이 넘치지 않는다', (tester) async {
    await pumpApp(tester, Subject.korean, 'k_word', size: const Size(390, 844));
    expect(find.text('사과'), findsWidgets);
    await drawOnBoard(tester);
    expect(tester.takeException(), isNull);
  });
}
