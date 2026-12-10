import 'package:flutter/material.dart';

import '../models/child_profile.dart';
import '../theme/app_theme.dart';

/// 아이를 동그라미 하나로 그린다 — 사진이 있으면 사진, 없으면 이모지 아바타.
///
/// 사진은 프로필 안에 담긴 작은 JPEG(data URL)를 그대로 그린다. 사진이 깨졌거나
/// 읽지 못하면 이모지로 돌아가서 화면이 비지 않는다.
class ChildAvatar extends StatelessWidget {
  const ChildAvatar({
    super.key,
    required this.child,
    this.radius = 18,
    this.photoKey,
    this.borderColor,
  });

  final ChildProfile child;
  final double radius;

  /// 사진에만 붙는 열쇠 (테스트에서 사진·이모지를 구분할 때)
  final Key? photoKey;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final side = radius * 2;
    final bytes = child.photoBytes;
    if (bytes == null) {
      return Container(
        key: ValueKey<String>('child-avatar-emoji-${child.id}'),
        width: side,
        height: side,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3D6),
          shape: BoxShape.circle,
          border: borderColor == null
              ? null
              : Border.all(color: borderColor!, width: 2),
        ),
        child: Text(
          child.avatar,
          style: TextStyle(fontSize: radius * 1.06, height: 1),
        ),
      );
    }
    return Container(
      width: side,
      height: side,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor ?? Colors.white, width: 2),
      ),
      child: ClipOval(
        child: Image.memory(
          bytes,
          key: photoKey,
          width: side,
          height: side,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (context, error, stackTrace) => Container(
            color: const Color(0xFFFFF3D6),
            alignment: Alignment.center,
            child: Text(
              child.avatar,
              style: TextStyle(fontSize: radius * 1.06, height: 1),
            ),
          ),
        ),
      ),
    );
  }
}

/// 사진 고르기 단추에 쓰는 작은 카메라 표시 (동그라미 오른쪽 아래).
class ChildPhotoBadge extends StatelessWidget {
  const ChildPhotoBadge({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppTheme.coral,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Icon(
        Icons.photo_camera_rounded,
        size: size * 0.55,
        color: Colors.white,
      ),
    );
  }
}
