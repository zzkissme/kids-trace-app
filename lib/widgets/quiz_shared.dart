import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/quiz_data.dart';
import '../models/celebration.dart';
import '../services/progress_manager.dart';
import '../services/speech/letter_speaker.dart';
import '../theme/app_theme.dart';
import 'glyph_practice_view.dart';
import 'pictures.dart';

/// 보기 카드의 상태.
enum ChoiceState { idle, correct, wrong }

/// 문제 화면의 공통 뼈대. 문제 목록과 진도 id 규칙만 정하면 된다.
abstract class QuizViewBase<T> extends StatefulWidget {
  const QuizViewBase({
    super.key,
    required this.manager,
    required this.speaker,
    required this.modeId,
    required this.onCelebrate,
    this.restartToken = 0,
  });

  final ProgressManager manager;
  final LetterSpeaker speaker;

  /// 진도 id 앞부분 (예: m_counting)
  final String modeId;

  final ValueChanged<CelebrationRequest> onCelebrate;

  /// 이 값이 바뀌면 판을 새로 시작한다 (다시 눌렀을 때 문제를 새로 섞는다).
  final int restartToken;
}

/// 문제 넘김·정답 처리·별 기록을 한곳에서 맡는 공통 상태.
///
/// 문제 화면의 State 는 모두 이 클래스를 상속해, 문제 목록만 정해 주면 된다.
abstract class QuizState<T, W extends QuizViewBase<T>> extends State<W> {
  int index = 0;
  String? selectedId;

  /// 이번 판에 낼 문제 순서. 화면에 들어올 때, 한 바퀴 다 돌 때,
  /// 다시 눌렀을 때마다 새로 섞는다.
  late List<int> order = _makeOrder();

  /// 보기 카드 순서를 섞는 데 쓰는 판 씨앗 (같은 판에서는 순서가 그대로)
  late int _shuffleSeed = math.Random().nextInt(1 << 30);

  /// 몇 번째 판인지 (판마다 문제와 보기가 새로 섞인다)
  int get round => _round;
  int _round = 0;

  List<int> _makeOrder() {
    final list = List<int>.generate(items.length, (position) => position);
    list.shuffle(math.Random());
    return list;
  }

  @override
  void didUpdateWidget(covariant W oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restartToken != widget.restartToken) {
      // 다시 눌렀을 때 — 이번에는 setState 없이 상태만 새로 잡는다(곧 다시 그려진다).
      _resetRound();
      onQuestionChanged();
    }
  }

  void _resetRound() {
    refreshItems();
    order = _makeOrder();
    _shuffleSeed = math.Random().nextInt(1 << 30);
    _round += 1;
    index = 0;
    selectedId = null;
    answeredCorrectly = false;
  }

  /// 새 판에 낼 문제를 다시 준비한다.
  ///
  /// 문제 풀이 화면은 여기서 문제를 풀에서 새로 뽑아, 판이 바뀌면
  /// 순서뿐 아니라 문제 자체도 달라지게 한다.
  @protected
  void refreshItems() {}

  /// 판을 새로 시작한다 — 다른 문제를 다른 순서로, 보기 순서도 새로 섞어서 낸다.
  void startNewRound() {
    if (!mounted) return;
    setState(_resetRound);
    onQuestionChanged();
  }

  /// 한 번 맞히면 그 문제는 잠근다. 틀렸을 때는 다시 고를 수 있다.
  bool answeredCorrectly = false;

  bool get isAnswered => answeredCorrectly;

  List<T> get items;

  /// 문제 하나의 고유 id (진도 저장에 쓴다)
  String itemId(T item);

  T get current => items[order[index]];

  /// 보기 순서를 이번 판 기준으로 한 번 섞어 준다 (정답은 그대로 따라간다).
  List<R> shuffleChoices<R>(List<R> choices) =>
      QuizData.shuffledList(choices, _shuffleSeed);

  String progressIdOf(T item) =>
      QuizData.progressId(widget.modeId, itemId(item));

  int starsOf(T item) => widget.manager.starsFor(progressIdOf(item));

  int get starsForCurrent => starsOf(current);

  /// 보기를 골랐을 때. 정답이면 별을 주고 축하 팝업을 띄운다.
  ///
  /// 틀리면 빨간 표시만 하고 다시 고를 수 있게 둔다.
  void choose(
    String choiceId, {
    required bool correct,
    required String symbol,
    required String name,
    String? detail,
  }) {
    if (answeredCorrectly) return;
    setState(() {
      selectedId = choiceId;
      if (correct) answeredCorrectly = true;
    });
    final id = progressIdOf(current);
    if (correct) {
      widget.manager.recordLetterCompleted(id, strokeCount: 1);
      widget.onCelebrate(
        CelebrationRequest(
          symbol: symbol,
          name: name,
          detail: detail ?? '정답이에요!',
          nextLabel: '다음 문제',
          stars: widget.manager.starsFor(id),
          onNext: nextQuestion,
          onRetry: retryCurrent,
        ),
      );
    } else {
      widget.manager.recordAttempt(id);
    }
  }

  void retryCurrent() {
    if (!mounted) return;
    setState(() {
      selectedId = null;
      answeredCorrectly = false;
    });
  }

  void nextQuestion() {
    if (!mounted) return;
    // 마지막 문제 다음에는 같은 순서를 다시 보여 주지 않고
    // 새 판을 섞어 낸다 (문제 순서와 보기 순서가 모두 바뀐다).
    if (index + 1 >= items.length) {
      startNewRound();
      return;
    }
    setState(() {
      index += 1;
      selectedId = null;
      answeredCorrectly = false;
    });
    onQuestionChanged();
  }

  void previousQuestion() {
    if (!mounted) return;
    setState(() {
      index = (index - 1 + items.length) % items.length;
      selectedId = null;
      answeredCorrectly = false;
    });
    onQuestionChanged();
  }

  /// 문제가 바뀐 뒤 할 일 (소리 퀴즈는 새 문제를 읽어 준다)
  void onQuestionChanged() {}

  /// 보기 카드 하나의 상태
  ChoiceState stateOf(String choiceId, {required bool isAnswer}) {
    if (selectedId != choiceId) {
      return answeredCorrectly && isAnswer
          ? ChoiceState.correct
          : ChoiceState.idle;
    }
    return isAnswer ? ChoiceState.correct : ChoiceState.wrong;
  }
}

/// 문제 위쪽의 질문 띠.
class QuestionBanner extends StatelessWidget {
  const QuestionBanner({
    super.key,
    required this.title,
    this.subtitle,
    this.icon = Icons.help_rounded,
    this.onSpeak,
    this.speakLabel = '문제 읽어 주기',
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback? onSpeak;
  final String speakLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppTheme.coral.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppTheme.coralDeep, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.softNavy,
                    ),
                  ),
              ],
            ),
          ),
          if (onSpeak != null)
            SpeakerButton(
              glyphId: 'quiz-question',
              onTap: onSpeak!,
            ),
        ],
      ),
    );
  }
}

/// 보기 카드 한 장 (숫자·글자·그림).
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.label,
    this.picture,
    this.state = ChoiceState.idle,
    this.onTap,
    this.labelSize = 34,
  });

  final String label;
  final PictureKind? picture;
  final ChoiceState state;
  final VoidCallback? onTap;
  final double labelSize;

  @override
  Widget build(BuildContext context) {
    final Color border = switch (state) {
      ChoiceState.correct => const Color(0xFF63D471),
      ChoiceState.wrong => const Color(0xFFEF6C6C),
      ChoiceState.idle => const Color(0xFFE3E9F2),
    };
    final Color background = switch (state) {
      ChoiceState.correct => const Color(0xFFEAF8EF),
      ChoiceState.wrong => const Color(0xFFFFEFEF),
      ChoiceState.idle => Colors.white,
    };
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: border,
              width: state == ChoiceState.idle ? 1.5 : 3,
            ),
          ),
          padding: const EdgeInsets.all(8),
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      if (picture != null) ...<Widget>[
                        Expanded(
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: Picture(picture!),
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: labelSize,
                          fontWeight: FontWeight.w900,
                          color: state == ChoiceState.correct
                              ? const Color(0xFF2E9E52)
                              : state == ChoiceState.wrong
                              ? const Color(0xFFD34545)
                              : AppTheme.navy,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // 정답 표시는 글자를 가리지 않도록 오른쪽 위 모서리에 둔다.
              if (state == ChoiceState.correct)
                const Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF63D471),
                    size: 26,
                  ),
                ),
              if (state == ChoiceState.wrong)
                const Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(
                    Icons.cancel_rounded,
                    color: Color(0xFFEF6C6C),
                    size: 26,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 문제 아래 이전·다음 줄.
class QuizNavBar extends StatelessWidget {
  const QuizNavBar({
    super.key,
    required this.index,
    required this.total,
    required this.stars,
    required this.onPrevious,
    required this.onNext,
  });

  final int index;
  final int total;
  final int stars;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        RoundAction(
          icon: Icons.arrow_back_ios_new_rounded,
          label: '이전',
          color: AppTheme.softNavy,
          onTap: onPrevious,
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE3E9F2)),
          ),
          child: Text(
            '${index + 1} / $total',
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppTheme.softNavy,
            ),
          ),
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
                const Text(
                  '맞혔어요!',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.coralDeep,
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

/// 정답을 맞히지 못했을 때 잠깐 보여 주는 말풍선.
class FeedbackPill extends StatelessWidget {
  const FeedbackPill({super.key, required this.message, required this.onClose});

  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
        decoration: BoxDecoration(
          color: AppTheme.navy.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.lightbulb_rounded, color: AppTheme.sun, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              onPressed: onClose,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

/// 그림을 여러 개 늘어놓는 판 (수 세기 · 비교).
class PictureGroup extends StatelessWidget {
  const PictureGroup({
    super.key,
    required this.count,
    required this.kind,
    this.columns = 5,
    this.fadedFrom,
    this.crossedFrom,
  });

  final int count;
  final PictureKind kind;
  final int columns;

  /// 이 번호부터는 흐리게 그린다 (뺄셈에서 가져간 사물)
  final int? fadedFrom;

  /// 이 번호부터는 X 표시를 한다 (뺄셈)
  final int? crossedFrom;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final rows = (count / columns).ceil();
        final byWidth = constraints.maxWidth / columns;
        final byHeight = constraints.maxHeight / rows;
        final side = (byWidth < byHeight ? byWidth : byHeight) * 0.86;
        final faded = fadedFrom;
        final crossed = crossedFrom;
        return Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            runAlignment: WrapAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: <Widget>[
            for (var i = 0; i < count; i++)
              SizedBox(
                width: side,
                height: side,
                child: Opacity(
                  opacity: faded != null && i >= faded ? 0.35 : 1,
                  child: Stack(
                    children: <Widget>[
                      Positioned.fill(child: Picture(kind)),
                      if (crossed != null && i >= crossed)
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _CrossPainter(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CrossPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE05252)
      ..strokeWidth = size.shortestSide * 0.09
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.12, size.height * 0.12),
      Offset(size.width * 0.88, size.height * 0.88),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 0.88, size.height * 0.12),
      Offset(size.width * 0.12, size.height * 0.88),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CrossPainter oldDelegate) => false;
}
