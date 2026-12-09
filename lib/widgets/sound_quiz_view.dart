import 'package:flutter/material.dart';

import '../data/quiz_data.dart';
import '../data/quiz_variants.dart';
import '../theme/app_theme.dart';
import 'quiz_shared.dart';

/// 소리 퀴즈 — 들려주는 글자·낱말을 보고 카드에서 찾는다.
class SoundQuizView extends QuizViewBase<SoundQuizItem> {
  const SoundQuizView({
    super.key,
    required super.manager,
    required super.speaker,
    required super.modeId,
    required super.onCelebrate,
    super.restartToken,
  });

  @override
  State<SoundQuizView> createState() => _SoundQuizViewState();
}

class _SoundQuizViewState
    extends QuizState<SoundQuizItem, SoundQuizView> {
  @override
  late List<SoundQuizItem> items =
      QuizVariants.deck(QuizVariants.soundPool, size: 10);

  @override
  void refreshItems() {
    items = QuizVariants.deck(QuizVariants.soundPool, size: 10);
  }

  @override
  String itemId(SoundQuizItem item) => item.id;

  @override
  void initState() {
    super.initState();
    _speakCurrent();
  }

  @override
  void onQuestionChanged() => _speakCurrent();

  void _speakCurrent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.speaker.speakText(
        current.spokenText,
        language: current.language,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final item = current;
    final hasPictures = item.options.any((option) => option.picture != null);
    return Column(
      children: <Widget>[
        QuestionBanner(
          title: '무엇일까요?',
          subtitle: '소리를 듣고 똑같은 카드를 골라요',
          icon: Icons.hearing_rounded,
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: <Color>[AppTheme.teal, Color(0xFF7FD8CB)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: IconButton(
                  onPressed: _speakCurrent,
                  tooltip: '다시 듣기',
                  icon: const Icon(
                    Icons.volume_up_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  '스피커를 누르면 몇 번이든 다시 들을 수 있어요.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.softNavy,
                  ),
                ),
              ),
              if (starsForCurrent > 0)
                const Icon(
                  Icons.emoji_events_rounded,
                  color: AppTheme.sun,
                  size: 26,
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: hasPictures
              ? _buildPictureGrid(item)
              : _buildLetterGrid(item),
        ),
        const SizedBox(height: 10),
        QuizNavBar(
          index: index,
          total: items.length,
          stars: starsForCurrent,
          onPrevious: previousQuestion,
          onNext: nextQuestion,
        ),
      ],
    );
  }

  Widget _buildPictureGrid(SoundQuizItem item) {
    final options = shuffleChoices(item.options);
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalGap = 10.0;
        final verticalGap = 10.0;
        final cellWidth = (constraints.maxWidth - horizontalGap) / 2;
        final cellHeight = (constraints.maxHeight - verticalGap) / 2;
        return Wrap(
          spacing: horizontalGap,
          runSpacing: verticalGap,
          children: <Widget>[
            for (final option in options)
              SizedBox(
                width: cellWidth,
                height: cellHeight,
                child: ChoiceTile(
                  label: option.label,
                  picture: option.picture,
                  labelSize: 17,
                  state: stateOf(
                    option.id,
                    isAnswer: option.id == item.answerId,
                  ),
                  onTap: () => choose(
                    option.id,
                    correct: option.id == item.answerId,
                    symbol: option.picture?.label ?? option.label,
                    name: option.label,
                    detail: '${option.label}, 잘 찾았어요!',
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildLetterGrid(SoundQuizItem item) {
    final options = shuffleChoices(item.options);
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final cellWidth = (constraints.maxWidth - gap) / 2;
        final cellHeight = (constraints.maxHeight - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: <Widget>[
            for (final option in options)
              SizedBox(
                width: cellWidth,
                height: cellHeight,
                child: ChoiceTile(
                  label: option.label,
                  labelSize: 72,
                  state: stateOf(
                    option.id,
                    isAnswer: option.id == item.answerId,
                  ),
                  onTap: () => choose(
                    option.id,
                    correct: option.id == item.answerId,
                    symbol: option.label,
                    name: option.label,
                    detail: '${option.label}, 잘 찾았어요!',
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
