import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/alphabet_data.dart';
import '../data/glyph_data.dart';
import '../data/practice_input.dart';
import '../data/quiz_data.dart';
import '../data/quiz_variants.dart';
import '../data/shape_data.dart';
import '../data/syllable_composer.dart';
import '../data/word_data.dart';
import '../models/celebration.dart';
import '../models/child_profile.dart';
import '../models/glyph.dart';
import '../models/learning.dart';
import '../services/cloud/sync_controller.dart';
import '../services/custom_words.dart';
import '../services/fullscreen/fullscreen.dart';
import '../services/progress_manager.dart';
import '../services/progress_store_base.dart';
import '../services/speech/letter_speaker.dart';
import '../theme/app_theme.dart';
import '../widgets/account_sheet.dart';
import '../widgets/assembly_view.dart';
import '../widgets/celebration_overlay.dart';
import '../widgets/counting_view.dart';
import '../widgets/custom_word_chip.dart';
import '../widgets/glyph_practice_view.dart';
import '../widgets/guide_text_layout.dart';
import '../widgets/korean_word_view.dart';
import '../widgets/pattern_view.dart';
import '../widgets/pictures.dart';
import '../widgets/practice_pad.dart';
import '../widgets/sound_quiz_view.dart';

/// 따라쓰기 놀이터 화면.
///
/// 위쪽에서 과목(국어·영어·수학)을 고르고, 왼쪽(또는 위)에서 세부 메뉴를 고른다.
/// 본문은 세부 메뉴의 종류에 따라 따라쓰기 판·자모 조립·낱말·퀴즈 화면으로 바뀐다.
class TracingScreen extends StatefulWidget {
  const TracingScreen({
    super.key,
    required this.manager,
    this.words,
    this.sync,
    this.speaker,
    this.initialSubject = Subject.korean,
    this.initialModeId,
    this.wordMaskOverride,
  });

  final ProgressManager manager;

  /// 내 단어 목록 (연습장과 낱말 놀이가 같이 쓴다)
  final CustomWordManager? words;

  /// 로그인·동기화 (없으면 기기 저장만)
  final SyncController? sync;

  /// 글자 읽기 도우미. 테스트에서 기록용 엔진을 넣을 수 있도록 열어 둔다.
  final LetterSpeaker? speaker;

  /// 처음 열 때 보여 줄 과목 (테스트·딥링크용)
  final Subject initialSubject;

  /// 처음 열 때 보여 줄 세부 메뉴 id
  final String? initialModeId;

  /// 낱말 판정용 안내 글씨 격자를 직접 넣을 때 (테스트용)
  final GuideTextMask? wordMaskOverride;

  @override
  State<TracingScreen> createState() => _TracingScreenState();
}

class _TracingScreenState extends State<TracingScreen> {
  late Subject _subject = widget.initialSubject;
  late LearningMode _mode = widget.initialModeId == null
      ? LearningModes.firstOf(widget.initialSubject)
      : (LearningModes.all.firstWhere(
          (mode) => mode.id == widget.initialModeId,
          orElse: () => LearningModes.firstOf(widget.initialSubject),
        ));

  String _selectedId = GlyphData.consonants.first.id;
  String _selectedWordId = WordData.korean.first.id;
  String _consonantId = GlyphData.consonants.first.id;
  String _vowelId = GlyphData.vowels.first.id;

  int _strokeIndex = 0;
  int _restartToken = 0;
  bool _attemptRecorded = false;

  /// 숫자 메뉴에서 지금 보고 있는 구간의 시작 인덱스 (0 → 1~10, 10 → 11~20 …).
  int _numberRangeStart = 0;

  /// 전체화면(집중) 모드 — 머리말·메뉴를 숨기고 놀이 판에 자리를 다 준다.
  bool _focusMode = false;

  /// 놀이 판을 전체화면 전환 뒤에도 같은 요소로 이어 붙이는 열쇠
  final GlobalKey _stageKey = GlobalKey();

  /// 축하 팝업은 화면 전체 위에 띄운다.
  CelebrationRequest? _celebration;
  int _celebrationSerial = 0;

  late final LetterSpeaker _speaker = widget.speaker ?? LetterSpeaker();

  /// 내 단어 — 넣어 주지 않으면 이 화면 안에서만 쓰는 빈 목록
  late final CustomWordManager _customWords =
      widget.words ?? CustomWordManager(store: MemoryProgressStore());

  /// 로그인·동기화 — 넣어 주지 않으면 클라우드 없이 기기 저장만
  late final SyncController _sync =
      widget.sync ?? SyncController(progress: _manager, words: _customWords);

  ProgressManager get _manager => widget.manager;

  static const int _numberPageSize = 10;

  @override
  void initState() {
    super.initState();
    _subject = _mode.subject;
    _syncGlyphSelection();
    // 연습장에서 저장한 단어가 낱말 놀이에도 바로 보이도록
    _customWords.addListener(_onCustomWordsChanged);
    // 브라우저에서 Esc 등으로 전체화면을 벗어나면 화면도 원래대로 돌린다.
    Fullscreen.watch((active) {
      if (!mounted) return;
      if (!active && _focusMode) setState(() => _focusMode = false);
    });
  }

  void _onCustomWordsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _customWords.removeListener(_onCustomWordsChanged);
    _speaker.stop();
    if (_focusMode) Fullscreen.exit();
    super.dispose();
  }

  /// 전체화면 켜기/끄기 — 브라우저 전체화면을 먼저 시도하고, 막힌 브라우저에서는
  /// 앱 화면만 넓혀 쓰게 한 뒤 방법을 알려 준다.
  Future<void> _toggleFullscreen() async {
    if (_focusMode) {
      await Fullscreen.exit();
      if (!mounted) return;
      setState(() => _focusMode = false);
      return;
    }
    final expanded = await Fullscreen.enter();
    if (!mounted) return;
    setState(() => _focusMode = true);
    if (expanded) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            "사파리에서는 공유 버튼 → '홈 화면에 추가'로 열면 전체화면으로 쓸 수 있어요",
          ),
          duration: Duration(seconds: 7),
        ),
      );
  }

  // ------------------------------------------------------------ 목록·선택

  List<LearningMode> get _modes => LearningModes.of(_subject);

  /// 지금 메뉴가 보여 줄 글자 목록 (글자 메뉴가 아니면 빈 목록).
  List<GlyphDefinition> get _glyphs {
    switch (_mode.id) {
      case 'k_consonant':
        return GlyphData.consonants;
      case 'k_vowel':
        return GlyphData.vowels;
      case 'k_syllable':
        return GlyphData.syllables;
      case 'm_number':
        return GlyphData.numbers;
      case 'e_alphabet':
        return AlphabetData.letters;
      case 'm_shape':
        return ShapeData.shapes;
      default:
        return const <GlyphDefinition>[];
    }
  }

  GlyphDefinition get _consonant => GlyphData.byId(_consonantId) ??
      GlyphData.consonants.first;

  GlyphDefinition get _vowel =>
      GlyphData.byId(_vowelId) ?? GlyphData.vowels.first;

  GlyphDefinition get _composedSyllable =>
      SyllableComposer.compose(_consonant, _vowel);

  /// 지금 따라 쓰는 글자.
  GlyphDefinition get _activeGlyph {
    if (_mode.kind == ModeKind.assembly) return _composedSyllable;
    final list = _glyphs;
    for (final glyph in list) {
      if (glyph.id == _selectedId) return glyph;
    }
    return list.first;
  }

  List<WordItem> get _words => WordData.of(_subject);

  /// 저장해 둔 내 단어 (현재 과목의 단어 놀이에서도 함께 쓴다)
  List<WordItem> get _customWordItems => _customWords.words
      .map(WordData.customWord)
      .toList(growable: false);

  /// 내 단어 + 기본 낱말 (이전·다음으로 넘길 때 쓰는 목록)
  List<WordItem> get _wordAll =>
      <WordItem>[..._customWordItems, ..._words];

  WordItem get _activeWord {
    for (final word in _words) {
      if (word.id == _selectedWordId) return word;
    }
    for (final word in _customWordItems) {
      if (word.id == _selectedWordId) return word;
    }
    return _words.first;
  }

  /// 연습장·낱말 놀이에서 함께 쓰는 내 단어 편집
  Future<void> _addCustomWordDialog() async {
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _CustomWordDialog(words: _customWords),
    );
    if (saved == null || !mounted) return;
    setState(() {
      _selectedWordId = WordData.customWord(
        CustomWord(text: PracticeInput.clean(saved), createdAt: DateTime.now()),
      ).id;
    });
  }

  Future<void> _removeCustomWord(WordItem word) async {
    await _customWords.remove(word.display);
    if (!mounted) return;
    if (_selectedWordId == word.id) {
      setState(() => _selectedWordId = _words.first.id);
    }
  }

  /// 메뉴를 바꾸면 그 메뉴의 첫 글자·첫 낱말로 맞춘다.
  void _syncGlyphSelection() {
    if (_mode.kind == ModeKind.glyph && _glyphs.isNotEmpty) {
      _selectedId = _glyphs.first.id;
    }
    if (_mode.kind == ModeKind.word) {
      final words = WordData.of(_subject);
      if (words.isNotEmpty) _selectedWordId = words.first.id;
    }
    _syncNumberRange();
  }

  void _syncNumberRange() {
    if (_mode.id != 'm_number') {
      _numberRangeStart = 0;
      return;
    }
    final index = GlyphData.numbers.indexWhere(
      (glyph) => glyph.id == _selectedId,
    );
    _numberRangeStart =
        index < 0 ? 0 : (index ~/ _numberPageSize) * _numberPageSize;
  }

  List<GlyphDefinition> get _visibleGlyphs {
    final all = _glyphs;
    if (_mode.id != 'm_number') return all;
    final start = _numberRangeStart.clamp(0, all.length - 1);
    final end = math.min(start + _numberPageSize, all.length);
    return all.sublist(start, end);
  }

  void _switchSubject(Subject subject) {
    if (subject == _subject) return;
    setState(() {
      _subject = subject;
      _mode = LearningModes.firstOf(subject);
      _strokeIndex = 0;
      _restartToken++;
      _attemptRecorded = false;
      _celebration = null;
      _syncGlyphSelection();
    });
    _speakCurrentIfGlyphMode();
  }

  void _switchMode(LearningMode mode) {
    if (mode.id == _mode.id) {
      // 같은 놀이를 한 번 더 누르면 퀴즈는 새 판으로 다시 시작한다.
      if (_isQuiz(mode.kind)) {
        setState(() => _restartToken++);
      }
      return;
    }
    setState(() {
      _mode = mode;
      _strokeIndex = 0;
      _restartToken++;
      _attemptRecorded = false;
      _celebration = null;
      _syncGlyphSelection();
    });
    _speakCurrentIfGlyphMode();
  }

  static bool _isQuiz(ModeKind kind) =>
      kind == ModeKind.soundQuiz ||
      kind == ModeKind.counting ||
      kind == ModeKind.comparing ||
      kind == ModeKind.pattern ||
      kind == ModeKind.arithmetic;

  void _speakCurrentIfGlyphMode() {
    if (_mode.kind == ModeKind.glyph) {
      _speaker.speakGlyph(_activeGlyph);
    } else if (_mode.kind == ModeKind.assembly) {
      _speaker.speakGlyph(_composedSyllable);
    }
  }

  // ------------------------------------------------------------ 글자 고르기

  void _selectGlyph(GlyphDefinition glyph) {
    final same = glyph.id == _selectedId;
    setState(() {
      _selectedId = glyph.id;
      _strokeIndex = 0;
      _restartToken++;
      _attemptRecorded = false;
      _celebration = null;
      _syncNumberRange();
    });
    if (!same) {
      _speaker.speakGlyph(glyph);
      _manager.recordAttempt(glyph.id, strokeCount: glyph.strokeCount);
      _attemptRecorded = true;
    }
  }

  void _selectWord(WordItem word) {
    if (word.id == _selectedWordId) return;
    setState(() {
      _selectedWordId = word.id;
      _celebration = null;
    });
    _speaker.speakText(word.speak, language: word.language);
  }

  void _selectConsonant(GlyphDefinition glyph) {
    if (glyph.id == _consonantId) return;
    setState(() {
      _consonantId = glyph.id;
      _strokeIndex = 0;
      _restartToken++;
      _attemptRecorded = false;
      _celebration = null;
    });
    _speaker.speakGlyph(_composedSyllable);
  }

  void _selectVowel(GlyphDefinition glyph) {
    if (glyph.id == _vowelId) return;
    setState(() {
      _vowelId = glyph.id;
      _strokeIndex = 0;
      _restartToken++;
      _attemptRecorded = false;
      _celebration = null;
    });
    _speaker.speakGlyph(_composedSyllable);
  }

  // ------------------------------------------------------------ 따라쓰기

  void _restart() {
    setState(() {
      _restartToken++;
      _strokeIndex = 0;
      _attemptRecorded = false;
      _celebration = null;
    });
    if (_mode.kind == ModeKind.glyph || _mode.kind == ModeKind.assembly) {
      final glyph = _activeGlyph;
      _manager.recordAttempt(glyph.id, strokeCount: glyph.strokeCount);
      _attemptRecorded = true;
    }
  }

  void _nextGlyph() {
    if (_mode.kind == ModeKind.assembly) {
      _stepAssembly(1);
      return;
    }
    final glyphs = _glyphs;
    final index = glyphs.indexWhere((item) => item.id == _activeGlyph.id);
    _selectGlyph(glyphs[(index + 1) % glyphs.length]);
  }

  void _previousGlyph() {
    if (_mode.kind == ModeKind.assembly) {
      _stepAssembly(-1);
      return;
    }
    final glyphs = _glyphs;
    final index = glyphs.indexWhere((item) => item.id == _activeGlyph.id);
    _selectGlyph(glyphs[(index - 1 + glyphs.length) % glyphs.length]);
  }

  /// 자모 조립에서 다음 모음으로 넘어간다 (끝이면 자음도 다음으로).
  void _stepAssembly(int delta) {
    final vowels = GlyphData.vowels;
    final consonants = GlyphData.consonants;
    var vowelIndex = vowels.indexWhere((glyph) => glyph.id == _vowelId);
    var consonantIndex =
        consonants.indexWhere((glyph) => glyph.id == _consonantId);
    if (vowelIndex < 0) vowelIndex = 0;
    if (consonantIndex < 0) consonantIndex = 0;
    vowelIndex += delta;
    if (vowelIndex >= vowels.length) {
      vowelIndex = 0;
      consonantIndex = (consonantIndex + 1) % consonants.length;
    } else if (vowelIndex < 0) {
      vowelIndex = vowels.length - 1;
      consonantIndex = (consonantIndex - 1 + consonants.length) % consonants.length;
    }
    setState(() {
      _vowelId = vowels[vowelIndex].id;
      _consonantId = consonants[consonantIndex].id;
      _strokeIndex = 0;
      _restartToken++;
      _attemptRecorded = false;
      _celebration = null;
    });
    _speaker.speakGlyph(_composedSyllable);
  }

  void _nextWord() {
    final words = _wordAll;
    final index = words.indexWhere((word) => word.id == _activeWord.id);
    _selectWord(words[(index + 1) % words.length]);
  }

  void _previousWord() {
    final words = _wordAll;
    final index = words.indexWhere((word) => word.id == _activeWord.id);
    _selectWord(words[(index - 1 + words.length) % words.length]);
  }

  void _onTraceStart() {
    if (_attemptRecorded) return;
    _attemptRecorded = true;
    final glyph = _activeGlyph;
    _manager.recordAttempt(glyph.id, strokeCount: glyph.strokeCount);
  }

  void _onLetterCompleted() {
    final glyph = _activeGlyph;
    _manager.recordLetterCompleted(glyph.id, strokeCount: glyph.strokeCount);
    _showCelebration(
      CelebrationRequest(
        symbol: glyph.symbol,
        name: glyph.name,
        strokeCount: glyph.strokeCount,
        stars: _manager.starsFor(glyph.id),
        onNext: _nextGlyph,
        onRetry: _restart,
      ),
    );
  }

  void _onWordCompleted() {
    final word = _activeWord;
    _manager.recordLetterCompleted(word.id, strokeCount: 1);
    _showCelebration(
      CelebrationRequest(
        symbol: word.display,
        name: word.display,
        detail: '${word.display}, 잘 따라 썼어요!',
        stars: _manager.starsFor(word.id),
        nextLabel: '다음 낱말',
        onNext: _nextWord,
        onRetry: () {},
      ),
    );
  }

  void _showCelebration(CelebrationRequest request) {
    setState(() {
      _celebration = request;
      _celebrationSerial++;
    });
  }

  void _closeCelebration() {
    if (_celebration == null) return;
    setState(() => _celebration = null);
  }

  void _celebrationNext() {
    final request = _celebration;
    setState(() => _celebration = null);
    request?.onNext?.call();
  }

  void _celebrationRetry() {
    final request = _celebration;
    setState(() => _celebration = null);
    request?.onRetry?.call();
  }

  // ------------------------------------------------------------ 아이 고르기

  Future<void> _showChildSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (sheetContext) => AnimatedBuilder(
        animation: _manager,
        builder: (context, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  '아이 고르기',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  '아이마다 진도와 별을 따로 모아요. 로그인하면 이 진도가 계정에도 저장돼요.',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.softNavy.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 14),
                for (final child in _manager.children)
                  _ChildRow(
                    child: child,
                    selected: child.id == _manager.activeChildId,
                    stars: _manager.totalStars(childId: child.id),
                    onTap: () {
                      _manager.switchChild(child.id);
                      Navigator.of(sheetContext).pop();
                    },
                  ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _addChild(sheetContext),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text(
                      '아이 추가',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addChild([BuildContext? sheetContext]) async {
    final controller = TextEditingController();
    String avatar = '🐰';
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text(
            '아이 추가',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: '아이 이름',
                  hintText: '예: 지우',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onSubmitted: (value) =>
                    Navigator.of(dialogContext).pop(value.trim()),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                children: <String>['🐻', '🐰', '🐱', '🦊', '🐼', '🐤']
                    .map(
                      (emoji) => GestureDetector(
                        onTap: () => setDialogState(() => avatar = emoji),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: avatar == emoji
                                ? AppTheme.coral.withValues(alpha: 0.18)
                                : Colors.transparent,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: avatar == emoji
                                  ? AppTheme.coral
                                  : const Color(0xFFE3E8F0),
                            ),
                          ),
                          child: Text(
                            emoji,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              style: FilledButton.styleFrom(backgroundColor: AppTheme.coral),
              child: const Text('추가'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty) return;
    await _manager.addChild(name, avatar: avatar);
    if (!mounted) return;
    if (sheetContext != null && sheetContext.mounted) {
      Navigator.of(sheetContext).pop();
    }
    setState(() {
      _restartToken++;
      _strokeIndex = 0;
    });
  }

  /// 연습장으로 이동한다. 적은 글자로 획 가이드 칸과 빈칸을 만드는 화면이다.
  void _openPracticePad() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PracticePadScreen(
          speaker: _speaker,
          wordManager: _customWords,
        ),
      ),
    );
  }

  /// 계정·동기화 시트 (아이 고르기도 이 안에서 한다)
  void _showAccountSheet() {
    showAccountSheet(
      context,
      sync: _sync,
      children: _manager.children,
      activeChildId: _manager.activeChildId,
      starsOf: (childId) => _manager.totalStars(childId: childId),
      onChildSelected: (childId) {
        _manager.switchChild(childId);
        if (!mounted) return;
        setState(() {
          _restartToken++;
          _strokeIndex = 0;
          _attemptRecorded = false;
          _celebration = null;
        });
      },
      onAddChild: () => _addChild(),
    );
  }

  void _showAbout() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          '따라쓰기 놀이터',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '5살 아이를 위한 국어 · 영어 · 수학 놀이터',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 10),
              Text(
                '• 연습장: 위쪽 [연습장] 버튼에서 아이 이름·배운 낱말을 직접 적으면 '
                '글자마다 획 가이드 칸과 빈칸이 만들어집니다. 칸 구성(따라 1·빈칸 2 등)·'
                '칸 크기·크레파스 색을 고를 수 있어요.',
              ),
              SizedBox(height: 8),
              Text(
                '• 내 단어: 연습장 입력칸 오른쪽 책갈피 단추를 누르면 지금 적은 글자를 '
                '"내 단어"로 저장해요. 저장한 단어는 연습장 위쪽과 낱말 놀이 왼쪽에 '
                '나와서 한 번에 불러 쓸 수 있고, X 로 지울 수 있어요.',
              ),
              SizedBox(height: 8),
              Text(
                '• 전체화면: 위쪽 [전체화면]을 누르면 메뉴를 감추고 놀이 판을 '
                '화면 가득 넓혀요. [원래대로]로 돌아옵니다. '
                '아이폰 사파리는 브라우저 전체화면을 막아 두어서, '
                '공유 → [홈 화면에 추가]로 열면 전체화면처럼 쓸 수 있어요.',
              ),
              SizedBox(height: 8),
              Text(
                '• 낱말은 안내 글씨 모양과 견주어 봐요. 아무렇게나 그으면 칭찬 대신 '
                '다시 써 보자는 말과 함께 못 채운 자리를 짚어 줍니다.',
              ),
              SizedBox(height: 8),
              Text(
                '• 국어: 자음 14자 · 모음 10자 · 가나다 14자 · 자모 조립(자음+모음) · '
                '낱말 8개 · 소리 퀴즈 10문제',
              ),
              SizedBox(height: 8),
              Text(
                '• 영어: 대문자 A~Z 26자 · 기초 낱말 6개 (Apple · Ball · Cat · Dog · Star · Car)',
              ),
              SizedBox(height: 8),
              Text(
                '• 수학: 숫자 1~99 · 수 세기 8문제 · 많고 적음 6문제 · 규칙 찾기 6문제 · '
                '도형 4가지 · 가르기·모으기 8문제',
              ),
              SizedBox(height: 8),
              Text(
                '• 획순: 국립국어원은 자음 획수가 어문 규범으로 정해져 있지 않다고 밝히고 있어, '
                '초등 국어 쓰기 지도에서 쓰는 필획 기준 획수표를 따랐습니다. '
                '(ㄱ1 ㄴ1 ㄷ2 ㄹ3 ㅁ3 ㅂ4 ㅅ2 ㅇ1 ㅈ3 ㅊ4 ㅋ2 ㅌ3 ㅍ4 ㅎ3)',
              ),
              SizedBox(height: 8),
              Text(
                '• 알파벳은 5살이 쓰는 인쇄체(블록체) 기준으로, 위에서 아래로·왼쪽에서 오른쪽으로 '
                '긋는 획순을 직접 계산해 그렸습니다. 도형은 네모를 시계 방향 네 획, '
                '세모를 꼭짓점에서 시작하는 한 획으로 그립니다.',
              ),
              SizedBox(height: 8),
              Text(
                '• 그림·소리 파일을 하나도 쓰지 않았습니다. 그림은 앱이 도형으로 직접 그리고, '
                '글자 읽기는 기기에 들어 있는 음성(한국어 ko-KR · 영어 en-US)으로 들려줍니다. '
                '스피커 버튼을 누르면 한 번 더 읽어 줍니다.',
              ),
              SizedBox(height: 8),
              Text(
                '• 진도와 내 단어는 이 기기에 저장됩니다. 오른쪽 위 [로그인 · 동기화]에서 '
                'Google 계정이나 이메일로 로그인하면 같은 내용이 계정에도 저장되어 '
                '다른 기기에서도 이어서 할 수 있어요. 로그인하지 않아도 앱은 그대로 쓸 수 있습니다.',
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('닫기'),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ 화면

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _manager,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppTheme.cream,
          body: Stack(
            children: <Widget>[
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        AppTheme.cream,
                        AppTheme.mint,
                        AppTheme.sky,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    child: _focusMode ? _buildFocusBody() : _buildHomeBody(),
                  ),
                ),
              ),
              if (_celebration != null)
                CelebrationOverlay(
                  key: ValueKey<String>(
                    'celebration-$_celebrationSerial',
                  ),
                  symbol: _celebration!.symbol,
                  name: _celebration!.name,
                  stars: _celebration!.stars,
                  strokeCount: _celebration!.strokeCount,
                  detail: _celebration!.detail,
                  nextLabel: _celebration!.nextLabel,
                  onNext: _celebrationNext,
                  onRetry: _celebrationRetry,
                  onClose: _closeCelebration,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHomeBody() {
    return Column(
      children: <Widget>[
        _TopBar(
          manager: _manager,
          sync: _sync,
          subject: _subject,
          onSubjectChanged: _switchSubject,
          onPracticeTap: _openPracticePad,
          onAccountTap: _showAccountSheet,
          onChildTap: _showChildSheet,
          onInfoTap: _showAbout,
          onFullscreenTap: _toggleFullscreen,
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 1000;
              return wide ? _buildWide() : _buildNarrow();
            },
          ),
        ),
      ],
    );
  }

  /// 전체화면(집중) 모드 — 메뉴·머리말을 감추고 놀이 판에 화면을 다 준다.
  Widget _buildFocusBody() {
    return Column(
      children: <Widget>[
        _FocusBar(
          title: '${_subject.label} · ${_mode.label}',
          onExit: _toggleFullscreen,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
            child: _buildStage(),
          ),
        ),
      ],
    );
  }

  Widget _buildWide() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(width: 232, child: _buildPickerPanel()),
          const SizedBox(width: 12),
          Expanded(child: _buildStage()),
          const SizedBox(width: 12),
          SizedBox(width: 232, child: _buildInfoPanel()),
        ],
      ),
    );
  }

  Widget _buildNarrow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Column(
        children: <Widget>[
          _buildModeChips(),
          if (_mode.kind == ModeKind.glyph) ...<Widget>[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: _buildCountText(),
            ),
          ],
          if (_mode.id == 'm_number') ...<Widget>[
            const SizedBox(height: 6),
            _buildNumberRangeChips(),
          ],
          if (_mode.kind == ModeKind.glyph) ...<Widget>[
            const SizedBox(height: 8),
            SizedBox(height: 80, child: _buildGlyphStrip()),
          ],
          if (_mode.kind == ModeKind.word) ...<Widget>[
            const SizedBox(height: 8),
            SizedBox(height: 56, child: _buildWordStrip()),
          ],
          const SizedBox(height: 10),
          Expanded(child: _buildStage()),
        ],
      ),
    );
  }

  /// 놀이 판 — 전체화면을 켜고 꺼도 그리던 선이 그대로 남도록 같은 자리에 둔다.
  Widget _buildStage() {
    return KeyedSubtree(key: _stageKey, child: _buildStageBody());
  }

  Widget _buildStageBody() {
    switch (_mode.kind) {
      case ModeKind.glyph:
        return GlyphBoardPanel(
          manager: _manager,
          speaker: _speaker,
          glyph: _activeGlyph,
          strokeIndex: _strokeIndex,
          restartToken: _restartToken,
          onRestart: _restart,
          onPrevious: _previousGlyph,
          onNext: _nextGlyph,
          onTraceStart: _onTraceStart,
          onStrokeIndexChanged: _onStrokeIndexChanged,
          onLetterCompleted: _onLetterCompleted,
        );
      case ModeKind.assembly:
        return AssemblyView(
          manager: _manager,
          speaker: _speaker,
          consonant: _consonant,
          vowel: _vowel,
          syllable: _composedSyllable,
          strokeIndex: _strokeIndex,
          restartToken: _restartToken,
          onConsonantSelected: _selectConsonant,
          onVowelSelected: _selectVowel,
          onRestart: _restart,
          onPrevious: _previousGlyph,
          onNext: _nextGlyph,
          onTraceStart: _onTraceStart,
          onStrokeIndexChanged: _onStrokeIndexChanged,
          onLetterCompleted: _onLetterCompleted,
        );
      case ModeKind.word:
        return WordPracticeView(
          manager: _manager,
          speaker: _speaker,
          word: _activeWord,
          maskOverride: widget.wordMaskOverride,
          onCompleted: _onWordCompleted,
          onPrevious: _previousWord,
          onNext: _nextWord,
        );
      case ModeKind.soundQuiz:
        return SoundQuizView(
          key: ValueKey<String>(_mode.id),
          manager: _manager,
          speaker: _speaker,
          modeId: _mode.id,
          restartToken: _restartToken,
          onCelebrate: _showCelebration,
        );
      case ModeKind.counting:
        return CountingView(
          key: ValueKey<String>(_mode.id),
          manager: _manager,
          speaker: _speaker,
          modeId: _mode.id,
          restartToken: _restartToken,
          onCelebrate: _showCelebration,
        );
      case ModeKind.comparing:
        return CompareView(
          key: ValueKey<String>(_mode.id),
          manager: _manager,
          speaker: _speaker,
          modeId: _mode.id,
          restartToken: _restartToken,
          onCelebrate: _showCelebration,
        );
      case ModeKind.pattern:
        return PatternView(
          key: ValueKey<String>(_mode.id),
          manager: _manager,
          speaker: _speaker,
          modeId: _mode.id,
          restartToken: _restartToken,
          onCelebrate: _showCelebration,
        );
      case ModeKind.arithmetic:
        return ArithmeticView(
          key: ValueKey<String>(_mode.id),
          manager: _manager,
          speaker: _speaker,
          modeId: _mode.id,
          restartToken: _restartToken,
          onCelebrate: _showCelebration,
        );
    }
  }

  void _onStrokeIndexChanged(int index) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _strokeIndex != index) {
        setState(() => _strokeIndex = index);
      }
    });
  }

  // ------------------------------------------------------------ 왼쪽 패널

  Widget _buildPickerPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '${_subject.label} · 메뉴',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 8),
          _buildModeGrid(),
          const SizedBox(height: 10),
          if (_mode.kind == ModeKind.glyph) ...<Widget>[
            Align(alignment: Alignment.centerRight, child: _buildCountText()),
            if (_mode.id == 'm_number') ...<Widget>[
              const SizedBox(height: 6),
              _buildNumberRangeChips(),
            ],
            const SizedBox(height: 8),
          ],
          Expanded(child: _buildPickerContent()),
        ],
      ),
    );
  }

  Widget _buildPickerContent() {
    switch (_mode.kind) {
      case ModeKind.glyph:
        return GridView.builder(
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.92,
          ),
          itemCount: _visibleGlyphs.length,
          itemBuilder: (context, index) => GlyphTile(
            glyph: _visibleGlyphs[index],
            selected: _visibleGlyphs[index].id == _activeGlyph.id,
            stars: _manager.starsFor(_visibleGlyphs[index].id),
            onTap: () => _selectGlyph(_visibleGlyphs[index]),
          ),
        );
      case ModeKind.word:
        return ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            _buildCustomWordSection(),
            const SizedBox(height: 10),
            for (var i = 0; i < _words.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 8),
              WordListTile(
                word: _words[i],
                selected: _words[i].id == _activeWord.id,
                stars: _manager.starsFor(_words[i].id),
                onTap: () => _selectWord(_words[i]),
              ),
            ],
          ],
        );
      case ModeKind.assembly:
        return ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            FormulaCard(
              consonant: _consonant,
              vowel: _vowel,
              syllable: _composedSyllable,
              onSpeak: () => _speaker.speakGlyph(_composedSyllable),
            ),
            const SizedBox(height: 10),
            _PanelNote(
              icon: Icons.extension_rounded,
              title: '자음 14 × 모음 10',
              body: '만들 수 있는 글자가 140가지예요. '
                  '모음을 고르면 자음 자리가 바뀌어요.',
            ),
            const SizedBox(height: 10),
            _StarsSummary(
              label: '만든 글자',
              count: _manager.completedLetters(
                letterIds: _composedIds(),
              ),
              total: 140,
            ),
          ],
        );
      case ModeKind.soundQuiz:
        return _quizPanel(
          ids: QuizVariants.soundPool.map((item) => item.id).toList(),
          total: QuizVariants.soundPool.length,
          note: '귀로 듣고 고르는 퀴즈예요. 스피커를 몇 번이든 다시 누를 수 있어요.',
          icon: Icons.hearing_rounded,
        );
      case ModeKind.counting:
        return _quizPanel(
          ids: QuizVariants.countingPool.map((item) => item.id).toList(),
          total: QuizVariants.countingPool.length,
          note: '그림을 하나씩 짚으며 세어 보게 해 주세요.',
          icon: Icons.filter_9_plus_rounded,
        );
      case ModeKind.comparing:
        return _quizPanel(
          ids: QuizVariants.comparePool.map((item) => item.id).toList(),
          total: QuizVariants.comparePool.length,
          note: '두 묶음을 나란히 놓고 많은 쪽을 고르는 놀이예요.',
          icon: Icons.balance_rounded,
        );
      case ModeKind.pattern:
        return _quizPanel(
          ids: QuizVariants.patternPool.map((item) => item.id).toList(),
          total: QuizVariants.patternPool.length,
          note: '같은 모양이 몇 번씩 반복되는지 함께 세어 보세요.',
          icon: Icons.auto_awesome_rounded,
        );
      case ModeKind.arithmetic:
        return _quizPanel(
          ids: QuizVariants.arithmeticPool.map((item) => item.id).toList(),
          total: QuizVariants.arithmeticPool.length,
          note: '그림을 가리키며 "모두 몇 개?" 하고 물어봐 주세요.',
          icon: Icons.calculate_rounded,
        );
    }
  }

  Widget _quizPanel({
    required List<String> ids,
    required int total,
    required String note,
    required IconData icon,
  }) {
    final solved = ids
        .where((id) => _manager.starsFor(QuizData.progressId(_mode.id, id)) > 0)
        .length;
    return ListView(
      padding: EdgeInsets.zero,
      children: <Widget>[
        _StarsSummary(label: '맞힌 문제', count: solved, total: total),
        const SizedBox(height: 10),
        _PanelNote(icon: icon, title: _mode.label, body: note),
      ],
    );
  }

  /// 자모 조립으로 만들 수 있는 글자 id 전부
  List<String> _composedIds() {
    final ids = <String>[];
    for (final consonant in GlyphData.consonants) {
      for (final vowel in GlyphData.vowels) {
        ids.add(SyllableComposer.compose(consonant, vowel).id);
      }
    }
    return ids;
  }

  Widget _buildModeGrid() {
    final modes = _modes;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        for (final mode in modes)
          SizedBox(
            width: modes.length == 2 ? 110 : 106,
            child: ModeSelectTile(
              mode: mode,
              selected: mode.id == _mode.id,
              onTap: () => _switchMode(mode),
            ),
          ),
      ],
    );
  }

  Widget _buildModeChips() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: _modes.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final mode = _modes[index];
          return ModeSelectTile(
            mode: mode,
            selected: mode.id == _mode.id,
            pill: true,
            onTap: () => _switchMode(mode),
          );
        },
      ),
    );
  }

  Widget _buildCountText() {
    final glyphs = _glyphs;
    return Text(
      '${_manager.completedLetters(letterIds: glyphs.map((g) => g.id))}/${glyphs.length} 글자 완성',
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppTheme.softNavy,
      ),
    );
  }

  Widget _buildGlyphStrip() {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      itemCount: _visibleGlyphs.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (context, index) => SizedBox(
        width: 72,
        child: GlyphTile(
          glyph: _visibleGlyphs[index],
          selected: _visibleGlyphs[index].id == _activeGlyph.id,
          stars: _manager.starsFor(_visibleGlyphs[index].id),
          onTap: () => _selectGlyph(_visibleGlyphs[index]),
        ),
      ),
    );
  }

  Widget _buildWordStrip() {
    final words = _wordAll;
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      itemCount: words.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (context, index) {
        final word = words[index];
        final selected = word.id == _activeWord.id;
        return SizedBox(
          width: 84,
          child: Material(
            color: selected
                ? AppTheme.coral.withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _selectWord(word),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? AppTheme.coral : const Color(0xFFEDF1F7),
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Column(
                  children: <Widget>[
                    Expanded(
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Picture(word.picture),
                      ),
                    ),
                    Text(
                      word.display,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: selected ? AppTheme.coralDeep : AppTheme.navy,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// 왼쪽 패널의 내 단어 칸 — 저장·지우기·고르기를 연습장과 똑같이 한다.
  Widget _buildCustomWordSection() {
    final items = _customWordItems;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCFEDE5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.bookmark_added_rounded,
                size: 17,
                color: AppTheme.teal,
              ),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  '내 단어',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.teal,
                  ),
                ),
              ),
              InkWell(
                onTap: _addCustomWordDialog,
                borderRadius: BorderRadius.circular(10),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.add_circle_outline_rounded,
                    size: 19,
                    color: AppTheme.teal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (items.isEmpty)
            Text(
              '연습장에서 아이 이름·낱말을 저장하면 여기에도 나와요.',
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: AppTheme.softNavy.withValues(alpha: 0.95),
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final word in items)
                  CustomWordChip(
                    label: word.display,
                    selected: word.id == _activeWord.id,
                    onTap: () => _selectWord(word),
                    onRemove: () => _removeCustomWord(word),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildNumberRangeChips() {
    final starts = <int>[
      for (
        var start = 0;
        start < GlyphData.numbers.length;
        start += _numberPageSize
      )
        start,
    ];
    return SizedBox(
      height: 30,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: starts.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final start = starts[index];
          final end = math.min(
            start + _numberPageSize,
            GlyphData.numbers.length,
          );
          return _RangeChip(
            label: '${start + 1}~$end',
            selected: _numberRangeStart == start,
            onTap: () => _jumpToNumberRange(start),
          );
        },
      ),
    );
  }

  void _jumpToNumberRange(int start) {
    final first = GlyphData.numbers[start];
    if (first.id == _activeGlyph.id) {
      setState(() => _numberRangeStart = start);
      return;
    }
    _selectGlyph(first);
  }

  // ------------------------------------------------------------ 오른쪽 패널

  Widget _buildInfoPanel() {
    switch (_mode.kind) {
      case ModeKind.glyph:
        return StrokeGuidePanel(
          manager: _manager,
          glyph: _activeGlyph,
          strokeIndex: _strokeIndex,
        );
      case ModeKind.assembly:
        return StrokeGuidePanel(
          manager: _manager,
          glyph: _composedSyllable,
          strokeIndex: _strokeIndex,
        );
      case ModeKind.word:
        final word = _activeWord;
        return _InfoCard(
          title: word.display,
          children: <Widget>[
            AspectRatio(
              aspectRatio: 1,
              child: Picture(word.picture),
            ),
            const SizedBox(height: 8),
            _PanelNote(
              icon: Icons.menu_book_rounded,
              title: word.display,
              body: word.tip,
            ),
            const SizedBox(height: 10),
            _PanelNote(
              icon: Icons.draw_rounded,
              title: '따라 쓰는 법',
              body: '연한 글씨 위에 손가락으로 천천히 따라 써 보세요. '
                  '글자 모양을 따라 쓴 뒤 [다 썼어요]를 누르면 별을 받아요.',
            ),
            const SizedBox(height: 10),
            _StarsSummary(
              label: '이 낱말 별',
              count: _manager.starsFor(word.id),
              total: 3,
            ),
          ],
        );
      case ModeKind.soundQuiz:
        return _QuizInfoCard(
          title: '소리 퀴즈',
          icon: Icons.hearing_rounded,
          manager: _manager,
          mode: _mode,
          tips: const <String>[
            '스피커를 눌러 소리를 다시 들려줄 수 있어요.',
            '틀려도 괜찮아요. 다시 골라 볼 수 있어요.',
            '맞히면 별을 받고 다음 문제로 넘어가요.',
          ],
        );
      case ModeKind.counting:
        return _QuizInfoCard(
          title: '수 세기',
          icon: Icons.filter_9_plus_rounded,
          manager: _manager,
          mode: _mode,
          tips: const <String>[
            '그림을 손가락으로 하나씩 짚으며 세어 보세요.',
            '마지막에 센 숫자가 답이에요.',
          ],
        );
      case ModeKind.comparing:
        return _QuizInfoCard(
          title: '많고 적음',
          icon: Icons.balance_rounded,
          manager: _manager,
          mode: _mode,
          tips: const <String>[
            '두 묶음의 그림 수를 각각 세어 보세요.',
            '수가 큰 쪽이 더 많은 쪽이에요.',
          ],
        );
      case ModeKind.pattern:
        return _QuizInfoCard(
          title: '규칙 찾기',
          icon: Icons.auto_awesome_rounded,
          manager: _manager,
          mode: _mode,
          tips: const <String>[
            '같은 모양이 몇 번씩 나오는지 살펴보세요.',
            '빈칸에는 규칙이 이어지는 모양이 들어가요.',
          ],
        );
      case ModeKind.arithmetic:
        return _QuizInfoCard(
          title: '가르기·모으기',
          icon: Icons.calculate_rounded,
          manager: _manager,
          mode: _mode,
          tips: const <String>[
            '그림을 가리키며 모두 몇 개인지 세어 보세요.',
            '뺄셈은 X 표시한 그림을 빼고 세면 돼요.',
          ],
        );
    }
  }
}

// ---------------------------------------------------------------- 위쪽 막대

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.manager,
    required this.sync,
    required this.subject,
    required this.onSubjectChanged,
    required this.onPracticeTap,
    required this.onAccountTap,
    required this.onChildTap,
    required this.onInfoTap,
    required this.onFullscreenTap,
  });

  final ProgressManager manager;
  final SyncController sync;
  final Subject subject;
  final ValueChanged<Subject> onSubjectChanged;
  final VoidCallback onPracticeTap;
  final VoidCallback onAccountTap;
  final VoidCallback onChildTap;
  final VoidCallback onInfoTap;
  final VoidCallback onFullscreenTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 좁은 화면에서는 과목 탭을 아랫줄로 내려 겹치지 않게 한다.
        final stacked = constraints.maxWidth < 900;
        final tight = constraints.maxWidth < 460;

        final branding = <Widget>[
          Container(
            width: tight ? 38 : 46,
            height: tight ? 38 : 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[AppTheme.coral, AppTheme.sun],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.gesture_rounded,
              color: Colors.white,
              size: tight ? 24 : 28,
            ),
          ),
          SizedBox(width: tight ? 8 : 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                tight ? '따라쓰기' : '따라쓰기 놀이터',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: tight ? 20 : 23,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              if (!tight)
                const Text(
                  '국어 · 영어 · 수학 놀이터',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.softNavy,
                  ),
                ),
            ],
          ),
        ];

        final trailing = <Widget>[
          if (!tight && constraints.maxWidth >= 620)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.star_rounded,
                    color: AppTheme.sun,
                    size: 22,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${manager.totalStars()}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(width: tight ? 0 : 8),
          _FullscreenButton(
            active: false,
            compact: constraints.maxWidth < 760,
            onTap: onFullscreenTap,
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: onInfoTap,
            tooltip: '안내',
            visualDensity: tight ? VisualDensity.compact : null,
            icon: const Icon(Icons.info_outline_rounded),
            color: AppTheme.softNavy,
          ),
          const SizedBox(width: 2),
          if (!stacked && constraints.maxWidth >= 1100)
            InkWell(
              onTap: onChildTap,
              borderRadius: BorderRadius.circular(22),
              child: Container(
                padding: const EdgeInsets.fromLTRB(6, 5, 14, 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFFFE0B2)),
                ),
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: const Color(0xFFFFF3D6),
                      child: Text(
                        manager.activeChild.avatar,
                        style: const TextStyle(fontSize: 20),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 84),
                      child: Text(
                        manager.activeChild.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.expand_more_rounded,
                      size: 20,
                      color: AppTheme.softNavy,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(width: 6),
          AccountChip(
            sync: sync,
            onTap: onAccountTap,
            compact: constraints.maxWidth < 1100,
          ),
        ];

        if (stacked) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 10, 6),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(child: Row(children: branding)),
                    const SizedBox(width: 6),
                    ...trailing,
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: SubjectSwitcher(
                        selected: subject,
                        onChanged: onSubjectChanged,
                        compact: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _PracticeButton(
                      onTap: onPracticeTap,
                      compact: constraints.maxWidth < 620,
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
          child: Row(
            children: <Widget>[
              ...branding,
              const SizedBox(width: 16),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 430),
                    child: SubjectSwitcher(
                      selected: subject,
                      onChanged: onSubjectChanged,
                      compact: constraints.maxWidth < 1000,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _PracticeButton(onTap: onPracticeTap),
              const SizedBox(width: 8),
              ...trailing,
            ],
          ),
        );
      },
    );
  }
}

/// 전체화면 켜기/끄기 버튼 — 위쪽 막대와 집중 모드 막대에서 같이 쓴다.
class _FullscreenButton extends StatelessWidget {
  const _FullscreenButton({
    required this.active,
    required this.compact,
    required this.onTap,
  });

  /// 지금 전체화면(집중) 모드인지
  final bool active;

  /// 좁은 화면에서는 글자 없이 아이콘만
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = active ? '원래대로' : '전체화면';
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 12,
              vertical: 9,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  active
                      ? Icons.fullscreen_exit_rounded
                      : Icons.fullscreen_rounded,
                  size: 22,
                  color: active ? AppTheme.coralDeep : AppTheme.softNavy,
                ),
                if (!compact) ...<Widget>[
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: active ? AppTheme.coralDeep : AppTheme.softNavy,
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

/// 전체화면(집중) 모드의 얇은 막대 — 지금 놀이 이름과 돌아가기 버튼만 둔다.
class _FocusBar extends StatelessWidget {
  const _FocusBar({required this.title, required this.onExit});

  final String title;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 10, 4),
      child: Row(
        children: <Widget>[
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[AppTheme.coral, AppTheme.sun],
              ),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.gesture_rounded,
              color: Colors.white,
              size: 17,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppTheme.softNavy,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _FullscreenButton(active: true, compact: false, onTap: onExit),
        ],
      ),
    );
  }
}

/// 위쪽 막대의 연습장 버튼 — 한 번에 연습장으로 들어간다.
class _PracticeButton extends StatelessWidget {
  const _PracticeButton({required this.onTap, this.compact = false});

  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '연습장 열기',
      child: Material(
        key: const ValueKey<String>('practice-pad-button'),
        color: AppTheme.coral,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 14,
              vertical: compact ? 9 : 10,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.edit_note_rounded,
                  color: Colors.white,
                  size: compact ? 20 : 22,
                ),
                if (!compact) ...<Widget>[
                  const SizedBox(width: 5),
                  const Text(
                    '연습장',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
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

/// 국어 | 영어 | 수학 과목 탭.
class SubjectSwitcher extends StatelessWidget {
  const SubjectSwitcher({
    super.key,
    required this.selected,
    required this.onChanged,
    this.compact = false,
  });

  final Subject selected;
  final ValueChanged<Subject> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Row(
        children: <Widget>[
          for (final subject in Subject.values)
            Expanded(
              child: _SubjectTab(
                subject: subject,
                selected: subject == selected,
                compact: compact,
                onTap: () => onChanged(subject),
              ),
            ),
        ],
      ),
    );
  }
}

class _SubjectTab extends StatelessWidget {
  const _SubjectTab({
    required this.subject,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final Subject subject;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${subject.label} 과목',
      child: Material(
        key: ValueKey<String>('subject-tab-${subject.name}'),
        color: selected ? AppTheme.coral : Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 6 : 10,
              vertical: compact ? 7 : 8,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Container(
                  width: compact ? 22 : 26,
                  height: compact ? 22 : 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.95)
                        : AppTheme.coral.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Text(
                        subject.badge,
                        style: TextStyle(
                          fontSize: subject.badge.length > 1 ? 11 : 15,
                          height: 1,
                          fontWeight: FontWeight.w900,
                          color: selected ? AppTheme.coralDeep : AppTheme.navy,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    subject.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 14 : 16,
                      fontWeight: FontWeight.w900,
                      color: selected ? Colors.white : AppTheme.navy,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 글자 배지로 나타내기 어려운 메뉴는 아이콘으로 보여 준다.
IconData? modeIconOf(String modeId) => switch (modeId) {
      'k_assembly' => Icons.extension_rounded,
      'k_word' => Icons.menu_book_rounded,
      'e_word' => Icons.menu_book_rounded,
      'm_counting' => Icons.filter_9_plus_rounded,
      'm_compare' => Icons.balance_rounded,
      'm_pattern' => Icons.auto_awesome_rounded,
      'm_arithmetic' => Icons.add_rounded,
      _ => null,
    };

/// 세부 메뉴 한 칸 (패널·칩 공용).
class ModeSelectTile extends StatelessWidget {
  const ModeSelectTile({
    super.key,
    required this.mode,
    required this.selected,
    required this.onTap,
    this.pill = false,
  });

  final LearningMode mode;
  final bool selected;
  final VoidCallback onTap;
  final bool pill;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: ValueKey<String>('mode-tile-${mode.id}'),
      color: selected
          ? AppTheme.coral
          : Colors.white.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: pill ? 10 : 6,
            vertical: pill ? 8 : 7,
          ),
          child: Row(
            mainAxisSize: pill ? MainAxisSize.min : MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.95)
                      : AppTheme.coral.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: modeIconOf(mode.id) != null
                    ? Icon(
                        modeIconOf(mode.id),
                        size: 14,
                        color: selected ? AppTheme.coralDeep : AppTheme.navy,
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Text(
                            mode.badge,
                            style: TextStyle(
                              fontSize: mode.badge.length > 1 ? 10 : 13,
                              height: 1,
                              fontWeight: FontWeight.w900,
                              color: selected
                                  ? AppTheme.coralDeep
                                  : AppTheme.navy,
                            ),
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  mode.shortLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : AppTheme.navy,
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

// ---------------------------------------------------------------- 작은 조각들

class _RangeChip extends StatelessWidget {
  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppTheme.coral : Colors.white.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppTheme.coral : const Color(0xFFE3E9F2),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : AppTheme.softNavy,
            ),
          ),
        ),
      ),
    );
  }
}

class _PanelNote extends StatelessWidget {
  const _PanelNote({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3D6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 17, color: AppTheme.coralDeep),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF7A4A12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.45,
              fontWeight: FontWeight.w600,
              color: Color(0xFF7A4A12),
            ),
          ),
        ],
      ),
    );
  }
}

class _StarsSummary extends StatelessWidget {
  const _StarsSummary({
    required this.label,
    required this.count,
    required this.total,
  });

  final String label;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F8FF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.star_rounded, color: AppTheme.sun, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$label $count/$total',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppTheme.softNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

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
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizInfoCard extends StatelessWidget {
  const _QuizInfoCard({
    required this.title,
    required this.icon,
    required this.manager,
    required this.mode,
    required this.tips,
  });

  final String title;
  final IconData icon;
  final ProgressManager manager;
  final LearningMode mode;
  final List<String> tips;

  @override
  Widget build(BuildContext context) {
    final ids = switch (mode.kind) {
      ModeKind.soundQuiz =>
        QuizVariants.soundPool.map((item) => item.id).toList(),
      ModeKind.counting =>
        QuizVariants.countingPool.map((item) => item.id).toList(),
      ModeKind.comparing =>
        QuizVariants.comparePool.map((item) => item.id).toList(),
      ModeKind.pattern =>
        QuizVariants.patternPool.map((item) => item.id).toList(),
      ModeKind.arithmetic =>
        QuizVariants.arithmeticPool.map((item) => item.id).toList(),
      _ => const <String>[],
    };
    final solved = ids
        .where((id) => manager.starsFor(QuizData.progressId(mode.id, id)) > 0)
        .length;
    return _InfoCard(
      title: title,
      children: <Widget>[
        _PanelNote(icon: icon, title: mode.label, body: mode.description),
        const SizedBox(height: 10),
        _StarsSummary(label: '맞힌 문제', count: solved, total: ids.length),
        const SizedBox(height: 10),
        for (final tip in tips)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.only(top: 3),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 15,
                    color: AppTheme.teal,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tip,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.softNavy,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 4),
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
    );
  }
}

class _ChildRow extends StatelessWidget {
  const _ChildRow({
    required this.child,
    required this.selected,
    required this.stars,
    required this.onTap,
  });

  final ChildProfile child;
  final bool selected;
  final int stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: const Color(0xFFFFF3D6),
        child: Text(child.avatar, style: const TextStyle(fontSize: 22)),
      ),
      title: Text(
        child.name,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
      subtitle: Text('별 $stars개'),
      trailing: selected
          ? const Icon(Icons.check_circle_rounded, color: AppTheme.coral)
          : const Icon(Icons.circle_outlined, color: Color(0xFFDDE3EC)),
    );
  }
}

/// 낱말 놀이에서 새 내 단어를 적는 작은 창.
///
/// 입력칸(TextEditingController)을 이 위젯이 들고 있어서, 창이 닫히는
/// 애니메이션 동안에도 사라진 입력칸을 건드리지 않는다.
class _CustomWordDialog extends StatefulWidget {
  const _CustomWordDialog({required this.words});

  final CustomWordManager words;

  @override
  State<_CustomWordDialog> createState() => _CustomWordDialogState();
}

class _CustomWordDialogState extends State<_CustomWordDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final problem = await widget.words.add(_controller.text);
    if (!mounted) return;
    if (problem != null) {
      setState(() {
        _saving = false;
        _error = problem;
      });
      return;
    }
    Navigator.of(context).pop(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        '내 단어 저장',
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            '아이 이름이나 자주 쓰는 낱말을 저장해 두면 연습장과 단어 놀이에서 바로 불러 써요.',
            style: TextStyle(fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            enabled: !_saving,
            maxLength: CustomWordManager.maxLength,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: '내 단어',
              hintText: '예: 지우, 할머니, 사랑해',
              counterText: '',
              errorText: _error,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('취소'),
        ),
        FilledButton(
          key: const ValueKey<String>('custom-word-save'),
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(backgroundColor: AppTheme.coral),
          child: const Text('저장'),
        ),
      ],
    );
  }
}
