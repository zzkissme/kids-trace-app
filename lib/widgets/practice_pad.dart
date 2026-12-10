import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/practice_input.dart';
import '../services/custom_words.dart';
import '../services/export/practice_image_export.dart';
import '../services/practice_ink_book.dart';
import '../services/practice_sheet_image.dart';
import '../services/progress_store_base.dart';
import '../services/speech/letter_speaker.dart';
import '../theme/app_theme.dart';
import 'custom_word_chip.dart';
import 'pen_only_toggle.dart';
import 'practice_cell.dart';

/// 연습장 — 부모가 입력한 글자를 획 가이드 칸과 빈칸으로 만들어 주는 화면.
///
/// 위에서 글자를 입력하면 그 글자마다 `따라쓰기 칸 + 빈칸`이 만들어지고,
/// 칸 안에 손가락으로 자유롭게 쓸 수 있다. (획을 채점하지 않는 자유 연습장)
class PracticePadScreen extends StatefulWidget {
  const PracticePadScreen({
    super.key,
    this.speaker,
    this.initialText,
    this.wordManager,
  });

  /// 글자 읽기 도우미. 테스트에서 기록용 엔진을 넣을 수 있도록 열어 둔다.
  final LetterSpeaker? speaker;

  /// 처음 열 때 채워 둘 글자 (없으면 지난번 입력)
  final String? initialText;

  /// 내 단어 목록 — 앱 전체와 같은 목록을 쓴다(로그인하면 계정에도 저장).
  final CustomWordManager? wordManager;

  @override
  State<PracticePadScreen> createState() => _PracticePadScreenState();
}

class _PracticePadScreenState extends State<PracticePadScreen> {
  static const List<Color> _penColors = <Color>[
    AppTheme.coralDeep,
    AppTheme.teal,
    Color(0xFF3FA9F5),
    Color(0xFF8E7CFF),
    AppTheme.navy,
  ];

  static const List<String> _sizeLabels = <String>['작게', '보통', '크게'];

  /// 글자 하나가 한 줄을 다 쓰므로, 칸 크기는 그 줄에서 쓸 수 있는 가장 큰
  /// 칸에 대한 비율로 정한다. (한 줄을 꽉 채우는 `크게`가 1.0)
  static const List<double> _sizeScales = <double>[0.75, 0.9, 1.0];

  late final LetterSpeaker _speaker = widget.speaker ?? LetterSpeaker();

  /// 내 단어 — 연습장과 낱말 놀이가 같이 쓴다.
  late final CustomWordManager _words =
      widget.wordManager ?? CustomWordManager(store: MemoryProgressStore());
  late final TextEditingController _controller = TextEditingController(
    text: PracticeInput.clean(widget.initialText ?? PracticeInput.lastInput),
  );

  late List<PracticeChar> _chars = PracticeInput.parse(_controller.text);
  int _guideCount = 1;
  int _blankCount = 2;
  int _sizeIndex = 1;
  int _penIndex = 0;
  bool _showStrokeGuide = true;
  int _clearToken = 0;
  final Map<int, int> _blockClears = <int, int>{};

  /// 칸마다 그은 획 (그림으로 저장·공유할 때 쓴다)
  final PracticeInkBook _inkBook = PracticeInkBook();
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _words.addListener(_onWordsChanged);
    if (!_words.isLoaded) {
      _words.load();
    }
  }

  void _onWordsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _words.removeListener(_onWordsChanged);
    _controller.dispose();
    _speaker.stop();
    super.dispose();
  }

  /// 지금 적은 글자를 내 단어에 저장한다.
  Future<void> _saveWord() async {
    final error = await _words.add(_controller.text);
    if (!mounted) return;
    _notify(error ?? '내 단어에 저장했어요 — 다음에 눌러서 바로 불러 써요');
  }

  Future<void> _removeWord(String text) async {
    await _words.remove(text);
    if (!mounted) return;
    _notify('내 단어에서 지웠어요');
  }

  void _updateText(String value) {
    final cleaned = PracticeInput.clean(value);
    PracticeInput.lastInput = cleaned;
    setState(() {
      _chars = PracticeInput.parse(cleaned);
      _blockClears.clear();
    });
  }

  void _applySample(String text) {
    _controller.text = text;
    _controller.selection = TextSelection.collapsed(offset: text.length);
    _updateText(text);
  }

  void _speakAll() {
    final cleaned = PracticeInput.clean(_controller.text);
    if (cleaned.isEmpty) return;
    _speaker.speakText(
      cleaned,
      language: PracticeInput.languageOf(cleaned),
    );
  }

  void _speakChar(PracticeChar char) {
    _speaker.speakText(char.speakText, language: char.language);
  }

  void _clearAll() {
    setState(() {
      _clearToken++;
      _blockClears.clear();
    });
    _inkBook.clear();
  }

  void _clearBlock(int index) {
    setState(() {
      _blockClears[index] = (_blockClears[index] ?? 0) + 1;
    });
  }

  /// 저장할 파일 이름 (예: `practice-20261210-0443.png`)
  String _fileName([DateTime? now]) {
    final time = now ?? DateTime.now();
    String two(int value) => value.toString().padLeft(2, '0');
    return 'practice-${time.year}${two(time.month)}${two(time.day)}'
        '-${two(time.hour)}${two(time.minute)}.png';
  }

  void _notify(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
  }

  String get _currentText => _chars.map((char) => char.symbol).join();

  Future<void> _saveImage() => _exportImage(share: false);

  Future<void> _shareImage() => _exportImage(share: true);

  /// 연습장 전체를 그림으로 만들어 내려받거나 공유한다.
  ///
  /// 화면에 보이는 부분만 캡처하지 않고 글자마다 칸과 그은 획을 다시 그리므로,
  /// 스크롤 밖으로 밀린 칸까지 한 장에 담긴다.
  Future<void> _exportImage({required bool share}) async {
    if (_exporting) return;
    if (_chars.isEmpty) {
      _notify('위 칸에 글자를 적으면 그림으로 만들 수 있어요');
      return;
    }
    setState(() => _exporting = true);
    try {
      final bytes = await PracticeSheetImage.render(
        chars: _chars,
        guideCount: _guideCount,
        blankCount: _blankCount,
        penColor: _penColors[_penIndex],
        showStrokeGuide: _showStrokeGuide,
        ink: _inkBook,
        fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
      );
      if (!mounted) return;
      // 그림을 다 만들었으니 단추는 곧바로 다시 누를 수 있게 둔다.
      // (공유 창이 열린 채로 남아도 화면이 잠기지 않는다)
      setState(() => _exporting = false);
      final fileName = _fileName();
      if (share) {
        final outcome = await sharePracticeImage(
          bytes,
          fileName: fileName,
          title: '따라쓰기 연습장',
          text: '$_currentText 따라쓰기 연습장',
        );
        if (!mounted) return;
        if (outcome == ImageExportOutcome.cancelled) return;
        if (outcome == ImageExportOutcome.done) {
          _notify('공유 창을 열었어요. 사진 저장이나 카카오톡으로 보내 보세요');
          return;
        }
        // 공유를 지원하지 않는 브라우저면 저장으로 대신한다.
        final saved = await savePracticeImage(bytes, fileName: fileName);
        if (!mounted) return;
        _notify(
          switch (saved) {
            ImageExportOutcome.done => '이 브라우저는 공유를 지원하지 않아 이미지로 저장했어요',
            ImageExportOutcome.unsupported => '이 기기에서는 공유를 지원하지 않아요',
            _ => '공유하지 못했어요. 잠시 뒤 다시 해 주세요',
          },
        );
        return;
      }
      final outcome = await savePracticeImage(bytes, fileName: fileName);
      if (!mounted) return;
      _notify(
        switch (outcome) {
          ImageExportOutcome.done => '연습장을 이미지로 저장했어요 ($fileName)',
          ImageExportOutcome.unsupported => '이 기기에서는 이미지로 저장할 수 없어요',
          _ => '이미지를 저장하지 못했어요. 잠시 뒤 다시 해 주세요',
        },
      );
    } catch (_) {
      if (mounted) _notify('연습장 그림을 만들지 못했어요. 잠시 뒤 다시 해 주세요');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _showGuide() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          '연습장 이렇게 써요',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '1. 위 칸에 연습할 글자를 적어요.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 6),
              Text('한글·영어·숫자를 섞어도 되고, 낱말도 좋아요. '
                  '아이 이름이나 배운 낱말을 넣어 주세요.'),
              SizedBox(height: 12),
              Text(
                '2. 글자마다 한 줄씩 칸이 만들어져요.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 6),
              Text('주황 테두리 칸은 연한 글자와 획순 점선·번호가 있는 따라쓰기 칸, '
                  '그 옆 칸은 십자 점선만 있는 혼자 쓰기 칸이에요. '
                  '글자가 많으면 위아래로 넘겨서 써요.'),
              SizedBox(height: 12),
              Text(
                '3. 칸 안에 손가락으로 쓰면 돼요.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 6),
              Text('칸 오른쪽 위 X 를 누르면 그 칸만, 아래 [모두 지우기]를 누르면 '
                  '전부 지워져요. 칸 사이 여백을 밀면 위아래로 넘길 수 있어요.'),
              SizedBox(height: 12),
              Text(
                '4. 칸 구성과 크기를 바꿀 수 있어요.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 6),
              Text('따라쓰기 칸 수와 빈칸 수, 칸 크기(작게·보통·크게), '
                  '크레파스 색을 골라 보세요.'),
              SizedBox(height: 12),
              Text(
                '5. 다 쓴 연습장은 그림으로 남길 수 있어요.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 6),
              Text('[이미지 저장]은 연습장 전체를 그림 파일로 내려받고, '
                  '[공유하기]는 사진 저장·카카오톡 같은 공유 창으로 넘겨요. '
                  '아직 아무것도 쓰지 않은 연습장도 그대로 저장할 수 있어 '
                  '출력해서 쓰는 연습지로도 좋아요.'),
              SizedBox(height: 12),
              Text(
                '6. 자주 쓰는 이름·낱말은 내 단어로 저장해요.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 6),
              Text('입력칸 오른쪽 책갈피 단추를 누르면 지금 적은 글자가 [내 단어]에 담겨요. '
                  '위쪽 [내 단어] 칩을 누르면 그 글자가 한 번에 들어가고, 칩의 X 로 지울 수 있어요. '
                  '저장한 단어는 [단어] 놀이에서도 함께 나와요. 로그인해 있으면 계정에도 저장돼요.'),
              SizedBox(height: 12),
              Text(
                '7. 펜으로 쓸 때는 [펜 전용]을 켜 두세요.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 6),
              Text('S펜·애플펜슬만 인식해서 손바닥을 대고 써도 펜이 끊기지 않아요. '
                  '일반 터치펜은 손가락처럼 인식되니 펜 전용을 끄고 쓰세요. '
                  '끈 상태에서도 손바닥은 저절로 걸러 줍니다.'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[AppTheme.cream, AppTheme.mint, AppTheme.sky],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: <Widget>[
              _buildHeader(),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 980;
                    final controls = _PracticeControls(
                      wide: wide,
                      controller: _controller,
                      words: _words.words,
                      guideCount: _guideCount,
                      blankCount: _blankCount,
                      sizeIndex: _sizeIndex,
                      penIndex: _penIndex,
                      penColors: _penColors,
                      sizeLabels: _sizeLabels,
                      showStrokeGuide: _showStrokeGuide,
                      onTextChanged: _updateText,
                      onSample: _applySample,
                      onSpeak: _speakAll,
                      onLayoutChanged: (guide, blank) => setState(() {
                        _guideCount = guide;
                        _blankCount = blank;
                      }),
                      onSizeChanged: (index) =>
                          setState(() => _sizeIndex = index),
                      onPenChanged: (index) =>
                          setState(() => _penIndex = index),
                      onGuideToggle: (value) =>
                          setState(() => _showStrokeGuide = value),
                      onClearAll: _clearAll,
                      onSaveImage: _saveImage,
                      onShareImage: _shareImage,
                      exporting: _exporting,
                      onSaveWord: _saveWord,
                      onRemoveWord: _removeWord,
                    );

                    final sheet = _PracticeSheet(
                      chars: _chars,
                      guideCount: _guideCount,
                      blankCount: _blankCount,
                      sizeScale: _sizeScales[_sizeIndex],
                      penColor: _penColors[_penIndex],
                      showStrokeGuide: _showStrokeGuide,
                      clearToken: _clearToken,
                      blockClears: _blockClears,
                      inkBook: _inkBook,
                      speaker: _speaker,
                      onSpeakChar: _speakChar,
                      onClearBlock: _clearBlock,
                    );

                    if (wide) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            SizedBox(width: 340, child: controls),
                            const SizedBox(width: 16),
                            Expanded(child: sheet),
                          ],
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: Column(
                        children: <Widget>[
                          controls,
                          const SizedBox(height: 10),
                          Expanded(child: sheet),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
      child: Row(
        children: <Widget>[
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: '뒤로',
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            color: AppTheme.softNavy,
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[AppTheme.coral, Color(0xFFFFB25C)],
              ),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.edit_note_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '연습장',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  '내가 적은 글자로 획 가이드 칸과 빈칸을 만들어요',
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
          ),
          FilledButton.icon(
            onPressed: _speakAll,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.teal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.volume_up_rounded, size: 20),
            label: const Text(
              '소리 듣기',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            onPressed: _showGuide,
            tooltip: '연습장 안내',
            icon: const Icon(Icons.info_outline_rounded),
            color: AppTheme.softNavy,
          ),
        ],
      ),
    );
  }
}

/// 입력·칸 구성·크기·색을 고르는 부분.
class _PracticeControls extends StatelessWidget {
  const _PracticeControls({
    required this.wide,
    required this.controller,
    required this.words,
    required this.guideCount,
    required this.blankCount,
    required this.sizeIndex,
    required this.penIndex,
    required this.penColors,
    required this.sizeLabels,
    required this.showStrokeGuide,
    required this.onTextChanged,
    required this.onSample,
    required this.onSpeak,
    required this.onLayoutChanged,
    required this.onSizeChanged,
    required this.onPenChanged,
    required this.onGuideToggle,
    required this.onClearAll,
    required this.onSaveImage,
    required this.onShareImage,
    required this.exporting,
    required this.onSaveWord,
    required this.onRemoveWord,
  });

  final bool wide;
  final TextEditingController controller;
  final int guideCount;
  final int blankCount;
  final int sizeIndex;
  final int penIndex;
  final List<Color> penColors;
  final List<String> sizeLabels;
  final bool showStrokeGuide;
  final ValueChanged<String> onTextChanged;
  final ValueChanged<String> onSample;
  final VoidCallback onSpeak;
  final void Function(int guide, int blank) onLayoutChanged;
  final ValueChanged<int> onSizeChanged;
  final ValueChanged<int> onPenChanged;
  final ValueChanged<bool> onGuideToggle;
  final VoidCallback onClearAll;
  final VoidCallback onSaveImage;
  final VoidCallback onShareImage;
  final bool exporting;
  final List<CustomWord> words;
  final VoidCallback onSaveWord;
  final ValueChanged<String> onRemoveWord;

  static const List<({int guide, int blank, String label})> _layouts =
      <({int guide, int blank, String label})>[
    (guide: 1, blank: 1, label: '따라 1 · 빈칸 1'),
    (guide: 1, blank: 2, label: '따라 1 · 빈칸 2'),
    (guide: 2, blank: 2, label: '따라 2 · 빈칸 2'),
  ];

  @override
  Widget build(BuildContext context) {
    final title = const Text(
      '무엇을 연습할까요?',
      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
    );
    final input = TextField(
        controller: controller,
        onChanged: onTextChanged,
        maxLength: PracticeInput.maxLength,
        textInputAction: TextInputAction.done,
        style: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
        ),
        decoration: InputDecoration(
          hintText: '가나다, 사과, 지우, ABC, 123',
          hintStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFFA7B2C6),
          ),
          counterText: '',
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE3E9F2)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE3E9F2)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppTheme.coral, width: 2),
          ),
          suffixIcon: IconButton(
            key: const ValueKey<String>('practice-save-word'),
            onPressed: onSaveWord,
            tooltip: '내 단어 저장',
            icon: const Icon(
              Icons.bookmark_add_rounded,
              color: AppTheme.teal,
            ),
          ),
        ),
      );
    final sampleChips = <Widget>[
      for (final sample in PracticeInput.samples)
        Padding(
          padding: const EdgeInsets.only(right: 6, bottom: 6),
          child: _SampleChip(label: sample, onTap: () => onSample(sample)),
        ),
    ];
    final wordChips = <Widget>[
      for (final word in words)
        Padding(
          padding: const EdgeInsets.only(right: 6, bottom: 6),
          child: CustomWordChip(
            label: word.text,
            compact: true,
            onTap: () => onSample(word.text),
            onRemove: () => onRemoveWord(word.text),
          ),
        ),
    ];
    final wordWrap = <Widget>[
      for (final word in words)
        CustomWordChip(
          label: word.text,
          onTap: () => onSample(word.text),
          onRemove: () => onRemoveWord(word.text),
        ),
    ];
    final layoutChips = <Widget>[
      for (final layout in _layouts)
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: _OptionChip(
            label: layout.label,
            selected: layout.guide == guideCount && layout.blank == blankCount,
            onTap: () => onLayoutChanged(layout.guide, layout.blank),
          ),
        ),
    ];
    final speakButton = OutlinedButton.icon(
      onPressed: onSpeak,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        side: const BorderSide(color: Color(0xFFCFE9E4)),
      ),
      icon: const Icon(Icons.volume_up_rounded, size: 19, color: AppTheme.teal),
      label: const Text(
        '입력한 글자 읽어 주기',
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: AppTheme.teal,
        ),
      ),
    );
    final guideSwitch = Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3D6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.straighten_rounded,
            size: 18,
            color: AppTheme.coralDeep,
          ),
          const SizedBox(width: 6),
          const Expanded(
            child: Text(
              '획순 점선·번호 보기',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Color(0xFF7A4A12),
              ),
            ),
          ),
          Switch(
            value: showStrokeGuide,
            onChanged: onGuideToggle,
            activeThumbColor: AppTheme.coralDeep,
          ),
        ],
      ),
    );
    final clearButton = SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onClearAll,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: const BorderSide(color: Color(0xFFFFD8C8)),
        ),
        icon: const Icon(
          Icons.cleaning_services_rounded,
          size: 19,
          color: AppTheme.coralDeep,
        ),
        label: const Text(
          '모두 지우기',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: AppTheme.coralDeep,
          ),
        ),
      ),
    );

    final exportButtons = Row(
      children: <Widget>[
        Expanded(
          child: FilledButton.icon(
            onPressed: exporting ? null : onSaveImage,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.coralDeep,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.download_rounded, size: 19),
            label: const Text(
              '이미지 저장',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton.icon(
            onPressed: exporting ? null : onShareImage,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.teal,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.ios_share_rounded, size: 19),
            label: const Text(
              '공유하기',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ],
    );

    if (wide) {
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            title,
            const SizedBox(height: 8),
            input,
            const SizedBox(height: 8),
            Wrap(children: sampleChips),
            if (words.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              const _ControlLabel(
                icon: Icons.bookmark_added_rounded,
                text: '내 단어',
              ),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: wordWrap),
            ],
            const SizedBox(height: 4),
            speakButton,
            const SizedBox(height: 12),
            const _ControlLabel(icon: Icons.grid_view_rounded, text: '칸 구성'),
            const SizedBox(height: 6),
            Wrap(children: layoutChips),
            const SizedBox(height: 8),
            const _ControlLabel(
              icon: Icons.open_in_full_rounded,
              text: '칸 크기',
            ),
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                for (var i = 0; i < sizeLabels.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _OptionChip(
                      label: sizeLabels[i],
                      selected: i == sizeIndex,
                      center: true,
                      onTap: () => onSizeChanged(i),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            const _ControlLabel(
              icon: Icons.color_lens_rounded,
              text: '크레파스 색',
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                for (var i = 0; i < penColors.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 10),
                  _PenDot(
                    color: penColors[i],
                    selected: i == penIndex,
                    onTap: () => onPenChanged(i),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            guideSwitch,
            const SizedBox(height: 8),
            const PenOnlySwitchTile(boxed: true),
            const SizedBox(height: 10),
            clearButton,
            const SizedBox(height: 12),
            exportButtons,
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: title),
              IconButton(
                onPressed: onSpeak,
                tooltip: '입력한 글자 읽어 주기',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.volume_up_rounded,
                  color: AppTheme.teal,
                  size: 22,
                ),
              ),
            ],
          ),
          input,
          const SizedBox(height: 6),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: <Widget>[...wordChips, ...sampleChips],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.only(top: 7),
                child: Text(
                  '칸 구성',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.softNavy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: layoutChips,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              const Text(
                '칸 크기',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.softNavy,
                ),
              ),
              const SizedBox(width: 8),
              for (var i = 0; i < sizeLabels.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 4),
                _OptionChip(
                  label: sizeLabels[i],
                  selected: i == sizeIndex,
                  onTap: () => onSizeChanged(i),
                ),
              ],
              const Spacer(),
              for (var i = 0; i < penColors.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 5),
                _PenDot(
                  color: penColors[i],
                  selected: i == penIndex,
                  onTap: () => onPenChanged(i),
                  size: 21,
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              const Icon(
                Icons.straighten_rounded,
                size: 17,
                color: AppTheme.coralDeep,
              ),
              const SizedBox(width: 4),
              const Text(
                '획순 점선·번호',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF7A4A12),
                ),
              ),
              Transform.scale(
                scale: 0.78,
                child: Switch(
                  value: showStrokeGuide,
                  onChanged: onGuideToggle,
                  activeThumbColor: AppTheme.coralDeep,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onClearAll,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppTheme.coralDeep,
                ),
                icon: const Icon(Icons.cleaning_services_rounded, size: 17),
                label: const Text(
                  '모두 지우기',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          // 펜으로 쓰는 아이가 손바닥을 올려도 펜이 막히지 않게
          const PenOnlySwitchTile(),
          const SizedBox(height: 6),
          exportButtons,
        ],
      ),
    );
  }
}

/// 연습장 본문 — 글자마다 따라쓰기 칸과 빈칸을 **한 줄에 하나씩** 늘어놓는다.
///
/// 한 글자가 한 줄을 다 쓰기 때문에 칸이 넓어 손가락으로 쓰기 편하고,
/// 글자가 여러 개면 위아래로 넘겨 가며 쓴다.
class _PracticeSheet extends StatelessWidget {
  const _PracticeSheet({
    required this.chars,
    required this.guideCount,
    required this.blankCount,
    required this.sizeScale,
    required this.penColor,
    required this.showStrokeGuide,
    required this.clearToken,
    required this.blockClears,
    required this.inkBook,
    required this.speaker,
    required this.onSpeakChar,
    required this.onClearBlock,
  });

  final List<PracticeChar> chars;
  final int guideCount;
  final int blankCount;
  final double sizeScale;
  final Color penColor;
  final bool showStrokeGuide;
  final int clearToken;
  final Map<int, int> blockClears;
  final PracticeInkBook inkBook;
  final LetterSpeaker speaker;
  final ValueChanged<PracticeChar> onSpeakChar;
  final ValueChanged<int> onClearBlock;

  /// 같은 종류의 칸 사이 간격
  static const double _cellGap = 8;

  /// 따라쓰기 칸과 빈칸 사이 간격
  static const double _groupGap = 14;

  /// 본문 좌우 여백 (SingleChildScrollView padding 과 같아야 넘치지 않는다)
  static const double _rowInset = 16;

  /// 스크롤바가 칸을 가리지 않게 남겨 두는 폭
  static const double _scrollBarRoom = 8;

  /// 아무리 좁아도 이만큼은 보이게
  static const double _minCell = 44;

  /// 화면이 아주 넓어도 칸이 지나치게 커지지는 않게
  static const double _maxCell = 420;

  /// 한 글자의 칸 사이 간격 합
  static double _gapFor(int guides, int blanks) =>
      math.max(0, guides - 1) * _cellGap +
      math.max(0, blanks - 1) * _cellGap +
      (guides > 0 && blanks > 0 ? _groupGap : 0);

  /// 한 줄(글자 하나)에서 쓸 수 있는 가장 큰 칸의 한 변 길이.
  /// (줄 너비에서 좌우 여백·스크롤바 자리·칸 사이 간격을 빼고 칸 수로 나눈다)
  static double _widestCellFor(
    double rowWidth,
    int guides,
    int blanks,
  ) {
    final perBlock = guides + blanks;
    if (perBlock <= 0) return _minCell;
    final usable =
        rowWidth - 2 * _rowInset - _scrollBarRoom - _gapFor(guides, blanks);
    return math.min(math.max(0.0, usable) / perBlock, _maxCell);
  }

  @override
  Widget build(BuildContext context) {
    if (chars.isEmpty) {
      return _EmptySheet(hint: '위 칸에 글자를 적으면 연습 칸이 만들어져요');
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final widest = _widestCellFor(
          constraints.maxWidth,
          guideCount,
          blankCount,
        );
        // 칸 크기 설정은 이 줄에서 쓸 수 있는 가장 큰 칸에 대한 비율이다.
        final cellSize = math.max(
          math.min(widest * sizeScale, widest),
          math.min(_minCell, widest),
        );
        final blockWidth =
            (guideCount + blankCount) * cellSize + _gapFor(guideCount, blankCount);

        // 글자마다 한 줄. 칸에 그은 획이 스크롤해도 지워지지 않도록
        // (화면 밖으로 밀린 줄이 버려지지 않도록) Column 으로 모두 이어 둔다.
        return SingleChildScrollView(
          key: const ValueKey<String>('practice-sheet-scroll'),
          padding: const EdgeInsets.fromLTRB(_rowInset, 6, _rowInset, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (var i = 0; i < chars.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 18),
                Center(
                  child: _CharacterBlock(
                    char: chars[i],
                    blockIndex: i,
                    cellSize: cellSize,
                    blockWidth: blockWidth,
                    guideCount: guideCount,
                    blankCount: blankCount,
                    penColor: penColor,
                    showStrokeGuide: showStrokeGuide,
                    clearToken: clearToken + (blockClears[i] ?? 0),
                    inkBook: inkBook,
                    onSpeak: () => onSpeakChar(chars[i]),
                    onClearBlock: () => onClearBlock(i),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// 글자 하나의 칸 묶음 (머리말 + 따라쓰기 칸 + 빈칸).
class _CharacterBlock extends StatelessWidget {
  const _CharacterBlock({
    required this.char,
    required this.blockIndex,
    required this.cellSize,
    required this.blockWidth,
    required this.guideCount,
    required this.blankCount,
    required this.penColor,
    required this.showStrokeGuide,
    required this.clearToken,
    required this.inkBook,
    required this.onSpeak,
    required this.onClearBlock,
  });

  final PracticeChar char;
  final int blockIndex;
  final double cellSize;
  final double blockWidth;
  final int guideCount;
  final int blankCount;
  final Color penColor;
  final bool showStrokeGuide;
  final int clearToken;
  final PracticeInkBook inkBook;
  final VoidCallback onSpeak;
  final VoidCallback onClearBlock;

  @override
  Widget build(BuildContext context) {
    final cells = <Widget>[];
    for (var i = 0; i < guideCount; i++) {
      if (i > 0) cells.add(const SizedBox(width: _PracticeSheet._cellGap));
      cells.add(
        PracticeCell(
          key: ValueKey<String>('practice-${char.symbol}-guide-$i'),
          char: char,
          isGuide: true,
          penColor: penColor,
          showStrokeGuide: showStrokeGuide,
          clearToken: clearToken,
          size: cellSize,
          index: i,
          inkBook: inkBook,
          slotId: PracticeInkBook.slotId(
            blockIndex,
            isGuide: true,
            index: i,
          ),
        ),
      );
    }
    if (guideCount > 0 && blankCount > 0) {
      cells.add(const SizedBox(width: _PracticeSheet._groupGap));
    }
    for (var i = 0; i < blankCount; i++) {
      if (i > 0) cells.add(const SizedBox(width: _PracticeSheet._cellGap));
      cells.add(
        PracticeCell(
          key: ValueKey<String>('practice-${char.symbol}-blank-$i'),
          char: char,
          isGuide: false,
          penColor: penColor,
          showStrokeGuide: false,
          clearToken: clearToken,
          size: cellSize,
          index: i,
          inkBook: inkBook,
          slotId: PracticeInkBook.slotId(
            blockIndex,
            isGuide: false,
            index: i,
          ),
        ),
      );
    }

    return SizedBox(
      width: blockWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              InkWell(
                onTap: onSpeak,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Icon(
                    Icons.volume_up_rounded,
                    size: 16,
                    color: AppTheme.teal,
                    semanticLabel: '${char.symbol} 소리 듣기',
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Text(
                  char.strokeCount > 0
                      ? '${char.tip} · ${char.strokeCount}획'
                      : char.tip,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.softNavy,
                  ),
                ),
              ),
              InkWell(
                onTap: onClearBlock,
                borderRadius: BorderRadius.circular(10),
                child: const Padding(
                  padding: EdgeInsets.all(3),
                  child: Icon(
                    Icons.refresh_rounded,
                    size: 16,
                    color: AppTheme.softNavy,
                    semanticLabel: '이 글자 칸 지우기',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(mainAxisSize: MainAxisSize.min, children: cells),
        ],
      ),
    );
  }
}

class _EmptySheet extends StatelessWidget {
  const _EmptySheet({required this.hint});

  final String hint;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(18),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.edit_note_rounded,
              size: 46,
              color: AppTheme.coral,
            ),
            const SizedBox(height: 8),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.softNavy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ControlLabel extends StatelessWidget {
  const _ControlLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 16, color: AppTheme.softNavy),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w900,
            color: AppTheme.softNavy,
          ),
        ),
      ],
    );
  }
}

class _SampleChip extends StatelessWidget {
  const _SampleChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF4F8FF),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppTheme.navy,
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.center = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool center;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppTheme.coral : Colors.white.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          alignment: center ? Alignment.center : null,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppTheme.coral : const Color(0xFFE3E9F2),
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : AppTheme.softNavy,
            ),
          ),
        ),
      ),
    );
  }
}

class _PenDot extends StatelessWidget {
  const _PenDot({
    required this.color,
    required this.selected,
    required this.onTap,
    this.size = 28,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '크레파스 색',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppTheme.navy : Colors.white,
              width: selected ? 2.4 : 1.6,
            ),
          ),
          child: selected
              ? Icon(Icons.check_rounded, size: size * 0.6, color: Colors.white)
              : null,
        ),
      ),
    );
  }
}
