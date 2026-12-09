import 'package:flutter/material.dart';

import '../data/word_data.dart';
import '../services/progress_manager.dart';
import '../services/speech/letter_speaker.dart';
import '../theme/app_theme.dart';
import 'glyph_practice_view.dart';
import 'guide_trace_board.dart';
import 'pictures.dart';

/// 낱말 익히기 — 그림을 보고 낱말을 읽은 뒤 안내 글씨 위에 따라 쓴다.
class WordPracticeView extends StatefulWidget {
  const WordPracticeView({
    super.key,
    required this.manager,
    required this.speaker,
    required this.word,
    required this.onCompleted,
    required this.onPrevious,
    required this.onNext,
  });

  final ProgressManager manager;
  final LetterSpeaker speaker;
  final WordItem word;
  final VoidCallback onCompleted;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  State<WordPracticeView> createState() => _WordPracticeViewState();
}

class _WordPracticeViewState extends State<WordPracticeView> {
  int _clearToken = 0;
  bool _hasInk = false;

  /// 안내 글자 크기 (0 작게 · 1 보통 · 2 크게)
  int _guideSizeIndex = 1;

  static const List<double> _guideScales = <double>[0.82, 1.0, 1.24];

  @override
  void didUpdateWidget(covariant WordPracticeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.word.id != widget.word.id) {
      _clearToken++;
      _hasInk = false;
    }
  }

  String get _guideText =>
      widget.word.isEnglish ? widget.word.display.toUpperCase() : widget.word.display;

  void _clear() {
    setState(() {
      _clearToken++;
      _hasInk = false;
    });
  }

  void _complete() {
    widget.onCompleted();
    _clear();
  }

  @override
  Widget build(BuildContext context) {
    final word = widget.word;
    final stars = widget.manager.starsFor(word.id);
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 76,
              height: 76,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFFFE0B2), width: 2),
              ),
              child: Picture(word.picture),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          word.display,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SpeakerButton(
                        glyphId: word.id,
                        onTap: () => widget.speaker.speakText(
                          word.speak,
                          language: word.language,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: <Widget>[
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
                          '${word.display.length}글자',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.teal,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      for (var i = 0; i < 3; i++)
                        Icon(
                          i < stars
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 18,
                          color: i < stars
                              ? AppTheme.sun
                              : const Color(0xFFDDE3EC),
                        ),
                      const Spacer(),
                      GuideSizeControl(
                        index: _guideSizeIndex,
                        onChanged: (index) =>
                            setState(() => _guideSizeIndex = index),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(38),
            ),
            child: GuideTraceBoard(
              key: ValueKey<String>('guide-${word.id}'),
              text: _guideText,
              clearToken: _clearToken,
              guideScale: _guideScales[_guideSizeIndex],
              onInkChanged: (hasInk) {
                if (hasInk != _hasInk) setState(() => _hasInk = hasInk);
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            // 폰 폭에서는 버튼 이름을 빼고 아이콘만 두어 한 줄에 들어가게 한다.
            final compact = constraints.maxWidth < 470;
            return Row(
              children: <Widget>[
                RoundAction(
                  icon: Icons.refresh_rounded,
                  label: '지우기',
                  color: AppTheme.teal,
                  iconOnly: compact,
                  onTap: _clear,
                ),
                const SizedBox(width: 8),
                RoundAction(
                  icon: Icons.arrow_back_ios_new_rounded,
                  label: '이전',
                  color: AppTheme.softNavy,
                  iconOnly: compact,
                  onTap: widget.onPrevious,
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _hasInk ? _complete : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.coral,
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 14 : 18,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text(
                    '다 썼어요',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 8),
                RoundAction(
                  icon: Icons.arrow_forward_ios_rounded,
                  label: '다음',
                  color: AppTheme.coral,
                  iconOnly: compact,
                  onTap: widget.onNext,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// 안내 글자(바탕글자) 크기를 고르는 작은 버튼 묶음.
class GuideSizeControl extends StatelessWidget {
  const GuideSizeControl({
    super.key,
    required this.index,
    required this.onChanged,
  });

  /// 0 작게 · 1 보통 · 2 크게
  final int index;
  final ValueChanged<int> onChanged;

  static const List<String> labels = <String>['작게', '보통', '크게'];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '바탕글자 크기',
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE3E9F2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < labels.length; i++)
              GestureDetector(
                onTap: () => onChanged(i),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                    color: i == index ? AppTheme.coral : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      color: i == index ? Colors.white : AppTheme.softNavy,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 낱말 목록 카드 (왼쪽 패널) — 그림 + 낱말 + 별
class WordListTile extends StatelessWidget {  const WordListTile({
    super.key,
    required this.word,
    required this.selected,
    required this.stars,
    required this.onTap,
  });

  final WordItem word;
  final bool selected;
  final int stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppTheme.coral.withValues(alpha: 0.12)
          : Colors.white.withValues(alpha: 0.8),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppTheme.coral : const Color(0xFFEDF1F7),
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 34,
                height: 34,
                child: Picture(word.picture),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  word.display,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: selected ? AppTheme.coralDeep : AppTheme.navy,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List<Widget>.generate(
                  3,
                  (index) => Icon(
                    index < stars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 11,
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
