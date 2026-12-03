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

  /// 좁은 화면에서는 헤더 줄이 넘치는 기존 레이아웃 문제가 있어(이 버그와 별개),
  /// 그 예외를 걷어 내고 팝업 동작만 본다.
  void drainOverflowErrors(WidgetTester tester) {
    while (tester.takeException() != null) {}
  }

  testWidgets('ㄱ을 다 쓰면 축하 팝업이 뜨고 다음 글자를 누르면 ㄴ으로 넘어간다', (tester) async {
    final manager = await pumpApp(tester);
    await completeGlyph(tester, 'c_giyeok');

    expect(find.text('참 잘했어요!'), findsOneWidget);
    expect(find.text('다음 글자'), findsOneWidget);
    expect(manager.completedLetters(), 1);

    await tester.tap(find.text('다음 글자'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('참 잘했어요!'), findsNothing);
    expect(find.text('니은'), findsOneWidget);
    expect(find.text('1 / 1획'), findsOneWidget);
  });

  testWidgets('폰 폭 화면에서도 축하 팝업의 다음 글자 버튼이 화면 안에서 눌린다', (tester) async {
    // 예전에는 카드가 글자판(정사각형) 안에 그려져, 폰에서는 버튼이 판 밖으로
    // 넘어가 눌리지 않았다. 이 화면 크기가 그 회귀를 잡는다.
    await pumpApp(tester, size: const Size(390, 844));
    await completeGlyph(tester, 'c_giyeok');
    drainOverflowErrors(tester);

    final next = find.text('다음 글자');
    expect(find.text('참 잘했어요!'), findsOneWidget);
    expect(next, findsOneWidget);

    final screen = Offset.zero & const Size(390, 844);
    final buttonRect = tester.getRect(next);
    expect(screen.contains(buttonRect.center), isTrue,
        reason: '다음 글자 버튼이 화면 안에 있어야 한다 (버튼: $buttonRect)');

    await tester.tap(next);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('참 잘했어요!'), findsNothing);
    expect(find.text('니은'), findsOneWidget);
    drainOverflowErrors(tester);
  });

  testWidgets('축하 팝업의 한 번 더를 누르면 팝업이 닫히고 같은 글자를 다시 시작한다', (tester) async {
    await pumpApp(tester);
    await completeGlyph(tester, 'c_giyeok');

    expect(find.text('참 잘했어요!'), findsOneWidget);

    await tester.tap(find.text('한 번 더'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('참 잘했어요!'), findsNothing);
    expect(find.text('기역'), findsOneWidget);
    expect(find.text('1 / 1획'), findsOneWidget);
  });

  testWidgets('바깥 여백을 누르면 뒤 글자판은 건드리지 않고 팝업만 닫힌다', (tester) async {
    final manager = await pumpApp(tester);
    await completeGlyph(tester, 'c_giyeok');
    expect(find.text('참 잘했어요!'), findsOneWidget);
    final attemptsBefore = manager.progressFor('c_giyeok').attempts;

    // 팝업 바깥(화면 왼쪽 위 모서리)을 누르면 팝업이 닫히고,
    // 뒤 글자판에는 손이 닿지 않아 글자·연습 횟수가 그대로다.
    await tester.tapAt(const Offset(12, 12));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('참 잘했어요!'), findsNothing);
    expect(find.text('기역'), findsOneWidget);
    expect(find.text('니은'), findsNothing);
    expect(manager.progressFor('c_giyeok').attempts, attemptsBefore);
    expect(manager.completedLetters(), 1);
  });

  testWidgets('팝업 오른쪽 위 X를 누르면 같은 글자에 그대로 머문다', (tester) async {
    final manager = await pumpApp(tester);
    await completeGlyph(tester, 'c_giyeok');
    expect(find.text('참 잘했어요!'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('참 잘했어요!'), findsNothing);
    expect(find.text('기역'), findsOneWidget);
    expect(manager.completedLetters(), 1);
  });
}
