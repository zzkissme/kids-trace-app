import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/quiz_data.dart';
import '../data/quiz_variants.dart';
import '../theme/app_theme.dart';
import 'pictures.dart';
import 'quiz_shared.dart';

/// 규칙 찾기 — 반복되는 모양에서 빈칸에 올 것을 고른다.
class PatternView extends QuizViewBase<PatternActivity> {
  const PatternView({
    super.key,
    required super.manager,
    required super.speaker,
    required super.modeId,
    required super.onCelebrate,
    super.restartToken,
  });

  @override
  State<PatternView> createState() => _PatternViewState();
}

class _PatternViewState
    extends QuizState<PatternActivity, PatternView> {
  @override
  late List<PatternActivity> items =
      QuizVariants.deck(QuizVariants.patternPool, size: 6);

  @override
  void refreshItems() {
    items = QuizVariants.deck(QuizVariants.patternPool, size: 6);
  }

  @override
  String itemId(PatternActivity item) => item.id;

  @override
  Widget build(BuildContext context) {
    final activity = current;
    final choices = shuffleChoices(activity.choices);
    return Column(
      children: <Widget>[
        QuestionBanner(
          title: '다음에는 어떤 모양이 올까요?',
          subtitle: '같은 모양이 어떻게 반복되는지 살펴보세요',
          icon: Icons.auto_awesome_rounded,
          onSpeak: () => widget.speaker.speakText('다음에는 어떤 모양이 올까요?'),
        ),
        const SizedBox(height: 10),
        Expanded(
          flex: 2,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(28),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final count = activity.sequence.length;
                final gap = 8.0 * (count - 1);
                final cellWidth = (constraints.maxWidth - gap) / count;
                // 모눈 카드가 지나치게 길쭉해지지 않게 정사각형에 가깝게 둔다.
                final cellHeight = math.min(
                  constraints.maxHeight,
                  cellWidth + 36,
                );
                return Center(
                  child: SizedBox(
                    height: cellHeight,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        for (var i = 0; i < count; i++) ...<Widget>[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: _SequenceCell(
                              kind: activity.sequence[i],
                              highlight: activity.sequence[i] == null,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Row(
            children: <Widget>[
              for (var i = 0; i < choices.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: ChoiceTile(
                    label: choices[i].label,
                    picture: choices[i],
                    labelSize: 14,
                    state: stateOf(
                      choices[i].name,
                      isAnswer: choices[i] == activity.answer,
                    ),
                    onTap: () => choose(
                      choices[i].name,
                      correct: choices[i] == activity.answer,
                      symbol: activity.answer.label,
                      name: '규칙을 찾았어요',
                      detail: '규칙대로 ${activity.answer.label}이(가) 와요!',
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

class _SequenceCell extends StatelessWidget {
  const _SequenceCell({required this.kind, required this.highlight});

  final PictureKind? kind;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: highlight
            ? AppTheme.coral.withValues(alpha: 0.1)
            : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: highlight ? AppTheme.coral : const Color(0xFFEDF1F7),
          width: highlight ? 3 : 1.5,
        ),
      ),
      padding: const EdgeInsets.all(8),
      child: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: kind == null
              ? const FittedBox(
                  child: Text(
                    '?',
                    style: TextStyle(
                      fontSize: 46,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.coral,
                    ),
                  ),
                )
              : Picture(kind!),
        ),
      ),
    );
  }
}

/// 가르기·모으기 — 그림을 보며 더하고 뺀다.
class ArithmeticView extends QuizViewBase<ArithmeticActivity> {
  const ArithmeticView({
    super.key,
    required super.manager,
    required super.speaker,
    required super.modeId,
    required super.onCelebrate,
    super.restartToken,
  });

  @override
  State<ArithmeticView> createState() => _ArithmeticViewState();
}

class _ArithmeticViewState
    extends QuizState<ArithmeticActivity, ArithmeticView> {
  @override
  late List<ArithmeticActivity> items =
      QuizVariants.deck(QuizVariants.arithmeticPool, size: 8);

  @override
  void refreshItems() {
    items = QuizVariants.deck(QuizVariants.arithmeticPool, size: 8);
  }

  @override
  String itemId(ArithmeticActivity item) => item.id;

  String _question(ArithmeticActivity item) => item.addition
      ? '모두 몇 개일까요?'
      : '몇 개가 남을까요?';

  String _detail(ArithmeticActivity item) => item.addition
      ? '${item.a}개랑 ${item.b}개를 모으면 ${item.answer}개!'
      : '${item.a}개에서 ${item.b}개를 가르면 ${item.answer}개!';

  @override
  Widget build(BuildContext context) {
    final activity = current;
    final choices = shuffleChoices(activity.choices);
    return Column(
      children: <Widget>[
        QuestionBanner(
          title: _question(activity),
          subtitle: activity.addition
              ? '${activity.picture.label} ${activity.a}개랑 ${activity.b}개를 모아요'
              : '${activity.picture.label} ${activity.a}개에서 ${activity.b}개를 가져가요',
          icon: Icons.calculate_rounded,
          onSpeak: () => widget.speaker.speakText(
            activity.addition
                ? '${activity.a} 더하기 ${activity.b}는 몇 일까요?'
                : '${activity.a} 빼기 ${activity.b}는 몇 일까요?',
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              children: <Widget>[
                Expanded(child: _visual(activity)),
                const SizedBox(height: 6),
                Text(
                  '${activity.a} ${activity.addition ? '+' : '−'} ${activity.b} = ?',
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    color: AppTheme.navy,
                  ),
                ),
              ],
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
                    labelSize: 30,
                    state: stateOf(
                      '${choices[i]}',
                      isAnswer: choices[i] == activity.answer,
                    ),
                    onTap: () => choose(
                      '${choices[i]}',
                      correct: choices[i] == activity.answer,
                      symbol: '${activity.answer}',
                      name: '${activity.answer}개',
                      detail: _detail(activity),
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

  Widget _visual(ArithmeticActivity activity) {
    if (activity.addition) {
      return Row(
        children: <Widget>[
          Expanded(
            child: PictureGroup(
              count: activity.a,
              kind: activity.picture,
              columns: math.max(activity.a, activity.b).clamp(1, 5),
            ),
          ),
          const _OperatorSign(text: '+'),
          Expanded(
            child: PictureGroup(
              count: activity.b,
              kind: activity.picture,
              columns: math.max(activity.a, activity.b).clamp(1, 5),
            ),
          ),
        ],
      );
    }
    return Row(
      children: <Widget>[
        Expanded(
          child: PictureGroup(
            count: activity.a,
            kind: activity.picture,
            columns: 5,
            crossedFrom: activity.answer,
            fadedFrom: activity.answer,
          ),
        ),
        const _OperatorSign(text: '−'),
        SizedBox(
          width: 54,
          child: Center(
            child: Text(
              '${activity.b}',
              style: const TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                color: AppTheme.coralDeep,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OperatorSign extends StatelessWidget {
  const _OperatorSign({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppTheme.coral.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w900,
          color: AppTheme.coralDeep,
        ),
      ),
    );
  }
}
