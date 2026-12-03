/// 국어·영어·수학 세 과목과 과목별 세부 메뉴.
///
/// 화면은 이 목록만 보고 메뉴를 그리므로, 새 활동을 넣을 때는
/// `LearningMode` 를 하나 더하고 해당 종류의 화면만 붙이면 된다.
library;

/// 상단 과목 탭.
enum Subject {
  korean('국어', '가'),
  english('영어', 'A'),
  math('수학', '123');

  const Subject(this.label, this.badge);

  final String label;

  /// 과목 탭 앞에 붙는 글자 배지 (가 · A · 123)
  final String badge;
}

/// 세부 메뉴가 어떤 화면을 여는지.
enum ModeKind {
  /// 글자 획순 따라쓰기 판 (자음·모음·가나다·숫자·알파벳·도형)
  glyph,

  /// 자음과 모음을 골라 글자를 만드는 활동
  assembly,

  /// 그림 카드의 낱말을 읽고 따라 쓰는 활동 (국어·영어 단어)
  word,

  /// 들려주는 소리를 듣고 맞히는 퀴즈
  soundQuiz,

  /// 사물 개수 세기
  counting,

  /// 어느 쪽이 더 많은지 비교
  comparing,

  /// 규칙 찾기
  pattern,

  /// 가르기·모으기 (덧셈·뺄셈)
  arithmetic,
}

/// 과목별 세부 메뉴 한 칸.
class LearningMode {
  const LearningMode({
    required this.id,
    required this.subject,
    required this.label,
    required this.shortLabel,
    required this.badge,
    required this.kind,
    required this.description,
  });

  final String id;
  final Subject subject;

  /// 넓은 화면에 쓰는 온전한 이름 (예: 한글 자음)
  final String label;

  /// 좁은 화면·패널에 쓰는 짧은 이름 (예: 자음)
  final String shortLabel;

  /// 메뉴 앞에 그릴 글자 배지 (ㄱ, ㅏ, 123, 1·2·3 …)
  final String badge;

  final ModeKind kind;

  /// 오른쪽 안내 패널에 보여 줄 한 줄 설명
  final String description;
}

/// 앱에 들어 있는 모든 세부 메뉴.
class LearningModes {
  LearningModes._();

  static const LearningMode consonant = LearningMode(
    id: 'k_consonant',
    subject: Subject.korean,
    label: '한글 자음',
    shortLabel: '자음',
    badge: 'ㄱ',
    kind: ModeKind.glyph,
    description: 'ㄱ부터 ㅎ까지 14자, 획순대로 따라 써요.',
  );

  static const LearningMode vowel = LearningMode(
    id: 'k_vowel',
    subject: Subject.korean,
    label: '한글 모음',
    shortLabel: '모음',
    badge: 'ㅏ',
    kind: ModeKind.glyph,
    description: 'ㅏ부터 ㅣ까지 기본 모음 10자예요.',
  );

  static const LearningMode syllable = LearningMode(
    id: 'k_syllable',
    subject: Subject.korean,
    label: '가나다',
    shortLabel: '가나다',
    badge: '가',
    kind: ModeKind.glyph,
    description: '자음에 ㅏ를 붙여 가·나·다 14자를 써요.',
  );

  static const LearningMode assembly = LearningMode(
    id: 'k_assembly',
    subject: Subject.korean,
    label: '자모 조립',
    shortLabel: '조립',
    badge: 'ㄱ+ㅏ',
    kind: ModeKind.assembly,
    description: '자음과 모음을 골라 글자를 만들고 소리 내어 읽어요.',
  );

  static const LearningMode word = LearningMode(
    id: 'k_word',
    subject: Subject.korean,
    label: '단어 익히기',
    shortLabel: '단어',
    badge: '낱말',
    kind: ModeKind.word,
    description: '사과·공룡 같은 낱말을 그림으로 보고 따라 써요.',
  );

  static const LearningMode soundQuiz = LearningMode(
    id: 'k_sound_quiz',
    subject: Subject.korean,
    label: '소리 퀴즈',
    shortLabel: '퀴즈',
    badge: '?',
    kind: ModeKind.soundQuiz,
    description: '들려주는 글자·낱말을 보고 카드에서 찾아요.',
  );

  static const LearningMode alphabet = LearningMode(
    id: 'e_alphabet',
    subject: Subject.english,
    label: '알파벳 A~Z',
    shortLabel: '알파벳',
    badge: 'A',
    kind: ModeKind.glyph,
    description: '대문자 A부터 Z까지 26자, 획순대로 따라 써요.',
  );

  static const LearningMode englishWord = LearningMode(
    id: 'e_word',
    subject: Subject.english,
    label: '기초 단어',
    shortLabel: '단어',
    badge: 'Cat',
    kind: ModeKind.word,
    description: 'Apple·Ball·Cat 여섯 낱말을 그림과 함께 익혀요.',
  );

  static const LearningMode number = LearningMode(
    id: 'm_number',
    subject: Subject.math,
    label: '숫자 1~99',
    shortLabel: '숫자',
    badge: '123',
    kind: ModeKind.glyph,
    description: '1부터 99까지 열 개씩 묶어서 따라 써요.',
  );

  static const LearningMode counting = LearningMode(
    id: 'm_counting',
    subject: Subject.math,
    label: '수 세기',
    shortLabel: '세기',
    badge: '1·2·3',
    kind: ModeKind.counting,
    description: '그림이 몇 개인지 세어 보는 놀이예요.',
  );

  static const LearningMode comparing = LearningMode(
    id: 'm_compare',
    subject: Subject.math,
    label: '많고 적음',
    shortLabel: '비교',
    badge: '많·적',
    kind: ModeKind.comparing,
    description: '두 묶음 중 어느 쪽이 더 많은지 골라요.',
  );

  static const LearningMode pattern = LearningMode(
    id: 'm_pattern',
    subject: Subject.math,
    label: '규칙 찾기',
    shortLabel: '규칙',
    badge: '●▲●',
    kind: ModeKind.pattern,
    description: '반복되는 모양을 보고 다음에 올 것을 맞혀요.',
  );

  static const LearningMode shape = LearningMode(
    id: 'm_shape',
    subject: Subject.math,
    label: '도형 그리기',
    shortLabel: '도형',
    badge: '○',
    kind: ModeKind.glyph,
    description: '동그라미·세모·네모·별을 획순대로 그려요.',
  );

  static const LearningMode arithmetic = LearningMode(
    id: 'm_arithmetic',
    subject: Subject.math,
    label: '가르기·모으기',
    shortLabel: '더하기',
    badge: '2+3',
    kind: ModeKind.arithmetic,
    description: '10까지 더하고 빼며 모으기와 가르기를 익혀요.',
  );

  static const List<LearningMode> all = <LearningMode>[
    consonant,
    vowel,
    syllable,
    assembly,
    word,
    soundQuiz,
    alphabet,
    englishWord,
    number,
    counting,
    comparing,
    pattern,
    shape,
    arithmetic,
  ];

  static List<LearningMode> of(Subject subject) =>
      all.where((mode) => mode.subject == subject).toList(growable: false);

  static LearningMode firstOf(Subject subject) =>
      all.firstWhere((mode) => mode.subject == subject);
}
