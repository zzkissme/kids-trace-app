import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/child_profile.dart';
import '../models/tracing_progress.dart';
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
    final data = <String, dynamic>{
      'version': _schemaVersion,
      'activeChildId': _activeChildId,
      'children': _children.values.map((child) => child.toJson()).toList(),
      'progress': _progress.values.map((item) => item.toJson()).toList(),
    };
    await _store.write(jsonEncode(data));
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

  Future<void> addChild(String name, {String avatar = '🐰'}) async {
    final child = ChildProfile(
      id: ChildProfile.newId(),
      name: name.trim().isEmpty ? '우리 아이' : name.trim(),
      avatar: avatar,
      createdAt: DateTime.now(),
    );
    _children[child.id] = child;
    _activeChildId = child.id;
    notifyListeners();
    await _persist();
  }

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
