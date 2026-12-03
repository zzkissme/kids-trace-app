import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/glyph_data.dart';
import 'package:kids_trace_app/models/glyph.dart';

/// 획 방향 전수 회귀 테스트.
///
/// 배경: ㄹ의 가운데 가로획과 ㅁ의 아래 가로획이 오른쪽→왼쪽으로 거꾸로
/// 들어가 있던 오류를 고친 뒤, 137자(자음 14·모음 10·가나다 14·숫자 99) 전체에서
/// 같은 실수가 다시 생기지 않도록 모든 곧은 가로획(왼→오)·세로획(위→아래)과
/// 획순을 못 박아 둔다.
void main() {
  group('획 방향 전수 점검', () {
    test('모든 곧은 가로획은 왼쪽에서 오른쪽으로 긋는다', () {
      for (final glyph in GlyphData.all) {
        for (var i = 0; i < glyph.strokes.length; i++) {
          for (final segment in _straightSegments(glyph.strokes[i])) {
            if (!_isHorizontal(segment.to - segment.from)) continue;
            // 숫자 5의 맨 위 가로획만 오른쪽 위에서 왼쪽으로 긋는 것이 표준이다.
            // (두 자리 숫자 안에 들어간 5도 같은 획이라 안내말로 구분한다)
            if (glyph.strokes[i].hint.contains('위 가로 그리고 아래로')) {
              continue;
            }
            expect(
              segment.to.dx - segment.from.dx,
              greaterThan(0),
              reason: '${glyph.symbol} ${i + 1}획 가로획이 오른쪽에서 왼쪽으로 간다 '
                  '(${_fmt(segment.from)} → ${_fmt(segment.to)})',
            );
          }
        }
      }
    });

    test('모든 곧은 세로획은 위에서 아래로 긋는다', () {
      for (final glyph in GlyphData.all) {
        for (var i = 0; i < glyph.strokes.length; i++) {
          for (final segment in _straightSegments(glyph.strokes[i])) {
            if (!_isVertical(segment.to - segment.from)) continue;
            expect(
              segment.to.dy - segment.from.dy,
              greaterThan(0),
              reason: '${glyph.symbol} ${i + 1}획 세로획이 아래에서 위로 간다 '
                  '(${_fmt(segment.from)} → ${_fmt(segment.to)})',
            );
          }
        }
      }
    });
  });

  group('표준 획순 회귀', () {
    // 자음 14자: 획마다 첫 방향 + 끝 방향 (R 오른쪽, L 왼쪽, D 아래, X 비스듬,
    // C 곡선, O 동그라미, S S자)
    const consonants = <String, List<String>>{
      'ㄱ': <String>['RD'],
      'ㄴ': <String>['DR'],
      'ㄷ': <String>['R', 'DR'],
      'ㄹ': <String>['RD', 'R', 'DR'],
      'ㅁ': <String>['D', 'RD', 'R'],
      'ㅂ': <String>['D', 'D', 'R', 'R'],
      'ㅅ': <String>['C', 'C'],
      'ㅇ': <String>['O'],
      'ㅈ': <String>['R', 'X', 'X'],
      'ㅊ': <String>['D', 'R', 'X', 'X'],
      'ㅋ': <String>['RD', 'R'],
      'ㅌ': <String>['R', 'R', 'DR'],
      'ㅍ': <String>['R', 'D', 'D', 'R'],
      'ㅎ': <String>['D', 'R', 'O'],
    };
    const vowels = <String, List<String>>{
      'ㅏ': <String>['D', 'R'],
      'ㅑ': <String>['D', 'R', 'R'],
      'ㅓ': <String>['R', 'D'],
      'ㅕ': <String>['R', 'R', 'D'],
      'ㅗ': <String>['D', 'R'],
      'ㅛ': <String>['D', 'D', 'R'],
      'ㅜ': <String>['R', 'D'],
      'ㅠ': <String>['R', 'D', 'D'],
      'ㅡ': <String>['R'],
      'ㅣ': <String>['D'],
    };
    // 0~9 한 자리 숫자 (5의 맨 위 가로만 오른쪽→왼쪽)
    const digits = <String, List<String>>{
      '0': <String>['O'],
      '1': <String>['D'],
      '2': <String>['XR'],
      '3': <String>['C'],
      '4': <String>['XR', 'D'],
      '5': <String>['LD', 'C'],
      '6': <String>['C'],
      '7': <String>['R', 'X'],
      '8': <String>['S'],
      '9': <String>['O', 'C'],
    };
    final expected = <String, List<String>>{
      ...consonants,
      ...vowels,
      // 가나다 = 자음 획 → ㅏ 세로 → ㅏ 가로
      for (final entry in <String, String>{
        '가': 'ㄱ', '나': 'ㄴ', '다': 'ㄷ', '라': 'ㄹ', '마': 'ㅁ', '바': 'ㅂ',
        '사': 'ㅅ', '아': 'ㅇ', '자': 'ㅈ', '차': 'ㅊ', '카': 'ㅋ', '타': 'ㅌ',
        '파': 'ㅍ', '하': 'ㅎ',
      }.entries)
        entry.key: <String>[...consonants[entry.value]!, 'D', 'R'],
      // 숫자 1~99 = 십의 자리 → 일의 자리
      for (var value = 1; value <= 99; value++)
        '$value': <String>[
          if (value ~/ 10 > 0) ...digits['${value ~/ 10}']!,
          ...digits['${value % 10}']!,
        ],
    };

    test('137자 전부 획마다 긋는 방향이 표준과 같다', () {
      expect(expected.length, GlyphData.all.length);
      for (final glyph in GlyphData.all) {
        final want = expected[glyph.symbol];
        expect(want, isNotNull, reason: '${glyph.symbol} 기대값이 없다');
        expect(
          glyph.strokes.map(_directionSignature).toList(),
          want,
          reason: '${glyph.symbol}의 획순·방향',
        );
      }
    });

    test('ㄹ은 ㄱ → 가운데 가로(왼→오) → ㄴ 순서로 이어진다', () {
      final rieul = GlyphData.byId('c_rieul')!;
      final first = rieul.strokes[0];
      final middle = rieul.strokes[1];
      final last = rieul.strokes[2];

      expect(middle.start.dx, lessThan(middle.end.dx),
          reason: 'ㄹ 가운데 가로획은 왼쪽에서 오른쪽으로');
      expect(middle.start.dy, closeTo(first.end.dy, 1e-9));
      expect(middle.end.dx, closeTo(first.end.dx, 1e-9),
          reason: 'ㄹ 가운데 가로획은 1획 끝(오른쪽)에 닿는다');
      expect(last.start.dx, closeTo(middle.start.dx, 1e-9),
          reason: 'ㄹ 3획은 가운데 가로획의 왼쪽 끝에서 시작한다');
      expect(last.start.dy, closeTo(middle.start.dy, 1e-9));
      expect(last.end.dx, greaterThan(last.start.dx),
          reason: 'ㄹ 3획의 아래 가로는 왼쪽에서 오른쪽으로');
    });

    test('ㅁ은 왼쪽 세로 → ㄱ → 아래 가로(왼→오) 순서로 닫힌다', () {
      final mieum = GlyphData.byId('c_mieum')!;
      final left = mieum.strokes[0];
      final topRight = mieum.strokes[1];
      final bottom = mieum.strokes[2];

      expect(bottom.start.dx, lessThan(bottom.end.dx),
          reason: 'ㅁ 아래 가로획은 왼쪽에서 오른쪽으로');
      expect(bottom.start.dx, closeTo(left.end.dx, 1e-9),
          reason: 'ㅁ 아래 가로획은 왼쪽 세로획 끝에서 시작한다');
      expect(bottom.start.dy, closeTo(left.end.dy, 1e-9));
      expect(bottom.end.dx, closeTo(topRight.end.dx, 1e-9),
          reason: 'ㅁ 아래 가로획은 오른쪽 세로획 끝에서 닫힌다');
      expect(bottom.end.dy, closeTo(topRight.end.dy, 1e-9));
    });
  });
}

typedef _Segment = ({Offset from, Offset to});

/// MoveCommand 뒤에 이어지는 곧은 LineCommand 구간들.
/// (_polyline 이 꼭짓점을 둥글릴 때 쓰는 CubicCommand 는 곡선이라 제외)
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

/// 한 획의 방향 서명.
///   R=오른쪽, L=왼쪽, D=아래, U=위, X=비스듬, C=곡선, O=동그라미, S=시작과 끝이 만나는 S자
/// 여러 방향이 이어진 획은 첫 방향+끝 방향 두 글자로 적는다 (예: ㄱ = RD).
String _directionSignature(TraceStroke stroke) {
  final points = <Offset>[stroke.start];
  for (final command in stroke.commands.skip(1)) {
    points.add(command.end);
  }
  final hasStraight = stroke.commands.any((c) => c is LineCommand);
  if (!hasStraight) {
    final gap = stroke.end - stroke.start;
    if (gap.distance >= 0.05) return 'C';
    final curves = stroke.commands.whereType<CubicCommand>().length;
    return curves == 4 ? 'O' : 'S';
  }
  final first = _code(points[1] - points[0]);
  if (points.length <= 2) return first;
  final last = _code(points.last - points[points.length - 2]);
  return '$first$last';
}

String _code(Offset delta) {
  if (delta.dx.abs() <= 0.02) return delta.dy >= 0 ? 'D' : 'U';
  if (delta.dy.abs() <= 0.02) return delta.dx >= 0 ? 'R' : 'L';
  return 'X';
}

String _fmt(Offset offset) =>
    '(${offset.dx.toStringAsFixed(2)}, ${offset.dy.toStringAsFixed(2)})';
