import '../models/learning.dart';
import '../services/custom_words.dart';
import '../widgets/pictures.dart';
import 'practice_input.dart';

/// 따라 쓰며 익히는 낱말 한 개.
class WordItem {
  const WordItem({
    required this.id,
    required this.display,
    required this.speak,
    required this.language,
    required this.picture,
    required this.tip,
  });

  final String id;

  /// 화면에 보여 줄 낱말 (사과 / Apple)
  final String display;

  /// 소리 내어 읽을 말
  final String speak;

  /// 읽어 줄 말의 언어 (ko-KR / en-US)
  final String language;

  final PictureKind picture;

  /// 낱말에 대한 짧은 설명
  final String tip;

  bool get isEnglish => language == 'en-US';
}

/// 국어·영어 낱말 목록.
class WordData {
  WordData._();

  static const List<WordItem> korean = <WordItem>[
    WordItem(
      id: 'w_apple',
      display: '사과',
      speak: '사과',
      language: 'ko-KR',
      picture: PictureKind.apple,
      tip: '사과는 ㅅ + ㅏ, ㄱ + ㅘ 로 만든 낱말이에요. 빨갛고 동그란 과일!',
    ),
    WordItem(
      id: 'w_dino',
      display: '공룡',
      speak: '공룡',
      language: 'ko-KR',
      picture: PictureKind.dinosaur,
      tip: '공룡은 아주 먼 옛날에 살던 커다란 동물이에요.',
    ),
    WordItem(
      id: 'w_car',
      display: '자동차',
      speak: '자동차',
      language: 'ko-KR',
      picture: PictureKind.car,
      tip: '자동차는 바퀴 네 개로 길을 달려요. 부릉부릉!',
    ),
    WordItem(
      id: 'w_star',
      display: '별',
      speak: '별',
      language: 'ko-KR',
      picture: PictureKind.star,
      tip: '별은 밤하늘에서 반짝반짝 빛나요.',
    ),
    WordItem(
      id: 'w_moon',
      display: '달',
      speak: '달',
      language: 'ko-KR',
      picture: PictureKind.moon,
      tip: '달은 밤에 둥글게 또는 초승달로 보여요.',
    ),
    WordItem(
      id: 'w_sea',
      display: '바다',
      speak: '바다',
      language: 'ko-KR',
      picture: PictureKind.sea,
      tip: '바다는 파도가 출렁출렁, 물이 아주 많아요.',
    ),
    WordItem(
      id: 'w_milk',
      display: '우유',
      speak: '우유',
      language: 'ko-KR',
      picture: PictureKind.milk,
      tip: '우유는 하얗고 고소해요. 마시면 키가 쑥쑥!',
    ),
    WordItem(
      id: 'w_cat',
      display: '고양이',
      speak: '고양이',
      language: 'ko-KR',
      picture: PictureKind.cat,
      tip: '고양이는 야옹 하고 울어요. 수염이 길어요.',
    ),
  ];

  static const List<WordItem> english = <WordItem>[
    WordItem(
      id: 'ew_apple',
      display: 'Apple',
      speak: 'Apple',
      language: 'en-US',
      picture: PictureKind.apple,
      tip: 'Apple 은 사과예요. A-P-P-L-E 다섯 글자!',
    ),
    WordItem(
      id: 'ew_ball',
      display: 'Ball',
      speak: 'Ball',
      language: 'en-US',
      picture: PictureKind.ball,
      tip: 'Ball 은 공이에요. B-A-L-L 네 글자!',
    ),
    WordItem(
      id: 'ew_cat',
      display: 'Cat',
      speak: 'Cat',
      language: 'en-US',
      picture: PictureKind.cat,
      tip: 'Cat 은 고양이예요. C-A-T 세 글자!',
    ),
    WordItem(
      id: 'ew_dog',
      display: 'Dog',
      speak: 'Dog',
      language: 'en-US',
      picture: PictureKind.dog,
      tip: 'Dog 은 강아지예요. D-O-G 세 글자!',
    ),
    WordItem(
      id: 'ew_star',
      display: 'Star',
      speak: 'Star',
      language: 'en-US',
      picture: PictureKind.star,
      tip: 'Star 는 별이에요. S-T-A-R 네 글자!',
    ),
    WordItem(
      id: 'ew_car',
      display: 'Car',
      speak: 'Car',
      language: 'en-US',
      picture: PictureKind.car,
      tip: 'Car 는 자동차예요. C-A-R 세 글자!',
    ),
  ];

  static List<WordItem> of(Subject subject) =>
      subject == Subject.english ? english : korean;

  /// 부모가 저장한 내 단어를 낱말 놀이에서도 쓸 수 있게 바꾼다.
  /// (그림이 없으므로 공책 그림을 쓰고, 별은 단어마다 따로 쌓인다)
  static WordItem customWord(CustomWord word) {
    final english = PracticeInput.languageOf(word.text) == 'en-US';
    return WordItem(
      id: word.progressId,
      display: word.text,
      speak: word.text,
      language: english ? 'en-US' : 'ko-KR',
      picture: PictureKind.custom,
      tip: '내가 저장한 단어예요. 연습장에서도 같이 써 볼 수 있어요.',
    );
  }
}
