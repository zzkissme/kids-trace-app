import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/glyph_data.dart';
import 'package:kids_trace_app/models/glyph.dart';

void main() {
  group('획순 데이터', () {
    test('자음 14자와 숫자 1~10이 모두 있다', () {
      expect(GlyphData.consonants.length, 14);
      expect(GlyphData.numbers.length, 10);
      expect(GlyphData.all.length, 24);
      expect(
        GlyphData.consonants.map((g) => g.symbol).toList(),
        <String>['ㄱ', 'ㄴ', 'ㄷ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅅ', 'ㅇ', 'ㅈ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ'],
      );
      expect(
        GlyphData.numbers.map((g) => g.symbol).toList(),
        <String>['1', '2', '3', '4', '5', '6', '7', '8', '9', '10'],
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

    test('숫자 획수가 쓰기 지도와 같다', () {
      const expected = <String, int>{
        '1': 1,
        '2': 1,
        '3': 1,
        '4': 2,
        '5': 2,
        '6': 1,
        '7': 2,
        '8': 1,
        '9': 2,
        '10': 2,
      };
      for (final entry in expected.entries) {
        final glyph =
            GlyphData.numbers.firstWhere((g) => g.symbol == entry.key);
        expect(glyph.strokeCount, entry.value, reason: '${entry.key}의 획수');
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
      expect(GlyphData.byId('n_10')?.symbol, '10');
      expect(GlyphData.byId('없는글자'), isNull);
    });

    test('카테고리 라벨이 한국어로 준비되어 있다', () {
      expect(GlyphCategory.consonant.label, '한글 자음');
      expect(GlyphCategory.number.label, '숫자 123');
    });
  });
}

bool _insideUnitSquare(Offset point) {
  return point.dx >= -0.001 &&
      point.dx <= 1.001 &&
      point.dy >= -0.001 &&
      point.dy <= 1.001;
}
