import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../data/practice_input.dart';
import '../theme/app_theme.dart';
import '../widgets/practice_cell.dart';
import 'practice_ink_book.dart';

/// 연습장 전체를 한 장의 PNG 그림으로 만든다.
///
/// 화면에 보이는 부분만 캡처하면 스크롤 밖으로 밀린 칸이 빠지기 때문에,
/// 글자·칸 구성·그은 획을 종이에 다시 그리듯 처음부터 한 번에 그린다.
/// 그래서 낱말이 길어도(최대 12글자) 모든 칸과 획이 한 장에 담긴다.
class PracticeSheetImage {
  PracticeSheetImage._();

  /// 저장·공유할 연습장 그림을 만든다.
  ///
  /// [ink] 에는 칸마다 그은 획이 담겨 있다. 획이 하나도 없으면
  /// 그대로 따라쓰기 연습지(빈칸)가 된다.
  static Future<Uint8List> render({
    required List<PracticeChar> chars,
    required int guideCount,
    required int blankCount,
    required Color penColor,
    required bool showStrokeGuide,
    PracticeInkBook? ink,
    String? fontFamily,
    DateTime? now,
    double? pixelRatio,
  }) async {
    final layout = _SheetLayout(
      chars: chars,
      guideCount: guideCount,
      blankCount: blankCount,
    );
    final ratio = pixelRatio ?? layout.defaultPixelRatio;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(ratio);
    _paint(
      canvas,
      layout: layout,
      chars: chars,
      guideCount: guideCount,
      blankCount: blankCount,
      penColor: penColor,
      showStrokeGuide: showStrokeGuide,
      ink: ink ?? PracticeInkBook(),
      fontFamily: fontFamily,
      now: now ?? DateTime.now(),
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (layout.width * ratio).ceil(),
      (layout.height * ratio).ceil(),
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) {
        throw StateError('연습장 그림을 만들지 못했어요');
      }
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
      picture.dispose();
    }
  }

  /// 그림의 크기(논리 픽셀). 테스트·안내용.
  static Size sizeFor({
    required List<PracticeChar> chars,
    required int guideCount,
    required int blankCount,
  }) =>
      _SheetLayout(
        chars: chars,
        guideCount: guideCount,
        blankCount: blankCount,
      ).size;

  static void _paint(
    Canvas canvas, {
    required _SheetLayout layout,
    required List<PracticeChar> chars,
    required int guideCount,
    required int blankCount,
    required Color penColor,
    required bool showStrokeGuide,
    required PracticeInkBook ink,
    String? fontFamily,
    required DateTime now,
  }) {
    final bounds = Offset.zero & layout.size;
    canvas.drawRect(bounds, Paint()..color = AppTheme.cream);

    // 종이 가장자리 느낌의 아주 옅은 테두리
    canvas.drawRect(
      bounds.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFF0E4CC),
    );

    _paintHeader(canvas, layout: layout, chars: chars, fontFamily: fontFamily, now: now);

    for (var i = 0; i < chars.length; i++) {
      final row = i ~/ layout.perRow;
      final col = i % layout.perRow;
      final origin = layout.blockOrigin(row, col);
      final char = chars[i];

      // 글자 안내 (예: `ㄱ + ㅏ · 3획`)
      final tip = char.strokeCount > 0
          ? '${char.tip} · ${char.strokeCount}획'
          : char.tip;
      _paintText(
        canvas,
        tip,
        Offset(origin.dx + 2, origin.dy),
        TextStyle(
          fontFamily: fontFamily,
          fontSize: 19,
          height: 1.15,
          fontWeight: FontWeight.w700,
          color: AppTheme.softNavy,
        ),
      );
      _paintText(
        canvas,
        char.symbol,
        Offset(origin.dx + layout.blockWidth - 30, origin.dy),
        TextStyle(
          fontFamily: fontFamily,
          fontSize: 21,
          height: 1.1,
          fontWeight: FontWeight.w900,
          color: AppTheme.coralDeep.withValues(alpha: 0.85),
        ),
        align: TextAlign.right,
        maxWidth: 30,
      );

      final cellTop = origin.dy + layout.blockHeaderHeight;
      // 따라쓰기 칸
      for (var g = 0; g < guideCount; g++) {
        final left = origin.dx + g * (layout.cellSize + layout.cellGap);
        _paintCell(
          canvas,
          char: char,
          isGuide: true,
          index: g,
          block: i,
          left: left,
          top: cellTop,
          cellSize: layout.cellSize,
          penColor: penColor,
          showStrokeGuide: showStrokeGuide,
          ink: ink,
          fontFamily: fontFamily,
        );
      }
      // 혼자 쓰는 빈칸
      final blankStart = origin.dx +
          guideCount * (layout.cellSize + layout.cellGap) +
          (blankCount > 0 ? layout.groupGap - layout.cellGap : 0);
      for (var b = 0; b < blankCount; b++) {
        final left = blankStart + b * (layout.cellSize + layout.cellGap);
        _paintCell(
          canvas,
          char: char,
          isGuide: false,
          index: b,
          block: i,
          left: left,
          top: cellTop,
          cellSize: layout.cellSize,
          penColor: penColor,
          showStrokeGuide: false,
          ink: ink,
          fontFamily: fontFamily,
        );
      }
    }

    _paintText(
      canvas,
      '따라쓰기 놀이터',
      Offset(bounds.right - layout.padding, layout.size.height - layout.padding + 4),
      TextStyle(
        fontFamily: fontFamily,
        fontSize: 17,
        height: 1.0,
        fontWeight: FontWeight.w800,
        color: AppTheme.softNavy.withValues(alpha: 0.55),
      ),
      align: TextAlign.right,
      maxWidth: 240,
    );
  }

  static void _paintCell(
    Canvas canvas, {
    required PracticeChar char,
    required bool isGuide,
    required int index,
    required int block,
    required double left,
    required double top,
    required double cellSize,
    required Color penColor,
    required bool showStrokeGuide,
    required PracticeInkBook ink,
    String? fontFamily,
  }) {
    final painter = PracticeCellPainter(
      char: char,
      isGuide: isGuide,
      showStrokeGuide: showStrokeGuide,
      ink: ink.inkOf(
        PracticeInkBook.slotId(block, isGuide: isGuide, index: index),
      ),
      penColor: penColor,
      fontFamily: fontFamily,
    );
    canvas.save();
    canvas.translate(left, top);
    painter.paint(canvas, Size(cellSize, cellSize));
    canvas.restore();
  }

  static void _paintHeader(
    Canvas canvas, {
    required _SheetLayout layout,
    required List<PracticeChar> chars,
    String? fontFamily,
    required DateTime now,
  }) {
    final origin = Offset(layout.padding, layout.padding);
    final width = layout.size.width - layout.padding * 2;

    // 제목 줄
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(origin.dx, origin.dy, math.min(width, 470), 74),
        const Radius.circular(24),
      ),
      Paint()..color = const Color(0xFFFFFFFE),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(origin.dx, origin.dy, math.min(width, 470), 74),
        const Radius.circular(24),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppTheme.coral.withValues(alpha: 0.35),
    );
    // 연필 느낌의 작은 표시 (외부 이미지 없이 도형만 쓴다)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(origin.dx + 14, origin.dy + 17, 12, 40),
        const Radius.circular(5),
      ),
      Paint()..color = AppTheme.coral,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(origin.dx + 20, origin.dy + 17, 5, 22),
        const Radius.circular(3),
      ),
      Paint()..color = AppTheme.coralDeep,
    );

    _paintText(
      canvas,
      '따라쓰기 연습장',
      Offset(origin.dx + 40, origin.dy + 14),
      TextStyle(
        fontFamily: fontFamily,
        fontSize: 30,
        height: 1.1,
        fontWeight: FontWeight.w900,
        color: AppTheme.navy,
      ),
    );
    _paintText(
      canvas,
      _dateLabel(now),
      Offset(origin.dx + 42, origin.dy + 46),
      TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        height: 1.1,
        fontWeight: FontWeight.w700,
        color: AppTheme.softNavy,
      ),
    );

    // 연습한 글자
    final text = chars.map((char) => char.symbol).join();
    _paintText(
      canvas,
      text,
      Offset(layout.size.width - layout.padding, origin.dy + 12),
      TextStyle(
        fontFamily: fontFamily,
        fontSize: 34,
        height: 1.05,
        fontWeight: FontWeight.w900,
        letterSpacing: 2,
        color: AppTheme.coralDeep,
      ),
      align: TextAlign.right,
      maxWidth: math.max(120, width - 500),
    );
    _paintText(
      canvas,
      chars.isEmpty ? '' : '${chars.length}글자 · 따라쓰기 ${_countOf(layout.guideCount, chars)}칸',
      Offset(layout.size.width - layout.padding, origin.dy + 52),
      TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        height: 1.1,
        fontWeight: FontWeight.w700,
        color: AppTheme.softNavy,
      ),
      align: TextAlign.right,
      maxWidth: math.max(120, width - 500),
    );
  }

  static String _countOf(int perChar, List<PracticeChar> chars) =>
      '${perChar * chars.length}';

  static String _dateLabel(DateTime now) {
    final weekdays = <String>['월', '화', '수', '목', '금', '토', '일'];
    final weekday = weekdays[(now.weekday - 1).clamp(0, 6)];
    final minute = now.minute.toString().padLeft(2, '0');
    return '${now.year}년 ${now.month}월 ${now.day}일 ($weekday) ${now.hour}:$minute';
  }

  static void _paintText(
    Canvas canvas,
    String text,
    Offset topLeft,
    TextStyle style, {
    TextAlign align = TextAlign.left,
    double? maxWidth,
  }) {
    if (text.isEmpty) return;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: align,
    );
    painter.layout(maxWidth: maxWidth ?? double.infinity);
    final dx = align == TextAlign.right
        ? topLeft.dx - painter.width
        : topLeft.dx;
    painter.paint(canvas, Offset(dx, topLeft.dy));
  }
}

/// 그림 한 장의 배치. 글자 수와 칸 구성으로 크기가 정해진다.
class _SheetLayout {
  _SheetLayout({
    required this.chars,
    required this.guideCount,
    required this.blankCount,
  }) {
    perRow = chars.length >= 2 ? 2 : 1;
    cellSize = perRow == 1 ? 236.0 : 208.0;
    perBlock = guideCount + blankCount;
    blockWidth = guideCount * cellSize +
        math.max(0, guideCount - 1) * cellGap +
        (blankCount > 0 ? groupGap + blankCount * cellSize : 0) +
        math.max(0, blankCount - 1) * cellGap;
    rows = chars.isEmpty ? 1 : (chars.length / perRow).ceil();
    width = padding * 2 +
        perRow * blockWidth +
        math.max(0, perRow - 1) * columnGap;
    final headerBottom = padding + 92;
    final rowsHeight = rows * (blockHeaderHeight + cellSize) +
        math.max(0, rows - 1) * rowGap;
    height = headerBottom + 22 + rowsHeight + 22 + 24 + padding;
  }

  static const double _padding = 34;
  static const double _cellGap = 12;
  static const double _groupGap = 30;
  static const double _columnGap = 34;
  static const double _rowGap = 26;
  static const double _blockHeaderHeight = 34;

  final List<PracticeChar> chars;
  final int guideCount;
  final int blankCount;

  double get padding => _padding;
  double get cellGap => _cellGap;
  double get groupGap => _groupGap;
  double get columnGap => _columnGap;
  double get rowGap => _rowGap;
  double get blockHeaderHeight => _blockHeaderHeight;

  late final int perRow;
  late final int perBlock;
  late final int rows;
  late final double cellSize;
  late final double blockWidth;
  late final double width;
  late final double height;

  Size get size => Size(width, height);

  /// 긴 낱말은 그림이 너무 커지지 않게 조금 낮춰 그린다.
  double get defaultPixelRatio => perRow == 1 ? 2.0 : 1.7;

  Offset blockOrigin(int row, int col) => Offset(
        padding + col * (blockWidth + columnGap),
        padding + 92 + 22 + row * (blockHeaderHeight + cellSize + rowGap),
      );
}
