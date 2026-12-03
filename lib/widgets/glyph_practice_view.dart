import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/glyph.dart';
import '../services/progress_manager.dart';
import '../services/speech/letter_speaker.dart';
import '../theme/app_theme.dart';
import 'tracing_board.dart';

/// 글자 하나를 따라 쓰는 화면 묶음 (머리말 + 따라쓰기 판 + 아래 버튼).
///
/// 자음·모음·가나다·숫자·알파벳·도형처럼 획이 정해진 글자는 모두 이 위젯을 쓴다.
/// 획 진행 상태는 화면(부모)이 들고 있고, 이 위젯은 그리기만 한다.
class GlyphBoardPanel extends StatelessWidget {
  const GlyphBoardPanel({
    super.key,
    required this.manager,
    required this.speaker,
    required this.glyph,
    required this.strokeIndex,
    required this.restartToken,
    required this.onRestart,
    required this.onPrevious,
    required this.onNext,
    required this.onTraceStart,
    required this.onStrokeIndexChanged,
    required this.onLetterCompleted,
  });

  final ProgressManager manager;
  final LetterSpeaker speaker;
  final GlyphDefinition glyph;
  final int strokeIndex;
  final int restartToken;
  final VoidCallback onRestart;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onTraceStart;
  final ValueChanged<int> onStrokeIndexChanged;
  final VoidCallback onLetterCompleted;

  @override
  Widget build(BuildContext context) {
    final progress = manager.progressFor(glyph.id);
    return Column(
      children: <Widget>[
        GlyphHeader(
          manager: manager,
          glyph: glyph,
          strokeIndex: strokeIndex,
          onSpeak: () => speaker.speakGlyph(glyph),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(38),
                ),
                child: TracingBoard(
                  key: ValueKey<String>('${glyph.id}:$restartToken'),
                  glyph: glyph,
                  restartToken: restartToken,
                  onTraceStart: onTraceStart,
                  onStrokeCompleted: (index) {},
                  onStrokeIndexChanged: onStrokeIndexChanged,
                  onLetterCompleted: onLetterCompleted,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        GlyphControls(
          stars: progress.starsEarned,
          onRestart: onRestart,
          onPrevious: onPrevious,
          onNext: onNext,
        ),
      ],
    );
  }
}

/// 글자판 위쪽 머리말 — 글자, 읽기 버튼, 획수, 지금 그을 획 안내.
class GlyphHeader extends StatelessWidget {
  const GlyphHeader({
    super.key,
    required this.manager,
    required this.glyph,
    required this.strokeIndex,
    required this.onSpeak,
  });

  final ProgressManager manager;
  final GlyphDefinition glyph;
  final int strokeIndex;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final stars = manager.starsFor(glyph.id);
    return Row(
      children: <Widget>[
        Container(
          width: 58,
          height: 58,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[AppTheme.coral, Color(0xFFFFB25C)],
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppTheme.coral.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                glyph.symbol,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Flexible(
                    child: Text(
                      glyph.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SpeakerButton(
                    glyphId: glyph.id,
                    onTap: onSpeak,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.teal.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${glyph.strokeCount}획',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.teal,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (stars > 0)
                    Row(
                      children: List<Widget>.generate(
                        3,
                        (index) => Icon(
                          index < stars
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 18,
                          color: index < stars
                              ? AppTheme.sun
                              : const Color(0xFFDDE3EC),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${strokeIndex + 1}번째 획 · '
                '${glyph.strokes[math.min(strokeIndex, glyph.strokeCount - 1)].hint}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.softNavy,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFFFE0B2)),
          ),
          child: Row(
            children: <Widget>[
              const Icon(
                Icons.touch_app_rounded,
                color: AppTheme.coral,
                size: 20,
              ),
              const SizedBox(width: 6),
              Text(
                '${math.min(strokeIndex + 1, glyph.strokeCount)} / ${glyph.strokeCount}획',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 다시 쓰기 · 이전 · 다음 버튼 줄
class GlyphControls extends StatelessWidget {
  const GlyphControls({
    super.key,
    required this.stars,
    required this.onRestart,
    required this.onPrevious,
    required this.onNext,
  });

  final int stars;
  final VoidCallback onRestart;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        RoundAction(
          icon: Icons.refresh_rounded,
          label: '다시 쓰기',
          color: AppTheme.teal,
          onTap: onRestart,
        ),
        const SizedBox(width: 10),
        RoundAction(
          icon: Icons.arrow_back_ios_new_rounded,
          label: '이전',
          color: AppTheme.softNavy,
          onTap: onPrevious,
        ),
        const Spacer(),
        if (stars > 0)
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.emoji_events_rounded,
                  color: AppTheme.sun,
                  size: 22,
                ),
                const SizedBox(width: 4),
                Text(
                  '완성!',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.coralDeep.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        RoundAction(
          icon: Icons.arrow_forward_ios_rounded,
          label: '다음',
          color: AppTheme.coral,
          onTap: onNext,
        ),
      ],
    );
  }
}

/// 글자 목록과 획 데이터로 만든 안내 패널 (오른쪽 '이렇게 써요').
class StrokeGuidePanel extends StatelessWidget {
  const StrokeGuidePanel({
    super.key,
    required this.manager,
    required this.glyph,
    required this.strokeIndex,
    this.extraHeader,
  });

  final ProgressManager manager;
  final GlyphDefinition glyph;
  final int strokeIndex;
  final Widget? extraHeader;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (extraHeader != null) ...<Widget>[
            extraHeader!,
            const SizedBox(height: 12),
          ],
          const Text(
            '이렇게 써요',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3D6),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.tips_and_updates_rounded,
                  color: AppTheme.coralDeep,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    glyph.tip,
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF7A4A12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: glyph.strokes.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final done = index < strokeIndex;
                final current = index == strokeIndex;
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: current
                        ? AppTheme.coral.withValues(alpha: 0.12)
                        : done
                        ? const Color(0xFFEAF8EF)
                        : Colors.white.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: current
                          ? AppTheme.coral
                          : done
                          ? const Color(0xFFBFE8CD)
                          : const Color(0xFFEDF1F7),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: current
                            ? AppTheme.coral
                            : done
                            ? const Color(0xFF63D471)
                            : const Color(0xFFDDE3EC),
                        child: done
                            ? const Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: Colors.white,
                              )
                            : Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          glyph.strokes[index].hint,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: current
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: current ? AppTheme.navy : AppTheme.softNavy,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F8FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.emoji_events_rounded,
                  color: AppTheme.sun,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '이 글자 별 ${manager.starsFor(glyph.id)}/3',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.softNavy,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '연습 ${manager.progressFor(glyph.id).attempts}번',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.softNavy,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              const Icon(Icons.star_rounded, color: AppTheme.sun, size: 20),
              const SizedBox(width: 4),
              Text(
                '내 별 ${manager.totalStars()}개',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.softNavy,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 글자 읽기 스피커 버튼.
class SpeakerButton extends StatelessWidget {
  const SpeakerButton({super.key, required this.glyphId, required this.onTap});

  final String glyphId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '글자 소리 듣기',
      child: Material(
        key: ValueKey<String>('speaker-$glyphId'),
        color: AppTheme.teal.withValues(alpha: 0.14),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const Padding(
            padding: EdgeInsets.all(11),
            child: Icon(
              Icons.volume_up_rounded,
              size: 28,
              color: AppTheme.teal,
              semanticLabel: '글자 소리 듣기',
            ),
          ),
        ),
      ),
    );
  }
}

/// 목록에서 고르는 글자 카드 (왼쪽 패널 그리드 · 폰 폭 띠).
class GlyphTile extends StatelessWidget {
  const GlyphTile({
    super.key,
    required this.glyph,
    required this.selected,
    required this.stars,
    required this.onTap,
  });

  final GlyphDefinition glyph;
  final bool selected;
  final int stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double fontSize = switch (glyph.symbol.length) {
      1 => glyph.category == GlyphCategory.number ? 24 : 26,
      2 => 22,
      _ => 20,
    };
    return Material(
      color: selected
          ? AppTheme.coral.withValues(alpha: 0.12)
          : Colors.white.withValues(alpha: 0.8),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppTheme.coral : const Color(0xFFEDF1F7),
              width: selected ? 2 : 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  glyph.symbol,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w900,
                    color: selected ? AppTheme.coralDeep : AppTheme.navy,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List<Widget>.generate(
                  3,
                  (index) => Icon(
                    index < stars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 10,
                    color: index < stars
                        ? AppTheme.sun
                        : const Color(0xFFDDE3EC),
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

/// 아래쪽 동그란 버튼 (다시 쓰기 · 이전 · 다음).
class RoundAction extends StatelessWidget {
  const RoundAction({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.iconOnly = false,
    this.semanticLabel,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  /// 좁은 화면에서 이름을 빼고 아이콘만 보여 준다.
  final bool iconOnly;

  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel ?? label,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: iconOnly ? 11 : 14,
              vertical: 11,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color.withValues(alpha: 0.28)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 19, color: color),
                if (!iconOnly) ...<Widget>[
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14.5,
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
