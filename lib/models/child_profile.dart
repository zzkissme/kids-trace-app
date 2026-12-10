import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// 아이 한 명의 프로필. 로그인 기능을 붙이면 이 모델이 그대로 사용자 문서 역할을 한다.
///
/// 사진은 따로 파일을 두지 않고 작은 정사각형 JPEG(160×160)을
/// `data:image/jpeg;base64,…` 한 줄로 프로필 안에 담는다. 이 기기의 저장소와
/// 계정(클라우드) 문서에 진도와 함께 그대로 실려 다니므로, 무료 요금제에서
/// 쓸 수 없는 파일 저장소(Cloud Storage) 없이도 기기끼리 사진이 따라온다.
class ChildProfile {
  ChildProfile({
    required this.id,
    required this.name,
    this.avatar = '🐻',
    this.avatarDataUrl,
    this.avatarUpdatedAt,
    required this.createdAt,
  });

  final String id;
  final String name;

  /// 아바타 (이모지 한 글자). 사진이 없을 때 단말 폰트로만 그린다.
  final String avatar;

  /// 아이 사진 — 작은 JPEG 를 담은 data URL. 없으면 null.
  final String? avatarDataUrl;

  /// 사진·아바타를 마지막으로 바꾼 시각.
  /// 기기끼리 합칠 때 어느 쪽이 새것인지 가르는 데 쓴다 (사진을 지운 것도 하나의 변경).
  final DateTime? avatarUpdatedAt;

  final DateTime createdAt;

  bool get hasPhoto => photoBytes != null;

  Uint8List? _photoBytesCache;
  bool _photoCacheTried = false;

  /// 사진을 그림으로 그릴 수 있는 바이트로 푼 것 (없거나 깨졌으면 null).
  Uint8List? get photoBytes {
    if (_photoCacheTried) return _photoBytesCache;
    _photoCacheTried = true;
    final raw = avatarDataUrl;
    if (raw == null || raw.isEmpty || !raw.startsWith('data:image/')) {
      return null;
    }
    final comma = raw.indexOf(',');
    if (comma < 0) return null;
    try {
      final bytes = base64Decode(raw.substring(comma + 1));
      if (bytes.isEmpty) return null;
      _photoBytesCache = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  /// 값이 없으면 그대로 두고, [avatarDataUrl] 에 null 을 넣으면 사진을 지운다.
  static const Object _unchanged = Object();

  ChildProfile copyWith({
    String? name,
    String? avatar,
    Object? avatarDataUrl = _unchanged,
    Object? avatarUpdatedAt = _unchanged,
  }) {
    return ChildProfile(
      id: id,
      name: name ?? this.name,
      avatar: avatar ?? this.avatar,
      avatarDataUrl: identical(avatarDataUrl, _unchanged)
          ? this.avatarDataUrl
          : avatarDataUrl as String?,
      avatarUpdatedAt: identical(avatarUpdatedAt, _unchanged)
          ? this.avatarUpdatedAt
          : avatarUpdatedAt as DateTime?,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'avatar': avatar,
        if (avatarDataUrl != null && avatarDataUrl!.isNotEmpty)
          'avatarDataUrl': avatarDataUrl,
        if (avatarUpdatedAt != null)
          'avatarUpdatedAt': avatarUpdatedAt!.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory ChildProfile.fromJson(Map<String, dynamic> json) {
    final photo = json['avatarDataUrl'];
    return ChildProfile(
      id: json['id'] as String? ?? 'child_default',
      name: json['name'] as String? ?? '우리 아이',
      avatar: json['avatar'] as String? ?? '🐻',
      avatarDataUrl: photo is String && photo.isNotEmpty ? photo : null,
      avatarUpdatedAt:
          DateTime.tryParse(json['avatarUpdatedAt'] as String? ?? ''),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  /// 로그인 전 기본 프로필
  factory ChildProfile.guest() {
    return ChildProfile(
      id: 'child_default',
      name: '우리 아이',
      avatar: '🐻',
      createdAt: DateTime.now(),
    );
  }

  static String newId() {
    final now = DateTime.now().microsecondsSinceEpoch;
    final random = Random().nextInt(9999).toString().padLeft(4, '0');
    return 'child_${now}_$random';
  }
}
