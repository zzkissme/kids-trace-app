import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/glyph_data.dart';
import 'package:kids_trace_app/engine/tracing_engine.dart';
import 'package:kids_trace_app/models/glyph.dart';
import 'package:kids_trace_app/screens/tracing_screen.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';
import 'package:kids_trace_app/theme/app_theme.dart';
import 'package:kids_trace_app/widgets/tracing_board.dart';

void main() {
  /// 과목 탭을 눌러 수학으로 간다 (수학 세부 메뉴가 보이게).
  Future<void> openMath(WidgetTester tester) async {
    await tester.tap(find.text('수학'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<ProgressManager> pumpApp(
    WidgetTester tester, {
    Size size = const Size(1280, 800),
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
    await tester.pump(const Duration(milliseconds: 600));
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
      {int steps = 36}) async {
    final geometry = StrokeGeometry.fromStroke(stroke);
    final gesture = await tester.startGesture(toGlobal(rect, geometry.start));
    for (var i = 1; i <= steps; i++) {
      await gesture.moveTo(toGlobal(rect, geometry.pointAt(i / steps)));
      await tester.pump(const Duration(milliseconds: 10));
    }
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 250));
  }

  Future<void> completeGlyph(WidgetTester tester, String glyphId) async {
    final glyph = GlyphData.byId(glyphId)!;
    final rect = boardRect(tester);
    for (final stroke in glyph.strokes) {
      await trace(tester, rect, stroke);
    }
    await tester.pump(const Duration(milliseconds: 700));
  }

  group('숫자 1~99', () {
    testWidgets('숫자 탭에 10개 구간 칩이 있고 11~20을 고르면 11부터 시작한다', (tester) async {
      await pumpApp(tester);
      await openMath(tester);
      await tester.tap(find.text('숫자'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('1~10'), findsOneWidget);
      expect(find.text('11~20'), findsOneWidget);

      await tester.tap(find.text('11~20'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('십일'), findsOneWidget);
      expect(find.text('1 / 2획'), findsOneWidget);
      expect(find.text('15'), findsOneWidget);
      expect(find.text('21'), findsNothing);
    });

    testWidgets('구간 칩을 끝까지 밀면 91~99를 골라 99를 쓸 수 있다', (tester) async {
      await pumpApp(tester);
      await openMath(tester);
      await tester.tap(find.text('숫자'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // 칩 줄을 왼쪽으로 밀어 마지막 구간을 꺼낸다.
      await tester.drag(find.text('1~10'), const Offset(-700, 0));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('91~99'), findsOneWidget);

      await tester.tap(find.text('91~99'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // 구간 칩은 그 구간의 첫 숫자(91)로 이동한다.
      expect(find.text('구십일'), findsOneWidget);

      await tester.tap(find.text('99'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('구십구'), findsOneWidget);
      expect(find.text('1 / 4획'), findsOneWidget);
    });

    testWidgets('99를 끝까지 그으면 축하 팝업이 뜨고 X로 닫으면 99에 머문다', (tester) async {
      final manager = await pumpApp(tester);
      await openMath(tester);
      await tester.tap(find.text('숫자'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.drag(find.text('1~10'), const Offset(-700, 0));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('91~99'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('99'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await completeGlyph(tester, 'n_99');

      expect(find.text('참 잘했어요!'), findsOneWidget);
      expect(find.text('99 · 구십구  4획 완성!'), findsOneWidget);
      expect(manager.completedLetters(), 1);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('참 잘했어요!'), findsNothing);
      expect(find.text('구십구'), findsOneWidget);
    });

    testWidgets('숫자 탭 진도는 99자 기준으로 센다', (tester) async {
      await pumpApp(tester, size: const Size(800, 1280));
      await openMath(tester);
      await tester.tap(find.text('숫자'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('0/99 글자 완성'), findsOneWidget);
      expect(find.text('1~10'), findsWidgets);
    });
  });

  group('가나다 14자', () {
    testWidgets('가나다 탭에 14자가 있고 가부터 시작한다', (tester) async {
      await pumpApp(tester, size: const Size(800, 1280));
      await tester.tap(find.text('가나다'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('가'), findsWidgets);
      expect(find.text('1 / 3획'), findsOneWidget);
      expect(find.text('0/14 글자 완성'), findsOneWidget);
    });

    testWidgets('가를 자음 → ㅏ 순서로 다 쓰면 축하 팝업이 뜬다', (tester) async {
      final manager = await pumpApp(tester);
      await tester.tap(find.text('가나다'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await completeGlyph(tester, 's_ga');

      expect(find.text('참 잘했어요!'), findsOneWidget);
      expect(find.text('가 · 가  3획 완성!'), findsOneWidget);
      expect(manager.completedLetters(), 1);

      // 바깥 여백을 누르면 팝업만 닫히고 가 화면이 그대로 남는다.
      await tester.tapAt(const Offset(10, 10));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('참 잘했어요!'), findsNothing);
      expect(find.text('가'), findsWidgets);
    });

    testWidgets('폰 폭에서도 가나다 탭과 안내가 넘치지 않는다', (tester) async {
      await pumpApp(tester, size: const Size(390, 844));
      await tester.tap(find.text('가나다'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('가'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
