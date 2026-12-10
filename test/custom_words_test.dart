import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/services/custom_words.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';

void main() {
  group('CustomWord', () {
    test('JSON 왕복과 같은 단어 열쇠', () {
      final epoch = DateTime(2026, 12, 10, 9);
      final word = CustomWord(text: '지우', createdAt: epoch);
      final restored = CustomWord.fromJson(word.toJson())!;
      expect(restored.text, '지우');
      expect(restored.createdAt, word.createdAt);
      expect(restored.progressId, 'custom_지우');
      expect(
        CustomWord(text: 'ABC', createdAt: epoch).key,
        CustomWord(text: 'abc', createdAt: epoch).key,
        reason: '공백·대소문자가 달라도 같은 단어로 본다',
      );
      expect(
        CustomWord(text: '할 머니', createdAt: epoch).key,
        CustomWord(text: '할머니', createdAt: epoch).key,
      );
    });

    test('빈 글자는 읽지 않는다', () {
      expect(CustomWord.fromJson(<String, dynamic>{'text': '   '}), isNull);
      expect(CustomWord.fromJson('이건 단어가 아님'), isNull);
    });

    test('목록을 읽을 때 같은 단어는 하나만 남는다', () {
      final words = CustomWord.listFromJson(<Object>[
        <String, dynamic>{
          'text': '지우',
          'createdAt': '2026-12-10T09:00:00.000',
        },
        <String, dynamic>{
          'text': '지 우',
          'createdAt': '2026-12-10T10:00:00.000',
        },
      ]);
      expect(words, hasLength(1));
    });
  });

  group('CustomWordManager', () {
    test('저장하면 기기에 남고 다시 열어도 그대로다', () async {
      final store = MemoryProgressStore();
      final manager = CustomWordManager(store: store);
      await manager.load();
      expect(manager.words, isEmpty);

      expect(await manager.add('지우'), isNull);
      expect(await manager.add('할머니'), isNull);
      expect(manager.words.map((word) => word.text).toList(), <String>['지우', '할머니']);

      final reopened = CustomWordManager(store: store);
      await reopened.load();
      expect(
        reopened.words.map((word) => word.text).toList(),
        <String>['지우', '할머니'],
      );
    });

    test('이미 있는 단어는 두 번 저장하지 않는다', () async {
      final manager = CustomWordManager(store: MemoryProgressStore());
      await manager.load();
      await manager.add('지우');
      expect(await manager.add('지우'), '이미 내 단어에 있어요');
      expect(await manager.add('지 우'), '이미 내 단어에 있어요');
      await manager.add('ABC');
      expect(await manager.add('abc'), '이미 내 단어에 있어요');
      expect(manager.words, hasLength(2));
    });

    test('빈 글자·지원하지 않는 글자는 저장하지 않는다', () async {
      final manager = CustomWordManager(store: MemoryProgressStore());
      await manager.load();
      expect(await manager.add('   '), '저장할 글자를 먼저 적어 주세요');
      expect(await manager.add('!?★'), '한글·영어·숫자만 저장할 수 있어요');
      expect(manager.words, isEmpty);
    });

    test('너무 긴 단어는 저장하지 않는다', () async {
      final manager = CustomWordManager(store: MemoryProgressStore());
      await manager.load();
      final long = '가' * (CustomWordManager.maxLength + 1);
      expect(
        await manager.add(long),
        '내 단어는 ${CustomWordManager.maxLength}글자까지 저장할 수 있어요',
      );
    });

    test('정한 개수까지만 저장한다', () async {
      final manager = CustomWordManager(store: MemoryProgressStore());
      await manager.load();
      for (var i = 0; i < CustomWordManager.maxWords; i++) {
        expect(await manager.add('낱말$i'), isNull);
      }
      expect(await manager.add('하나더'), '내 단어는 ${CustomWordManager.maxWords}개까지 저장할 수 있어요');
      expect(manager.words, hasLength(CustomWordManager.maxWords));
    });

    test('지우면 목록과 기기 저장에서 함께 사라진다', () async {
      final store = MemoryProgressStore();
      final manager = CustomWordManager(store: store);
      await manager.load();
      await manager.add('지우');
      await manager.add('할머니');
      await manager.remove('지우');
      expect(manager.words.map((word) => word.text).toList(), <String>['할머니']);

      final reopened = CustomWordManager(store: store);
      await reopened.load();
      expect(reopened.words.map((word) => word.text).toList(), <String>['할머니']);
    });

    test('클라우드 목록을 합치면 잃는 단어가 없다', () async {
      final manager = CustomWordManager(store: MemoryProgressStore());
      await manager.load();
      await manager.add('지우');
      await manager.applyRemoteWords(<CustomWord>[
        CustomWord(text: '할머니', createdAt: DateTime(2026, 12, 9)),
        CustomWord(text: '지우', createdAt: DateTime(2026, 12, 1)),
      ]);
      expect(
        manager.words.map((word) => word.text).toSet(),
        <String>{'할머니', '지우'},
      );
      expect(
        manager.words.length,
        2,
        reason: '같은 단어(지우)는 하나만 남는다',
      );
      expect(
        manager.words.map((word) => word.text).toList(),
        <String>['지우', '할머니'],
        reason: '만든 시각은 이른 쪽(12-01)을 남기고 그 순서로 놓인다',
      );
    });

    test('깨진 저장값이 있어도 빈 목록으로 시작한다', () async {
      final manager = CustomWordManager(store: MemoryProgressStore('이건 JSON 아님'));
      await manager.load();
      expect(manager.words, isEmpty);
      expect(manager.isLoaded, isTrue);
    });
  });
}
