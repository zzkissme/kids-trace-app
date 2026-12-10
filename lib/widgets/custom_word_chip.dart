import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 저장해 둔 내 단어 하나를 고르는 작은 단추. [onRemove] 를 주면 옆에 X 가 붙는다.
class CustomWordChip extends StatelessWidget {
  const CustomWordChip({
    super.key,
    required this.label,
    required this.onTap,
    this.onRemove,
    this.selected = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  final bool selected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppTheme.coralDeep : AppTheme.navy;
    return Material(
      color: selected
          ? AppTheme.coral.withValues(alpha: 0.14)
          : Colors.white.withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.fromLTRB(
            compact ? 7 : 10,
            compact ? 4 : 6,
            onRemove == null ? (compact ? 8 : 11) : 2,
            compact ? 4 : 6,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppTheme.coral : const Color(0xFFD9E4F0),
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (selected) ...<Widget>[
                const Icon(
                  Icons.check_rounded,
                  size: 13,
                  color: AppTheme.coralDeep,
                ),
                const SizedBox(width: 3),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: compact ? 12.5 : 13.5,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: foreground,
                ),
              ),
              if (onRemove != null)
                GestureDetector(
                  onTap: onRemove,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 3, 5, 3),
                    child: Icon(
                      Icons.close_rounded,
                      size: compact ? 13 : 15,
                      color: AppTheme.softNavy.withValues(alpha: 0.85),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
