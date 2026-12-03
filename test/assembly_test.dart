import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/glyph_data.dart';
import 'package:kids_trace_app/data/syllable_composer.dart';
import 'package:kids_trace_app/engine/tracing_engine.dart';
import 'package:kids_trace_app/models/glyph.dart';
import 'package:kids_trace_app/models/learning.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/services/speech/letter_speaker.dart';
import 'package:kids_trace_app/theme/app_theme.dart';
import 'package:kids_trace_app/widgets/tracing_board.dart';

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
    WidgetTester tester, {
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
          initialSubject: Subject.korean,
          initialModeId: LearningModes.assembly.id,
          speaker: LetterSpeaker(engine: engine ?? RecordingSpeechEngine()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return manager;
  }

  Rect boardRect(WidgetTester tester) {
    final box = tester.renderObject<RenderBox>(find.byType(TracingBoard));
    final topLeft = box.localToGlobal(Offset.zero);
    final size = box.size;
    final side = math.min(size.width, size.height);
    return Rect.fromCenter(
      center: topLeft + size.center(Offset.zero),
      width: side,
      height: side,
    ).deflate(side * 0.07);
  }

  Offset toGlobal(Rect rect, Offset point) => Offset(
        rect.left + point.dx * rect.width,
        rect.top + point.dy * rect.height,
      );

  Future<void> trace(WidgetTester tester, Rect rect, TraceStroke stroke,
      {int steps = 40}) async {
    final geometry = StrokeGeometry.fromStroke(stroke);
    final gesture = await tester.startGesture(toGlobal(rect, geometry.start));
    for (var i = 1; i <= steps; i++) {
      await gesture.moveTo(toGlobal(rect, geometry.pointAt(i / steps)));
      await tester.pump(const Duration(milliseconds: 10));
    }
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 250));
  }

  testWidgets('자모 조립 화면은 ㄱ + ㅏ = 가 로 시작한다', (tester) async {
    await pumpApp(tester);
    expect(find.text('가'), findsWidgets);
    expect(find.text('ㄱ + ㅏ = 가!'), findsOneWidget);
    expect(find.text('1 / 3획'), findsOneWidget);
  });

  testWidgets('자음과 모음을 고르면 완성 글자가 바뀐다', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey<String>('jamo-c_nieun')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('나'), findsWidgets);
    expect(find.text('ㄴ + ㅏ = 나!'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('jamo-v_eo')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('너'), findsWidgets);
    expect(find.text('ㄴ + ㅓ = 너!'), findsOneWidget);
    expect(find.text('1 / 3획'), findsOneWidget);
  });

  testWidgets('가로 모음(ㅗ)을 고르면 자음 아래에 모음이 온다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey<String>('jamo-v_o')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('고'), findsWidgets);
    final composed = SyllableComposer.compose(
      GlyphData.byId('c_giyeok')!,
      GlyphData.byId('v_o')!,
    );
    expect(composed.symbol, '고');
    // ㄱ 1획 + ㅗ 2획
    expect(find.text('1 / 3획'), findsOneWidget);
  });

  testWidgets('만든 글자를 그대로 따라 쓸 수 있다', (tester) async {
    final manager = await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey<String>('jamo-c_nieun')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final glyph = SyllableComposer.compose(
      GlyphData.byId('c_nieun')!,
      GlyphData.byId('v_a')!,
    );
    expect(glyph.symbol, '나');

    final rect = boardRect(tester);
    for (final strokeIndex in <int>[
      for (var i = 0; i < glyph.strokes.length; i++) i,
    ]) {
      await trace(tester, rect, glyph.strokes[strokeIndex]);
    }
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('참 잘했어요!'), findsOneWidget);
    expect(manager.starsFor(glyph.id), 3);
    expect(find.text('나 · 나  3획 완성!'), findsOneWidget);
  });

  testWidgets('모음을 고르면 그 글자를 읽어 준다', (tester) async {
    final engine = RecordingSpeechEngine();
    await pumpApp(tester, engine: engine);
    engine.spoken.clear();

    await tester.tap(find.byKey(const ValueKey<String>('jamo-v_i')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(engine.spoken.map((entry) => entry.text).toList(), <String>['기']);
    expect(engine.spoken.single.language, 'ko-KR');
  });

  testWidgets('다음 버튼은 다음 모음 글자로 넘어간다', (tester) async {
    await pumpApp(tester);
    expect(find.text('가'), findsWidgets);

    await tester.tap(find.text('다음'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('갸'), findsWidgets);

    await tester.tap(find.text('이전'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('가'), findsWidgets);
  });

  testWidgets('폰 폭에서도 자모 조립 화면이 넘치지 않는다', (tester) async {
    await pumpApp(tester, size: const Size(390, 844));
    expect(find.text('가'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('태블릿 세로 화면에서도 넘치지 않는다', (tester) async {
    await pumpApp(tester, size: const Size(800, 1280));
    expect(find.text('가'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
