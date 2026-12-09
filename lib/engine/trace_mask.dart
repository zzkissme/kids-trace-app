import 'dart:math' as math;
import 'dart:ui';

/// 안내 글자의 모양을 작은 격자(비트맵)로 담아 둔 것.
///
/// 낱말처럼 획 데이터가 없는 글자는 화면에 깔린 안내 글씨를 그대로 격자에
/// 옮겨 와서 '정답 모양'으로 쓴다. 격자는 가로 1.0 을 기준으로 한 좌표계를
/// 쓰므로, 세로 길이는 [height] / [width] 가 된다.
class TraceMask {
  TraceMask({
    required this.width,
    required this.height,
    required List<bool> cells,
  })  : assert(width > 0 && height > 0),
        assert(cells.length == width * height),
        _cells = cells;

  /// 글자 모양을 문자열로 적어 만든다. '#' 이 글자(안내선)이고 나머지는 빈칸.
  ///
  /// 테스트와 문서에서 모양을 눈으로 확인하기 좋다.
  factory TraceMask.fromRows(List<String> rows) {
    final height = rows.length;
    final width = rows.fold<int>(0, (best, row) => math.max(best, row.length));
    final cells = List<bool>.filled(width * height, false);
    for (var y = 0; y < height; y++) {
      final row = rows[y];
      for (var x = 0; x < row.length; x++) {
        if (row[x] == '#') cells[y * width + x] = true;
      }
    }
    return TraceMask(width: width, height: height, cells: cells);
  }

  final int width;
  final int height;
  final List<bool> _cells;

  /// 이 격자 한 칸의 가로 길이 (가로 1.0 기준)
  double get cellSize => 1 / width;

  /// 안내 글자 세로 길이 (가로 1.0 기준)
  double get aspect => height / width;

  bool inkAt(int x, int y) {
    if (x < 0 || y < 0 || x >= width || y >= height) return false;
    return _cells[y * width + x];
  }

  int get inkCount => _cells.where((cell) => cell).length;

  bool get isEmpty => inkCount == 0;

  /// 안내 글자가 차지하는 칸 범위 (오른쪽·아래는 포함하지 않는 경계)
  Rect inkCellBounds() {
    var minX = width;
    var minY = height;
    var maxX = -1;
    var maxY = -1;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (!_cells[y * width + x]) continue;
        if (x < minX) minX = x;
        if (y < minY) minY = y;
        if (x > maxX) maxX = x;
        if (y > maxY) maxY = y;
      }
    }
    if (maxX < 0) return Rect.zero;
    return Rect.fromLTRB(
      minX.toDouble(),
      minY.toDouble(),
      maxX + 1.0,
      maxY + 1.0,
    );
  }

  /// 안내 글자만 남기고 여백을 잘라 낸 격자. 비어 있으면 null.
  TraceMask? croppedToInk() {
    final bounds = inkCellBounds();
    if (bounds.isEmpty) return null;
    final left = bounds.left.round();
    final top = bounds.top.round();
    final cropWidth = bounds.width.round();
    final cropHeight = bounds.height.round();
    final cells = List<bool>.filled(cropWidth * cropHeight, false);
    for (var y = 0; y < cropHeight; y++) {
      for (var x = 0; x < cropWidth; x++) {
        cells[y * cropWidth + x] = inkAt(left + x, top + y);
      }
    }
    return TraceMask(width: cropWidth, height: cropHeight, cells: cells);
  }
}

/// 판정에 실패한 까닭 — 아이에게는 다정한 말로만 보여 주고, 원인은 여기에 남긴다.
enum TraceFailReason {
  none,
  emptyInk,
  tooShort,
  tooMuchInk,
  outsideShape,
  notEnoughCoverage,
}

/// 낱말 따라쓰기를 판정하는 기준.
///
/// 5세 아이가 삐뚤빼뚤 따라 써도 통과하도록 넉넉하게 잡되, 아무렇게나
/// 갈겨쓰거나 다른 모양을 그리면 통과하지 못하게 한다.
class ShapeTraceCriteria {
  const ShapeTraceCriteria({
    this.toleranceFactor = 0.15,
    this.minCoverage = 0.68,
    this.minPrecision = 0.70,
    this.minLengthFactor = 0.25,
    this.maxLengthFactor = 3.40,
    this.expectedLengthFactor = 1.90,
  });

  /// 한 글자 칸 크기에 대한 허용 반경 비율 (0.22 → 글자 칸의 22%)
  final double toleranceFactor;

  /// 안내 글자 모양 중 이만큼은 손가락 선이 지나가야 한다
  final double minCoverage;

  /// 그은 선 중 이만큼은 안내 글자 가까이에 있어야 한다
  final double minPrecision;

  /// 기대 길이의 이 배보다 짧으면 너무 적게 그은 것
  final double minLengthFactor;

  /// 기대 길이의 이 배보다 길면 갈겨쓴 것
  final double maxLengthFactor;

  /// 안내 글자 너비에 대한 예상 펜 길이 (한글 두 글자 ≈ 2.0)
  final double expectedLengthFactor;
}

/// 판정 결과.
class ShapeTraceResult {
  const ShapeTraceResult({
    required this.passed,
    required this.coverage,
    required this.precision,
    required this.inkLength,
    required this.expectedLength,
    required this.gaps,
    required this.message,
    this.reason = TraceFailReason.none,
  });

  /// 판정을 할 수 없을 때(글자 모양을 못 읽었을 때)는 아이를 막지 않는다.
  const ShapeTraceResult.unchecked()
      : passed = true,
        coverage = 1,
        precision = 1,
        inkLength = 0,
        expectedLength = 0,
        gaps = const <Offset>[],
        message = '참 잘했어요!',
        reason = TraceFailReason.none;

  final bool passed;

  /// 안내 글자 모양 중 손가락 선이 지나간 비율 (0~1)
  final double coverage;

  /// 그은 선 중 안내 글자 가까이에 있는 비율 (0~1)
  final double precision;

  /// 그은 선의 총 길이 (글자 가로 1.0 기준)
  final double inkLength;

  /// 이만큼은 그어야 하는 기대 길이
  final double expectedLength;

  /// 아직 채우지 못한 안내 글자 자리 (글자 좌표 0~1). 아이에게 힌트로 보여 준다.
  final List<Offset> gaps;

  /// 아이에게 보여 줄 한마디
  final String message;

  final TraceFailReason reason;

  /// 실패했을 때 다정한 안내말
  static const String retryMessage = '글자 모양을 따라 조금 더 또박또박 써 볼까?';
  static const String emptyMessage = '손가락으로 안내 글씨를 따라 길게 그어 볼까?';
}

/// 안내 글자 모양(격자)과 손가락으로 그은 선을 견주어 판정한다.
class ShapeTraceValidator {
  const ShapeTraceValidator({this.criteria = const ShapeTraceCriteria()});

  final ShapeTraceCriteria criteria;

  /// [strokes] 는 안내 글자 좌표(가로 0~1, 세로 0~aspect)로 적은 선들이다.
  /// [textLength] 는 낱말의 글자 수 — 허용 반경을 글자 칸 크기에 맞춘다.
  ShapeTraceResult validate({
    required TraceMask mask,
    required List<List<Offset>> strokes,
    required int textLength,
  }) {
    if (mask.isEmpty) return const ShapeTraceResult.unchecked();

    final ink = <Offset>[];
    for (final stroke in strokes) {
      ink.addAll(stroke);
    }
    // 손가락 떨림으로 길이가 부풀지 않게 부드럽게 편 길이를 쓴다.
    final length = _smoothedLength(strokes);

    final width = mask.inkCellBounds().width / mask.width;
    final expected = criteria.expectedLengthFactor * width;
    final tolerance = criteria.toleranceFactor / math.max(1, textLength);

    if (ink.length < 4 || length < expected * criteria.minLengthFactor) {
      return ShapeTraceResult(
        passed: false,
        coverage: 0,
        precision: 0,
        inkLength: length,
        expectedLength: expected,
        gaps: const <Offset>[],
        message: ShapeTraceResult.emptyMessage,
        reason:
            ink.length < 2
                ? TraceFailReason.emptyInk
                : TraceFailReason.tooShort,
      );
    }

    final cellDistance = _distanceField(mask);
    final userCells = _rasterize(mask, strokes);
    final userDistance = _distanceField(
      TraceMask(width: mask.width, height: mask.height, cells: userCells),
    );

    // 1) 안내 글자 모양을 얼마나 지나갔는지
    var covered = 0;
    var inkCells = 0;
    final toleranceInCells = tolerance / mask.cellSize;
    final gapMask = List<bool>.filled(mask.width * mask.height, false);
    for (var y = 0; y < mask.height; y++) {
      for (var x = 0; x < mask.width; x++) {
        final i = y * mask.width + x;
        if (!mask.inkAt(x, y)) continue;
        inkCells++;
        if (userDistance[i] <= toleranceInCells) {
          covered++;
        } else {
          gapMask[i] = true;
        }
      }
    }
    final coverage = inkCells == 0 ? 0.0 : covered / inkCells;

    // 2) 그은 선이 안내 글자 근처에 있는지 (갈겨쓰기 걸러 내기)
    final samples = _resample(strokes, 360);
    var near = 0;
    for (final point in samples) {
      final x = (point.dx / mask.cellSize).floor().clamp(0, mask.width - 1);
      final y = (point.dy / mask.cellSize).floor().clamp(0, mask.height - 1);
      if (cellDistance[y * mask.width + x] <= toleranceInCells) near++;
    }
    final precision = samples.isEmpty ? 0.0 : near / samples.length;

    final tooMuchInk = length > expected * criteria.maxLengthFactor;
    final passed = !tooMuchInk &&
        coverage >= criteria.minCoverage &&
        precision >= criteria.minPrecision;

    return ShapeTraceResult(
      passed: passed,
      coverage: coverage,
      precision: precision,
      inkLength: length,
      expectedLength: expected,
      gaps: passed ? const <Offset>[] : _gapPoints(mask, gapMask),
      message: passed ? '참 잘했어요!' : ShapeTraceResult.retryMessage,
      reason: passed
          ? TraceFailReason.none
          : tooMuchInk
              ? TraceFailReason.tooMuchInk
              : precision < criteria.minPrecision
                  ? TraceFailReason.outsideShape
                  : TraceFailReason.notEnoughCoverage,
    );
  }

  /// 아직 못 채운 자리를 아이에게 보여 줄 점으로 솎아 낸다 (최대 80개).
  List<Offset> _gapPoints(TraceMask mask, List<bool> flags) {
    final gaps = <int>[];
    for (var i = 0; i < flags.length; i++) {
      if (flags[i]) gaps.add(i);
    }
    if (gaps.isEmpty) return const <Offset>[];
    final step = math.max(1, gaps.length ~/ 80);
    final points = <Offset>[];
    for (var i = 0; i < gaps.length; i += step) {
      final index = gaps[i];
      final x = index % mask.width;
      final y = index ~/ mask.width;
      points.add(
        Offset(
          (x + 0.5) / mask.width,
          (y + 0.5) / mask.width,
        ),
      );
    }
    return points;
  }

  /// 선을 같은 간격으로 다시 나눠 점을 뽑는다 (빠르게 그은 부분도 똑같이 세도록).
  List<Offset> _resample(List<List<Offset>> strokes, int count) {
    final points = <Offset>[];
    var total = 0.0;
    for (final stroke in strokes) {
      for (var i = 1; i < stroke.length; i++) {
        total += (stroke[i] - stroke[i - 1]).distance;
      }
    }
    if (total <= 0) return points;
    final wanted = math.min(count, math.max(24, (total / 0.004).round()));
    final stepLength = total / wanted;
    var carry = 0.0;
    var nextAt = 0.0;
    for (final stroke in strokes) {
      for (var i = 1; i < stroke.length; i++) {
        var segmentLength = (stroke[i] - stroke[i - 1]).distance;
        if (segmentLength <= 0) continue;
        while (nextAt <= carry + segmentLength) {
          final t = (nextAt - carry) / segmentLength;
          points.add(Offset.lerp(stroke[i - 1], stroke[i], t)!);
          nextAt += stepLength;
          if (points.length >= wanted) return points;
        }
        carry += segmentLength;
      }
    }
    return points;
  }

  /// 손가락이 떨려도 실제로 그은 길이에 가깝게, 이웃 점을 평균 내어 잰 길이.
  double _smoothedLength(List<List<Offset>> strokes) {
    const window = 7;
    var total = 0.0;
    for (final stroke in strokes) {
      if (stroke.length < 2) continue;
      Offset? previous;
      for (var i = 0; i < stroke.length; i++) {
        final from = math.max(0, i - window ~/ 2);
        final to = math.min(stroke.length, i + window ~/ 2 + 1);
        var sum = Offset.zero;
        for (var j = from; j < to; j++) {
          sum += stroke[j];
        }
        final point = sum / (to - from).toDouble();
        if (previous != null) total += (point - previous).distance;
        previous = point;
      }
    }
    return total;
  }

  /// 그은 선이 지나간 칸을 칠한다 (칸 사이가 비지 않게 촘촘히).
  List<bool> _rasterize(TraceMask mask, List<List<Offset>> strokes) {
    final cells = List<bool>.filled(mask.width * mask.height, false);
    final half = mask.cellSize * 0.5;
    void mark(Offset point) {
      final x = (point.dx / mask.cellSize).floor().clamp(0, mask.width - 1);
      final y = (point.dy / mask.cellSize).floor().clamp(0, mask.height - 1);
      cells[y * mask.width + x] = true;
      // 이웃 칸까지 살짝 칠해 손가락 선이 칸을 건너뛰어도 끊기지 않게 한다.
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final nx = x + dx;
          final ny = y + dy;
          if (nx < 0 || ny < 0 || nx >= mask.width || ny >= mask.height) {
            continue;
          }
          cells[ny * mask.width + nx] = true;
        }
      }
    }

    for (final stroke in strokes) {
      for (final point in stroke) {
        mark(point);
      }
      for (var i = 1; i < stroke.length; i++) {
        final from = stroke[i - 1];
        final to = stroke[i];
        final distance = (to - from).distance;
        final steps = (distance / half).ceil();
        for (var step = 1; step < steps; step++) {
          mark(Offset.lerp(from, to, step / steps)!);
        }
      }
    }
    return cells;
  }

  /// 각 칸에서 안내 글자(또는 그은 선)까지의 거리 (칸 단위, 8방향 근사).
  List<double> _distanceField(TraceMask mask) {
    const diagonal = 1.4142;
    const far = 1e9;
    final width = mask.width;
    final height = mask.height;
    final distance = List<double>.filled(width * height, far);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (mask.inkAt(x, y)) distance[y * width + x] = 0;
      }
    }
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final i = y * width + x;
        var best = distance[i];
        if (x > 0) best = math.min(best, distance[i - 1] + 1);
        if (y > 0) {
          best = math.min(best, distance[i - width] + 1);
          if (x > 0) best = math.min(best, distance[i - width - 1] + diagonal);
          if (x < width - 1) {
            best = math.min(best, distance[i - width + 1] + diagonal);
          }
        }
        distance[i] = best;
      }
    }
    for (var y = height - 1; y >= 0; y--) {
      for (var x = width - 1; x >= 0; x--) {
        final i = y * width + x;
        var best = distance[i];
        if (x < width - 1) best = math.min(best, distance[i + 1] + 1);
        if (y < height - 1) {
          best = math.min(best, distance[i + width] + 1);
          if (x < width - 1) {
            best = math.min(best, distance[i + width + 1] + diagonal);
          }
          if (x > 0) best = math.min(best, distance[i + width - 1] + diagonal);
        }
        distance[i] = best;
      }
    }
    return distance;
  }
}
