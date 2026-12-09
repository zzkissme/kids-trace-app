import 'dart:math' as math;

import '../models/glyph.dart';
import '../widgets/pictures.dart';
import 'glyph_data.dart';
import 'quiz_data.dart';

/// 판마다 새 문제를 내기 위한 문제 풀.
///
/// [QuizData] 의 손으로 고른 문제에, 같은 규칙으로 만들어 낸 문제를 더해
/// 한 판에 낼 문제를 뽑는다. 만든 문제의 id 는 그 문제의 내용(개수·그림·수식)에서
/// 만들기 때문에, 판이 달라도 같은 문제는 같은 id 로 남아 별(진도)이 이어진다.
class QuizVariants {
  QuizVariants._();

  /// 수 세기 그림으로 쓰는 사물
  static const List<PictureKind> countingPictures = <PictureKind>[
    PictureKind.apple,
    PictureKind.star,
    PictureKind.heart,
  ];

  /// 규칙 찾기에서 돌려 쓰는 도형
  static const List<PictureKind> patternShapes = <PictureKind>[
    PictureKind.circle,
    PictureKind.triangle,
    PictureKind.square,
    PictureKind.star,
    PictureKind.heart,
  ];

  /// 수 세기 · 비교 · 더하기에서 돌려 쓰는 사물
  static const List<PictureKind> arithmeticPictures = <PictureKind>[
    PictureKind.apple,
    PictureKind.heart,
    PictureKind.star,
  ];

  /// 손으로 고른 문제 + 만들어 낸 문제 (수 세기)
  static final List<CountingActivity> countingPool = List<CountingActivity>.unmodifiable(
    <CountingActivity>[...QuizData.counting, ..._countingExtras()],
  );

  /// 손으로 고른 문제 + 만들어 낸 문제 (많고 적음)
  static final List<CompareActivity> comparePool = List<CompareActivity>.unmodifiable(
    <CompareActivity>[...QuizData.compare, ..._compareExtras()],
  );

  /// 손으로 고른 문제 + 만들어 낸 문제 (규칙 찾기)
  static final List<PatternActivity> patternPool = List<PatternActivity>.unmodifiable(
    <PatternActivity>[...QuizData.patterns, ..._patternExtras()],
  );

  /// 손으로 고른 문제 + 만들어 낸 문제 (가르기·모으기)
  static final List<ArithmeticActivity> arithmeticPool =
      List<ArithmeticActivity>.unmodifiable(
    <ArithmeticActivity>[...QuizData.arithmetic, ..._arithmeticExtras()],
  );

  /// 손으로 고른 문제 + 만들어 낸 문제 (소리 퀴즈)
  static final List<SoundQuizItem> soundPool = List<SoundQuizItem>.unmodifiable(
    <SoundQuizItem>[...QuizData.soundQuiz, ..._soundExtras()],
  );

  /// 풀에서 이번 판에 낼 문제를 [size] 개 뽑는다. (매번 다른 문제 · 다른 순서)
  static List<T> deck<T>(List<T> pool, {required int size, math.Random? random}) {
    final shuffled = List<T>.of(pool)..shuffle(random ?? math.Random());
    final count = size <= 0 || size > shuffled.length ? shuffled.length : size;
    return List<T>.unmodifiable(shuffled.take(count));
  }

  // --------------------------------------------------------------- 문제 만들기

  static List<CountingActivity> _countingExtras() {
    final result = <CountingActivity>[];
    for (var count = 1; count <= 10; count++) {
      for (var i = 0; i < countingPictures.length; i++) {
        final picture = countingPictures[i];
        result.add(
          CountingActivity(
            id: 'ct_v_${count}_${picture.name}',
            count: count,
            picture: picture,
            choices: _numberChoices(count, min: 1),
          ),
        );
      }
    }
    return result;
  }

  static List<CompareActivity> _compareExtras() {
    final result = <CompareActivity>[];
    var index = 0;
    for (var left = 1; left <= 10; left++) {
      for (var right = 1; right <= 10; right++) {
        final diff = (left - right).abs();
        // 눈으로 셀 수 있게 차이가 1~4 인 짝만 쓴다.
        if (diff < 1 || diff > 4) continue;
        result.add(
          CompareActivity(
            id: 'cp_v_${left}_$right',
            left: left,
            right: right,
            picture: arithmeticPictures[index++ % arithmeticPictures.length],
          ),
        );
      }
    }
    return result;
  }

  static List<PatternActivity> _patternExtras() {
    final result = <PatternActivity>[];
    for (final a in patternShapes) {
      for (final b in patternShapes) {
        if (a == b) continue;
        // AB AB ? → A
        result.add(
          PatternActivity(
            id: 'pt_v_ab_${a.name}_${b.name}',
            sequence: <PictureKind?>[a, b, a, b, null],
            answer: a,
            choices: _shapeChoices(a, b),
          ),
        );
        // AAB AAB ? → B
        result.add(
          PatternActivity(
            id: 'pt_v_aab_${a.name}_${b.name}',
            sequence: <PictureKind?>[a, a, b, a, a, null],
            answer: b,
            choices: _shapeChoices(b, a),
          ),
        );
        // ABB ABB ? → B
        result.add(
          PatternActivity(
            id: 'pt_v_abb_${a.name}_${b.name}',
            sequence: <PictureKind?>[a, b, b, a, b, null],
            answer: b,
            choices: _shapeChoices(b, a),
          ),
        );
      }
    }
    return result;
  }

  static List<ArithmeticActivity> _arithmeticExtras() {
    final result = <ArithmeticActivity>[];
    var index = 0;
    for (var a = 1; a <= 5; a++) {
      for (var b = 1; b <= 5; b++) {
        if (a + b > 10) continue;
        result.add(
          ArithmeticActivity(
            id: 'ar_v_p_${a}_$b',
            a: a,
            b: b,
            addition: true,
            picture: arithmeticPictures[index++ % arithmeticPictures.length],
            choices: _numberChoices(a + b),
          ),
        );
      }
    }
    for (var a = 2; a <= 10; a++) {
      for (var b = 1; b <= 4; b++) {
        if (a - b < 0) continue;
        result.add(
          ArithmeticActivity(
            id: 'ar_v_m_${a}_$b',
            a: a,
            b: b,
            addition: false,
            picture: arithmeticPictures[index++ % arithmeticPictures.length],
            choices: _numberChoices(a - b),
          ),
        );
      }
    }
    return result;
  }

  static List<SoundQuizItem> _soundExtras() {
    final result = <SoundQuizItem>[];
    for (final group in <List<GlyphDefinition>>[
      GlyphData.consonants,
      GlyphData.vowels,
    ]) {
      for (var i = 0; i < group.length; i++) {
        final answer = group[i];
        final options = <QuizOption>[
          QuizOption(id: answer.id, label: answer.symbol),
        ];
        for (var step = 1; step <= 3; step++) {
          final other = group[(i + step) % group.length];
          options.add(QuizOption(id: other.id, label: other.symbol));
        }
        result.add(
          SoundQuizItem(
            id: 'sq_v_${answer.id}',
            answerId: answer.id,
            spokenText: answer.speakAs ?? answer.name,
            language: answer.language,
            options: options,
          ),
        );
      }
    }
    return result;
  }

  // ------------------------------------------------------------------ 보기 만들기

  /// 정답과 가까운 숫자 네 개 (정답 포함, 서로 다름)
  ///
  /// [min] 은 보기에 나올 수 있는 가장 작은 수 — 수 세기에서는 0개를 보기로
  /// 내지 않도록 1로 둔다.
  static List<int> _numberChoices(int answer, {int min = 0}) {
    final values = <int>[answer];
    for (final delta in <int>[1, -1, 2, -2, 3, -3, 4, -4]) {
      if (values.length >= 4) break;
      final candidate = answer + delta;
      if (candidate < min || candidate > 10) continue;
      if (values.contains(candidate)) continue;
      values.add(candidate);
    }
    return values;
  }

  /// 정답·다른 모양·제3의 모양 세 개 (규칙 찾기 보기)
  static List<PictureKind> _shapeChoices(PictureKind answer, PictureKind other) {
    final third = patternShapes.firstWhere(
      (shape) => shape != answer && shape != other,
    );
    return <PictureKind>[answer, other, third];
  }
}
