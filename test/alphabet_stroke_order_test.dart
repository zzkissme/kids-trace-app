import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/alphabet_data.dart';
import 'package:kids_trace_app/models/glyph.dart';

/// 영어 대문자 A~Z 획순 회귀 테스트.
///
/// 배경: M·N 이 아래에서 위로 긋는 획으로, G 의 오른쪽 세로가 아래에서 위로
/// 올라가는 획으로 들어가 있던 것을 고친 뒤, 26자가 모두 5살 인쇄체의
/// 기본 순서(위에서 아래로, 왼쪽에서 오른쪽으로)를 지키는지 못 박아 둔다.
void main() {
  group('알파벳 획순', () {
    test('A~Z 26자가 모두 있다', () {
      expect(AlphabetData.letters, hasLength(26));
      for (var i = 0; i < 26; i++) {
        final symbol = String.fromCharCode('A'.codeUnitAt(0) + i);
        final letter = AlphabetData.byId('en_${symbol.toLowerCase()}');
        expect(letter, isNotNull, reason: '$symbol 이 없다');
        expect(letter!.symbol, symbol);
        expect(letter.strokes, isNotEmpty, reason: '$symbol 획이 없다');
        expect(letter.tip, isNotEmpty);
      }
    });

    test('모든 글자는 위쪽에서 긋기 시작한다', () {
      for (final letter in AlphabetData.letters) {
        expect(
          letter.strokes.first.start.dy,
          lessThanOrEqualTo(0.3),
          reason: '${letter.symbol} 1획이 위가 아닌 곳'
              '(${_fmt(letter.strokes.first.start)})에서 시작한다',
        );
      }
    });

    test('곧은 획은 위로 올라가며 시작하지 않는다', () {
      // C·G 의 호는 위쪽 오른쪽에서 시작해 반시계로 도는 곡선이라 예외다.
      for (final letter in AlphabetData.letters) {
        for (var i = 0; i < letter.strokes.length; i++) {
          final stroke = letter.strokes[i];
          if (stroke.commands[1] is! LineCommand) continue;
          // 호를 잘게 나눈 획(한 칸 0.05 미만)은 곡선이라 방향 규칙에서 뺀다.
          if (_firstMove(stroke).distance < 0.05) continue;
          expect(
            _firstMove(stroke).dy,
            greaterThanOrEqualTo(-1e-9),
            reason: '${letter.symbol} ${i + 1}획이 위로 올라가며 시작한다 '
                '(${_fmt(stroke.start)} → ${_fmt(_secondPoint(stroke))})',
          );
        }
      }
    });

    test('곧은 세로획은 위에서 아래로 긋는다 (U 의 한 획 오른쪽 세로는 예외)', () {
      for (final letter in AlphabetData.letters) {
        if (letter.symbol == 'U') continue;
        for (var i = 0; i < letter.strokes.length; i++) {
          for (final segment in _straightSegments(letter.strokes[i])) {
            if (!_isVertical(segment.to - segment.from)) continue;
            expect(
              segment.to.dy - segment.from.dy,
              greaterThan(0),
              reason: '${letter.symbol} ${i + 1}획 세로획이 아래에서 위로 간다 '
                  '(${_fmt(segment.from)} → ${_fmt(segment.to)})',
            );
          }
        }
      }
    });

    test('곧은 가로획은 왼쪽에서 오른쪽으로 긋는다', () {
      for (final letter in AlphabetData.letters) {
        for (var i = 0; i < letter.strokes.length; i++) {
          for (final segment in _straightSegments(letter.strokes[i])) {
            if (!_isHorizontal(segment.to - segment.from)) continue;
            expect(
              segment.to.dx - segment.from.dx,
              greaterThan(0),
              reason: '${letter.symbol} ${i + 1}획 가로획이 오른쪽에서 왼쪽으로 간다 '
                  '(${_fmt(segment.from)} → ${_fmt(segment.to)})',
            );
          }
        }
      }
    });

    test('모든 획의 좌표는 0~1 안에 있다', () {
      for (final letter in AlphabetData.letters) {
        for (final stroke in letter.strokes) {
          for (final point in _points(stroke)) {
            expect(point.dx, inInclusiveRange(0, 1), reason: letter.symbol);
            expect(point.dy, inInclusiveRange(0, 1), reason: letter.symbol);
          }
        }
      }
    });
  });

  group('M·N·G 획순', () {
    test('M — 왼쪽 세로로 내려간 뒤 산을 두 번 넘는다', () {
      final m = AlphabetData.byId('en_m')!;
      expect(m.strokes, hasLength(2));
      final stem = m.strokes.first;
      expect(stem.start.dy, closeTo(0.12, 1e-9));
      expect(stem.end.dy, closeTo(0.88, 1e-9));
      expect(stem.start.dx, closeTo(stem.end.dx, 1e-9), reason: '곧은 세로획');

      final zigzag = m.strokes[1];
      expect(zigzag.start.dy, lessThanOrEqualTo(0.3),
          reason: '산은 왼쪽 위에서 시작한다');
      expect(zigzag.end.dx, greaterThan(m.strokes.first.start.dx),
          reason: '오른쪽 세로에서 끝난다');
      expect(zigzag.end.dy, closeTo(0.88, 1e-9));
    });

    test('N — 왼쪽 세로, 비스듬한 선, 오른쪽 세로 (모두 아래로)', () {
      final n = AlphabetData.byId('en_n')!;
      expect(n.strokes, hasLength(3));
      final left = n.strokes[0];
      final diagonal = n.strokes[1];
      final right = n.strokes[2];

      expect(left.start.dx, closeTo(left.end.dx, 1e-9));
      expect(left.end.dy, greaterThan(left.start.dy));
      expect(diagonal.start.dx, closeTo(left.start.dx, 1e-9),
          reason: '비스듬한 선은 왼쪽 위에서 시작한다');
      expect(diagonal.end.dy, greaterThan(diagonal.start.dy));
      expect(diagonal.end.dx, greaterThan(diagonal.start.dx));
      expect(right.start.dy, closeTo(0.12, 1e-9),
          reason: '오른쪽 세로는 위에서 시작한다');
      expect(right.end.dy, greaterThan(right.start.dy));
    });

    test('G — C 를 그린 뒤 가운데에서 오른쪽으로, 아래로', () {
      final g = AlphabetData.byId('en_g')!;
      expect(g.strokes, hasLength(2));
      final bar = g.strokes[1];
      expect(bar.start.dy, closeTo(0.5, 0.02), reason: '가운데 높이에서 시작');
      expect(bar.end.dx, greaterThan(bar.start.dx), reason: '오른쪽으로');
      expect(bar.end.dy, greaterThan(bar.start.dy), reason: '아래로 내려온다');
      // 가로획이 오른쪽→왼쪽으로 가거나 세로획이 위로 올라가는 구간이 없다.
      for (final segment in _straightSegments(bar)) {
        final delta = segment.to - segment.from;
        if (_isHorizontal(delta)) expect(delta.dx, greaterThan(0));
        if (_isVertical(delta)) expect(delta.dy, greaterThan(0));
      }
    });
  });
}

typedef _Segment = ({Offset from, Offset to});

Iterable<Offset> _points(TraceStroke stroke) sync* {
  for (final command in stroke.commands) {
    switch (command) {
      case MoveCommand():
        yield command.to;
      case LineCommand():
        yield command.to;
      case CubicCommand():
        yield command.control1;
        yield command.control2;
        yield command.to;
    }
  }
}

Offset _secondPoint(TraceStroke stroke) {
  if (stroke.commands.length < 2) return stroke.end;
  return stroke.commands[1].end;
}

Offset _firstMove(TraceStroke stroke) => _secondPoint(stroke) - stroke.start;

Iterable<_Segment> _straightSegments(TraceStroke stroke) sync* {
  Offset? current;
  for (final command in stroke.commands) {
    switch (command) {
      case MoveCommand():
        current = command.to;
      case LineCommand():
        final from = current;
        if (from != null) yield (from: from, to: command.to);
        current = command.to;
      case CubicCommand():
        current = command.to;
    }
  }
}

bool _isHorizontal(Offset delta) =>
    delta.dy.abs() < 1e-6 && delta.dx.abs() > 0.05;

bool _isVertical(Offset delta) =>
    delta.dx.abs() < 1e-6 && delta.dy.abs() > 0.05;

String _fmt(Offset offset) =>
    '(${offset.dx.toStringAsFixed(2)}, ${offset.dy.toStringAsFixed(2)})';
