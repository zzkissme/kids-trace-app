import 'dart:math' as math;

import '../widgets/pictures.dart';

/// 소리 퀴즈의 보기 카드 하나.
class QuizOption {
  const QuizOption({
    required this.id,
    required this.label,
    this.picture,
  });

  final String id;

  /// 카드에 쓸 글자 (ㄱ, ㅏ, 가, 사과 …)
  final String label;

  /// 그림 카드면 그림. 없으면 글자 카드.
  final PictureKind? picture;
}

/// 들려주는 소리를 듣고 보기에서 고르는 문제.
class SoundQuizItem {
  const SoundQuizItem({
    required this.id,
    required this.answerId,
    required this.spokenText,
    this.language = 'ko-KR',
    required this.options,
  });

  final String id;

  /// 정답 보기의 [QuizOption.id]
  final String answerId;

  /// 소리 내어 읽어 줄 말
  final String spokenText;

  final String language;

  final List<QuizOption> options;
}

/// 그림이 몇 개인지 세는 문제.
class CountingActivity {
  const CountingActivity({
    required this.id,
    required this.count,
    required this.picture,
    required this.choices,
  });

  final String id;
  final int count;
  final PictureKind picture;

  /// 보기 숫자 네 개 (하나가 정답)
  final List<int> choices;
}

/// 두 묶음 중 어느 쪽이 더 많은지 고르는 문제.
class CompareActivity {
  const CompareActivity({
    required this.id,
    required this.left,
    required this.right,
    required this.picture,
  });

  final String id;
  final int left;
  final int right;
  final PictureKind picture;

  /// 더 많은 쪽 (true = 왼쪽, false = 오른쪽)
  bool get leftIsMore => left > right;
}

/// 반복되는 규칙에서 빈칸에 올 모양을 고르는 문제.
class PatternActivity {
  const PatternActivity({
    required this.id,
    required this.sequence,
    required this.answer,
    required this.choices,
  });

  final String id;

  /// 규칙대로 늘어선 모양. `null` 자리가 빈칸이다.
  final List<PictureKind?> sequence;

  final PictureKind answer;
  final List<PictureKind> choices;
}

/// 그림을 보며 더하고 빼는 문제.
class ArithmeticActivity {
  const ArithmeticActivity({
    required this.id,
    required this.a,
    required this.b,
    required this.addition,
    required this.picture,
    required this.choices,
  });

  final String id;
  final int a;
  final int b;
  final bool addition;
  final PictureKind picture;
  final List<int> choices;

  int get answer => addition ? a + b : a - b;
}

/// 수학·국어 놀이 문제 모음.
///
/// 문제는 모두 미리 정해 둔 목록이라 아이가 같은 순서로 다시 만나도
/// 결과가 달라지지 않는다. 보기 순서만 정해진 규칙으로 섞는다.
class QuizData {
  QuizData._();

  static const List<SoundQuizItem> soundQuiz = <SoundQuizItem>[
    SoundQuizItem(
      id: 'sq_giyeok',
      answerId: 'c_giyeok',
      spokenText: '기역',
      options: <QuizOption>[
        QuizOption(id: 'c_giyeok', label: 'ㄱ'),
        QuizOption(id: 'c_nieun', label: 'ㄴ'),
        QuizOption(id: 'c_mieum', label: 'ㅁ'),
        QuizOption(id: 'c_ieung', label: 'ㅇ'),
      ],
    ),
    SoundQuizItem(
      id: 'sq_a',
      answerId: 'v_a',
      spokenText: '아',
      options: <QuizOption>[
        QuizOption(id: 'v_a', label: 'ㅏ'),
        QuizOption(id: 'v_eo', label: 'ㅓ'),
        QuizOption(id: 'v_o', label: 'ㅗ'),
        QuizOption(id: 'v_u', label: 'ㅜ'),
      ],
    ),
    SoundQuizItem(
      id: 'sq_ga',
      answerId: 's_ga',
      spokenText: '가',
      options: <QuizOption>[
        QuizOption(id: 's_ga', label: '가'),
        QuizOption(id: 's_na', label: '나'),
        QuizOption(id: 's_da', label: '다'),
        QuizOption(id: 's_ha', label: '하'),
      ],
    ),
    SoundQuizItem(
      id: 'sq_sa',
      answerId: 's_sa',
      spokenText: '사',
      options: <QuizOption>[
        QuizOption(id: 's_sa', label: '사'),
        QuizOption(id: 's_ja', label: '자'),
        QuizOption(id: 's_cha', label: '차'),
        QuizOption(id: 's_ka', label: '카'),
      ],
    ),
    SoundQuizItem(
      id: 'sq_apple',
      answerId: 'w_apple',
      spokenText: '사과',
      options: <QuizOption>[
        QuizOption(id: 'w_apple', label: '사과', picture: PictureKind.apple),
        QuizOption(id: 'w_car', label: '자동차', picture: PictureKind.car),
        QuizOption(id: 'w_cat', label: '고양이', picture: PictureKind.cat),
        QuizOption(id: 'w_star', label: '별', picture: PictureKind.star),
      ],
    ),
    SoundQuizItem(
      id: 'sq_dino',
      answerId: 'w_dino',
      spokenText: '공룡',
      options: <QuizOption>[
        QuizOption(id: 'w_dino', label: '공룡', picture: PictureKind.dinosaur),
        QuizOption(id: 'w_cat', label: '고양이', picture: PictureKind.cat),
        QuizOption(id: 'w_milk', label: '우유', picture: PictureKind.milk),
        QuizOption(id: 'w_car', label: '자동차', picture: PictureKind.car),
      ],
    ),
    SoundQuizItem(
      id: 'sq_milk',
      answerId: 'w_milk',
      spokenText: '우유',
      options: <QuizOption>[
        QuizOption(id: 'w_milk', label: '우유', picture: PictureKind.milk),
        QuizOption(id: 'w_apple', label: '사과', picture: PictureKind.apple),
        QuizOption(id: 'w_sea', label: '바다', picture: PictureKind.sea),
        QuizOption(id: 'w_moon', label: '달', picture: PictureKind.moon),
      ],
    ),
    SoundQuizItem(
      id: 'sq_star',
      answerId: 'w_star',
      spokenText: '별',
      options: <QuizOption>[
        QuizOption(id: 'w_star', label: '별', picture: PictureKind.star),
        QuizOption(id: 'w_moon', label: '달', picture: PictureKind.moon),
        QuizOption(id: 'w_sea', label: '바다', picture: PictureKind.sea),
        QuizOption(id: 'w_car', label: '자동차', picture: PictureKind.car),
      ],
    ),
    SoundQuizItem(
      id: 'sq_cat',
      answerId: 'w_cat',
      spokenText: '고양이',
      options: <QuizOption>[
        QuizOption(id: 'w_cat', label: '고양이', picture: PictureKind.cat),
        QuizOption(id: 'w_dino', label: '공룡', picture: PictureKind.dinosaur),
        QuizOption(id: 'w_milk', label: '우유', picture: PictureKind.milk),
        QuizOption(id: 'w_moon', label: '달', picture: PictureKind.moon),
      ],
    ),
    SoundQuizItem(
      id: 'sq_sea',
      answerId: 'w_sea',
      spokenText: '바다',
      options: <QuizOption>[
        QuizOption(id: 'w_sea', label: '바다', picture: PictureKind.sea),
        QuizOption(id: 'w_moon', label: '달', picture: PictureKind.moon),
        QuizOption(id: 'w_apple', label: '사과', picture: PictureKind.apple),
        QuizOption(id: 'w_star', label: '별', picture: PictureKind.star),
      ],
    ),
  ];

  static const List<CountingActivity> counting = <CountingActivity>[
    CountingActivity(
      id: 'ct_3',
      count: 3,
      picture: PictureKind.star,
      choices: <int>[3, 2, 4, 5],
    ),
    CountingActivity(
      id: 'ct_5',
      count: 5,
      picture: PictureKind.apple,
      choices: <int>[4, 5, 6, 3],
    ),
    CountingActivity(
      id: 'ct_2',
      count: 2,
      picture: PictureKind.heart,
      choices: <int>[2, 3, 1, 4],
    ),
    CountingActivity(
      id: 'ct_7',
      count: 7,
      picture: PictureKind.star,
      choices: <int>[6, 8, 7, 5],
    ),
    CountingActivity(
      id: 'ct_4',
      count: 4,
      picture: PictureKind.apple,
      choices: <int>[3, 4, 5, 2],
    ),
    CountingActivity(
      id: 'ct_9',
      count: 9,
      picture: PictureKind.heart,
      choices: <int>[8, 9, 10, 7],
    ),
    CountingActivity(
      id: 'ct_6',
      count: 6,
      picture: PictureKind.star,
      choices: <int>[5, 6, 7, 8],
    ),
    CountingActivity(
      id: 'ct_8',
      count: 8,
      picture: PictureKind.apple,
      choices: <int>[7, 9, 8, 6],
    ),
  ];

  static const List<CompareActivity> compare = <CompareActivity>[
    CompareActivity(
      id: 'cp_3_5',
      left: 3,
      right: 5,
      picture: PictureKind.star,
    ),
    CompareActivity(
      id: 'cp_7_4',
      left: 7,
      right: 4,
      picture: PictureKind.apple,
    ),
    CompareActivity(
      id: 'cp_2_6',
      left: 2,
      right: 6,
      picture: PictureKind.heart,
    ),
    CompareActivity(
      id: 'cp_8_3',
      left: 8,
      right: 3,
      picture: PictureKind.apple,
    ),
    CompareActivity(
      id: 'cp_5_9',
      left: 5,
      right: 9,
      picture: PictureKind.star,
    ),
    CompareActivity(
      id: 'cp_6_2',
      left: 6,
      right: 2,
      picture: PictureKind.heart,
    ),
  ];

  static const List<PatternActivity> patterns = <PatternActivity>[
    PatternActivity(
      id: 'pt_ab_1',
      sequence: <PictureKind?>[
        PictureKind.circle,
        PictureKind.triangle,
        PictureKind.circle,
        PictureKind.triangle,
        null,
      ],
      answer: PictureKind.circle,
      choices: <PictureKind>[
        PictureKind.circle,
        PictureKind.triangle,
        PictureKind.square,
      ],
    ),
    PatternActivity(
      id: 'pt_ab_2',
      sequence: <PictureKind?>[
        PictureKind.star,
        PictureKind.heart,
        PictureKind.star,
        PictureKind.heart,
        PictureKind.star,
        null,
      ],
      answer: PictureKind.heart,
      choices: <PictureKind>[
        PictureKind.heart,
        PictureKind.star,
        PictureKind.circle,
      ],
    ),
    PatternActivity(
      id: 'pt_aab',
      sequence: <PictureKind?>[
        PictureKind.circle,
        PictureKind.circle,
        PictureKind.triangle,
        PictureKind.circle,
        PictureKind.circle,
        null,
      ],
      answer: PictureKind.triangle,
      choices: <PictureKind>[
        PictureKind.triangle,
        PictureKind.circle,
        PictureKind.star,
      ],
    ),
    PatternActivity(
      id: 'pt_abc',
      sequence: <PictureKind?>[
        PictureKind.square,
        PictureKind.circle,
        PictureKind.triangle,
        PictureKind.square,
        PictureKind.circle,
        null,
      ],
      answer: PictureKind.triangle,
      choices: <PictureKind>[
        PictureKind.triangle,
        PictureKind.square,
        PictureKind.heart,
      ],
    ),
    PatternActivity(
      id: 'pt_ab_3',
      sequence: <PictureKind?>[
        PictureKind.heart,
        PictureKind.square,
        PictureKind.heart,
        PictureKind.square,
        null,
      ],
      answer: PictureKind.heart,
      choices: <PictureKind>[
        PictureKind.heart,
        PictureKind.square,
        PictureKind.triangle,
      ],
    ),
    PatternActivity(
      id: 'pt_abb',
      sequence: <PictureKind?>[
        PictureKind.triangle,
        PictureKind.star,
        PictureKind.star,
        PictureKind.triangle,
        PictureKind.star,
        null,
      ],
      answer: PictureKind.star,
      choices: <PictureKind>[
        PictureKind.star,
        PictureKind.triangle,
        PictureKind.circle,
      ],
    ),
  ];

  static const List<ArithmeticActivity> arithmetic = <ArithmeticActivity>[
    ArithmeticActivity(
      id: 'ar_2p3',
      a: 2,
      b: 3,
      addition: true,
      picture: PictureKind.apple,
      choices: <int>[5, 4, 6, 3],
    ),
    ArithmeticActivity(
      id: 'ar_1p4',
      a: 1,
      b: 4,
      addition: true,
      picture: PictureKind.heart,
      choices: <int>[5, 4, 3, 6],
    ),
    ArithmeticActivity(
      id: 'ar_5p2',
      a: 5,
      b: 2,
      addition: true,
      picture: PictureKind.star,
      choices: <int>[7, 6, 8, 5],
    ),
    ArithmeticActivity(
      id: 'ar_3p3',
      a: 3,
      b: 3,
      addition: true,
      picture: PictureKind.apple,
      choices: <int>[6, 5, 7, 4],
    ),
    ArithmeticActivity(
      id: 'ar_5m2',
      a: 5,
      b: 2,
      addition: false,
      picture: PictureKind.star,
      choices: <int>[3, 4, 2, 7],
    ),
    ArithmeticActivity(
      id: 'ar_7m3',
      a: 7,
      b: 3,
      addition: false,
      picture: PictureKind.apple,
      choices: <int>[4, 5, 3, 6],
    ),
    ArithmeticActivity(
      id: 'ar_9m4',
      a: 9,
      b: 4,
      addition: false,
      picture: PictureKind.heart,
      choices: <int>[5, 6, 4, 3],
    ),
    ArithmeticActivity(
      id: 'ar_4p4',
      a: 4,
      b: 4,
      addition: true,
      picture: PictureKind.star,
      choices: <int>[8, 7, 9, 6],
    ),
  ];

  /// 문제 번호로 진도 id 를 만든다. (예: `m_counting_ct_3`)
  static String progressId(String modeId, String activityId) =>
      '${modeId}_$activityId';

  /// 개수를 세는 문제의 보기를 한 번 더 섞어 준다 (정해진 순서).
  static List<int> shuffledChoices(List<int> choices, int seed) =>
      shuffledList(choices, seed);

  /// 목록을 씨앗으로 정해진 대로 섞는다 (같은 씨앗이면 같은 순서).
  static List<T> shuffledList<T>(List<T> source, int seed) {
    final list = List<T>.of(source);
    final random = math.Random(seed);
    for (var i = list.length - 1; i > 0; i--) {
      final j = random.nextInt(i + 1);
      final temp = list[i];
      list[i] = list[j];
      list[j] = temp;
    }
    return list;
  }
}
