import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/data/alphabet_data.dart';
import 'package:kids_trace_app/models/glyph.dart';
import 'package:kids_trace_app/services/speech/letter_speaker.dart';

class RecordingSpeechEngine implements SpeechEngine {
  final List<({String text, String language, double rate})> spoken =
      <({String text, String language, double rate})>[];

  @override
  void speak(String text, {String language = 'ko-KR', double rate = 0.88}) {
    spoken.add((text: text, language: language, rate: rate));
  }

  @override
  void stop() {}
}

bool _insideUnit(double value) => value >= -0.001 && value <= 1.001;

void main() {
  group('영어 대문자 A~Z', () {
    test('26자가 A부터 Z까지 순서대로 있다', () {
      expect(AlphabetData.letters.length, 26);
      expect(
        AlphabetData.letters.map((letter) => letter.symbol).toList(),
        <String>[
          'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
          'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
        ],
      );
      expect(
        AlphabetData.letters.map((letter) => letter.id).toList(),
        <String>[
          'en_a', 'en_b', 'en_c', 'en_d', 'en_e', 'en_f', 'en_g', 'en_h',
          'en_i', 'en_j', 'en_k', 'en_l', 'en_m', 'en_n', 'en_o', 'en_p',
          'en_q', 'en_r', 'en_s', 'en_t', 'en_u', 'en_v', 'en_w', 'en_x',
          'en_y', 'en_z',
        ],
      );
    });

    test('이름은 한국어 읽기, 소리는 영어 글자 그대로다', () {
      final names = <String, String>{
        for (final letter in AlphabetData.letters) letter.symbol: letter.name,
      };
      expect(names['A'], '에이');
      expect(names['B'], '비');
      expect(names['E'], '이');
      expect(names['Q'], '큐');
      expect(names['Z'], '제트');

      for (final letter in AlphabetData.letters) {
        expect(letter.spokenText, letter.symbol, reason: letter.symbol);
        expect(letter.language, GlyphDefinition.englishLanguage);
        expect(letter.category, GlyphCategory.alphabet);
      }
    });

    test('획수가 인쇄체 획순과 같다', () {
      const expected = <String, int>{
        'A': 3,
        'B': 3,
        'C': 1,
        'D': 2,
        'E': 4,
        'F': 3,
        'G': 2,
        'H': 3,
        'I': 1,
        'J': 1,
        'K': 3,
        'L': 1,
        'M': 1,
        'N': 1,
        'O': 1,
        'P': 2,
        'Q': 2,
        'R': 3,
        'S': 1,
        'T': 2,
        'U': 1,
        'V': 1,
        'W': 1,
        'X': 2,
        'Y': 2,
        'Z': 1,
      };
      for (final letter in AlphabetData.letters) {
        expect(
          letter.strokeCount,
          expected[letter.symbol],
          reason: '${letter.symbol}의 획수',
        );
      }
    });

    test('모든 획이 한 칸 안에서 시작하고 그려진다', () {
      for (final letter in AlphabetData.letters) {
        for (final stroke in letter.strokes) {
          expect(stroke.commands.first, isA<MoveCommand>());
          for (final command in stroke.commands) {
            expect(_insideUnit(command.end.dx), true,
                reason: '${letter.symbol} x');
            expect(_insideUnit(command.end.dy), true,
                reason: '${letter.symbol} y');
            if (command is CubicCommand) {
              expect(_insideUnit(command.control1.dx), true);
              expect(_insideUnit(command.control1.dy), true);
              expect(_insideUnit(command.control2.dx), true);
              expect(_insideUnit(command.control2.dy), true);
            }
          }
        }
      }
    });

    test('획마다 안내말이 있고 이름·별명이 비어 있지 않다', () {
      for (final letter in AlphabetData.letters) {
        expect(letter.tip.isNotEmpty, true, reason: letter.symbol);
        expect(letter.name.isNotEmpty, true, reason: letter.symbol);
        for (final stroke in letter.strokes) {
          expect(stroke.hint.isNotEmpty, true, reason: letter.symbol);
        }
      }
    });

    test('id 로 찾을 수 있다', () {
      expect(AlphabetData.byId('en_a')?.symbol, 'A');
      expect(AlphabetData.byId('en_z')?.symbol, 'Z');
      expect(AlphabetData.byId('없는글자'), isNull);
    });
  });

  group('영어 알파벳 읽기', () {
    test('영어 음성(en-US)으로 글자를 읽는다', () {
      final engine = RecordingSpeechEngine();
      final speaker = LetterSpeaker(engine: engine);
      speaker.speakGlyph(AlphabetData.byId('en_a')!);

      expect(engine.spoken, hasLength(1));
      expect(engine.spoken.single.text, 'A');
      expect(engine.spoken.single.language, 'en-US');
      expect(
        engine.spoken.single.rate,
        closeTo(LetterSpeaker.englishRate, 0.001),
      );
    });

    test('한글 글자는 그대로 한국어로 읽는다', () {
      final engine = RecordingSpeechEngine();
      final speaker = LetterSpeaker(engine: engine);
      speaker.speakText('가');

      expect(engine.spoken.single.language, 'ko-KR');
      expect(engine.spoken.single.rate, closeTo(LetterSpeaker.rate, 0.001));
    });
  });
}
