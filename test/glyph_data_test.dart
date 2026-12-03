import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/glyph_data.dart';
import 'package:kids_trace_app/models/glyph.dart';

void main() {
  group('획순 데이터', () {
    test('자음 14자, 모음 10자, 가나다 14자, 숫자 1~99가 모두 있다', () {
      expect(GlyphData.consonants.length, 14);
      expect(GlyphData.vowels.length, 10);
      expect(GlyphData.syllables.length, 14);
      expect(GlyphData.numbers.length, 99);
      expect(GlyphData.all.length, 137);
      expect(
        GlyphData.consonants.map((g) => g.symbol).toList(),
        <String>['ㄱ', 'ㄴ', 'ㄷ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅅ', 'ㅇ', 'ㅈ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ'],
      );
      expect(
        GlyphData.vowels.map((g) => g.symbol).toList(),
        <String>['ㅏ', 'ㅑ', 'ㅓ', 'ㅕ', 'ㅗ', 'ㅛ', 'ㅜ', 'ㅠ', 'ㅡ', 'ㅣ'],
      );
      expect(
        GlyphData.vowels.map((g) => g.name).toList(),
        <String>['아', '야', '어', '여', '오', '요', '우', '유', '으', '이'],
      );
      expect(
        GlyphData.syllables.map((g) => g.symbol).toList(),
        <String>['가', '나', '다', '라', '마', '바', '사', '아', '자', '차', '카', '타', '파', '하'],
      );
      expect(
        GlyphData.syllables.map((g) => g.id).toList(),
        <String>[
          's_ga', 's_na', 's_da', 's_ra', 's_ma', 's_ba', 's_sa',
          's_a', 's_ja', 's_cha', 's_ka', 's_ta', 's_pa', 's_ha',
        ],
      );
      expect(
        GlyphData.numbers.map((g) => g.symbol).toList(),
        <String>[for (var value = 1; value <= 99; value++) '$value'],
      );
      expect(
        GlyphData.numbers.map((g) => g.id).toList(),
        <String>[for (var value = 1; value <= 99; value++) 'n_$value'],
      );
    });

    test('자음 획수가 교육용 필획 기준과 같다', () {
      const expected = <String, int>{
        'ㄱ': 1,
        'ㄴ': 1,
        'ㄷ': 2,
        'ㄹ': 3,
        'ㅁ': 3,
        'ㅂ': 4,
        'ㅅ': 2,
        'ㅇ': 1,
        'ㅈ': 3,
        'ㅊ': 4,
        'ㅋ': 2,
        'ㅌ': 3,
        'ㅍ': 4,
        'ㅎ': 3,
      };
      for (final entry in expected.entries) {
        final glyph =
            GlyphData.consonants.firstWhere((g) => g.symbol == entry.key);
        expect(glyph.strokeCount, entry.value, reason: '${entry.key}의 획수');
      }
    });

    test('모음 획수가 기본 모음 순서대로 2·3·2·3·2·3·2·3·1·1이다', () {
      const expected = <String, int>{
        'ㅏ': 2,
        'ㅑ': 3,
        'ㅓ': 2,
        'ㅕ': 3,
        'ㅗ': 2,
        'ㅛ': 3,
        'ㅜ': 2,
        'ㅠ': 3,
        'ㅡ': 1,
        'ㅣ': 1,
      };
      for (final entry in expected.entries) {
        final glyph =
            GlyphData.vowels.firstWhere((g) => g.symbol == entry.key);
        expect(glyph.strokeCount, entry.value, reason: '${entry.key}의 획수');
      }
    });

    test('모음 획순이 쓰기 지도와 같다', () {
      const expected = <String, List<String>>{
        'ㅏ': <String>['세로', '가로'],
        'ㅑ': <String>['세로', '가로', '가로'],
        'ㅓ': <String>['가로', '세로'],
        'ㅕ': <String>['가로', '가로', '세로'],
        'ㅗ': <String>['세로', '가로'],
        'ㅛ': <String>['세로', '세로', '가로'],
        'ㅜ': <String>['가로', '세로'],
        'ㅠ': <String>['가로', '세로', '세로'],
        'ㅡ': <String>['가로'],
        'ㅣ': <String>['세로'],
      };
      for (final entry in expected.entries) {
        final glyph =
            GlyphData.vowels.firstWhere((g) => g.symbol == entry.key);
        expect(
          glyph.strokes.map(_strokeKind).toList(),
          entry.value,
          reason: '${entry.key}의 획순',
        );
      }
    });

    test('모음 획은 위에서 아래로, 왼쪽에서 오른쪽으로 긋는다', () {
      for (final glyph in GlyphData.vowels) {
        for (final stroke in glyph.strokes) {
          final delta = stroke.end - stroke.start;
          expect(delta.dx >= -0.001, true,
              reason: '${glyph.symbol} 획이 왼쪽으로 간다');
          expect(delta.dy >= -0.001, true,
              reason: '${glyph.symbol} 획이 위로 간다');
          expect(delta.dx.abs() < 0.001 || delta.dy.abs() < 0.001, true,
              reason: '${glyph.symbol} 획이 비스듬하다');
        }
      }
    });

    test('모음의 짧은 획이 세로획·가로획에 붙어 있다', () {
      GlyphDefinition vowel(String symbol) =>
          GlyphData.vowels.firstWhere((g) => g.symbol == symbol);

      // ㅏ·ㅑ: 세로획에서 오른쪽으로
      for (final symbol in <String>['ㅏ', 'ㅑ']) {
        final glyph = vowel(symbol);
        final vertical = glyph.strokes.first;
        for (final tick in glyph.strokes.skip(1)) {
          expect((tick.start.dx - vertical.start.dx).abs() < 0.001, true,
              reason: '$symbol 짧은 획이 세로획에서 시작하지 않는다');
          expect(tick.end.dx > tick.start.dx, true);
        }
      }

      // ㅓ·ㅕ: 왼쪽에서 세로획에 닿는다
      for (final symbol in <String>['ㅓ', 'ㅕ']) {
        final glyph = vowel(symbol);
        final vertical = glyph.strokes.last;
        for (final tick in glyph.strokes.take(glyph.strokeCount - 1)) {
          expect((tick.end.dx - vertical.start.dx).abs() < 0.001, true,
              reason: '$symbol 짧은 획이 세로획에 닿지 않는다');
          expect(tick.end.dx > tick.start.dx, true);
        }
      }

      // ㅗ: 아래로 내려와 가로획 위에서 끝난다 / ㅜ: 가로획 위에서 아래로 내려간다
      expect((vowel('ㅗ').strokes.first.end.dy -
                  vowel('ㅗ').strokes.last.start.dy)
              .abs() <
          0.001, true);
      expect((vowel('ㅜ').strokes.last.start.dy -
                  vowel('ㅜ').strokes.first.start.dy)
              .abs() <
          0.001, true);
    });

    test('숫자 1~99 획수가 한 자리 획수의 합과 같다', () {
      const digitStrokes = <String, int>{
        '0': 1, '1': 1, '2': 1, '3': 1, '4': 2, '5': 2,
        '6': 1, '7': 2, '8': 1, '9': 2,
      };
      for (var value = 1; value <= 99; value++) {
        final glyph = GlyphData.byId('n_$value')!;
        final tens = value ~/ 10;
        final ones = value % 10;
        final expected =
            (tens > 0 ? digitStrokes['$tens']! : 0) + digitStrokes['$ones']!;
        expect(glyph.strokeCount, expected, reason: '$value의 획수');
      }
      // 쓰기 지도에서 쓰는 값 그대로 (한 자리)
      expect(GlyphData.byId('n_4')!.strokeCount, 2);
      expect(GlyphData.byId('n_5')!.strokeCount, 2);
      expect(GlyphData.byId('n_7')!.strokeCount, 2);
      expect(GlyphData.byId('n_10')!.strokeCount, 2);
      expect(GlyphData.byId('n_99')!.strokeCount, 4);
    });

    test('숫자 1~99를 한국어로 바르게 읽는다', () {
      const samples = <String, String>{
        'n_1': '일', 'n_9': '구', 'n_10': '십', 'n_11': '십일',
        'n_20': '이십', 'n_21': '이십일', 'n_40': '사십', 'n_58': '오십팔',
        'n_90': '구십', 'n_99': '구십구',
      };
      samples.forEach((id, name) {
        expect(GlyphData.byId(id)!.name, name, reason: id);
      });
      // 1~99 이름이 모두 채워지고 겹치지 않는다.
      final names = GlyphData.numbers.map((g) => g.name).toList();
      expect(names.toSet().length, 99);
      expect(names.every((name) => name.isNotEmpty), isTrue);
    });

    test('두 자리 숫자는 십의 자리가 왼쪽, 일의 자리가 오른쪽에 놓인다', () {
      for (final glyph in GlyphData.numbers) {
        if (glyph.symbol.length < 2) continue;
        // 십의 자리 획들(앞쪽)과 일의 자리 획들(뒤쪽)을 안내말로 나눈다.
        final tensStrokes =
            glyph.strokes.where((s) => s.hint.startsWith('십의 자리'));
        final onesStrokes =
            glyph.strokes.where((s) => s.hint.startsWith('일의 자리'));
        expect(tensStrokes, isNotEmpty, reason: glyph.symbol);
        expect(onesStrokes, isNotEmpty, reason: glyph.symbol);

        final tensMax = _maxX(tensStrokes);
        final onesMin = _minX(onesStrokes);
        expect(tensMax, lessThan(onesMin),
            reason: '${glyph.symbol} 십의 자리와 일의 자리가 겹친다');
        expect(tensMax, lessThanOrEqualTo(0.6), reason: '${glyph.symbol} 십의 자리 위치');
        expect(onesMin, greaterThanOrEqualTo(0.5), reason: '${glyph.symbol} 일의 자리 위치');
      }
    });

    test('가나다는 자음 획을 다 쓴 뒤 ㅏ 세로획 → ㅏ 가로획 순서다', () {
      for (final glyph in GlyphData.syllables) {
        final hints = glyph.strokes.map((s) => s.hint).toList();
        expect(hints[glyph.strokeCount - 2], 'ㅏ 세로로 쭉!', reason: glyph.symbol);
        expect(hints.last, 'ㅏ 오른쪽으로 짧게!', reason: glyph.symbol);
        expect(
          hints.take(glyph.strokeCount - 2).every((h) => !h.startsWith('ㅏ')),
          isTrue,
          reason: '${glyph.symbol} 모음 획이 자음보다 먼저 나온다',
        );
        // 자음은 왼쪽, ㅏ는 오른쪽.
        final consonantStrokes = glyph.strokes.take(glyph.strokeCount - 2);
        final vowelStrokes = glyph.strokes.skip(glyph.strokeCount - 2);
        expect(_maxX(consonantStrokes), lessThan(_minX(vowelStrokes)),
            reason: '${glyph.symbol} 자음과 모음이 겹친다');
      }
    });

    test('id 는 겹치지 않고 이름이 비어 있지 않다', () {
      final ids = GlyphData.all.map((g) => g.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final glyph in GlyphData.all) {
        expect(glyph.name.isNotEmpty, true);
        expect(glyph.tip.isNotEmpty, true);
        expect(glyph.strokes, isNotEmpty);
      }
    });

    test('모든 획이 0~1 안에서 시작하고 그려진다', () {
      for (final glyph in GlyphData.all) {
        for (final stroke in glyph.strokes) {
          expect(stroke.commands.first, isA<MoveCommand>(),
              reason: '${glyph.symbol} 획은 MoveCommand로 시작해야 한다');
          for (final command in stroke.commands) {
            expect(_insideUnitSquare(command.end), true,
                reason: '${glyph.symbol}의 좌표가 정규화 공간을 벗어남');
            if (command is CubicCommand) {
              expect(_insideUnitSquare(command.control1), true);
              expect(_insideUnitSquare(command.control2), true);
            }
          }
        }
      }
    });

    test('획순 안내말이 모든 획에 있다', () {
      for (final glyph in GlyphData.all) {
        for (final stroke in glyph.strokes) {
          expect(stroke.hint.isNotEmpty, true,
              reason: '${glyph.symbol} 획 안내말이 없다');
        }
      }
    });

    test('id 로 찾을 수 있다', () {
      expect(GlyphData.byId('c_giyeok')?.symbol, 'ㄱ');
      expect(GlyphData.byId('v_a')?.symbol, 'ㅏ');
      expect(GlyphData.byId('v_i')?.symbol, 'ㅣ');
      expect(GlyphData.byId('n_10')?.symbol, '10');
      expect(GlyphData.byId('n_99')?.symbol, '99');
      expect(GlyphData.byId('s_ga')?.symbol, '가');
      expect(GlyphData.byId('s_ha')?.name, '하');
      expect(GlyphData.byId('없는글자'), isNull);
    });

    test('카테고리 라벨이 한국어로 준비되어 있다', () {
      expect(GlyphCategory.consonant.label, '한글 자음');
      expect(GlyphCategory.vowel.label, '한글 모음');
      expect(GlyphCategory.syllable.label, '가나다');
      expect(GlyphCategory.number.label, '숫자 1~99');
    });
  });
}

/// 획을 '가로'와 '세로'로 나눈다 (모음은 모두 곧은 획이다).
String _strokeKind(TraceStroke stroke) {
  final delta = stroke.end - stroke.start;
  if (delta.dx.abs() >= delta.dy.abs()) return '가로';
  return '세로';
}

double _maxX(Iterable<TraceStroke> strokes) {
  var value = -1.0;
  for (final stroke in strokes) {
    for (final command in stroke.commands) {
      value = math.max(value, command.end.dx);
      if (command is CubicCommand) {
        value = math.max(value, math.max(command.control1.dx, command.control2.dx));
      }
    }
  }
  return value;
}

double _minX(Iterable<TraceStroke> strokes) {
  var value = 2.0;
  for (final stroke in strokes) {
    for (final command in stroke.commands) {
      value = math.min(value, command.end.dx);
      if (command is CubicCommand) {
        value = math.min(value, math.min(command.control1.dx, command.control2.dx));
      }
    }
  }
  return value;
}

bool _insideUnitSquare(Offset point) {
  return point.dx >= -0.001 &&
      point.dx <= 1.001 &&
      point.dy >= -0.001 &&
      point.dy <= 1.001;
}
