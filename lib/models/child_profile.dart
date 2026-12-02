import 'dart:math';

/// 아이 한 명의 프로필. 로그인 기능을 붙이면 이 모델이 그대로 사용자 문서 역할을 한다.
class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.name,
    this.avatar = '🐻',
    required this.createdAt,
  });

  final String id;
  final String name;

  /// 아바타 (이모지 한 글자). 외부 이미지 파일 없이 단말 폰트로만 그린다.
  final String avatar;
  final DateTime createdAt;

  ChildProfile copyWith({String? name, String? avatar}) {
    return ChildProfile(
      id: id,
      name: name ?? this.name,
      avatar: avatar ?? this.avatar,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'avatar': avatar,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ChildProfile.fromJson(Map<String, dynamic> json) {
    return ChildProfile(
      id: json['id'] as String? ?? 'child_default',
      name: json['name'] as String? ?? '우리 아이',
      avatar: json['avatar'] as String? ?? '🐻',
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
