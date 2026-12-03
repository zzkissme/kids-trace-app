import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/glyph_data.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/services/speech/letter_speaker.dart';
import 'package:kids_trace_app/theme/app_theme.dart';

/// 실제 소리를 내지 않고 어떤 글자를 어떤 조건으로 읽었는지만 기록한다.
class RecordingSpeechEngine implements SpeechEngine {
  final List<({String text, String language, double rate})> spoken =
      <({String text, String language, double rate})>[];
  int stopCalls = 0;

  @override
  void speak(String text, {String language = 'ko-KR', double rate = 0.88}) {
    spoken.add((text: text, language: language, rate: rate));
  }

  @override
  void stop() => stopCalls++;
}

void main() {
  group('LetterSpeaker', () {
    test('모든 글자를 화면에 보이는 이름 그대로 읽는다', () {
      final speaker = LetterSpeaker(engine: RecordingSpeechEngine());
      for (final glyph in GlyphData.all) {
        expect(speaker.textFor(glyph), glyph.name, reason: glyph.id);
      }

      final names = <String, String>{
        for (final glyph in GlyphData.all) glyph.id: speaker.textFor(glyph),
      };
      // 자음은 읽는 이름, 모음과 숫자는 읽는 소리 그대로.
      expect(names['c_giyeok'], '기역');
      expect(names['c_nieun'], '니은');
      expect(names['c_hieut'], '히읗');
      expect(names['v_a'], '아');
      expect(names['v_i'], '이');
      expect(names['n_1'], '일');
      expect(names['n_10'], '십');
      expect(names['n_21'], '이십일');
      expect(names['n_99'], '구십구');
      expect(names['s_ga'], '가');
      expect(names['s_ha'], '하');
    });

    test('한국어(ko-KR) 0.88 속도로 읽는다', () {
      final engine = RecordingSpeechEngine();
      final speaker = LetterSpeaker(engine: engine);
      speaker.speakGlyph(GlyphData.byId('v_a')!);

      expect(engine.spoken, hasLength(1));
      expect(engine.spoken.single.text, '아');
      expect(engine.spoken.single.language, 'ko-KR');
      expect(engine.spoken.single.rate, inInclusiveRange(0.85, 0.9));
    });

    test('빈 글자는 읽지 않는다', () {
      final engine = RecordingSpeechEngine();
      LetterSpeaker(engine: engine).speakText('   ');
      expect(engine.spoken, isEmpty);
    });
  });

  group('따라쓰기 화면의 스피커 버튼', () {
    Future<RecordingSpeechEngine> pumpApp(
      WidgetTester tester, {
      Size size = const Size(1280, 900),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final engine = RecordingSpeechEngine();
      final manager = ProgressManager(store: MemoryProgressStore());
      await manager.load();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(),
          home: TracingScreen(
            manager: manager,
            speaker: LetterSpeaker(engine: engine),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      return engine;
    }

    testWidgets('글자 제목 옆에 스피커 버튼이 보인다', (tester) async {
      await pumpApp(tester);
      expect(find.text('기역'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('speaker-c_giyeok')),
          findsOneWidget);
      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
    });

    testWidgets('스피커 버튼을 누르면 지금 글자를 읽어 준다', (tester) async {
      final engine = await pumpApp(tester);
      expect(engine.spoken, isEmpty, reason: '처음 화면에서는 저절로 읽지 않는다');

      await tester.tap(find.byKey(const ValueKey<String>('speaker-c_giyeok')));
      await tester.pump();
      expect(engine.spoken.map((item) => item.text).toList(), <String>['기역']);

      await tester.tap(find.byKey(const ValueKey<String>('speaker-c_giyeok')));
      await tester.pump();
      expect(engine.spoken.map((item) => item.text).toList(),
          <String>['기역', '기역'], reason: '누를 때마다 한 번 더 읽는다');
    });

    testWidgets('글자 카드를 탭해 바꾸면 그 글자를 한 번 읽는다', (tester) async {
      final engine = await pumpApp(tester);

      await tester.tap(find.text('ㅁ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('미음'), findsOneWidget);
      expect(engine.spoken.map((item) => item.text).toList(), <String>['미음']);
      expect(
        find.byKey(const ValueKey<String>('speaker-c_mieum')),
        findsOneWidget,
        reason: '스피커 버튼도 새 글자로 바뀐다',
      );
    });

    testWidgets('다음·이전 버튼으로 넘어가도 새 글자를 읽는다', (tester) async {
      final engine = await pumpApp(tester);

      await tester.tap(find.text('다음'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('이전'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(engine.spoken.map((item) => item.text).toList(),
          <String>['니은', '기역']);
    });

    testWidgets('과목·메뉴를 바꾸면 그 메뉴의 첫 글자를 읽는다', (tester) async {
      final engine = await pumpApp(tester);

      // 과목을 수학으로 바꾸면 숫자 메뉴의 첫 글자(일)를 읽는다.
      await tester.tap(find.text('수학'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('일'), findsOneWidget);
      expect(engine.spoken.map((item) => item.text).toList(), <String>['일']);

      // 다시 국어로 돌아오면 자음 첫 글자(기역)를 읽는다.
      await tester.tap(find.text('국어'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(engine.spoken.map((item) => item.text).toList(),
          <String>['일', '기역']);

      await tester.tap(find.text('모음'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(engine.spoken.map((item) => item.text).toList(),
          <String>['일', '기역', '아']);
    });

    testWidgets('소리 엔진이 없어도(조용한 기본값) 화면은 그대로 동작한다',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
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

      await tester.tap(find.text('ㄴ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('니은'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('세로 화면에서도 스피커 버튼이 넘치지 않는다', (tester) async {
      await pumpApp(tester, size: const Size(800, 1280));
      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
