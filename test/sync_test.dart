import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/services/cloud/cloud_api.dart';
import 'package:kids_trace_app/services/cloud/sync_controller.dart';
import 'package:kids_trace_app/services/cloud/sync_payload.dart';
import 'package:kids_trace_app/services/custom_words.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';

import 'fake_cloud_client.dart';

const Map<String, dynamic> _guestChild = <String, dynamic>{
  'id': 'child_default',
  'name': '우리 아이',
  'avatar': '🐻',
  'createdAt': '2026-12-01T00:00:00.000',
};

Map<String, dynamic> _progressEntry(
  String letterId, {
  int stars = 3,
  int attempts = 1,
  String practicedAt = '2026-12-09T10:00:00.000',
}) =>
    <String, dynamic>{
      'childId': 'child_default',
      'letterId': letterId,
      'completedStrokes': 1,
      'strokeCount': 1,
      'starsEarned': stars,
      'attempts': attempts,
      'lastPracticedAt': practicedAt,
    };

String _payload({
  List<Map<String, dynamic>> progress = const <Map<String, dynamic>>[],
  List<String> words = const <String>[],
}) =>
    jsonEncode(<String, dynamic>{
      'version': 1,
      'progress': <String, dynamic>{
        'version': 1,
        'activeChildId': 'child_default',
        'children': <Map<String, dynamic>>[_guestChild],
        'progress': progress,
      },
      'words': <Map<String, dynamic>>[
        for (var i = 0; i < words.length; i++)
          <String, dynamic>{
            'text': words[i],
            'createdAt': '2026-12-0${i + 1}T09:00:00.000',
          },
      ],
    });

void main() {
  group('진도 합치기', () {
    test('별·시도 횟수는 많은 쪽, 마지막 연습은 늦은 쪽을 남긴다', () {
      final merged = mergeProgressData(
        <String, dynamic>{
          'activeChildId': 'child_default',
          'children': <Map<String, dynamic>>[_guestChild],
          'progress': <Map<String, dynamic>>[
            _progressEntry('c_giyeok', stars: 3, attempts: 2),
            _progressEntry('c_nieun', stars: 0, attempts: 1),
          ],
        },
        <String, dynamic>{
          'activeChildId': 'child_default',
          'children': <Map<String, dynamic>>[_guestChild],
          'progress': <Map<String, dynamic>>[
            _progressEntry(
              'c_giyeok',
              stars: 1,
              attempts: 5,
              practicedAt: '2026-12-10T08:00:00.000',
            ),
            _progressEntry('c_digeut', stars: 3),
          ],
        },
      );
      final list = (merged['progress'] as List).cast<Map<String, dynamic>>();
      final giyeok = list.firstWhere((item) => item['letterId'] == 'c_giyeok');
      expect(giyeok['starsEarned'], 3);
      expect(giyeok['attempts'], 5);
      expect(giyeok['lastPracticedAt'], '2026-12-10T08:00:00.000');
      expect(list.map((item) => item['letterId']).toSet(),
          <String>{'c_giyeok', 'c_nieun', 'c_digeut'});
    });

    test('아이는 id 로 하나가 되고, 아이가 없으면 기본 아이를 남긴다', () {
      final merged = mergeProgressData(
        <String, dynamic>{
          'activeChildId': 'child_default',
          'children': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'child_default',
              'name': '우리 아이',
              'avatar': '🐻',
              'createdAt': '2026-12-01T00:00:00.000',
            },
          ],
        },
        <String, dynamic>{
          'activeChildId': 'child_b',
          'children': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'child_default',
              'name': '지우',
              'avatar': '🐰',
              'createdAt': '2026-12-02T00:00:00.000',
            },
            <String, dynamic>{
              'id': 'child_b',
              'name': '둘째',
              'avatar': '🐼',
              'createdAt': '2026-12-03T00:00:00.000',
            },
          ],
        },
      );
      final children = (merged['children'] as List).cast<Map<String, dynamic>>();
      expect(children, hasLength(2));
      expect(children.first['name'], '지우', reason: '기본 이름이 아닌 쪽을 남긴다');
      expect(merged['activeChildId'], 'child_default');
    });

    test('내 단어는 같은 단어를 하나만 남긴다', () {
      final merged = mergeWords(
        <CustomWord>[
          CustomWord(text: '지우', createdAt: DateTime(2026, 12, 5)),
        ],
        <CustomWord>[
          CustomWord(text: '지 우', createdAt: DateTime(2026, 12, 1)),
          CustomWord(text: '할머니', createdAt: DateTime(2026, 12, 2)),
        ],
      );
      expect(merged, hasLength(2));
      expect(
        merged.first.text,
        '지 우',
        reason: '같은 단어면 만든 시각이 이른 쪽을 남긴다',
      );
      expect(merged.first.createdAt, DateTime(2026, 12, 1));
    });

    test('저장 문자열이 깨졌으면 읽지 않는다', () {
      expect(SyncPayload.decode('이건 JSON 아님'), isNull);
      expect(SyncPayload.decode(null), isNull);
      expect(SyncPayload.decode(''), isNull);
    });
  });

  group('SyncController', () {
    late ProgressManager progress;
    late CustomWordManager words;
    late FakeCloudClient client;
    late SyncController sync;

    setUp(() async {
      progress = ProgressManager(store: MemoryProgressStore());
      await progress.load();
      words = CustomWordManager(store: MemoryProgressStore());
      await words.load();
      client = FakeCloudClient();
      sync = SyncController(progress: progress, words: words, client: client);
    });

    tearDown(() async {
      sync.dispose();
      await client.close();
    });

    test('로그인 전에는 이 기기에만 저장한다', () async {
      await sync.start();
      expect(sync.status, SyncStatus.localOnly);
      expect(sync.isSignedIn, isFalse);
      expect(sync.statusLabel, '이 기기에만 저장 중');
      expect(sync.shortStatusLabel, '기기에 저장');
    });

    test('로그인하면 계정 자료를 내려받아 기기 진도와 합치고 다시 올린다', () async {
      await progress.recordLetterCompleted('n_1', strokeCount: 1);
      await words.add('지우');
      client.saved['uid-parent'] = _payload(
        progress: <Map<String, dynamic>>[_progressEntry('c_giyeok')],
        words: <String>['할머니'],
      );

      await sync.start();
      final error = await sync.signInWithEmail('parent@example.com', 'secret1');
      expect(error, isNull);
      expect(sync.isSignedIn, isTrue);
      expect(sync.status, SyncStatus.synced);
      expect(sync.statusLabel, '클라우드 동기화됨');

      // 계정에 있던 진도와 이 기기의 진도가 모두 남는다.
      expect(progress.starsFor('c_giyeok'), 3);
      expect(progress.starsFor('n_1'), 3);
      expect(
        words.words.map((word) => word.text),
        containsAll(<String>['지우', '할머니']),
      );

      final saved = SyncPayload.decode(client.saved['uid-parent'])!;
      final entries =
          (saved.progress['progress'] as List).cast<Map<String, dynamic>>();
      expect(entries.map((item) => item['letterId']).toSet(),
          <String>{'c_giyeok', 'n_1'});
      expect(saved.words, hasLength(2));
    });

    test('배운 뒤 지금 동기화를 누르면 계정에도 저장된다', () async {
      await sync.start();
      await sync.signInWithEmail('parent@example.com', 'secret1');
      final before = client.saveCount;

      await progress.recordLetterCompleted('c_digeut', strokeCount: 1);
      await sync.syncNow();

      expect(client.saveCount, before + 1);
      final saved = SyncPayload.decode(client.saved['uid-parent'])!;
      final entries =
          (saved.progress['progress'] as List).cast<Map<String, dynamic>>();
      expect(entries.single['letterId'], 'c_digeut');
    });

    test('다른 기기에서 저장한 진도가 들어오면 합친다', () async {
      await sync.start();
      await sync.signInWithEmail('parent@example.com', 'secret1');

      client.emitRemote(_payload(
        progress: <Map<String, dynamic>>[_progressEntry('c_mieum')],
        words: <String>['사랑해'],
      ));
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(progress.starsFor('c_mieum'), 3);
      expect(words.words.map((word) => word.text), contains('사랑해'));
    });

    test('로그아웃해도 이 기기의 진도는 그대로 남는다', () async {
      await progress.recordLetterCompleted('c_giyeok', strokeCount: 1);
      await sync.start();
      await sync.signInWithEmail('parent@example.com', 'secret1');
      await sync.signOut();

      expect(sync.isSignedIn, isFalse);
      expect(sync.status, SyncStatus.localOnly);
      expect(progress.starsFor('c_giyeok'), 3);
    });

    test('이메일 형식과 비밀번호를 먼저 살핀다', () async {
      await sync.start();
      expect(await sync.signInWithEmail('', ''), '이메일을 적어 주세요');
      expect(await sync.signInWithEmail('abc', '123456'), '이메일 주소를 다시 확인해 주세요');
      expect(await sync.signInWithEmail('a@b.co', ''), '비밀번호를 적어 주세요');
      expect(
        await sync.signUpWithEmail('a@b.co', '123'),
        '비밀번호는 6자 이상으로 정해 주세요',
      );
      expect(sync.isSignedIn, isFalse);
    });

    test('비밀번호가 틀리면 그 이유를 그대로 알려 준다', () async {
      client.signInError = const CloudException(
        'wrong-password',
        '이메일 또는 비밀번호가 맞지 않아요.',
      );
      await sync.start();
      final error = await sync.signInWithEmail('parent@example.com', 'wrong');
      expect(error, '이메일 또는 비밀번호가 맞지 않아요.');
      expect(sync.isSignedIn, isFalse);
      expect(sync.message, '이메일 또는 비밀번호가 맞지 않아요.');
    });

    test('클라우드를 열지 못해도 기기 저장으로 계속 쓴다', () async {
      client.failInitialize = true;
      await sync.start();
      expect(sync.status, SyncStatus.failed);
      expect(sync.message, contains('클라우드 연결을 열지 못했어요'));
      expect(progress.isLoaded, isTrue);
    });

    test('클라우드가 없는 환경에서는 로그인할 수 없다고 알려 준다', () async {
      final localOnly = SyncController(progress: progress, words: words);
      addTearDown(localOnly.dispose);
      await localOnly.start();
      expect(localOnly.isCloudAvailable, isFalse);
      expect(localOnly.status, SyncStatus.localOnly);
      expect(
        await localOnly.signInWithGoogle(),
        '이 브라우저에서는 로그인을 쓸 수 없어요',
      );
    });
  });
}
