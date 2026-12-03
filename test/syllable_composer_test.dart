import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/glyph_data.dart';
import 'package:kids_trace_app/data/shape_data.dart';
import 'package:kids_trace_app/data/syllable_composer.dart';
import 'package:kids_trace_app/models/glyph.dart';

bool _insideUnit(double value) => value >= -0.001 && value <= 1.001;

Iterable<Offset> _pointsOf(Iterable<TraceStroke> strokes) sync* {
  for (final stroke in strokes) {
    for (final command in stroke.commands) {
      yield command.end;
      if (command is CubicCommand) {
        yield command.control1;
        yield command.control2;
      }
    }
  }
}

double _maxX(Iterable<Offset> points) =>
    points.map((point) => point.dx).reduce((a, b) => a > b ? a : b);

double _minX(Iterable<Offset> points) =>
    points.map((point) => point.dx).reduce((a, b) => a < b ? a : b);

double _maxY(Iterable<Offset> points) =>
    points.map((point) => point.dy).reduce((a, b) => a > b ? a : b);

double _minY(Iterable<Offset> points) =>
    points.map((point) => point.dy).reduce((a, b) => a < b ? a : b);

void main() {
  group('자모 조립', () {
    test('ㄱ + ㅏ = 가, 획은 자음 1획 + 모음 2획', () {
      final ga = SyllableComposer.compose(
        GlyphData.byId('c_giyeok')!,
        GlyphData.byId('v_a')!,
      );
      expect(ga.symbol, '가');
      expect(ga.name, '가');
      expect(ga.category, GlyphCategory.composed);
      expect(ga.strokeCount, 3);
      expect(ga.id, 'syl_giyeok_a');
      expect(ga.tip, 'ㄱ + ㅏ = 가!');
    });

    test('자음 14 × 모음 10 = 140가지 글자가 모두 다른 글자다', () {
      final symbols = <String>{};
      final ids = <String>{};
      for (final consonant in GlyphData.consonants) {
        for (final vowel in GlyphData.vowels) {
          final syllable = SyllableComposer.compose(consonant, vowel);
          symbols.add(syllable.symbol);
          ids.add(syllable.id);
        }
      }
      expect(symbols.length, 140);
      expect(ids.length, 140);
      expect(
        SyllableComposer.compose(
          GlyphData.byId('c_siot')!,
          GlyphData.byId('v_a')!,
        ).symbol,
        '사',
      );
      expect(
        SyllableComposer.compose(
          GlyphData.byId('c_mieum')!,
          GlyphData.byId('v_o')!,
        ).symbol,
        '모',
      );
      expect(
        SyllableComposer.compose(
          GlyphData.byId('c_hieut')!,
          GlyphData.byId('v_i')!,
        ).symbol,
        '히',
      );
      expect(
        SyllableComposer.compose(
          GlyphData.byId('c_ieung')!,
          GlyphData.byId('v_u')!,
        ).symbol,
        '우',
      );
    });

    test('세로 모음은 자음 오른쪽에 놓인다', () {
      final consonant = GlyphData.byId('c_mieum')!;
      for (final symbol in <String>['ㅏ', 'ㅑ', 'ㅓ', 'ㅕ', 'ㅣ']) {
        final vowel = GlyphData.vowels.firstWhere((item) => item.symbol == symbol);
        expect(SyllableComposer.isVerticalVowel(symbol), true);
        final syllable = SyllableComposer.compose(consonant, vowel);
        final consonantPoints = _pointsOf(
          syllable.strokes.take(consonant.strokeCount),
        );
        final vowelPoints = _pointsOf(
          syllable.strokes.skip(consonant.strokeCount),
        );
        // ㅓ·ㅕ의 짧은 가로획은 한글처럼 자음에 닿을 수 있어 0.04까지 겹침을 봐준다.
        expect(
          _maxX(consonantPoints),
          lessThanOrEqualTo(_minX(vowelPoints) + 0.04),
          reason: '$symbol: 자음이 모음 왼쪽에 있어야 한다',
        );
        expect(_maxX(consonantPoints), lessThan(0.55),
            reason: '$symbol: 자음은 왼쪽 절반');
        expect(_maxX(vowelPoints), greaterThan(0.6),
            reason: '$symbol: 모음은 오른쪽');
      }
    });

    test('가로 모음은 자음 아래에 놓인다', () {
      final consonant = GlyphData.byId('c_mieum')!;
      for (final symbol in <String>['ㅗ', 'ㅛ', 'ㅜ', 'ㅠ', 'ㅡ']) {
        final vowel = GlyphData.vowels.firstWhere((item) => item.symbol == symbol);
        expect(SyllableComposer.isVerticalVowel(symbol), false);
        final syllable = SyllableComposer.compose(consonant, vowel);
        final consonantPoints = _pointsOf(
          syllable.strokes.take(consonant.strokeCount),
        );
        final vowelPoints = _pointsOf(
          syllable.strokes.skip(consonant.strokeCount),
        );
        expect(
          _maxY(consonantPoints),
          lessThan(_minY(vowelPoints)),
          reason: '$symbol: 자음이 모음 위에 있어야 한다',
        );
      }
    });

    test('모든 조립 글자의 획이 한 칸 안에 들어온다', () {
      for (final consonant in GlyphData.consonants) {
        for (final vowel in GlyphData.vowels) {
          final syllable = SyllableComposer.compose(consonant, vowel);
          for (final stroke in syllable.strokes) {
            expect(stroke.commands.first, isA<MoveCommand>());
          }
          for (final point in _pointsOf(syllable.strokes)) {
            expect(_insideUnit(point.dx), true, reason: '${syllable.symbol} x');
            expect(_insideUnit(point.dy), true, reason: '${syllable.symbol} y');
          }
        }
      }
    });

    test('기본 조립 글자는 가다', () {
      expect(SyllableComposer.defaultSyllable().symbol, '가');
    });
  });

  group('도형', () {
    test('동그라미·세모·네모·별 네 가지가 있다', () {
      expect(
        ShapeData.shapes.map((shape) => shape.name).toList(),
        <String>['동그라미', '세모', '네모', '별'],
      );
      expect(
        ShapeData.shapes.map((shape) => shape.symbol).toList(),
        <String>['○', '△', '□', '☆'],
      );
      expect(
        ShapeData.shapes.every((shape) => shape.category == GlyphCategory.shape),
        true,
      );
    });

    test('네모는 네 획, 세모·동그라미·별은 한 획이다', () {
      expect(ShapeData.byId('sh_square')!.strokeCount, 4);
      expect(ShapeData.byId('sh_triangle')!.strokeCount, 1);
      expect(ShapeData.byId('sh_circle')!.strokeCount, 1);
      expect(ShapeData.byId('sh_star')!.strokeCount, 1);
    });

    test('도형 획이 한 칸 안에 들어온다', () {
      for (final shape in ShapeData.shapes) {
        for (final point in _pointsOf(shape.strokes)) {
          expect(_insideUnit(point.dx), true, reason: shape.symbol);
          expect(_insideUnit(point.dy), true, reason: shape.symbol);
        }
      }
    });
  });
}
