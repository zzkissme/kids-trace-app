import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/engine/trace_mask.dart';

/// 글자 모양을 눈으로 확인하기 쉽게 문자열로 적은 격자
const List<String> _smallSquare = <String>[
  '....',
  '.###',
  '.#.#',
  '.###',
  '....',
];

/// 선들을 두께가 있는 격자로 옮긴다 (테스트용 '가' 같은 글자 만들기).
TraceMask maskFromSegments(
  List<(Offset, Offset)> segments, {
  int size = 64,
  double thickness = 0.05,
}) {
  final cells = List<bool>.filled(size * size, false);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final point = Offset((x + 0.5) / size, (y + 0.5) / size);
      for (final (from, to) in segments) {
        if (_distanceToSegment(point, from, to) <= thickness) {
          cells[y * size + x] = true;
          break;
        }
      }
    }
  }
  return TraceMask(width: size, height: size, cells: cells);
}

double _distanceToSegment(Offset point, Offset from, Offset to) {
  final ab = to - from;
  final lengthSquared = ab.distanceSquared;
  if (lengthSquared == 0) return (point - from).distance;
  final t = (((point - from).dx * ab.dx + (point - from).dy * ab.dy) /
          lengthSquared)
      .clamp(0.0, 1.0);
  return (point - (from + ab * t)).distance;
}

/// 선을 따라 조금씩 흔들리며 따라 쓴 선을 만든다 (아이 손가락 흉내).
List<List<Offset>> traceSegments(
  List<(Offset, Offset)> segments, {
  double wobble = 0.0,
  double wobblePeriod = 7,
}) {
  final strokes = <List<Offset>>[];
  for (var s = 0; s < segments.length; s++) {
    final (from, to) = segments[s];
    final length = (to - from).distance;
    final steps = math.max(4, (length / 0.01).round());
    final stroke = <Offset>[];
    final normal = length == 0
        ? const Offset(0, 1)
        : Offset(-(to - from).dy, (to - from).dx) / length;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final offset = wobble * math.sin((i / wobblePeriod) * math.pi * 2);
      stroke.add(Offset.lerp(from, to, t)! + normal * offset);
    }
    strokes.add(stroke);
  }
  return strokes;
}

void main() {
  // '가' — ㄱ(가로·세로) + ㅏ(세로·가로 획)
  const List<(Offset, Offset)> ga = <(Offset, Offset)>[
    (Offset(0.08, 0.12), Offset(0.52, 0.12)),
    (Offset(0.52, 0.12), Offset(0.52, 0.72)),
    (Offset(0.72, 0.06), Offset(0.72, 0.92)),
    (Offset(0.72, 0.45), Offset(0.90, 0.45)),
  ];
  // 'ㄱ' 한 획짜리 글자
  const List<(Offset, Offset)> giyeok = <(Offset, Offset)>[
    (Offset(0.12, 0.16), Offset(0.88, 0.16)),
    (Offset(0.88, 0.16), Offset(0.88, 0.86)),
  ];

  const validator = ShapeTraceValidator();

  group('TraceMask', () {
    test('문자열로 적은 모양을 읽고 여백을 잘라 낸다', () {
      final mask = TraceMask.fromRows(_smallSquare);
      expect(mask.width, 4);
      expect(mask.height, 5);
      expect(mask.inkCount, 8);
      final cropped = mask.croppedToInk()!;
      expect(cropped.width, 3);
      expect(cropped.height, 3);
      expect(cropped.inkCount, 8);
    });

    test('빈 모양은 비어 있다고 알려 준다', () {
      expect(TraceMask.fromRows(const <String>['...', '...']).isEmpty, isTrue);
    });
  });

  group('낱말 따라쓰기 판정', () {
    test('조금 흔들려도 안내 글자를 따라 쓰면 통과한다', () {
      final mask = maskFromSegments(ga);
      final result = validator.validate(
        mask: mask,
        strokes: traceSegments(ga, wobble: 0.012),
        textLength: 1,
      );
      expect(result.passed, isTrue, reason: _debug(result));
      expect(result.coverage, greaterThan(0.9));
      expect(result.precision, greaterThan(0.9));
      expect(result.message, '참 잘했어요!');
      expect(result.gaps, isEmpty);
    });

    test('한 획짜리 글자도 따라 쓰면 통과한다', () {
      final result = validator.validate(
        mask: maskFromSegments(giyeok),
        strokes: traceSegments(giyeok, wobble: 0.01),
        textLength: 1,
      );
      expect(result.passed, isTrue, reason: _debug(result));
    });

    test('아무것도 안 그으면 통과하지 못한다', () {
      final result = validator.validate(
        mask: maskFromSegments(ga),
        strokes: const <List<Offset>>[],
        textLength: 1,
      );
      expect(result.passed, isFalse);
      expect(result.reason, TraceFailReason.emptyInk);
      expect(result.message, isNot('참 잘했어요!'));
    });

    test('점 하나만 찍으면 통과하지 못한다', () {
      final result = validator.validate(
        mask: maskFromSegments(ga),
        strokes: <List<Offset>>[
          <Offset>[const Offset(0.3, 0.2)],
        ],
        textLength: 1,
      );
      expect(result.passed, isFalse);
      expect(result.reason, TraceFailReason.emptyInk);
    });

    test('아주 짧은 선은 통과하지 못한다', () {
      final result = validator.validate(
        mask: maskFromSegments(ga),
        strokes: <List<Offset>>[
          <Offset>[const Offset(0.1, 0.1), const Offset(0.14, 0.12)],
        ],
        textLength: 1,
      );
      expect(result.passed, isFalse);
      expect(result.reason, TraceFailReason.tooShort);
    });

    test('가로로 쭉 갈긴 선은 통과하지 못한다', () {
      final scribble = <Offset>[
        for (var i = 0; i <= 60; i++) Offset(0.02 + i * 0.016, 0.42),
      ];
      final result = validator.validate(
        mask: maskFromSegments(ga),
        strokes: <List<Offset>>[scribble],
        textLength: 1,
      );
      expect(result.passed, isFalse, reason: _debug(result));
      expect(result.coverage, lessThan(0.6));
      expect(result.message, ShapeTraceResult.retryMessage);
    });

    test('온 판을 마구 갈겨쓰면 통과하지 못한다', () {
      final strokes = <List<Offset>>[];
      for (var row = 0; row < 12; row++) {
        final y = 0.04 + row * 0.08;
        strokes.add(<Offset>[
          for (var i = 0; i <= 40; i++)
            Offset(i.isEven ? 0.02 + i * 0.024 : 0.98 - i * 0.024, y),
        ]);
      }
      final result = validator.validate(
        mask: maskFromSegments(ga),
        strokes: strokes,
        textLength: 1,
      );
      expect(result.passed, isFalse, reason: _debug(result));
      expect(result.reason, TraceFailReason.tooMuchInk);
    });

    test('가운데 동그라미만 그리면 통과하지 못한다', () {
      final circle = <Offset>[
        for (var i = 0; i <= 48; i++)
          Offset(0.5 + 0.18 * math.cos(i / 48 * math.pi * 2),
              0.45 + 0.18 * math.sin(i / 48 * math.pi * 2)),
      ];
      final result = validator.validate(
        mask: maskFromSegments(ga),
        strokes: <List<Offset>>[circle],
        textLength: 1,
      );
      expect(result.passed, isFalse, reason: _debug(result));
      expect(result.coverage, lessThan(0.6));
      expect(result.gaps, isNotEmpty);
    });

    test('절반만 따라 쓰면 통과하지 못한다', () {
      final result = validator.validate(
        mask: maskFromSegments(ga),
        strokes: traceSegments(ga.sublist(0, 2), wobble: 0.01),
        textLength: 1,
      );
      expect(result.passed, isFalse, reason: _debug(result));
      expect(result.coverage, lessThan(0.6));
    });

    test('안내 글자에서 멀리 벗어난 선을 섞으면 통과하지 못한다', () {
      // '가' 아래 왼쪽 빈 자리에다가 갈겨 쓴 경우
      final stray = <Offset>[];
      for (var row = 0; row < 4; row++) {
        final y = 0.84 + row * 0.04;
        stray.addAll(<Offset>[
          for (var i = 0; i <= 12; i++)
            Offset(row.isEven ? 0.10 + i * 0.026 : 0.42 - i * 0.026, y),
        ]);
      }
      final strokes = <List<Offset>>[
        ...traceSegments(ga, wobble: 0.01),
        stray,
      ];
      final result = validator.validate(
        mask: maskFromSegments(ga),
        strokes: strokes,
        textLength: 1,
      );
      expect(result.passed, isFalse, reason: _debug(result));
    });

    test('두 글자 낱말은 허용 반경이 글자 칸에 맞춰 좁아진다', () {
      // 두 글자를 붙여 놓은 판: 허용 반경은 글자 한 칸의 22%가 된다.
      final twoChars = maskFromSegments(<(Offset, Offset)>[
        (const Offset(0.04, 0.12), const Offset(0.26, 0.12)),
        (const Offset(0.26, 0.12), const Offset(0.26, 0.72)),
        (const Offset(0.36, 0.06), const Offset(0.36, 0.92)),
        (const Offset(0.36, 0.45), const Offset(0.45, 0.45)),
        (const Offset(0.54, 0.12), const Offset(0.76, 0.12)),
        (const Offset(0.76, 0.12), const Offset(0.76, 0.72)),
        (const Offset(0.86, 0.06), const Offset(0.86, 0.92)),
        (const Offset(0.86, 0.45), const Offset(0.95, 0.45)),
      ]);
      final result = validator.validate(
        mask: twoChars,
        strokes: traceSegments(_twoCharSegments, wobble: 0.008),
        textLength: 2,
      );
      expect(result.passed, isTrue, reason: _debug(result));

      final half = validator.validate(
        mask: twoChars,
        strokes: traceSegments(_twoCharSegments.sublist(0, 4), wobble: 0.008),
        textLength: 2,
      );
      expect(half.passed, isFalse, reason: _debug(half));
      expect(half.coverage, lessThan(0.6));
    });
  });
}

const List<(Offset, Offset)> _twoCharSegments = <(Offset, Offset)>[
  (Offset(0.04, 0.12), Offset(0.26, 0.12)),
  (Offset(0.26, 0.12), Offset(0.26, 0.72)),
  (Offset(0.36, 0.06), Offset(0.36, 0.92)),
  (Offset(0.36, 0.45), Offset(0.45, 0.45)),
  (Offset(0.54, 0.12), Offset(0.76, 0.12)),
  (Offset(0.76, 0.12), Offset(0.76, 0.72)),
  (Offset(0.86, 0.06), Offset(0.86, 0.92)),
  (Offset(0.86, 0.45), Offset(0.95, 0.45)),
];

String _debug(ShapeTraceResult result) =>
    'coverage=${result.coverage.toStringAsFixed(3)} '
    'precision=${result.precision.toStringAsFixed(3)} '
    'length=${result.inkLength.toStringAsFixed(2)} '
    'expected=${result.expectedLength.toStringAsFixed(2)} '
    'reason=${result.reason}';
