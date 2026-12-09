import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/word_data.dart';
import '../engine/trace_mask.dart';
import '../services/progress_manager.dart';
import '../services/speech/letter_speaker.dart';
import '../theme/app_theme.dart';
import 'glyph_practice_view.dart';
import 'guide_text_layout.dart';
import 'guide_trace_board.dart';
import 'pictures.dart';

/// 낱말 익히기 — 그림을 보고 낱말을 읽은 뒤 안내 글씨 위에 따라 쓴다.
///
/// [다 썼어요]를 누르면 안내 글씨 모양과 견주어 판정하고, 모양을 따라 쓰지
/// 않았으면 칭찬 대신 다시 써 보자는 말을 들려준다.
class WordPracticeView extends StatefulWidget {
  const WordPracticeView({
    super.key,
    required this.manager,
    required this.speaker,
    required this.word,
    required this.onCompleted,
    required this.onPrevious,
    required this.onNext,
    this.maskOverride,
  });

  final ProgressManager manager;
  final LetterSpeaker speaker;
  final WordItem word;
  final VoidCallback onCompleted;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  /// 안내 글씨 격자를 직접 넣어 판정을 시험할 때 쓴다 (테스트용).
  final GuideTextMask? maskOverride;

  @override
  State<WordPracticeView> createState() => _WordPracticeViewState();
}

class _WordPracticeViewState extends State<WordPracticeView> {
  final GlobalKey<GuideTraceBoardState> _boardKey =
      GlobalKey<GuideTraceBoardState>();

  int _clearToken = 0;
  bool _hasInk = false;
  bool _checking = false;
  String? _hint;
  Timer? _hintTimer;

  /// 안내 글자 크기 (0 작게 · 1 보통 · 2 크게)
  int _guideSizeIndex = 1;

  static const List<double> _guideScales = <double>[0.90, 1.0, 1.06];

  @override
  void didUpdateWidget(covariant WordPracticeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.word.id != widget.word.id) {
      _clearToken++;
      _hasInk = false;
      _hint = null;
      _hintTimer?.cancel();
    }
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    super.dispose();
  }

  String get _guideText => widget.word.isEnglish
      ? widget.word.display.toUpperCase()
      : widget.word.display;

  void _clear() {
    setState(() {
      _clearToken++;
      _hasInk = false;
      _hint = null;
    });
    _hintTimer?.cancel();
  }

  /// 다 썼어요 — 안내 글씨 모양을 따라 썼는지 견주어 본다.
  Future<void> _complete() async {
    if (_checking) return;
    final board = _boardKey.currentState;
    if (board == null || !_hasInk) return;
    setState(() => _checking = true);
    ShapeTraceResult result;
    try {
      result = await board.validateInk();
    } finally {
      if (mounted) setState(() => _checking = false);
    }
    if (!mounted) return;
    if (result.passed) {
      widget.onCompleted();
      _clear();
      return;
    }
    HapticFeedback.selectionClick();
    _showHint(result.message);
  }

  void _showHint(String message) {
    _hintTimer?.cancel();
    setState(() => _hint = message);
    _hintTimer = Timer(const Duration(seconds: 6), () {
      if (!mounted) return;
      setState(() => _hint = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final word = widget.word;
    return LayoutBuilder(
      builder: (context, constraints) {
        // 세로가 짧은 태블릿 가로 화면에서는 머리말을 납작하게 줄여
        // 글씨 칸에 자리를 더 준다.
        final compact = constraints.maxHeight < 560 || constraints.maxWidth < 620;
        final tiny = constraints.maxHeight < 300;
        return Column(
          children: <Widget>[
            if (!tiny)
              _WordHeader(
                word: word,
                stars: widget.manager.starsFor(word.id),
                compact: compact,
                guideSizeIndex: _guideSizeIndex,
                onGuideSizeChanged: (index) =>
                    setState(() => _guideSizeIndex = index),
                onSpeak: () => widget.speaker.speakText(
                  word.speak,
                  language: word.language,
                ),
              )
            else
              _TinyHeader(
                word: word,
                guideSizeIndex: _guideSizeIndex,
                onGuideSizeChanged: (index) =>
                    setState(() => _guideSizeIndex = index),
                onSpeak: () => widget.speaker.speakText(
                  word.speak,
                  language: word.language,
                ),
              ),
            SizedBox(height: tiny ? 2 : (compact ? 4 : 8)),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: GuideTraceBoard(
                  key: _boardKey,
                  text: _guideText,
                  clearToken: _clearToken,
                  guideScale: _guideScales[_guideSizeIndex],
                  maskOverride: widget.maskOverride,
                  onInkChanged: (hasInk) {
                    if (hasInk != _hasInk || (hasInk && _hint != null)) {
                      setState(() {
                        _hasInk = hasInk;
                        if (hasInk) _hint = null;
                      });
                    }
                  },
                ),
              ),
            ),
            if (_hint != null) ...<Widget>[
              const SizedBox(height: 8),
              _HintBanner(message: _hint!),
            ],
            SizedBox(height: compact ? 6 : 10),
            _WordActions(
              compact: compact,
              checking: _checking,
              canComplete: _hasInk && !_checking,
              onClear: _clear,
              onPrevious: widget.onPrevious,
              onNext: widget.onNext,
              onComplete: _complete,
            ),
          ],
        );
      },
    );
  }
}

/// 낱말 머리말 — 그림, 낱말, 읽기 버튼, 별, 안내 글자 크기.
class _WordHeader extends StatelessWidget {
  const _WordHeader({
    required this.word,
    required this.stars,
    required this.compact,
    required this.guideSizeIndex,
    required this.onGuideSizeChanged,
    required this.onSpeak,
  });

  final WordItem word;
  final int stars;
  final bool compact;
  final int guideSizeIndex;
  final ValueChanged<int> onGuideSizeChanged;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final pictureSize = compact ? 54.0 : 76.0;
    return Row(
      children: <Widget>[
        Container(
          width: pictureSize,
          height: pictureSize,
          padding: EdgeInsets.all(compact ? 6 : 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(compact ? 18 : 22),
            border: Border.all(color: const Color(0xFFFFE0B2), width: 2),
          ),
          child: Picture(word.picture),
        ),
        SizedBox(width: compact ? 10 : 12),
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
                      style: TextStyle(
                        fontSize: compact ? 26 : 34,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SpeakerButton(glyphId: word.id, onTap: onSpeak),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: <Widget>[
                  if (!compact) ...<Widget>[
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
                  ],
                  for (var i = 0; i < 3; i++)
                    Icon(
                      i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: compact ? 16 : 18,
                      color: i < stars ? AppTheme.sun : const Color(0xFFDDE3EC),
                    ),
                  const Spacer(),
                  GuideSizeControl(
                    index: guideSizeIndex,
                    onChanged: onGuideSizeChanged,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 아주 납작한 화면용 머리말 — 낱말 이름과 크기 버튼만 한 줄로.
class _TinyHeader extends StatelessWidget {
  const _TinyHeader({
    required this.word,
    required this.guideSizeIndex,
    required this.onGuideSizeChanged,
    required this.onSpeak,
  });

  final WordItem word;
  final int guideSizeIndex;
  final ValueChanged<int> onGuideSizeChanged;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Flexible(
          child: Text(
            word.display,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          onPressed: onSpeak,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.volume_up_rounded, color: AppTheme.teal),
          tooltip: '낱말 소리 듣기',
        ),
        const Spacer(),
        GuideSizeControl(
          index: guideSizeIndex,
          onChanged: onGuideSizeChanged,
        ),
      ],
    );
  }
}

/// 다시 써 보자는 안내 — 칭찬 대신 다정하게 한마디.
class _HintBanner extends StatelessWidget {
  const _HintBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1E6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFD3B6)),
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
              message,
              style: const TextStyle(
                fontSize: 15,
                height: 1.35,
                fontWeight: FontWeight.w800,
                color: Color(0xFF8A4B22),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 아래 버튼 줄 — 지우기 · 이전 · 다 썼어요 · 다음.
class _WordActions extends StatelessWidget {
  const _WordActions({
    required this.compact,
    required this.checking,
    required this.canComplete,
    required this.onClear,
    required this.onPrevious,
    required this.onNext,
    required this.onComplete,
  });

  final bool compact;
  final bool checking;
  final bool canComplete;
  final VoidCallback onClear;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        RoundAction(
          icon: Icons.refresh_rounded,
          label: '지우기',
          color: AppTheme.teal,
          iconOnly: compact,
          onTap: onClear,
        ),
        const SizedBox(width: 8),
        RoundAction(
          icon: Icons.arrow_back_ios_new_rounded,
          label: '이전',
          color: AppTheme.softNavy,
          iconOnly: compact,
          onTap: onPrevious,
        ),
        const Spacer(),
        FilledButton.icon(
          onPressed: canComplete ? onComplete : null,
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
          icon: checking
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.check_rounded),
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
          onTap: onNext,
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
class WordListTile extends StatelessWidget {
  const WordListTile({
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
