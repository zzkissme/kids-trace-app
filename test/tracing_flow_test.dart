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
  Future<ProgressManager> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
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

  testWidgets('ㅂ 4획을 차례로 그으면 별 3개와 축하 화면이 나온다', (tester) async {
    final manager = await pumpApp(tester);
    await tester.tap(find.text('ㅂ'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('1 / 4획'), findsOneWidget);

    final glyph = GlyphData.byId('c_bieup')!;
    final rect = boardRect(tester);
    for (var i = 0; i < glyph.strokes.length; i++) {
      await trace(tester, rect, glyph.strokes[i]);
      if (i < glyph.strokes.length - 1) {
        expect(find.text('${i + 2} / 4획'), findsOneWidget);
      }
    }

    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('참 잘했어요!'), findsOneWidget);
    expect(manager.starsFor('c_bieup'), 3);
    expect(manager.completedLetters(), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('모음 ㅏ 2획을 그으면 별 3개와 축하 화면이 나온다', (tester) async {
    final manager = await pumpApp(tester);
    await tester.tap(find.text('모음'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('1 / 2획'), findsOneWidget);

    final glyph = GlyphData.byId('v_a')!;
    final rect = boardRect(tester);
    for (var i = 0; i < glyph.strokes.length; i++) {
      await trace(tester, rect, glyph.strokes[i]);
      if (i < glyph.strokes.length - 1) {
        expect(find.text('${i + 2} / 2획'), findsOneWidget);
      }
    }

    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('참 잘했어요!'), findsOneWidget);
    expect(manager.starsFor('v_a'), 3);
    expect(manager.completedLetters(), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('모음 ㅠ 3획을 차례대로 그으면 완성된다', (tester) async {
    final manager = await pumpApp(tester);
    await tester.tap(find.text('모음'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('ㅠ'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('유'), findsOneWidget);
    expect(find.text('1 / 3획'), findsOneWidget);

    final glyph = GlyphData.byId('v_yu')!;
    final rect = boardRect(tester);
    for (var i = 0; i < glyph.strokes.length; i++) {
      await trace(tester, rect, glyph.strokes[i]);
      if (i < glyph.strokes.length - 1) {
        expect(find.text('${i + 2} / 3획'), findsOneWidget);
      }
    }

    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('참 잘했어요!'), findsOneWidget);
    expect(manager.starsFor('v_yu'), 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('엉뚱한 곳에서 시작하면 획이 그어지지 않는다', (tester) async {
    final manager = await pumpApp(tester);
    final rect = boardRect(tester);
    // ㄴ의 시작점이 아니라 오른쪽 아래에서 시작
    final gesture = await tester.startGesture(toGlobal(rect, const Offset(0.8, 0.85)));
    for (var i = 1; i <= 12; i++) {
      await gesture.moveTo(toGlobal(rect, Offset(0.8 - i * 0.03, 0.85)));
      await tester.pump(const Duration(milliseconds: 10));
    }
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('반짝이는 점에서 시작해 볼까?'), findsOneWidget);
    expect(find.text('1 / 1획'), findsOneWidget);
    expect(manager.starsFor('c_nieun'), 0);
  });
}
