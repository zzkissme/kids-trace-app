import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/word_data.dart';
import 'package:kids_trace_app/engine/trace_mask.dart';
import 'package:kids_trace_app/models/learning.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/services/speech/letter_speaker.dart';
import 'package:kids_trace_app/theme/app_theme.dart';
import 'package:kids_trace_app/widgets/guide_text_layout.dart';
import 'package:kids_trace_app/widgets/guide_trace_board.dart';

import 'word_helpers.dart';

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
    GuideTextMask? mask,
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
          wordMaskOverride: mask,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return manager;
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

  testWidgets('모양을 따라 쓰고 [다 썼어요]를 누르면 별을 받는다', (tester) async {
    final manager = await pumpApp(
      tester,
      Subject.korean,
      'k_word',
      mask: gaMask('사과'),
    );

    // 아직 아무것도 안 그렸으면 완료 버튼이 꺼져 있다.
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '다 썼어요'),
    );
    expect(button.onPressed, isNull);

    await drawShape(tester, gaMaskSegments('사과'));
    await tapComplete(tester);

    expect(find.text('참 잘했어요!'), findsOneWidget);
    expect(find.text('사과, 잘 따라 썼어요!'), findsOneWidget);
    expect(manager.starsFor('w_apple'), 3);
  });

  testWidgets('아무렇게나 그어도 칭찬하지 않고 다시 쓰게 한다', (tester) async {
    final manager = await pumpApp(
      tester,
      Subject.korean,
      'k_word',
      mask: gaMask('사과'),
    );
    final rect = globalGlyphRect(tester);
    await drawPath(tester, <Offset>[
      for (var i = 0; i <= 8; i++)
        Offset(
          i.isEven ? rect.left - 10 : rect.right + 10,
          rect.top + rect.height * 0.5,
        ),
    ]);
    await tapComplete(tester);

    expect(find.text('참 잘했어요!'), findsNothing);
    expect(find.text(ShapeTraceResult.retryMessage), findsOneWidget);
    expect(manager.starsFor('w_apple'), 0);
    expect(tester.widget<GuideTraceBoard>(find.byType(GuideTraceBoard)).text,
        '사과');
  });

  testWidgets('다음 낱말 버튼으로 공룡에 넘어간다', (tester) async {
    await pumpApp(tester, Subject.korean, 'k_word', mask: gaMask('사과'));
    await drawShape(tester, gaMaskSegments('사과'));
    await tapComplete(tester);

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
    await pumpApp(
      tester,
      Subject.korean,
      'k_word',
      size: const Size(390, 844),
      mask: gaMask('사과'),
    );
    expect(find.text('사과'), findsWidgets);
    await drawShape(tester, gaMaskSegments('사과'));
    expect(tester.takeException(), isNull);
  });
}
