// 태블릿 화면 스크린샷(골든 이미지) 생성용 스크립트.
//
//   flutter test tool/screenshots/screenshot_test.dart --update-goldens
//
// 로 실행하면 tool/screenshots/goldens/ 아래에 PNG 가 만들어집니다.
// (일반 `flutter test` 대상이 되지 않도록 test/ 밖에 두었습니다.)
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/glyph_data.dart';
import 'package:kids_trace_app/engine/tracing_engine.dart';
import 'package:kids_trace_app/models/glyph.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/theme/app_theme.dart';
import 'package:kids_trace_app/widgets/tracing_board.dart';

const String koreanFont = '/usr/share/fonts/pickle-hwp/NotoSansCJKkr-Regular.otf';
const String emojiFont = '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf';
const String iconFont =
    '/workspace/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';

Future<void> _loadFont(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _loadFont('Roboto', koreanFont);
    await _loadFont('Noto Color Emoji', emojiFont);
    await _loadFont('MaterialIcons', iconFont);
  });

  Future<ProgressManager> pump(WidgetTester tester, Size size,
      {double ratio = 1.5}) async {
    tester.view.physicalSize = Size(size.width * ratio, size.height * ratio);
    tester.view.devicePixelRatio = ratio;
    addTearDown(tester.view.reset);
    final manager = ProgressManager(store: MemoryProgressStore());
    await manager.load();
    final theme = AppTheme.build();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme.copyWith(
          textTheme: theme.textTheme.apply(
            fontFamily: 'Roboto',
            fontFamilyFallback: const <String>['Noto Color Emoji'],
          ),
        ),
        home: TracingScreen(manager: manager),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));
    return manager;
  }

  Rect boardRect(WidgetTester tester) {
    final box = tester.renderObject<RenderBox>(find.byType(TracingBoard));
    final topLeft = box.localToGlobal(Offset.zero);
    final size = box.size;
    final side = math.min(size.width, size.height);
    final square = Rect.fromCenter(
      center: topLeft + size.center(Offset.zero),
      width: side,
      height: side,
    ).deflate(side * 0.07);
    return square;
  }

  Offset toGlobal(Rect rect, Offset normalized) => Offset(
        rect.left + normalized.dx * rect.width,
        rect.top + normalized.dy * rect.height,
      );

  Future<void> traceStroke(WidgetTester tester, Rect rect, TraceStroke stroke,
      {double until = 1.0, bool release = true}) async {
    final geometry = StrokeGeometry.fromStroke(stroke);
    final gesture = await tester.startGesture(toGlobal(rect, geometry.start));
    const steps = 48;
    final end = (steps * until).round();
    for (var i = 1; i <= end; i++) {
      await gesture.moveTo(toGlobal(rect, geometry.pointAt(i / steps)));
      await tester.pump(const Duration(milliseconds: 12));
    }
    if (release) {
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 220));
    }
  }

  testWidgets('01 태블릿 가로 메인 화면', (tester) async {
    await pump(tester, const Size(1280, 800));
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/01-tablet-main.png'),
    );
  });

  testWidgets('02 ㄱ 따라쓰는 중 (무지개 선)', (tester) async {
    await pump(tester, const Size(1280, 800));
    final glyph = GlyphData.byId('c_giyeok')!;
    final rect = boardRect(tester);
    final geometry = StrokeGeometry.fromStroke(glyph.strokes.first);
    final gesture = await tester.startGesture(toGlobal(rect, geometry.start));
    for (var i = 1; i <= 30; i++) {
      await gesture.moveTo(toGlobal(rect, geometry.pointAt(i / 48)));
      await tester.pump(const Duration(milliseconds: 12));
    }
    await tester.pump(const Duration(milliseconds: 200));
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/02-tracing-in-progress.png'),
    );
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('03 한 글자 완성 축하 화면', (tester) async {
    await pump(tester, const Size(1280, 800));
    final glyph = GlyphData.byId('c_giyeok')!;
    final rect = boardRect(tester);
    await traceStroke(tester, rect, glyph.strokes.first);
    await tester.pump(const Duration(milliseconds: 700));
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/03-letter-complete.png'),
    );
  });

  testWidgets('04 ㄹ처럼 여러 획인 글자', (tester) async {
    await pump(tester, const Size(1280, 800));
    await tester.tap(find.text('ㄹ'));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/04-multi-stroke-rieul.png'),
    );
  });

  testWidgets('05 숫자 탭', (tester) async {
    await pump(tester, const Size(1280, 800));
    await tester.tap(find.text('숫자'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('7'));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/05-numbers-seven.png'),
    );
  });

  testWidgets('06 세로 화면', (tester) async {
    await pump(tester, const Size(800, 1280));
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/06-portrait.png'),
    );
  });

  testWidgets('08 모음 탭에서 ㅏ 따라쓰기', (tester) async {
    await pump(tester, const Size(1280, 800));
    await tester.tap(find.text('모음'));
    await tester.pump(const Duration(milliseconds: 300));
    final glyph = GlyphData.byId('v_a')!;
    final rect = boardRect(tester);
    await traceStroke(tester, rect, glyph.strokes.first);
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/08-vowel-a.png'),
    );
  });

  testWidgets('09 숫자 1~99 구간 칩', (tester) async {
    await pump(tester, const Size(1280, 800));
    await tester.tap(find.text('숫자'));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/09-numbers-1-99-ranges.png'),
    );
  });

  testWidgets('10 가나다 탭', (tester) async {
    await pump(tester, const Size(1280, 800));
    await tester.tap(find.text('가나다'));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/10-syllables-ga.png'),
    );
  });

  testWidgets('11 두 자리 숫자 99', (tester) async {
    await pump(tester, const Size(1280, 800));
    await tester.tap(find.text('숫자'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.drag(find.text('1~10'), const Offset(-700, 0));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('91~99'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('99'));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/11-number-99.png'),
    );
  });

  testWidgets('12 폰 폭 숫자 탭', (tester) async {
    await pump(tester, const Size(390, 844));
    await tester.tap(find.text('숫자'));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/12-phone-numbers.png'),
    );
  });

  testWidgets('07 진도 별이 쌓인 화면', (tester) async {
    final manager = await pump(tester, const Size(1280, 800));
    await manager.recordLetterCompleted('c_giyeok', strokeCount: 1);
    await manager.recordLetterCompleted('c_nieun', strokeCount: 1);
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/07-progress-stars.png'),
    );
  });
}
