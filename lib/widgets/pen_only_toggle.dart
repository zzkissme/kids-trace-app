import 'package:flutter/material.dart';

import '../services/pen_mode.dart';
import '../theme/app_theme.dart';

/// 펜 전용을 켜고 끌 때 알려 주는 말.
const String penOnlyOnMessage =
    '펜 전용 켜짐: S펜·애플펜슬만 인식해요. 일반 터치펜은 꺼 두고 쓰세요!';
const String penOnlyOffMessage =
    '펜 전용 꺼짐: 손가락으로도 쓸 수 있어요. 손바닥은 저절로 걸러요.';

/// 펜 전용을 켜거나 끄고, 바뀐 상태를 화면 아래 말풍선으로 알려 준다.
Future<void> togglePenOnly(BuildContext context, PenMode mode) async {
  final next = !mode.penOnly;
  await mode.setPenOnly(next);
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          next ? penOnlyOnMessage : penOnlyOffMessage,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        duration: const Duration(seconds: 4),
      ),
    );
}

/// 위쪽 막대에 두는 [펜 전용] 단추.
///
/// 좁은 화면([compact])에서는 글자 없이 연필 아이콘만 두어 자리를 아낀다.
class PenOnlyButton extends StatelessWidget {
  const PenOnlyButton({super.key, this.compact = false, this.penMode});

  /// 좁은 화면에서는 아이콘만
  final bool compact;

  /// 시험에서 펜 설정을 직접 넣을 때 쓴다
  final PenMode? penMode;

  @override
  Widget build(BuildContext context) {
    final mode = penMode ?? PenModeScope.of(context);
    final on = mode.penOnly;
    final color = on ? AppTheme.coralDeep : AppTheme.softNavy;
    return Semantics(
      button: true,
      toggled: on,
      label: '펜 전용 (손바닥 무시)',
      child: Material(
        key: const ValueKey<String>('pen-only-toggle'),
        color: on ? AppTheme.coral : Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => togglePenOnly(context, mode),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 12,
              vertical: 9,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.draw_rounded,
                  size: 22,
                  color: on ? Colors.white : color,
                ),
                if (!compact) ...<Widget>[
                  const SizedBox(width: 4),
                  Text(
                    '펜 전용',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 연습장 조절판에 넣는 [펜 전용] 스위치 줄.
class PenOnlySwitchTile extends StatelessWidget {
  const PenOnlySwitchTile({
    super.key,
    this.penMode,
    this.boxed = false,
  });

  /// 시험에서 펜 설정을 직접 넣을 때 쓴다
  final PenMode? penMode;

  /// 넓은 화면에서는 다른 스위치처럼 색 상자에 담아 보여 준다
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    final mode = penMode ?? PenModeScope.of(context);
    final on = mode.penOnly;
    final label = Text(
      '펜 전용 · 손바닥 무시',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: boxed ? 13 : 12.5,
        fontWeight: FontWeight.w800,
        color: on ? AppTheme.coralDeep : AppTheme.softNavy,
      ),
    );
    final icon = Icon(
      Icons.draw_rounded,
      size: boxed ? 18 : 17,
      color: on ? AppTheme.coralDeep : AppTheme.softNavy,
    );
    final toggle = Switch(
      key: const ValueKey<String>('pen-only-switch'),
      value: on,
      onChanged: (_) => togglePenOnly(context, mode),
      activeThumbColor: AppTheme.coralDeep,
    );

    final row = Row(
      children: <Widget>[
        icon,
        const SizedBox(width: 6),
        Expanded(child: label),
        if (boxed) toggle else Transform.scale(scale: 0.82, child: toggle),
      ],
    );

    if (!boxed) return row;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
      decoration: BoxDecoration(
        color: on
            ? AppTheme.coral.withValues(alpha: 0.14)
            : Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: on ? AppTheme.coral.withValues(alpha: 0.5) : const Color(0xFFE3E9F2),
        ),
      ),
      child: row,
    );
  }
}
