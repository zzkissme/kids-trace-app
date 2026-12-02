import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/glyph_data.dart';
import 'package:kids_trace_app/engine/tracing_engine.dart';
import 'package:kids_trace_app/models/glyph.dart';

void main() {
  const engine = TracingEngine();

  GlyphDefinition glyph(String symbol) =>
      GlyphData.all.firstWhere((item) => item.symbol == symbol);

  /// 획을 따라가는 손가락 점들을 만든다. [from]~[to] 구간만, [jitter] 만큼 흔들림.
  List<Offset> traceStroke(
    TraceStroke stroke, {
    double from = 0,
    double to = 1,
    double jitter = 0,
    int steps = 40,
    int seed = 3,
    bool reverse = false,
  }) {
    final geometry = StrokeGeometry.fromStroke(stroke);
    final random = math.Random(seed);
    final points = <Offset>[];
    for (var i = 0; i <= steps; i++) {
      final t = from + (to - from) * i / steps;
      final point = geometry.pointAt(t);
      points.add(
        point +
            Offset(
              (random.nextDouble() - 0.5) * jitter,
              (random.nextDouble() - 0.5) * jitter,
            ),
      );
    }
    return reverse ? points.reversed.toList() : points;
  }

  group('획 판정', () {
    test('점선을 그대로 따라가면 완성된다', () {
      for (final letter in GlyphData.all) {
        for (final stroke in letter.strokes) {
          final judgement = engine.evaluate(stroke, traceStroke(stroke));
          expect(judgement.completed, true,
              reason: '${letter.symbol} ${stroke.hint}');
        }
      }
    });

    test('조금 흔들려도 완성으로 봐 준다', () {
      final stroke = glyph('ㄱ').strokes.first;
      final judgement =
          engine.evaluate(stroke, traceStroke(stroke, jitter: 0.06));
      expect(judgement.completed, true);
      expect(judgement.onPathRatio, greaterThan(0.9));
    });

    test('반대 방향으로 그으면 완성되지 않는다', () {
      final stroke = glyph('ㄴ').strokes.first;
      final judgement =
          engine.evaluate(stroke, traceStroke(stroke, reverse: true));
      expect(judgement.completed, false);
      expect(judgement.directionOk, false);
    });

    test('시작점이 멀면 완성되지 않는다', () {
      final stroke = glyph('ㅇ').strokes.first;
      final points = traceStroke(stroke);
      final shifted = points
          .map((point) => point + const Offset(0.32, 0.28))
          .toList();
      final judgement = engine.evaluate(stroke, shifted);
      expect(judgement.startOk, false);
      expect(judgement.completed, false);
    });

    test('절반만 그으면 완성되지 않는다', () {
      final stroke = glyph('ㄷ').strokes.first;
      final judgement =
          engine.evaluate(stroke, traceStroke(stroke, to: 0.45));
      expect(judgement.completed, false);
      expect(judgement.endOk, false);
      expect(judgement.coverage, lessThan(0.6));
    });

    test('콕 찍기만 하면 완성되지 않는다', () {
      final stroke = glyph('ㅅ').strokes.first;
      final judgement = engine.evaluate(stroke, <Offset>[stroke.start]);
      expect(judgement.completed, false);
      expect(judgement.feedback, '손가락으로 길게 그어 볼까?');
    });

    test('점선에서 크게 벗어나면 완성되지 않는다', () {
      final stroke = glyph('ㅁ').strokes[1];
      final points = traceStroke(stroke)
          .map((point) => point + const Offset(0.22, 0))
          .toList();
      final judgement = engine.evaluate(stroke, points);
      expect(judgement.completed, false);
    });

    test('시작점 근처에서 손을 대면 출발로 인정한다', () {
      final stroke = glyph('ㄱ').strokes.first;
      final nearStart = stroke.start + const Offset(0.12, -0.1);
      expect(engine.isNearStart(stroke, nearStart), true);
      final farStart = stroke.start + const Offset(0.4, 0.3);
      expect(engine.isNearStart(stroke, farStart), false);
    });

    test('획마다 판정이 서로 섞이지 않는다', () {
      final letter = glyph('ㅂ');
      final firstStrokeTrace = traceStroke(letter.strokes[0]);
      // 2획(오른쪽 세로)은 1획(왼쪽 세로) 자리에서 시작하지 않는다.
      final judgement = engine.evaluate(letter.strokes[1], firstStrokeTrace);
      expect(judgement.startOk, false);
      expect(judgement.completed, false);
    });

    test('긴 획과 짧은 획 모두 완성 판정이 된다', () {
      final hieut = glyph('ㅎ');
      final shortTick = hieut.strokes.first; // 아주 짧은 꼭지
      final judgement = engine.evaluate(shortTick, traceStroke(shortTick));
      expect(judgement.completed, true);
    });
  });

  group('획 기하', () {
    test('샘플 경로의 길이와 시작·끝이 맞는다', () {
      final stroke = glyph('ㄹ').strokes.first;
      final geometry = StrokeGeometry.fromStroke(stroke);
      expect(geometry.length, greaterThan(0.3));
      expect((geometry.start - stroke.start).distance, lessThan(0.0001));
      expect((geometry.end - stroke.end).distance, lessThan(0.0001));
      expect((geometry.pointAt(0) - stroke.start).distance, lessThan(0.0001));
      expect((geometry.pointAt(1) - stroke.end).distance, lessThan(0.0001));
    });

    test('가까운 점의 진행 위치를 0~1로 돌려준다', () {
      final stroke = glyph('ㄷ').strokes[1];
      final geometry = StrokeGeometry.fromStroke(stroke);
      final middle = geometry.pointAt(0.5);
      final hit = geometry.nearest(middle);
      expect(hit.progress, closeTo(0.5, 0.06));
      expect(hit.distance, lessThan(0.001));
    });

    test('동그라미 획은 시작과 끝이 같다', () {
      final circle = glyph('ㅇ').strokes.first;
      final geometry = StrokeGeometry.fromStroke(circle);
      expect((geometry.start - geometry.end).distance, lessThan(0.001));
    });
  });
}
