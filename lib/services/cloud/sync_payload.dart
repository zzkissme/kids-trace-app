import 'dart:convert';
import 'dart:math' as math;

import '../custom_words.dart';

/// 계정에 올리고 내려받는 한 묶음 (진도 + 내 단어).
///
/// 기기 저장과 클라우드 저장이 같은 모양을 쓰기 때문에, 두 곳의 자료를
/// 잃지 않고 합칠 수 있다. 합치는 규칙은 [mergeProgressData] · [mergeWords] 에 있다.
class SyncPayload {
  const SyncPayload({required this.progress, required this.words});

  static const int version = 1;

  /// ProgressManager 가 기기에 저장하는 것과 같은 모양의 진도
  final Map<String, dynamic> progress;

  /// 내 단어 목록
  final List<CustomWord> words;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'version': version,
        'progress': progress,
        'words': words.map((word) => word.toJson()).toList(growable: false),
      };

  String encode() => jsonEncode(toJson());

  /// 저장된 문자열을 읽는다. 깨졌으면 null.
  static SyncPayload? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return null;
      final progress = json['progress'];
      return SyncPayload(
        progress: progress is Map<String, dynamic>
            ? progress
            : <String, dynamic>{},
        words: CustomWord.listFromJson(json['words']),
      );
    } catch (_) {
      return null;
    }
  }

  /// 이쪽(기기) 자료와 저쪽(클라우드) 자료를 잃지 않게 합친다.
  SyncPayload mergeWith(SyncPayload other) => SyncPayload(
        progress: mergeProgressData(progress, other.progress),
        words: mergeWords(words, other.words),
      );
}

/// 진도 두 벌을 합친다.
///
/// - 아이: id 가 같으면 한 명. 이름은 기본값(`우리 아이`)이 아닌 쪽을 남기고,
///   만든 시각은 이른 쪽을 남긴다. 사진(아바타)은 마지막으로 바꾼 쪽을 남긴다
///   — 사진을 넣은 것도, 지운 것도 하나의 변경이라 `avatarUpdatedAt` 이 늦은 쪽이 이긴다.
/// - 글자 진도: 별·시도 횟수·완성 획은 **많은 쪽**, 마지막 연습 시각은 **늦은 쪽**.
///   (같은 글자를 두 기기에서 연습해도 별이 두 배로 늘지 않는다)
Map<String, dynamic> mergeProgressData(
  Map<String, dynamic> local,
  Map<String, dynamic> remote,
) {
  final children = <String, Map<String, dynamic>>{};
  void addChildren(Map<String, dynamic> source) {
    final list = source['children'];
    if (list is! List) return;
    for (final item in list) {
      if (item is! Map) continue;
      final id = item['id'] as String? ?? '';
      if (id.isEmpty) continue;
      final json = _orderedChild(<String, dynamic>{
        'id': id,
        'name': item['name'] as String? ?? '우리 아이',
        'avatar': item['avatar'] as String? ?? '🐻',
        'avatarDataUrl': item['avatarDataUrl'],
        'avatarUpdatedAt': item['avatarUpdatedAt'],
        'createdAt': item['createdAt'] as String? ??
            DateTime.fromMillisecondsSinceEpoch(0).toIso8601String(),
      });
      final existing = children[id];
      if (existing == null) {
        children[id] = json;
        continue;
      }
      final merged = <String, dynamic>{...existing};
      if (merged['name'] == '우리 아이' && json['name'] != '우리 아이') {
        merged['name'] = json['name'];
      }
      _mergeAvatar(merged, json);
      final mine = DateTime.tryParse(merged['createdAt'] as String? ?? '');
      final theirs = DateTime.tryParse(json['createdAt'] as String? ?? '');
      if (theirs != null && (mine == null || theirs.isBefore(mine))) {
        merged['createdAt'] = json['createdAt'];
      }
      children[id] = _orderedChild(merged);
    }
  }

  addChildren(local);
  addChildren(remote);

  final progress = <String, Map<String, dynamic>>{};
  void addProgress(Map<String, dynamic> source) {
    final list = source['progress'];
    if (list is! List) return;
    for (final item in list) {
      if (item is! Map) continue;
      final childId = item['childId'] as String? ?? '';
      final letterId = item['letterId'] as String? ?? '';
      if (childId.isEmpty || letterId.isEmpty) continue;
      final entry = <String, dynamic>{
        'childId': childId,
        'letterId': letterId,
        'completedStrokes': (item['completedStrokes'] as num?)?.toInt() ?? 0,
        'strokeCount': (item['strokeCount'] as num?)?.toInt() ?? 0,
        'starsEarned': (item['starsEarned'] as num?)?.toInt() ?? 0,
        'attempts': (item['attempts'] as num?)?.toInt() ?? 0,
        'lastPracticedAt': item['lastPracticedAt'] as String?,
      };
      final key = '$childId\u0000$letterId';
      final existing = progress[key];
      if (existing == null) {
        progress[key] = entry;
        continue;
      }
      existing['completedStrokes'] = math.max(
        existing['completedStrokes'] as int,
        entry['completedStrokes'] as int,
      );
      existing['strokeCount'] = math.max(
        existing['strokeCount'] as int,
        entry['strokeCount'] as int,
      );
      existing['starsEarned'] = math.max(
        existing['starsEarned'] as int,
        entry['starsEarned'] as int,
      );
      existing['attempts'] = math.max(
        existing['attempts'] as int,
        entry['attempts'] as int,
      );
      final mine = DateTime.tryParse(existing['lastPracticedAt'] as String? ?? '');
      final theirs = DateTime.tryParse(entry['lastPracticedAt'] as String? ?? '');
      if (theirs != null && (mine == null || theirs.isAfter(mine))) {
        existing['lastPracticedAt'] = entry['lastPracticedAt'];
      }
    }
  }

  addProgress(local);
  addProgress(remote);

  final childList = children.values.toList()
    ..sort((a, b) {
      final left = DateTime.tryParse(a['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final right = DateTime.tryParse(b['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final byTime = left.compareTo(right);
      return byTime != 0
          ? byTime
          : (a['id'] as String).compareTo(b['id'] as String);
    });

  final progressList = progress.values.toList()
    ..sort((a, b) {
      final byChild =
          (a['childId'] as String).compareTo(b['childId'] as String);
      return byChild != 0
          ? byChild
          : (a['letterId'] as String).compareTo(b['letterId'] as String);
    });

  final known = children.keys.toSet();
  String? activeChildId;
  for (final candidate in <Object?>[
    local['activeChildId'],
    remote['activeChildId'],
  ]) {
    if (candidate is String && known.contains(candidate)) {
      activeChildId = candidate;
      break;
    }
  }
  activeChildId ??= childList.isEmpty ? null : childList.first['id'] as String;

  return <String, dynamic>{
    'version': SyncPayload.version,
    'activeChildId': activeChildId,
    'children': childList,
    'progress': progressList,
  };
}

/// 사진·아바타는 마지막으로 바꾼 쪽을 남긴다.
///
/// 한쪽이 사진을 지웠다면 지운 쪽이 이겨서 사진이 없는 상태로 남는다.
/// (예전 프로필처럼 시각이 없는 쪽은 바꾼 적 없는 것으로 본다)
void _mergeAvatar(Map<String, dynamic> existing, Map<String, dynamic> incoming) {
  DateTime? stampOf(Map<String, dynamic> json) =>
      DateTime.tryParse(json['avatarUpdatedAt'] as String? ?? '');

  final mine = stampOf(existing);
  final theirs = stampOf(incoming);
  if (theirs == null || (mine != null && !theirs.isAfter(mine))) return;
  existing['avatarUpdatedAt'] = incoming['avatarUpdatedAt'];
  existing['avatar'] = incoming['avatar'];
  final photo = incoming['avatarDataUrl'];
  if (photo is String && photo.isNotEmpty) {
    existing['avatarDataUrl'] = photo;
  } else {
    existing.remove('avatarDataUrl');
  }
}

/// 아이 한 명의 JSON 키 순서를 늘 같게 맞춘다.
///
/// 기기 저장과 계정 저장의 글자를 그대로 견주어 "바뀐 것이 있는지"를 보므로,
/// 합친 결과도 처음 저장한 것과 같은 순서여야 괜한 다시 올리기가 생기지 않는다.
Map<String, dynamic> _orderedChild(Map<String, dynamic> source) {
  final photo = source['avatarDataUrl'];
  final stamp = source['avatarUpdatedAt'];
  return <String, dynamic>{
    'id': source['id'],
    'name': source['name'],
    'avatar': source['avatar'],
    if (photo is String && photo.isNotEmpty) 'avatarDataUrl': photo,
    if (stamp is String && stamp.isNotEmpty) 'avatarUpdatedAt': stamp,
    'createdAt': source['createdAt'],
  };
}

/// 내 단어 두 벌을 합친다 — 같은 단어는 하나만, 만든 시각은 이른 쪽.
List<CustomWord> mergeWords(List<CustomWord> local, List<CustomWord> remote) {
  final merged = <String, CustomWord>{};
  for (final word in <CustomWord>[...local, ...remote]) {
    final existing = merged[word.key];
    if (existing == null) {
      merged[word.key] = word;
      continue;
    }
    if (word.createdAt.isBefore(existing.createdAt)) {
      merged[word.key] = word;
    }
  }
  final list = merged.values.toList()
    ..sort((a, b) {
      final byTime = a.createdAt.compareTo(b.createdAt);
      return byTime != 0 ? byTime : a.text.compareTo(b.text);
    });
  return list;
}
