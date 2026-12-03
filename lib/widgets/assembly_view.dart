import 'package:flutter/material.dart';

import '../data/glyph_data.dart';
import '../data/syllable_composer.dart';
import '../models/glyph.dart';
import '../services/progress_manager.dart';
import '../services/speech/letter_speaker.dart';
import '../theme/app_theme.dart';
import 'glyph_practice_view.dart';

/// 자모 조립 — 자음과 모음을 골라 글자를 만들고 바로 따라 쓴다.
///
/// 고른 자음·모음으로 [SyllableComposer] 가 완성 글자의 획을 계산하고,
/// 그 글자를 그대로 따라쓰기 판에 올린다.
class AssemblyView extends StatelessWidget {
  const AssemblyView({
    super.key,
    required this.manager,
    required this.speaker,
    required this.consonant,
    required this.vowel,
    required this.syllable,
    required this.strokeIndex,
    required this.restartToken,
    required this.onConsonantSelected,
    required this.onVowelSelected,
    required this.onRestart,
    required this.onPrevious,
    required this.onNext,
    required this.onTraceStart,
    required this.onStrokeIndexChanged,
    required this.onLetterCompleted,
  });

  final ProgressManager manager;
  final LetterSpeaker speaker;
  final GlyphDefinition consonant;
  final GlyphDefinition vowel;
  final GlyphDefinition syllable;
  final int strokeIndex;
  final int restartToken;
  final ValueChanged<GlyphDefinition> onConsonantSelected;
  final ValueChanged<GlyphDefinition> onVowelSelected;
  final VoidCallback onRestart;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onTraceStart;
  final ValueChanged<int> onStrokeIndexChanged;
  final VoidCallback onLetterCompleted;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        _JamoRow(
          title: '자음',
          glyphs: GlyphData.consonants,
          selectedId: consonant.id,
          onSelected: onConsonantSelected,
          accent: AppTheme.coral,
        ),
        const SizedBox(height: 6),
        _JamoRow(
          title: '모음',
          glyphs: GlyphData.vowels,
          selectedId: vowel.id,
          onSelected: onVowelSelected,
          accent: AppTheme.teal,
        ),
        const SizedBox(height: 8),
        Expanded(
          child: GlyphBoardPanel(
            manager: manager,
            speaker: speaker,
            glyph: syllable,
            strokeIndex: strokeIndex,
            restartToken: restartToken,
            onRestart: onRestart,
            onPrevious: onPrevious,
            onNext: onNext,
            onTraceStart: onTraceStart,
            onStrokeIndexChanged: onStrokeIndexChanged,
            onLetterCompleted: onLetterCompleted,
          ),
        ),
      ],
    );
  }
}

/// 자음·모음 고르기 한 줄 (옆으로 밀어서 고른다).
class _JamoRow extends StatelessWidget {
  const _JamoRow({
    required this.title,
    required this.glyphs,
    required this.selectedId,
    required this.onSelected,
    required this.accent,
  });

  final String title;
  final List<GlyphDefinition> glyphs;
  final String selectedId;
  final ValueChanged<GlyphDefinition> onSelected;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        SizedBox(
          width: 34,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: glyphs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final glyph = glyphs[index];
                final selected = glyph.id == selectedId;
                return _JamoChip(
                  key: ValueKey<String>('jamo-${glyph.id}'),
                  symbol: glyph.symbol,
                  selected: selected,
                  accent: accent,
                  onTap: () => onSelected(glyph),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _JamoChip extends StatelessWidget {
  const _JamoChip({
    super.key,
    required this.symbol,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String symbol;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? accent : Colors.white.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? accent : const Color(0xFFE3E9F2),
              width: selected ? 2 : 1,
            ),
          ),
          child: Text(
            symbol,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: selected ? Colors.white : AppTheme.navy,
            ),
          ),
        ),
      ),
    );
  }
}

/// 자모 조립 안내판에 쓸 조합식 카드 (ㄱ + ㅏ = 가)
class FormulaCard extends StatelessWidget {
  const FormulaCard({
    super.key,
    required this.consonant,
    required this.vowel,
    required this.syllable,
    required this.onSpeak,
  });

  final GlyphDefinition consonant;
  final GlyphDefinition vowel;
  final GlyphDefinition syllable;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    Widget chip(String text, Color color) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  chip(consonant.symbol, AppTheme.coralDeep),
                  const Text(
                    '  +  ',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  chip(vowel.symbol, AppTheme.teal),
                  const Text(
                    '  =  ',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  chip(syllable.symbol, AppTheme.navy),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          SpeakerButton(glyphId: 'assembly-${syllable.id}', onTap: onSpeak),
        ],
      ),
    );
  }
}
