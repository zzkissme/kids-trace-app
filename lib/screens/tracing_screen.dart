import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/glyph_data.dart';
import '../models/child_profile.dart';
import '../models/glyph.dart';
import '../services/progress_manager.dart';
import '../services/speech/letter_speaker.dart';
import '../theme/app_theme.dart';
import '../widgets/celebration_overlay.dart';
import '../widgets/tracing_board.dart';

/// 태블릿용 따라쓰기 화면. 가로·세로 모두에서 크게 쓰도록 배치를 바꾼다.
class TracingScreen extends StatefulWidget {
  const TracingScreen({super.key, required this.manager, this.speaker});

  final ProgressManager manager;

  /// 글자 읽기 도우미. 테스트에서 기록용 엔진을 넣을 수 있도록 열어 둔다.
  final LetterSpeaker? speaker;

  @override
  State<TracingScreen> createState() => _TracingScreenState();
}

class _TracingScreenState extends State<TracingScreen> {
  GlyphCategory _category = GlyphCategory.consonant;
  String _selectedId = GlyphData.consonants.first.id;
  int _strokeIndex = 0;
  int _restartToken = 0;
  bool _attemptRecorded = false;

  /// 숫자 탭에서 지금 보고 있는 구간의 시작 인덱스 (0 → 1~10, 10 → 11~20 …).
  int _numberRangeStart = 0;

  /// 축하 팝업은 화면 전체 위에 띄운다(글자판 안이 아니라).
  GlyphDefinition? _celebratingGlyph;
  int _celebrationSerial = 0;

  late final LetterSpeaker _speaker = widget.speaker ?? LetterSpeaker();

  ProgressManager get _manager => widget.manager;

  @override
  void dispose() {
    _speaker.stop();
    super.dispose();
  }

  List<GlyphDefinition> get _glyphs => _glyphsOf(_category);

  static List<GlyphDefinition> _glyphsOf(GlyphCategory category) =>
      switch (category) {
        GlyphCategory.consonant => GlyphData.consonants,
        GlyphCategory.vowel => GlyphData.vowels,
        GlyphCategory.syllable => GlyphData.syllables,
        GlyphCategory.number => GlyphData.numbers,
      };

  /// 숫자 탭은 한 번에 10개(1~10, 11~20 …, 마지막 91~99)만 보여 준다.
  static const int _numberPageSize = 10;

  /// 지금 화면에 보여 줄 글자들. 숫자 탭에서만 구간으로 잘라 낸다.
  List<GlyphDefinition> get _visibleGlyphs {
    final all = _glyphs;
    if (_category != GlyphCategory.number) return all;
    final start = _numberRangeStart.clamp(0, all.length - 1);
    final end = math.min(start + _numberPageSize, all.length);
    return all.sublist(start, end);
  }

  /// 고른 숫자가 속한 구간으로 자동 이동한다(이전/다음·팝업의 다음 글자 포함).
  void _syncNumberRange() {
    if (_category != GlyphCategory.number) {
      _numberRangeStart = 0;
      return;
    }
    final index = GlyphData.numbers.indexWhere(
      (glyph) => glyph.id == _selectedId,
    );
    _numberRangeStart = index < 0
        ? 0
        : (index ~/ _numberPageSize) * _numberPageSize;
  }

  GlyphDefinition get _glyph => GlyphData.byId(_selectedId) ?? _glyphs.first;

  void _selectGlyph(GlyphDefinition glyph) {
    if (glyph.id == _selectedId) {
      setState(() {
        _restartToken++;
        _strokeIndex = 0;
        _attemptRecorded = false;
        _celebratingGlyph = null;
        _syncNumberRange();
      });
      return;
    }
    setState(() {
      _selectedId = glyph.id;
      _strokeIndex = 0;
      _restartToken++;
      _attemptRecorded = false;
      _celebratingGlyph = null;
      _syncNumberRange();
    });
    // 카드로 글자를 바꾸면 한 번 읽어 준다. 첫 로딩에서 브라우저가 막아도
    // 엔진이 조용히 넘어가므로 화면에는 영향이 없다.
    _speaker.speakGlyph(glyph);
    _manager.recordAttempt(glyph.id, strokeCount: glyph.strokeCount);
    _attemptRecorded = true;
  }

  void _switchCategory(GlyphCategory category) {
    if (category == _category) return;
    setState(() {
      _category = category;
      _selectedId = _glyphsOf(category).first.id;
      _strokeIndex = 0;
      _restartToken++;
      _attemptRecorded = false;
      _celebratingGlyph = null;
      _syncNumberRange();
    });
    _speaker.speakGlyph(_glyph);
  }

  void _restart() {
    setState(() {
      _restartToken++;
      _strokeIndex = 0;
      _attemptRecorded = false;
      _celebratingGlyph = null;
    });
    _manager.recordAttempt(_glyph.id, strokeCount: _glyph.strokeCount);
    _attemptRecorded = true;
  }

  void _nextGlyph() {
    final glyphs = _glyphs;
    final index = glyphs.indexWhere((item) => item.id == _selectedId);
    final next = glyphs[(index + 1) % glyphs.length];
    _selectGlyph(next);
  }

  void _previousGlyph() {
    final glyphs = _glyphs;
    final index = glyphs.indexWhere((item) => item.id == _selectedId);
    final previous = glyphs[(index - 1 + glyphs.length) % glyphs.length];
    _selectGlyph(previous);
  }

  void _onTraceStart() {
    if (_attemptRecorded) return;
    _attemptRecorded = true;
    _manager.recordAttempt(_glyph.id, strokeCount: _glyph.strokeCount);
  }

  void _onLetterCompleted() {
    final glyph = _glyph;
    _manager.recordLetterCompleted(glyph.id, strokeCount: glyph.strokeCount);
    // 글자판이 아니라 화면 전체 Stack에 팝업을 띄운다.
    setState(() {
      _celebratingGlyph = glyph;
      _celebrationSerial++;
    });
  }

  /// 축하 팝업만 조용히 닫는다. 글자는 그대로 두고 완성 화면에 머문다.
  void _closeCelebration() {
    if (_celebratingGlyph == null) return;
    setState(() => _celebratingGlyph = null);
  }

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
                  '아이마다 진도와 별을 따로 모아요. 로그인을 붙이면 이 목록이 계정으로 바뀝니다.',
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

  Future<void> _addChild(BuildContext sheetContext) async {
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
    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
    setState(() {
      _restartToken++;
      _strokeIndex = 0;
    });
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
                '5살 아이를 위한 가나다·자음·모음·숫자 1~99 획순 따라쓰기',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 10),
              Text(
                '• 획순: 국립국어원은 자음 획수가 어문 규범으로 정해져 있지 않다고 밝히고 있어, '
                '초등 국어 쓰기 지도에서 쓰는 필획 기준 획수표를 따랐습니다. '
                '(ㄱ1 ㄴ1 ㄷ2 ㄹ3 ㅁ3 ㅂ4 ㅅ2 ㅇ1 ㅈ3 ㅊ4 ㅋ2 ㅌ3 ㅍ4 ㅎ3)',
              ),
              SizedBox(height: 8),
              Text(
                '• 모음은 기본 모음 10자를 세로획 위에서 아래로, 가로획 왼쪽에서 오른쪽 순서로 '
                '썼습니다. (ㅏ2 ㅑ3 ㅓ2 ㅕ3 ㅗ2 ㅛ3 ㅜ2 ㅠ3 ㅡ1 ㅣ1)',
              ),
              SizedBox(height: 8),
              SizedBox(height: 8),
              Text(
                '• 가나다는 자음 획을 순서대로 다 쓴 뒤 ㅏ 세로획 → ㅏ 가로획을 그어 완성합니다. (가나다라마바사아자차카타파하 14자)',
              ),
              SizedBox(height: 8),
              Text(
                '• 숫자는 1~99까지 99자입니다. 두 자리 숫자는 십의 자리를 왼쪽, 일의 자리를 오른쪽에 놓고 씁니다.',
              ),
              SizedBox(height: 8),
              Text(
                '• 그림·소리 파일을 하나도 쓰지 않았습니다. 점선, 무지개 선, 별, 트로피는 앱이 직접 그리고, '
                '글자 읽기는 기기에 들어 있는 음성(브라우저 Web Speech API)으로 들려줍니다. 스피커 버튼을 누르면 한 번 더 읽어 줍니다.',
              ),
              SizedBox(height: 8),
              Text(
                '• 진도는 이 기기에 저장됩니다. 로그인을 붙이면 아이별로 클라우드에 이어서 저장할 수 있게 만들어 두었습니다.',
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

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _manager,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppTheme.cream,
          body: Stack(
            children: <Widget>[
              // 배경 그라데이션과 본문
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
                    child: Column(
                      children: <Widget>[
                        _Header(
                          manager: _manager,
                          onChildTap: _showChildSheet,
                          onInfoTap: _showAbout,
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
                    ),
                  ),
                ),
              ),
              // 축하 팝업은 화면 전체를 덮는 층에 둔다.
              if (_celebratingGlyph != null)
                CelebrationOverlay(
                  key: ValueKey<String>(
                    'celebration-${_celebratingGlyph!.id}-$_celebrationSerial',
                  ),
                  symbol: _celebratingGlyph!.symbol,
                  name: _celebratingGlyph!.name,
                  stars: _manager.starsFor(_celebratingGlyph!.id),
                  strokeCount: _celebratingGlyph!.strokeCount,
                  onNext: _nextGlyph,
                  onRetry: _restart,
                  onClose: _closeCelebration,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWide() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(width: 246, child: _buildPickerPanel()),
          const SizedBox(width: 16),
          Expanded(child: _buildBoardColumn()),
          const SizedBox(width: 16),
          SizedBox(width: 250, child: _buildInfoPanel()),
        ],
      ),
    );
  }

  Widget _buildNarrow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Column(
        children: <Widget>[
          _buildCategoryTabs(),
          if (_category == GlyphCategory.number) ...<Widget>[
            const SizedBox(height: 8),
            _buildNumberRangeChips(),
          ],
          const SizedBox(height: 10),
          SizedBox(height: 86, child: _buildGlyphStrip()),
          const SizedBox(height: 10),
          Expanded(child: _buildBoardColumn()),
        ],
      ),
    );
  }

  static const List<
    ({GlyphCategory category, String shortLabel, String label, String glyph})
  >
  _categoryOptions =
      <
        ({
          GlyphCategory category,
          String shortLabel,
          String label,
          String glyph,
        })
      >[
        (
          category: GlyphCategory.consonant,
          shortLabel: '자음',
          label: '한글 자음',
          glyph: 'ㄱ',
        ),
        (
          category: GlyphCategory.vowel,
          shortLabel: '모음',
          label: '한글 모음',
          glyph: 'ㅏ',
        ),
        (
          category: GlyphCategory.syllable,
          shortLabel: '가나다',
          label: '가나다',
          glyph: '가',
        ),
        (
          category: GlyphCategory.number,
          shortLabel: '숫자',
          label: '숫자 1~99',
          glyph: '123',
        ),
      ];

  Widget _buildCategoryTabs({bool compact = false}) {
    final countText = Text(
      '${_manager.completedLetters(letterIds: _glyphs.map((g) => g.id))}/${_glyphs.length} 글자 완성',
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppTheme.softNavy,
      ),
    );

    Widget tabRow({
      required bool shortLabels,
      required bool expand,
      bool dense = false,
      bool stacked = false,
    }) {
      return Row(
        children: <Widget>[
          for (var i = 0; i < _categoryOptions.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 8),
            if (expand)
              Expanded(
                child: _CategoryTab(
                  label: shortLabels
                      ? _categoryOptions[i].shortLabel
                      : _categoryOptions[i].label,
                  glyph: _categoryOptions[i].glyph,
                  glyphKey: ValueKey<String>(
                    'tab-glyph-${_categoryOptions[i].category.name}',
                  ),
                  stacked: stacked,
                  compact: compact || dense,
                  selected: _category == _categoryOptions[i].category,
                  onTap: () => _switchCategory(_categoryOptions[i].category),
                ),
              )
            else
              _CategoryTab(
                label: _categoryOptions[i].label,
                glyph: _categoryOptions[i].glyph,
                glyphKey: ValueKey<String>(
                  'tab-glyph-${_categoryOptions[i].category.name}',
                ),
                selected: _category == _categoryOptions[i].category,
                onTap: () => _switchCategory(_categoryOptions[i].category),
              ),
          ],
        ],
      );
    }

    if (compact) {
      // 왼쪽 '글자 고르기' 패널은 폭이 좁아 이름이 잘리므로,
      // 아이콘을 위에, 이름을 아래에 두어 네 탭이 모두 읽히게 한다.
      return tabRow(shortLabels: true, expand: true, stacked: true);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        // 폰 폭에서는 긴 탭 이름이 넘치므로 짧은 이름으로 한 줄에 넣고,
        // 완성 수는 아래 줄 오른쪽에 둔다.
        if (constraints.maxWidth < 700) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              tabRow(shortLabels: true, expand: true, dense: true),
              const SizedBox(height: 6),
              Align(alignment: Alignment.centerRight, child: countText),
            ],
          );
        }
        return Row(
          children: <Widget>[
            tabRow(shortLabels: false, expand: false),
            const Spacer(),
            countText,
          ],
        );
      },
    );
  }

  /// 숫자 탭에서 10개씩 구간을 골라 넘기는 칩 (1~10 … 91~99).
  Widget _buildNumberRangeChips() {
    if (_category != GlyphCategory.number) return const SizedBox.shrink();
    final starts = <int>[
      for (
        var start = 0;
        start < GlyphData.numbers.length;
        start += _numberPageSize
      )
        start,
    ];
    return SizedBox(
      height: 32,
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
    if (first.id == _selectedId) {
      setState(() => _numberRangeStart = start);
      return;
    }
    _selectGlyph(first);
  }

  Widget _buildPickerPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '글자 고르기',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 10),
          _buildCategoryTabs(compact: true),
          if (_category == GlyphCategory.number) ...<Widget>[
            const SizedBox(height: 8),
            _buildNumberRangeChips(),
          ],
          const SizedBox(height: 12),
          Expanded(
            child: GridView.builder(
              padding: EdgeInsets.zero,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.92,
              ),
              itemCount: _visibleGlyphs.length,
              itemBuilder: (context, index) => _GlyphTile(
                glyph: _visibleGlyphs[index],
                selected: _visibleGlyphs[index].id == _selectedId,
                stars: _manager.starsFor(_visibleGlyphs[index].id),
                onTap: () => _selectGlyph(_visibleGlyphs[index]),
              ),
            ),
          ),
        ],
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
        child: _GlyphTile(
          glyph: _visibleGlyphs[index],
          selected: _visibleGlyphs[index].id == _selectedId,
          stars: _manager.starsFor(_visibleGlyphs[index].id),
          onTap: () => _selectGlyph(_visibleGlyphs[index]),
        ),
      ),
    );
  }

  Widget _buildBoardColumn() {
    final glyph = _glyph;
    final progress = _manager.progressFor(glyph.id);
    return Column(
      children: <Widget>[
        _buildLetterHeader(glyph),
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
                  key: ValueKey<String>('${glyph.id}:$_restartToken'),
                  glyph: glyph,
                  restartToken: _restartToken,
                  onTraceStart: _onTraceStart,
                  onStrokeCompleted: (index) {},
                  onStrokeIndexChanged: (index) {
                    if (!mounted) return;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && _strokeIndex != index) {
                        setState(() => _strokeIndex = index);
                      }
                    });
                  },
                  onLetterCompleted: _onLetterCompleted,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _buildControls(glyph, progress.starsEarned),
      ],
    );
  }

  Widget _buildLetterHeader(GlyphDefinition glyph) {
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
          child: Text(
            glyph.symbol,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w900,
              color: Colors.white,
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
                  _SpeakerButton(
                    glyphId: glyph.id,
                    onTap: () => _speaker.speakGlyph(glyph),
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
                  if (_starsFor(glyph.id) > 0)
                    Row(
                      children: List<Widget>.generate(
                        3,
                        (index) => Icon(
                          index < _starsFor(glyph.id)
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 18,
                          color: index < _starsFor(glyph.id)
                              ? AppTheme.sun
                              : const Color(0xFFDDE3EC),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${_strokeIndex + 1}번째 획 · '
                '${glyph.strokes[math.min(_strokeIndex, glyph.strokeCount - 1)].hint}',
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
                '${math.min(_strokeIndex + 1, glyph.strokeCount)} / ${glyph.strokeCount}획',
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

  int _starsFor(String id) => _manager.starsFor(id);

  Widget _buildControls(GlyphDefinition glyph, int stars) {
    return Row(
      children: <Widget>[
        _RoundAction(
          icon: Icons.refresh_rounded,
          label: '다시 쓰기',
          color: AppTheme.teal,
          onTap: _restart,
        ),
        const SizedBox(width: 10),
        _RoundAction(
          icon: Icons.arrow_back_ios_new_rounded,
          label: '이전',
          color: AppTheme.softNavy,
          onTap: _previousGlyph,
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
        _RoundAction(
          icon: Icons.arrow_forward_ios_rounded,
          label: '다음',
          color: AppTheme.coral,
          onTap: _nextGlyph,
        ),
      ],
    );
  }

  Widget _buildInfoPanel() {
    final glyph = _glyph;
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
                final done = index < _strokeIndex;
                final current = index == _strokeIndex;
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
                    '이 글자 별 ${_manager.starsFor(glyph.id)}/3',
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
                  '연습 ${_manager.progressFor(glyph.id).attempts}번',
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
                '내 별 ${_manager.totalStars()}개',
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

class _Header extends StatelessWidget {
  const _Header({
    required this.manager,
    required this.onChildTap,
    required this.onInfoTap,
  });

  final ProgressManager manager;
  final VoidCallback onChildTap;
  final VoidCallback onInfoTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 폰 폭에서는 앱 이름을 짧게 쓰고 별 칩을 숨겨 한 줄에 다 들어가게 한다.
        final tight = constraints.maxWidth < 520;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            tight ? 14 : 20,
            tight ? 8 : 12,
            tight ? 10 : 16,
            tight ? 8 : 12,
          ),
          child: Row(
            children: <Widget>[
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
              Expanded(
                child: Column(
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
                        '가나다 · 자음·모음 · 숫자 1~99',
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
              if (!tight) ...<Widget>[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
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
              ],
              SizedBox(width: tight ? 0 : 8),
              IconButton(
                onPressed: onInfoTap,
                tooltip: '안내',
                visualDensity: tight ? VisualDensity.compact : null,
                icon: const Icon(Icons.info_outline_rounded),
                color: AppTheme.softNavy,
              ),
              const SizedBox(width: 2),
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
            ],
          ),
        );
      },
    );
  }
}

class _SpeakerButton extends StatelessWidget {
  const _SpeakerButton({required this.glyphId, required this.onTap});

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
          child: Padding(
            padding: const EdgeInsets.all(11),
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

class _CategoryTab extends StatelessWidget {
  const _CategoryTab({
    required this.label,
    required this.glyph,
    required this.selected,
    required this.onTap,
    this.glyphKey,
    this.compact = false,
    this.stacked = false,
  });

  final String label;
  final String glyph;
  final Key? glyphKey;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final Widget badge = _TabGlyph(
      key: glyphKey,
      symbol: glyph,
      selected: selected,
      boxSize: stacked ? 26 : (compact ? 20 : 22),
    );
    final Widget text = Text(
      label,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: stacked ? 11.5 : (compact ? 13.5 : 15),
        height: 1.1,
        fontWeight: FontWeight.w800,
        color: selected ? Colors.white : AppTheme.navy,
      ),
    );

    return Material(
      color: selected ? AppTheme.coral : Colors.white.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: stacked
              ? const EdgeInsets.symmetric(horizontal: 2, vertical: 7)
              : EdgeInsets.symmetric(
                  horizontal: compact ? 4 : 14,
                  vertical: compact ? 9 : 10,
                ),
          child: stacked
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    badge,
                    const SizedBox(height: 3),
                    text,
                  ],
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    badge,
                    const SizedBox(width: 5),
                    Flexible(child: text),
                  ],
                ),
        ),
      ),
    );
  }
}

/// 탭 앞에 붙는 한글·숫자 아이콘.
///
/// Material의 영문 아이콘(`abc`, `Tt`) 대신 그 탭에서 배우는 글자 모양을
/// 작은 둥근 배지에 담아, 이름이 잘려도 무슨 탭인지 알아보게 한다.
class _TabGlyph extends StatelessWidget {
  const _TabGlyph({
    super.key,
    required this.symbol,
    required this.selected,
    required this.boxSize,
  });

  final String symbol;
  final bool selected;
  final double boxSize;

  @override
  Widget build(BuildContext context) {
    final bool multi = symbol.length > 1;
    return Container(
      width: boxSize,
      height: boxSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected
            ? Colors.white.withValues(alpha: 0.95)
            : AppTheme.coral.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(boxSize * 0.3),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: boxSize * (multi ? 0.14 : 0.08),
        ),
        child: FittedBox(
          fit: BoxFit.contain,
          child: Text(
            symbol,
            style: TextStyle(
              fontSize: multi ? boxSize * 0.6 : boxSize * 0.78,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: multi ? -0.8 : 0,
              color: selected ? AppTheme.coralDeep : AppTheme.navy,
            ),
          ),
        ),
      ),
    );
  }
}

class _GlyphTile extends StatelessWidget {
  const _GlyphTile({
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
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                glyph.symbol,
                style: TextStyle(
                  fontSize: glyph.symbol.length > 1
                      ? 21
                      : glyph.category == GlyphCategory.number
                      ? 24
                      : 26,
                  fontWeight: FontWeight.w900,
                  color: selected ? AppTheme.coralDeep : AppTheme.navy,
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

/// 숫자 탭에서 1~10, 11~20 … 구간을 고르는 작은 칩.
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

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.28)),
          ),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 19, color: color),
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
          ),
        ),
      ),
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
