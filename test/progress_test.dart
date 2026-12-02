import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/models/child_profile.dart';
import 'package:kids_trace_app/models/tracing_progress.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';

void main() {
  group('ChildProfile', () {
    test('JSON 왕복', () {
      final child = ChildProfile(
        id: 'child_1',
        name: '지우',
        avatar: '🐰',
        createdAt: DateTime(2026, 12, 2, 10, 30),
      );
      final restored = ChildProfile.fromJson(child.toJson());
      expect(restored.id, child.id);
      expect(restored.name, child.name);
      expect(restored.avatar, child.avatar);
      expect(restored.createdAt, child.createdAt);
    });

    test('새 id 는 겹치지 않는다', () {
      final ids = List<String>.generate(200, (_) => ChildProfile.newId());
      expect(ids.toSet().length, ids.length);
    });
  });

  group('TracingProgress', () {
    test('JSON 왕복', () {
      final progress = TracingProgress(
        childId: 'child_1',
        letterId: 'c_giyeok',
        completedStrokes: 1,
        strokeCount: 1,
        starsEarned: 3,
        attempts: 2,
        lastPracticedAt: DateTime(2026, 12, 2, 21),
      );
      final restored = TracingProgress.fromJson(progress.toJson());
      expect(restored.childId, progress.childId);
      expect(restored.letterId, progress.letterId);
      expect(restored.starsEarned, 3);
      expect(restored.attempts, 2);
      expect(restored.lastPracticedAt, progress.lastPracticedAt);
      expect(restored.isCompleted, true);
    });
  });

  group('ProgressManager', () {
    test('처음 열면 기본 아이가 생긴다', () async {
      final manager = ProgressManager(store: MemoryProgressStore());
      await manager.load();
      expect(manager.isLoaded, true);
      expect(manager.children, hasLength(1));
      expect(manager.activeChild.name, '우리 아이');
      expect(manager.totalStars(), 0);
    });

    test('글자를 완성하면 별 3개가 붙고 저장된다', () async {
      final store = MemoryProgressStore();
      final manager = ProgressManager(store: store);
      await manager.load();

      await manager.recordLetterCompleted('c_giyeok', strokeCount: 1);
      expect(manager.starsFor('c_giyeok'), 3);
      expect(manager.totalStars(), 3);
      expect(manager.completedLetters(), 1);
      expect(manager.progressFor('c_giyeok').lastPracticedAt, isNotNull);

      // 다시 열어도 남아 있다
      final reopened = ProgressManager(store: store);
      await reopened.load();
      expect(reopened.starsFor('c_giyeok'), 3);
      expect(reopened.totalStars(), 3);
    });

    test('다시 완성해도 별이 무한히 늘지 않는다', () async {
      final manager = ProgressManager(store: MemoryProgressStore());
      await manager.load();
      await manager.recordLetterCompleted('n_1', strokeCount: 1);
      await manager.recordLetterCompleted('n_1', strokeCount: 1);
      expect(manager.starsFor('n_1'), 3);
      expect(manager.progressFor('n_1').attempts, 2);
    });

    test('연습 시작을 기록하면 시도 횟수가 오른다', () async {
      final manager = ProgressManager(store: MemoryProgressStore());
      await manager.load();
      await manager.recordAttempt('c_nieun', strokeCount: 1);
      await manager.recordAttempt('c_nieun', strokeCount: 1);
      final progress = manager.progressFor('c_nieun');
      expect(progress.attempts, 2);
      expect(progress.strokeCount, 1);
      expect(progress.starsEarned, 0);
      expect(progress.lastPracticedAt, isNotNull);
    });

    test('아이를 추가하면 진도가 아이별로 따로 쌓인다', () async {
      final store = MemoryProgressStore();
      final manager = ProgressManager(store: store);
      await manager.load();
      await manager.recordLetterCompleted('c_giyeok', strokeCount: 1);

      await manager.addChild('둘째', avatar: '🐼');
      expect(manager.children, hasLength(2));
      expect(manager.totalStars(), 0, reason: '새 아이는 진도가 비어 있다');
      await manager.recordLetterCompleted('n_2', strokeCount: 1);
      expect(manager.totalStars(), 3);

      final firstChildId = manager.children.first.id;
      await manager.switchChild(firstChildId);
      expect(manager.starsFor('c_giyeok'), 3);
      expect(manager.starsFor('n_2'), 0);

      final reopened = ProgressManager(store: store);
      await reopened.load();
      expect(reopened.children, hasLength(2));
      expect(reopened.activeChildId, firstChildId);
      expect(reopened.starsFor('c_giyeok'), 3);
      expect(reopened.starsFor('n_2', childId: reopened.children.last.id), 3);
    });

    test('완성한 글자 수를 글자 목록 기준으로 셀 수 있다', () async {
      final manager = ProgressManager(store: MemoryProgressStore());
      await manager.load();
      await manager.recordLetterCompleted('c_giyeok', strokeCount: 1);
      await manager.recordLetterCompleted('n_1', strokeCount: 1);
      expect(
        manager.completedLetters(letterIds: <String>['c_giyeok', 'c_nieun']),
        1,
      );
      expect(manager.completedLetters(), 2);
    });

    test('진도를 지우면 그 아이 것만 사라진다', () async {
      final manager = ProgressManager(store: MemoryProgressStore());
      await manager.load();
      await manager.recordLetterCompleted('c_giyeok', strokeCount: 1);
      await manager.addChild('둘째');
      await manager.recordLetterCompleted('n_1', strokeCount: 1);
      await manager.clearActiveChildProgress();
      expect(manager.totalStars(), 0);
      await manager.switchChild(manager.children.first.id);
      expect(manager.totalStars(), 3);
    });

    test('깨진 저장값이 있어도 새로 시작한다', () async {
      final store = MemoryProgressStore('이건 JSON 이 아님');
      final manager = ProgressManager(store: store);
      await manager.load();
      expect(manager.children, hasLength(1));
      expect(manager.totalStars(), 0);
    });
  });
}
