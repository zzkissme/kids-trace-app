import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/widgets/guide_text_layout.dart';
import 'package:kids_trace_app/widgets/guide_trace_board.dart';

import 'trace_helpers.dart';

/// 낱말 판정 위젯 테스트에서 같이 쓰는 도우미.

/// 안내 글씨 격자 대신 쓰는 '가' 모양 (글자 조판 비율에 맞춘 격자 좌표).
List<(Offset, Offset)> gaMaskSegments(String text) {
  final painter = GuideTextLayout.painterFor(text);
  final aspect = painter.height / painter.width;
  return <(Offset, Offset)>[
    for (final (from, to) in gaSegments)
      (Offset(from.dx, from.dy * aspect), Offset(to.dx, to.dy * aspect)),
  ];
}

/// '가' 모양을 정답으로 넣은 안내 글씨 격자.
GuideTextMask gaMask(String text) {
  final painter = GuideTextLayout.painterFor(text);
  final aspect = painter.height / painter.width;
  return GuideTextMask(
    mask: maskFromSegments(gaMaskSegments(text), aspect: aspect),
    contentBox: const Rect.fromLTRB(0, 0, 1, 1),
  );
}

GuideTraceBoardState boardState(WidgetTester tester) =>
    tester.state<GuideTraceBoardState>(find.byType(GuideTraceBoard));

/// 안내 글씨가 화면에서 차지하는 자리 (전체 화면 좌표)
Rect globalGlyphRect(WidgetTester tester) {
  final box = tester.renderObject<RenderBox>(find.byType(GuideTraceBoard));
  return boardState(tester).glyphRect!.shift(box.localToGlobal(Offset.zero));
}

/// 안내 글자 좌표(가로 1.0 기준)를 화면 좌표로 바꾼다.
Offset Function(Offset) glyphMapper(WidgetTester tester) {
  final box = tester.renderObject<RenderBox>(find.byType(GuideTraceBoard));
  final origin = box.localToGlobal(Offset.zero);
  final rect = boardState(tester).glyphRect!;
  return (Offset point) =>
      origin +
      Offset(
        rect.left + point.dx * rect.width,
        rect.top + point.dy * rect.width,
      );
}

/// 화면 위의 점들을 차례로 이어 그린다.
Future<void> drawPath(
  WidgetTester tester,
  List<Offset> points, {
  int steps = 28,
}) async {
  final gesture = await tester.startGesture(points.first);
  for (var i = 1; i <= steps; i++) {
    final position = i / steps * (points.length - 1);
    final index = position.floor().clamp(0, points.length - 2);
    final point =
        Offset.lerp(points[index], points[index + 1], position - index)!;
    await gesture.moveTo(point);
    await tester.pump(const Duration(milliseconds: 8));
  }
  await gesture.up();
  await tester.pump(const Duration(milliseconds: 80));
}

/// 정답 모양의 선들을 따라 그린다.
Future<void> drawShape(
  WidgetTester tester,
  List<(Offset, Offset)> segments,
) async {
  final toScreen = glyphMapper(tester);
  for (final (from, to) in segments) {
    final gesture = await tester.startGesture(toScreen(from));
    for (var i = 1; i <= 24; i++) {
      await gesture.moveTo(toScreen(Offset.lerp(from, to, i / 24)!));
      await tester.pump(const Duration(milliseconds: 8));
    }
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<void> tapComplete(WidgetTester tester) async {
  await tester.tap(find.text('다 썼어요'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}
