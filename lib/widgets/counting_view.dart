import 'package:flutter/material.dart';

import '../data/quiz_data.dart';
import '../data/quiz_variants.dart';
import '../theme/app_theme.dart';
import 'pictures.dart';
import 'quiz_shared.dart';

/// 그림이 몇 개인지 세어 숫자를 고르는 놀이.
class CountingView extends QuizViewBase<CountingActivity> {
  const CountingView({
    super.key,
    required super.manager,
    required super.speaker,
    required super.modeId,
    required super.onCelebrate,
    super.restartToken,
  });

  @override
  State<CountingView> createState() => _CountingViewState();
}

class _CountingViewState
    extends QuizState<CountingActivity, CountingView> {
  @override
  late List<CountingActivity> items =
      QuizVariants.deck(QuizVariants.countingPool, size: 8);

  @override
  void refreshItems() {
    items = QuizVariants.deck(QuizVariants.countingPool, size: 8);
  }

  @override
  String itemId(CountingActivity item) => item.id;

  @override
  Widget build(BuildContext context) {
    final activity = current;
    final choices = shuffleChoices(activity.choices);
    return Column(
      children: <Widget>[
        QuestionBanner(
          title: '그림이 몇 개일까요?',
          subtitle: '하나씩 짚으며 세어 보고 숫자를 골라요',
          icon: Icons.filter_9_plus_rounded,
          onSpeak: () => widget.speaker.speakText('몇 개일까요?'),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(28),
            ),
            child: PictureGroup(
              count: activity.count,
              kind: activity.picture,
              columns: activity.count > 5 ? 5 : activity.count,
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 92,
          child: Row(
            children: <Widget>[
              for (var i = 0; i < choices.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: ChoiceTile(
                    label: '${choices[i]}',
                    state: stateOf(
                      '${choices[i]}',
                      isAnswer: choices[i] == activity.count,
                    ),
                    labelSize: 30,
                    onTap: () => choose(
                      '${choices[i]}',
                      correct: choices[i] == activity.count,
                      symbol: '${activity.count}',
                      name: '${activity.count}개',
                      detail: '${activity.count}개를 정확히 세었어요!',
                    ),
                  ),
                ),
              ],
            ],
          ),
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
}

/// 비교 놀이 (많고 적음)
class CompareView extends QuizViewBase<CompareActivity> {
  const CompareView({
    super.key,
    required super.manager,
    required super.speaker,
    required super.modeId,
    required super.onCelebrate,
    super.restartToken,
  });

  @override
  State<CompareView> createState() => _CompareViewState();
}

class _CompareViewState
    extends QuizState<CompareActivity, CompareView> {
  @override
  late List<CompareActivity> items =
      QuizVariants.deck(QuizVariants.comparePool, size: 6);

  @override
  void refreshItems() {
    items = QuizVariants.deck(QuizVariants.comparePool, size: 6);
  }

  @override
  String itemId(CompareActivity item) => item.id;

  @override
  Widget build(BuildContext context) {
    final activity = current;
    return Column(
      children: <Widget>[
        QuestionBanner(
          title: '어느 쪽이 더 많을까요?',
          subtitle: '그림이 많은 쪽을 눌러 보세요',
          icon: Icons.balance_rounded,
          onSpeak: () => widget.speaker.speakText('어느 쪽이 더 많을까요?'),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Row(
            children: <Widget>[
              Expanded(
                child: _ComparePanel(
                  count: activity.left,
                  kind: activity.picture,
                  state: stateOf('left', isAnswer: activity.leftIsMore),
                  onTap: () => choose(
                    'left',
                    correct: activity.leftIsMore,
                    symbol: '${activity.left} : ${activity.right}',
                    name: '왼쪽이 더 많아요',
                    detail: '왼쪽 ${activity.left}개가 오른쪽 ${activity.right}개보다 많아요!',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ComparePanel(
                  count: activity.right,
                  kind: activity.picture,
                  state: stateOf('right', isAnswer: !activity.leftIsMore),
                  onTap: () => choose(
                    'right',
                    correct: !activity.leftIsMore,
                    symbol: '${activity.left} : ${activity.right}',
                    name: '오른쪽이 더 많아요',
                    detail: '오른쪽 ${activity.right}개가 왼쪽 ${activity.left}개보다 많아요!',
                  ),
                ),
              ),
            ],
          ),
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
}

class _ComparePanel extends StatelessWidget {
  const _ComparePanel({
    required this.count,
    required this.kind,
    required this.state,
    required this.onTap,
  });

  final int count;
  final PictureKind kind;
  final ChoiceState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color border = switch (state) {
      ChoiceState.correct => const Color(0xFF63D471),
      ChoiceState.wrong => const Color(0xFFEF6C6C),
      ChoiceState.idle => Colors.white,
    };
    return Material(
      color: Colors.white.withValues(alpha: 0.8),
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: border,
              width: state == ChoiceState.idle ? 2 : 4,
            ),
          ),
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: PictureGroup(
                  count: count,
                  kind: kind,
                  columns: count > 6 ? 4 : 3,
                ),
              ),
              if (state != ChoiceState.idle)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(
                    state == ChoiceState.correct
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: state == ChoiceState.correct
                        ? const Color(0xFF63D471)
                        : const Color(0xFFEF6C6C),
                    size: 30,
                  ),
                ),
              const Positioned(
                left: 0,
                bottom: 0,
                child: _PanelHint(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PanelHint extends StatelessWidget {
  const _PanelHint();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Icon(
        Icons.touch_app_rounded,
        size: 18,
        color: AppTheme.softNavy.withValues(alpha: 0.5),
      ),
    );
  }
}
