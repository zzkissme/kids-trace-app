import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kids_trace_app/models/child_profile.dart';
import 'package:kids_trace_app/services/cloud/sync_controller.dart';
import 'package:kids_trace_app/services/cloud/sync_payload.dart';
import 'package:kids_trace_app/services/custom_words.dart';
import 'package:kids_trace_app/services/progress_manager.dart';
import 'package:kids_trace_app/services/progress_store_base.dart';

import 'fake_cloud_client.dart';

/// 시험용 1×1 사진 (data URL 한 줄)
const String _photoA =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP435P6HwAHbgLwCVK09AAAAABJRU5ErkJggg==';
const String _photoB =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGPQ3rb4PwAFGAKEzhvy8gAAAABJRU5ErkJggg==';

ChildProfile _child({
  String id = 'child_a',
  String name = '지우',
  String avatar = '🐰',
  String? photo,
  DateTime? photoAt,
}) =>
    ChildProfile(
      id: id,
      name: name,
      avatar: avatar,
      avatarDataUrl: photo,
      avatarUpdatedAt: photoAt,
      createdAt: DateTime(2026, 12, 1),
    );

Map<String, dynamic> _payload(Map<String, dynamic> child) => <String, dynamic>{
      'version': 1,
      'activeChildId': child['id'],
      'children': <Map<String, dynamic>>[child],
      'progress': <Map<String, dynamic>>[],
    };

Map<String, dynamic> _mergedChild(
  Map<String, dynamic> local,
  Map<String, dynamic> remote,
) {
  final merged = mergeProgressData(_payload(local), _payload(remote));
  return (merged['children'] as List).cast<Map<String, dynamic>>().single;
}

void main() {
  group('아이 프로필 사진', () {
    test('사진을 담았다가 프로필을 그대로 다시 읽는다', () {
      final child = _child(photo: _photoA, photoAt: DateTime(2026, 12, 10, 9));
      final json = child.toJson();

      expect(json['avatarDataUrl'], _photoA);
      expect(json['avatarUpdatedAt'], startsWith('2026-12-10T09:00'));

      final restored = ChildProfile.fromJson(json);
      expect(restored.avatarDataUrl, _photoA);
      expect(restored.avatarUpdatedAt, DateTime(2026, 12, 10, 9));
      expect(restored.hasPhoto, isTrue);
      expect(restored.photoBytes, isNotNull);
      expect(restored.photoBytes!.isNotEmpty, isTrue);
      expect(restored.createdAt, child.createdAt);
    });

    test('사진이 없던 예전 프로필도 그대로 읽는다', () {
      final restored = ChildProfile.fromJson(<String, dynamic>{
        'id': 'child_default',
        'name': '우리 아이',
        'avatar': '🐻',
        'createdAt': '2026-12-01T00:00:00.000',
      });
      expect(restored.avatarDataUrl, isNull);
      expect(restored.avatarUpdatedAt, isNull);
      expect(restored.hasPhoto, isFalse);
      expect(restored.photoBytes, isNull);
      expect(restored.avatar, '🐻');
      expect(restored.toJson().containsKey('avatarDataUrl'), isFalse);
    });

    test('깨진 사진 줄은 사진이 없는 것으로 본다', () {
      final restored = ChildProfile.fromJson(<String, dynamic>{
        'id': 'child_a',
        'name': '지우',
        'avatar': '🐰',
        'avatarDataUrl': 'data:image/jpeg;base64,이건 사진 아님',
        'createdAt': '2026-12-01T00:00:00.000',
      });
      expect(restored.photoBytes, isNull);
      expect(restored.hasPhoto, isFalse);
      expect(restored.avatar, '🐰');
    });

    test('copyWith 로 사진만 지우고 이름은 그대로 둔다', () {
      final child = _child(photo: _photoA, photoAt: DateTime(2026, 12, 10, 9));
      final cleared = child.copyWith(
        avatarDataUrl: null,
        avatarUpdatedAt: DateTime(2026, 12, 10, 10),
      );
      expect(cleared.avatarDataUrl, isNull);
      expect(cleared.hasPhoto, isFalse);
      expect(cleared.name, '지우');
      expect(cleared.createdAt, child.createdAt);

      final renamed = child.copyWith(name: '지우니');
      expect(renamed.avatarDataUrl, _photoA, reason: '사진은 그대로 남는다');
      expect(renamed.name, '지우니');
    });

    test('아이 이름 바꾸기와 사진 넣기는 계정 합치기에서도 남는다', () {
      final local = _child(photo: _photoA, photoAt: DateTime(2026, 12, 10, 9));
      final remote = _child(
        name: '우리 아이',
        photo: _photoB,
        photoAt: DateTime(2026, 12, 10, 11),
      );
      final merged = _mergedChild(local.toJson(), remote.toJson());
      expect(merged['name'], '지우', reason: '기본 이름이 아닌 쪽을 남긴다');
      expect(merged['avatarDataUrl'], _photoB, reason: '나중에 바꾼 사진을 남긴다');
      expect(merged['avatarUpdatedAt'], startsWith('2026-12-10T11:00'));
    });

    test('다른 기기에서 사진을 지우면 지운 쪽이 이긴다', () {
      final local = _child(photo: _photoA, photoAt: DateTime(2026, 12, 10, 9));
      final removed = _child(photoAt: DateTime(2026, 12, 10, 12));
      final merged = _mergedChild(local.toJson(), removed.toJson());
      expect(merged.containsKey('avatarDataUrl'), isFalse);
      expect(merged['avatar'], '🐰');
    });

    test('아직 사진이 없는 기기와 합쳐도 사진이 남는다', () {
      final local = _child(photoAt: DateTime(2026, 12, 1));
      final remote = _child(photo: _photoB, photoAt: DateTime(2026, 12, 10, 11));
      expect(_mergedChild(local.toJson(), remote.toJson())['avatarDataUrl'],
          _photoB);
      expect(_mergedChild(remote.toJson(), local.toJson())['avatarDataUrl'],
          _photoB);
    });

    test('사진이 든 프로필을 한 번 합쳐도 저장 글자가 달라지지 않는다', () {
      // 합친 결과가 기기 저장 글자와 같아야 괜한 다시 올리기가 생기지 않는다.
      final child = _child(photo: _photoA, photoAt: DateTime(2026, 12, 10, 9));
      final merged = _mergedChild(child.toJson(), child.toJson());
      expect(jsonEncode(merged), jsonEncode(child.toJson()));
    });
  });

  group('ProgressManager 아이 사진', () {
    test('사진을 넣어 아이를 추가하면 프로필에 사진이 남는다', () async {
      final store = MemoryProgressStore();
      final manager = ProgressManager(store: store);
      await manager.load();

      final added = await manager.addChild('지우',
          avatar: '🐰', avatarDataUrl: _photoA);

      expect(manager.children, hasLength(2));
      expect(manager.activeChildId, added.id);
      expect(added.avatarDataUrl, _photoA);
      expect(added.hasPhoto, isTrue);
      expect(added.avatarUpdatedAt, isNotNull);

      // 기기에 저장한 뒤 다시 열어도 사진이 그대로 있다.
      final reopened = ProgressManager(store: store);
      await reopened.load();
      final child = reopened.children.firstWhere((item) => item.id == added.id);
      expect(child.avatarDataUrl, _photoA);
      expect(child.name, '지우');
    });

    test('사진 없이 추가한 아이는 이모지 아바타를 쓴다', () async {
      final manager = ProgressManager(store: MemoryProgressStore());
      await manager.load();
      final added = await manager.addChild('둘째', avatar: '🐼');
      expect(added.avatarDataUrl, isNull);
      expect(added.hasPhoto, isFalse);
      expect(added.avatarUpdatedAt, isNull);
      expect(added.avatar, '🐼');
    });

    test('기존 아이의 사진을 바꾸고 지울 수 있다', () async {
      final store = MemoryProgressStore();
      final manager = ProgressManager(store: store);
      await manager.load();
      final child = manager.activeChild;

      expect(
        await manager.updateChild(child, avatarDataUrl: _photoA),
        isTrue,
      );
      expect(manager.activeChild.avatarDataUrl, _photoA);
      final stamp = manager.activeChild.avatarUpdatedAt;
      expect(stamp, isNotNull);

      // 이름만 바꿔도 사진은 그대로다.
      await manager.updateChild(manager.activeChild, name: '지우');
      expect(manager.activeChild.name, '지우');
      expect(manager.activeChild.avatarDataUrl, _photoA);

      // 사진만 지우면 이름은 그대로 남는다.
      await manager.updateChild(manager.activeChild, avatarDataUrl: null);
      expect(manager.activeChild.avatarDataUrl, isNull);
      expect(manager.activeChild.name, '지우');

      final reopened = ProgressManager(store: store);
      await reopened.load();
      expect(reopened.activeChild.avatarDataUrl, isNull);
      expect(reopened.activeChild.name, '지우');
    });

    test('아무것도 바뀌지 않으면 저장하지 않는다', () async {
      final store = MemoryProgressStore();
      final manager = ProgressManager(store: store);
      await manager.load();
      final child = manager.activeChild;
      final writes = store.writeCount;

      expect(await manager.updateChild(child, name: child.name), isFalse);
      expect(await manager.updateChild(child), isFalse);
      expect(store.writeCount, writes);
    });

    test('계정에 있던 아이 사진을 로그인할 때 그대로 받아온다', () async {
      final progress = ProgressManager(store: MemoryProgressStore());
      await progress.load();
      final words = CustomWordManager(store: MemoryProgressStore());
      await words.load();
      final client = FakeCloudClient();
      final sync = SyncController(
        progress: progress,
        words: words,
        client: client,
      );
      addTearDown(() {
        sync.dispose();
        client.close();
      });

      client.saved['uid-parent'] = SyncPayload(
        progress: _payload(
          _child(photo: _photoB, photoAt: DateTime(2026, 12, 9)).toJson(),
        ),
        words: <CustomWord>[],
      ).encode();

      await sync.start();
      expect(await sync.signInWithEmail('parent@example.com', 'secret1'), isNull);
      expect(sync.status, SyncStatus.synced);
      final synced =
          progress.children.firstWhere((child) => child.id == 'child_a');
      expect(synced.avatarDataUrl, _photoB);
      expect(synced.hasPhoto, isTrue);
      expect(synced.name, '지우');

      // 합친 결과도 계정에 사진을 그대로 올린다.
      final saved = SyncPayload.decode(client.saved['uid-parent'])!;
      final children =
          (saved.progress['children'] as List).cast<Map<String, dynamic>>();
      final remoteChild =
          children.firstWhere((item) => item['id'] == 'child_a');
      expect(remoteChild['avatarDataUrl'], _photoB);
      expect(remoteChild['name'], '지우');
    });
  });
}
