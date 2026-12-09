import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../engine/trace_mask.dart';

/// 안내 글씨 한 줄을 판 안에 어떻게 앉힐지 계산한 결과.
///
/// 낱말처럼 획 데이터가 없는 글자는 화면에 연하게 깔아 두고, 그 위에 손가락으로
/// 따라 쓴다. 이 클래스는 (1) 안내 글씨가 판의 어디에 얼마 크기로 깔리는지,
/// (2) 손가락 좌표를 글자 기준 좌표로 바꾸는 일을 맡는다.
class GuideTextLayout {
  const GuideTextLayout._({
    required this.text,
    required this.painter,
    required this.scale,
    required this.glyphRect,
    required this.contentBox,
  });

  /// 안내로 깔린 글자 그대로
  final String text;

  /// 안내 글씨를 그리는 데 쓰는 조판 (fontSize 100 기준)
  final TextPainter painter;

  /// 조판을 몇 배로 키워 그리는지
  final double scale;

  /// 글자의 잉크 영역이 화면에서 차지하는 자리
  final Rect glyphRect;

  /// 조판 안에서 글자가 실제로 칠해지는 부분 (0~1 비율)
  final Rect contentBox;

  /// 글씨를 읽지 못했을 때(빈 문자열 등)를 위한 기본 잉크 영역
  static const Rect defaultContentBox = Rect.fromLTRB(0.03, 0.12, 0.97, 0.90);

  /// 손가락 선을 담는 좌표계 — 글자 잉크 영역을 살짝 넓힌 곳.
  Rect get writeRect => glyphRect.inflate(glyphRect.width * 0.08);

  /// 글자 한 칸의 가로 길이 (화면 픽셀)
  double get cellWidth =>
      glyphRect.width / math.max(1, text.runes.length);

  static TextPainter painterFor(String text, {String? fontFamily}) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: 100,
          fontWeight: FontWeight.w900,
          letterSpacing: text.length > 3 ? 2 : 6,
          color: const Color(0xFFD5DEEA),
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
  }

  /// 판 크기 [size] 안에 안내 글씨를 [guideScale] 배로 앉힌다.
  ///
  /// 기본값만으로도 글씨가 판의 가로 92%·세로 86%를 채우고,
  /// `크게`(1.06배)를 고르면 가로 97%·세로 91%까지 커진다.
  factory GuideTextLayout.fit({
    required String text,
    required TextPainter painter,
    required Size size,
    double guideScale = 1,
    Rect contentBox = defaultContentBox,
  }) {
    final availableWidth = math.max(1.0, size.width - 16);
    final availableHeight = math.max(1.0, size.height - 16);
    final contentWidth = math.max(1.0, painter.width * contentBox.width);
    final contentHeight = math.max(1.0, painter.height * contentBox.height);

    final widthFraction = (0.92 * guideScale).clamp(0.4, 0.98);
    final heightFraction = (0.86 * guideScale).clamp(0.4, 0.94);
    final scale = math.min(
      availableWidth * widthFraction / contentWidth,
      availableHeight * heightFraction / contentHeight,
    );

    final glyphWidth = contentWidth * scale;
    final glyphHeight = contentHeight * scale;
    return GuideTextLayout._(
      text: text,
      painter: painter,
      scale: scale,
      contentBox: contentBox,
      glyphRect: Rect.fromCenter(
        center: size.center(Offset.zero),
        width: glyphWidth,
        height: glyphHeight,
      ),
    );
  }

  /// 손가락 좌표(글자 기준) → 화면 좌표
  Offset toScreen(Offset ink) => Offset(
        writeRect.left + ink.dx * writeRect.width,
        writeRect.top + ink.dy * writeRect.height,
      );

  /// 화면 좌표 → 손가락 좌표(글자 기준)
  Offset fromScreen(Offset screen) => Offset(
        (screen.dx - writeRect.left) / writeRect.width,
        (screen.dy - writeRect.top) / writeRect.height,
      );

  /// 손가락 좌표 → 안내 글자 격자 좌표 (가로 0~1)
  Offset inkToMask(Offset ink) {
    final screen = toScreen(ink);
    return Offset(
      (screen.dx - glyphRect.left) / math.max(1.0, glyphRect.width),
      (screen.dy - glyphRect.top) / math.max(1.0, glyphRect.width),
    );
  }

  /// 안내 글자 격자 좌표 → 화면 좌표
  Offset maskToScreen(Offset point) => Offset(
        glyphRect.left + point.dx * glyphRect.width,
        glyphRect.top + point.dy * glyphRect.width,
      );

  void paintGuide(Canvas canvas) {
    if (painter.width <= 0 || painter.height <= 0) return;
    canvas.save();
    canvas.translate(glyphRect.left, glyphRect.top);
    canvas.scale(scale);
    canvas.translate(
      -contentBox.left * painter.width,
      -contentBox.top * painter.height,
    );
    painter.paint(canvas, Offset.zero);
    canvas.restore();
  }
}

/// 화면에 깔린 안내 글씨를 그대로 격자로 옮긴 것.
class GuideTextMask {
  const GuideTextMask({required this.mask, required this.contentBox});

  final TraceMask mask;

  /// 격자가 조판의 어느 부분을 담고 있는지 (0~1 비율)
  final Rect contentBox;
}

/// 안내 글씨를 격자로 옮긴다. 글꼴 모양을 그대로 읽으므로 어떤 글자든 된다.
///
/// 브라우저·테스트 환경에서 그림을 읽지 못하면 null 을 돌려주고, 부르는 쪽은
/// 채점 없이 지나가게 한다(아이를 막지 않는다).
Future<GuideTextMask?> buildGuideTextMask({
  required String text,
  String? fontFamily,
  int gridWidth = 160,
}) async {
  if (text.trim().isEmpty) return null;
  final painter = GuideTextLayout.painterFor(text, fontFamily: fontFamily);
  if (painter.width <= 0 || painter.height <= 0) return null;
  final scale = gridWidth / painter.width;
  final gridHeight = math.max(8, (painter.height * scale).round());

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.scale(scale);
  painter.paint(canvas, Offset.zero);
  final picture = recorder.endRecording();

  ui.Image? image;
  ByteData? bytes;
  try {
    image = await picture.toImage(gridWidth, gridHeight);
    bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  } catch (_) {
    return null;
  } finally {
    image?.dispose();
    picture.dispose();
  }
  if (bytes == null) return null;

  final cells = List<bool>.generate(
    gridWidth * gridHeight,
    (index) => bytes!.getUint8(index * 4 + 3) > 96,
  );
  final full = TraceMask(
    width: gridWidth,
    height: gridHeight,
    cells: cells,
  );
  if (full.isEmpty) return null;
  final cropped = full.croppedToInk();
  if (cropped == null) return null;
  final bounds = full.inkCellBounds();
  return GuideTextMask(
    mask: cropped,
    contentBox: Rect.fromLTRB(
      bounds.left / gridWidth,
      bounds.top / gridHeight,
      bounds.right / gridWidth,
      bounds.bottom / gridHeight,
    ),
  );
}
