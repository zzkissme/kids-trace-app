import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/child_profile.dart';
import '../models/tracing_progress.dart';
import 'cloud/sync_payload.dart';
import 'progress_store.dart';

/// 아이별 진도 관리.
///
/// 화면은 이 객체만 보면 되고, 저장 방식(로컬 → Firebase)이 바뀌어도 화면은 그대로다.
/// Firestore 로 옮길 때의 대응:
///   - childProfile        → `children/{childId}` 문서
///   - TracingProgress     → `children/{childId}/progress/{letterId}` 문서
///   - activeChildId       → 로그인 사용자 문서의 `activeChildId` 필드
class ProgressManager extends ChangeNotifier {
  ProgressManager({ProgressStore? store})
      : _store = store ?? createProgressStore();

  static const int _starsPerLetter = 3;
  static const int _schemaVersion = 1;

  final ProgressStore _store;
  final Map<String, ChildProfile> _children = <String, ChildProfile>{};
  final Map<String, TracingProgress> _progress = <String, TracingProgress>{};

  String? _activeChildId;
  bool _loaded = false;

  bool get isLoaded => _loaded;

  List<ChildProfile> get children => List<ChildProfile>.unmodifiable(
      _children.values.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt)));

  ChildProfile get activeChild {
    final id = _activeChildId;
    if (id != null && _children.containsKey(id)) return _children[id]!;
    return _children.values.firstOrNull ?? ChildProfile.guest();
  }

  String get activeChildId => activeChild.id;

  Future<void> load() async {
    try {
      final raw = await _store.read();
      if (raw != null && raw.isNotEmpty) {
        _restore(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (_) {
      // 저장된 값이 깨졌으면 새로 시작한다.
    }
    if (_children.isEmpty) {
      final guest = ChildProfile.guest();
      _children[guest.id] = guest;
      _activeChildId = guest.id;
    }
    _activeChildId ??= _children.keys.first;
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    await _store.write(jsonEncode(toSyncJson()));
  }

  /// 기기에 저장하는 것과 같은 모양의 진도 묶음.
  /// (클라우드에 올릴 때도 이 모양을 그대로 쓴다)
  Map<String, dynamic> toSyncJson() {
    final children = _children.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final progress = _progress.values.toList()
      ..sort((a, b) {
        final byChild = a.childId.compareTo(b.childId);
        return byChild != 0 ? byChild : a.letterId.compareTo(b.letterId);
      });
    return <String, dynamic>{
      'version': _schemaVersion,
      'activeChildId': _activeChildId,
      'children': children.map((child) => child.toJson()).toList(),
      'progress': progress.map((item) => item.toJson()).toList(),
    };
  }

  /// 클라우드에서 받은 진도를 지금 진도와 합친다 (별·시도 횟수는 많은 쪽, 마지막 연습은 늦은 쪽).
  /// 합쳐서 달라진 것이 없으면 아무 일도 하지 않는다.
  Future<bool> applySyncJson(Map<String, dynamic> remote) async {
    final local = toSyncJson();
    final merged = mergeProgressData(local, remote);
    if (jsonEncode(merged) == jsonEncode(local)) return false;
    _children.clear();
    _progress.clear();
    _activeChildId = null;
    _restore(merged);
    if (_children.isEmpty) {
      final guest = ChildProfile.guest();
      _children[guest.id] = guest;
      _activeChildId = guest.id;
    }
    _activeChildId ??= _children.keys.first;
    _loaded = true;
    notifyListeners();
    await _persist();
    return true;
  }

  void _restore(Map<String, dynamic> json) {
    final children = json['children'];
    if (children is List) {
      for (final item in children) {
        if (item is Map<String, dynamic>) {
          final child = ChildProfile.fromJson(item);
          _children[child.id] = child;
        }
      }
    }
    final progress = json['progress'];
    if (progress is List) {
      for (final item in progress) {
        if (item is Map<String, dynamic>) {
          final entry = TracingProgress.fromJson(item);
          if (entry.childId.isEmpty || entry.letterId.isEmpty) continue;
          _progress[_key(entry.childId, entry.letterId)] = entry;
        }
      }
    }
    final active = json['activeChildId'];
    if (active is String && _children.containsKey(active)) {
      _activeChildId = active;
    }
  }

  static String _key(String childId, String letterId) => '$childId::$letterId';

  TracingProgress progressFor(String letterId, {String? childId}) {
    final id = childId ?? activeChild.id;
    return _progress[_key(id, letterId)] ??
        TracingProgress(childId: id, letterId: letterId);
  }

  int starsFor(String letterId, {String? childId}) =>
      progressFor(letterId, childId: childId).starsEarned;

  int totalStars({String? childId}) {
    final id = childId ?? activeChild.id;
    var total = 0;
    for (final item in _progress.values) {
      if (item.childId == id) total += item.starsEarned;
    }
    return total;
  }

  int completedLetters({String? childId, Iterable<String>? letterIds}) {
    final id = childId ?? activeChild.id;
    final allowed = letterIds?.toSet();
    var count = 0;
    for (final item in _progress.values) {
      if (item.childId != id || item.starsEarned <= 0) continue;
      if (allowed != null && !allowed.contains(item.letterId)) continue;
      count++;
    }
    return count;
  }

  /// 연습을 시작하거나 다시 그려 볼 때 호출 (시도 횟수 + 마지막 연습 시각)
  Future<void> recordAttempt(String letterId, {int strokeCount = 0}) async {
    final current = progressFor(letterId);
    _progress[_key(current.childId, letterId)] = current.copyWith(
      attempts: current.attempts + 1,
      strokeCount: strokeCount > 0 ? strokeCount : current.strokeCount,
      lastPracticedAt: DateTime.now(),
    );
    notifyListeners();
    await _persist();
  }

  /// 한 글자의 모든 획을 완성했을 때 호출. 첫 완성에 별 3개.
  Future<void> recordLetterCompleted(String letterId,
      {required int strokeCount}) async {
    final current = progressFor(letterId);
    final stars = current.starsEarned > 0 ? current.starsEarned : _starsPerLetter;
    _progress[_key(current.childId, letterId)] = current.copyWith(
      completedStrokes: strokeCount,
      strokeCount: strokeCount,
      starsEarned: stars,
      attempts: current.attempts + 1,
      lastPracticedAt: DateTime.now(),
    );
    notifyListeners();
    await _persist();
  }

  Future<ChildProfile> addChild(
    String name, {
    String avatar = '🐰',
    String? avatarDataUrl,
  }) async {
    final now = DateTime.now();
    final child = ChildProfile(
      id: ChildProfile.newId(),
      name: name.trim().isEmpty ? '우리 아이' : name.trim(),
      avatar: avatar,
      avatarDataUrl:
          avatarDataUrl == null || avatarDataUrl.isEmpty ? null : avatarDataUrl,
      avatarUpdatedAt: avatarDataUrl == null || avatarDataUrl.isEmpty
          ? null
          : now,
      createdAt: now,
    );
    _children[child.id] = child;
    _activeChildId = child.id;
    notifyListeners();
    await _persist();
    return child;
  }

  /// [child] 의 이름·아바타·사진을 바꿉니다. 바뀐 것이 없으면 false.
  ///
  /// 사진은 [avatarDataUrl] 에 data URL 을 넣으면 바뀌고, null 을 넣으면 지워집니다.
  /// 아무것도 넣지 않으면(생략) 그대로 둡니다.
  Future<bool> updateChild(
    ChildProfile child, {
    String? name,
    String? avatar,
    Object? avatarDataUrl = _unchangedAvatar,
  }) async {
    final current = _children[child.id];
    if (current == null) return false;
    final nextName = (name ?? current.name).trim();
    final nextAvatar = avatar ?? current.avatar;
    final photoChanged = !identical(avatarDataUrl, _unchangedAvatar);
    final nextPhoto = photoChanged
        ? (avatarDataUrl as String?)
        : current.avatarDataUrl;
    final nameChanged = nextName.isNotEmpty && nextName != current.name;
    if (!photoChanged && !nameChanged && nextAvatar == current.avatar) {
      return false;
    }
    _children[current.id] = current.copyWith(
      name: nextName.isEmpty ? current.name : nextName,
      avatar: nextAvatar,
      avatarDataUrl: nextPhoto,
      avatarUpdatedAt: DateTime.now(),
    );
    notifyListeners();
    await _persist();
    return true;
  }

  static const Object _unchangedAvatar = Object();

  Future<void> switchChild(String childId) async {
    if (!_children.containsKey(childId)) return;
    _activeChildId = childId;
    notifyListeners();
    await _persist();
  }

  Future<void> clearActiveChildProgress() async {
    final id = activeChild.id;
    _progress.removeWhere((_, value) => value.childId == id);
    notifyListeners();
    await _persist();
  }
}
