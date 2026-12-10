import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 앱이 직접 그리는 그림 종류.
///
/// 사진이나 외부 이미지 파일을 하나도 쓰지 않고, 기본 도형과 곡선만으로
/// 5살이 알아보기 쉬운 모양을 만든다.
enum PictureKind {
  apple('사과'),
  dinosaur('공룡'),
  car('자동차'),
  star('별'),
  moon('달'),
  sea('바다'),
  milk('우유'),
  cat('고양이'),
  ball('공'),
  dog('강아지'),
  heart('하트'),
  circle('동그라미'),
  triangle('세모'),
  square('네모'),

  /// 부모가 저장한 내 단어 — 그림 대신 공책과 연필
  custom('내 단어');

  const PictureKind(this.label);

  final String label;
}

/// 그림 한 개를 그리는 위젯.
class Picture extends StatelessWidget {
  const Picture(
    this.kind, {
    super.key,
    this.tint,
    this.semanticLabel,
  });

  final PictureKind kind;

  /// 색을 바꾸고 싶을 때 (예: 무지개 색 사물 세기)
  final Color? tint;

  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? kind.label,
      image: true,
      child: CustomPaint(painter: PicturePainter(kind, tint: tint)),
    );
  }
}

/// [PictureKind] 하나를 정사각형 캔버스 안에 그린다.
class PicturePainter extends CustomPainter {
  const PicturePainter(this.kind, {this.tint});

  final PictureKind kind;
  final Color? tint;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    canvas.save();
    canvas.translate(
      (size.width - side) / 2,
      (size.height - side) / 2,
    );
    canvas.scale(side);
    switch (kind) {
      case PictureKind.apple:
        _apple(canvas);
      case PictureKind.dinosaur:
        _dinosaur(canvas);
      case PictureKind.car:
        _car(canvas);
      case PictureKind.star:
        _star(canvas);
      case PictureKind.moon:
        _moon(canvas);
      case PictureKind.sea:
        _sea(canvas);
      case PictureKind.milk:
        _milk(canvas);
      case PictureKind.cat:
        _cat(canvas);
      case PictureKind.ball:
        _ball(canvas);
      case PictureKind.dog:
        _dog(canvas);
      case PictureKind.heart:
        _heart(canvas, Offset(0.5, 0.52), 0.38);
      case PictureKind.circle:
        _shapeCircle(canvas);
      case PictureKind.triangle:
        _shapeTriangle(canvas);
      case PictureKind.square:
        _shapeSquare(canvas);
      case PictureKind.custom:
        _customWord(canvas);
    }
    canvas.restore();
  }

  Paint _fill(Color color) => Paint()..color = color;

  Paint _stroke(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = color;

  // ---------------------------------------------------------------- 내 단어
  /// 공책 위에 놓인 연필 — 그림이 정해지지 않은 내 단어를 나타낸다.
  void _customWord(Canvas canvas) {
    final paper = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.16, 0.14, 0.64, 0.70),
      const Radius.circular(0.10),
    );
    canvas.drawRRect(paper, _fill(const Color(0xFFFFFFFF)));
    canvas.drawRRect(paper, _stroke(const Color(0xFFB7C8DE), 0.03));
    final line = _stroke(const Color(0xFFCBD9EA), 0.028);
    for (var i = 0; i < 3; i++) {
      final y = 0.32 + i * 0.14;
      canvas.drawLine(Offset(0.26, y), Offset(0.66, y), line);
    }
    final pencil = Path()
      ..moveTo(0.62, 0.88)
      ..lineTo(0.84, 0.52)
      ..lineTo(0.93, 0.60)
      ..lineTo(0.71, 0.95)
      ..close();
    canvas.drawPath(pencil, _fill(tint ?? const Color(0xFFF4653F)));
    final tip = Path()
      ..moveTo(0.62, 0.88)
      ..lineTo(0.71, 0.95)
      ..lineTo(0.58, 0.98)
      ..close();
    canvas.drawPath(tip, _fill(const Color(0xFFFFC93C)));
  }

  // ---------------------------------------------------------------- 사과
  void _apple(Canvas canvas) {
    final body = tint ?? const Color(0xFFE8523F);
    final outline = Color.lerp(body, Colors.black, 0.18)!;
    final left = Path()
      ..addOval(Rect.fromCircle(center: const Offset(0.36, 0.58), radius: 0.25))
      ..addOval(Rect.fromCircle(center: const Offset(0.64, 0.58), radius: 0.25));
    canvas.drawPath(left, _fill(body));
    final bottom = Path()
      ..addOval(Rect.fromCircle(center: const Offset(0.5, 0.66), radius: 0.27));
    canvas.drawPath(bottom, _fill(body));
    // 윗부분 살짝 파인 자리
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0.5, 0.36), width: 0.34, height: 0.16),
      _fill(Color.lerp(body, Colors.white, 0.12)!),
    );
    // 꼭지
    canvas.drawPath(
      Path()
        ..moveTo(0.5, 0.38)
        ..quadraticBezierTo(0.5, 0.24, 0.55, 0.16),
      _stroke(const Color(0xFF7C4A24), 0.045),
    );
    // 잎
    final leaf = Path()
      ..moveTo(0.56, 0.2)
      ..quadraticBezierTo(0.74, 0.06, 0.84, 0.2)
      ..quadraticBezierTo(0.7, 0.32, 0.56, 0.2)
      ..close();
    canvas.drawPath(leaf, _fill(const Color(0xFF5CBF62)));
    // 반짝
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0.38, 0.5), width: 0.13, height: 0.2),
      _fill(Colors.white.withValues(alpha: 0.55)),
    );
    canvas.drawPath(
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(0.5, 0.6), radius: 0.37)),
      _stroke(outline.withValues(alpha: 0.35), 0.012),
    );
  }

  // ---------------------------------------------------------------- 공룡
  void _dinosaur(Canvas canvas) {
    final body = tint ?? const Color(0xFF63C46E);
    final dark = Color.lerp(body, Colors.black, 0.22)!;
    // 꼬리
    final tail = Path()
      ..moveTo(0.3, 0.72)
      ..quadraticBezierTo(0.08, 0.8, 0.06, 0.58)
      ..quadraticBezierTo(0.2, 0.66, 0.34, 0.6)
      ..close();
    canvas.drawPath(tail, _fill(body));
    // 몸통
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0.46, 0.62), width: 0.62, height: 0.4),
      _fill(body),
    );
    // 목과 머리
    canvas.drawPath(
      Path()
        ..moveTo(0.55, 0.5)
        ..quadraticBezierTo(0.66, 0.3, 0.76, 0.32)
        ..quadraticBezierTo(0.86, 0.34, 0.82, 0.46)
        ..quadraticBezierTo(0.76, 0.56, 0.6, 0.62)
        ..close(),
      _fill(body),
    );
    canvas.drawCircle(const Offset(0.76, 0.36), 0.13, _fill(body));
    // 등 돌기
    final spikes = Path();
    for (var i = 0; i < 4; i++) {
      final x = 0.26 + i * 0.11;
      spikes
        ..moveTo(x, 0.44)
        ..lineTo(x + 0.06, 0.3)
        ..lineTo(x + 0.11, 0.44)
        ..close();
    }
    canvas.drawPath(spikes, _fill(dark));
    // 다리
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0.36, 0.84), width: 0.12, height: 0.2),
        const Radius.circular(0.05),
      ),
      _fill(dark),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0.58, 0.84), width: 0.12, height: 0.2),
        const Radius.circular(0.05),
      ),
      _fill(dark),
    );
    // 눈
    canvas.drawCircle(const Offset(0.8, 0.33), 0.032, _fill(Colors.white));
    canvas.drawCircle(const Offset(0.805, 0.335), 0.016, _fill(const Color(0xFF33302B)));
    // 입
    canvas.drawPath(
      Path()
        ..moveTo(0.86, 0.42)
        ..quadraticBezierTo(0.82, 0.46, 0.76, 0.44),
      _stroke(dark, 0.012),
    );
    // 배
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0.46, 0.68), width: 0.3, height: 0.18),
      _fill(Color.lerp(body, Colors.white, 0.45)!),
    );
  }

  // ---------------------------------------------------------------- 자동차
  void _car(Canvas canvas) {
    final body = tint ?? const Color(0xFF4E9BE8);
    final dark = Color.lerp(body, Colors.black, 0.2)!;
    // 몸통
    final shell = RRect.fromRectAndRadius(
      const Rect.fromLTRB(0.08, 0.46, 0.92, 0.74),
      const Radius.circular(0.1),
    );
    canvas.drawRRect(shell, _fill(body));
    // 지붕
    final roof = Path()
      ..moveTo(0.28, 0.48)
      ..quadraticBezierTo(0.34, 0.28, 0.52, 0.28)
      ..lineTo(0.64, 0.28)
      ..quadraticBezierTo(0.76, 0.28, 0.82, 0.48)
      ..close();
    canvas.drawPath(roof, _fill(body));
    // 창문
    final window = Path()
      ..moveTo(0.33, 0.46)
      ..quadraticBezierTo(0.38, 0.33, 0.52, 0.33)
      ..lineTo(0.62, 0.33)
      ..quadraticBezierTo(0.7, 0.33, 0.74, 0.46)
      ..close();
    canvas.drawPath(window, _fill(const Color(0xFFDFF1FF)));
    canvas.drawPath(window, _stroke(dark.withValues(alpha: 0.5), 0.012));
    // 바퀴
    for (final x in <double>[0.28, 0.72]) {
      canvas.drawCircle(Offset(x, 0.76), 0.11, _fill(const Color(0xFF3B4048)));
      canvas.drawCircle(Offset(x, 0.76), 0.05, _fill(const Color(0xFFD7DDE6)));
    }
    // 헤드라이트와 범퍼
    canvas.drawCircle(const Offset(0.88, 0.55), 0.04, _fill(const Color(0xFFFFE082)));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(0.08, 0.66, 0.2, 0.72),
        const Radius.circular(0.03),
      ),
      _fill(const Color(0xFFFFD54F)),
    );
  }

  // ---------------------------------------------------------------- 별
  void _star(Canvas canvas) {
    final color = tint ?? AppTheme.sun;
    final path = starPath(const Offset(0.5, 0.53), 0.42, 0.18);
    canvas.drawPath(path, _fill(color));
    canvas.drawPath(
      path,
      _stroke(Color.lerp(color, Colors.black, 0.22)!, 0.014),
    );
    canvas.drawCircle(
      const Offset(0.42, 0.44),
      0.035,
      _fill(Colors.white.withValues(alpha: 0.6)),
    );
  }

  /// 꼭짓점 열 개짜리 별 경로 (다른 그림에서도 쓴다)
  static Path starPath(Offset center, double outer, double inner) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final angle = (-90 + 36 * i) * math.pi / 180;
      final radius = i.isEven ? outer : inner;
      final point = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }

  // ---------------------------------------------------------------- 달
  void _moon(Canvas canvas) {
    final color = tint ?? const Color(0xFFFFD86B);
    final outer = Path()
      ..addOval(Rect.fromCircle(center: const Offset(0.5, 0.5), radius: 0.4));
    final bite = Path()
      ..addOval(Rect.fromCircle(center: const Offset(0.66, 0.4), radius: 0.33));
    final crescent =
        ui.Path.combine(ui.PathOperation.difference, outer, bite);
    canvas.drawPath(crescent, _fill(color));
    canvas.drawPath(
      crescent,
      _stroke(Color.lerp(color, Colors.black, 0.2)!, 0.012),
    );
    // 잠자는 얼굴
    canvas.drawPath(
      Path()
        ..moveTo(0.36, 0.44)
        ..quadraticBezierTo(0.4, 0.5, 0.44, 0.44),
      _stroke(const Color(0xFFB07C1E), 0.016),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0.34, 0.56)
        ..quadraticBezierTo(0.4, 0.62, 0.46, 0.56),
      _stroke(const Color(0xFFB07C1E), 0.016),
    );
    // 작은 별 하나
    canvas.drawPath(
      starPath(const Offset(0.82, 0.22), 0.1, 0.045),
      _fill(AppTheme.sun),
    );
  }

  // ---------------------------------------------------------------- 바다
  void _sea(Canvas canvas) {
    final color = tint ?? const Color(0xFF3FA9F5);
    final sky = Rect.fromLTRB(0, 0, 1, 1);
    canvas.drawRect(sky, _fill(const Color(0xFFEAF6FF)));
    // 해
    canvas.drawCircle(const Offset(0.74, 0.26), 0.12, _fill(const Color(0xFFFFD86B)));
    // 파도
    for (var row = 0; row < 3; row++) {
      final y = 0.6 + row * 0.12;
      final wave = Path()..moveTo(0, y);
      for (var i = 0; i < 4; i++) {
        final x = i * 0.25;
        wave.quadraticBezierTo(x + 0.0625, y - 0.07, x + 0.125, y);
        wave.quadraticBezierTo(x + 0.1875, y + 0.07, x + 0.25, y);
      }
      canvas.drawPath(
        wave,
        _stroke(Color.lerp(color, Colors.white, row * 0.22)!, 0.055),
      );
    }
    // 배
    final boat = Path()
      ..moveTo(0.3, 0.5)
      ..lineTo(0.62, 0.5)
      ..lineTo(0.54, 0.58)
      ..lineTo(0.38, 0.58)
      ..close();
    canvas.drawPath(boat, _fill(const Color(0xFFFF8A65)));
    canvas.drawPath(
      Path()
        ..moveTo(0.46, 0.5)
        ..lineTo(0.46, 0.28)
        ..lineTo(0.62, 0.44)
        ..lineTo(0.46, 0.44),
      _fill(Colors.white),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0.46, 0.5)
        ..lineTo(0.46, 0.28)
        ..lineTo(0.62, 0.44)
        ..lineTo(0.46, 0.44),
      _stroke(const Color(0xFFD9603C), 0.012),
    );
  }

  // ---------------------------------------------------------------- 우유
  void _milk(Canvas canvas) {
    final color = tint ?? Colors.white;
    // 팩
    final pack = Path()
      ..moveTo(0.24, 0.3)
      ..lineTo(0.76, 0.3)
      ..lineTo(0.76, 0.9)
      ..lineTo(0.24, 0.9)
      ..close();
    canvas.drawPath(pack, _fill(color));
    canvas.drawPath(pack, _stroke(const Color(0xFFC9D6E4), 0.014));
    // 위 뚜껑
    final top = Path()
      ..moveTo(0.24, 0.3)
      ..lineTo(0.5, 0.12)
      ..lineTo(0.76, 0.3)
      ..close();
    canvas.drawPath(top, _fill(const Color(0xFFDCEBF8)));
    canvas.drawPath(top, _stroke(const Color(0xFFC9D6E4), 0.014));
    // 파란 띠
    canvas.drawRect(
      const Rect.fromLTRB(0.24, 0.44, 0.76, 0.6),
      _fill(const Color(0xFF4E9BE8)),
    );
    // 흰 물결
    final milk = Path()..moveTo(0.24, 0.6);
    for (var i = 0; i < 4; i++) {
      final x = 0.24 + i * 0.13;
      milk.quadraticBezierTo(x + 0.0325, 0.66, x + 0.065, 0.6);
      milk.quadraticBezierTo(x + 0.0975, 0.54, x + 0.13, 0.6);
    }
    canvas.drawPath(milk, _stroke(Colors.white, 0.03));
    // 물방울
    final drop = Path()
      ..moveTo(0.5, 0.68)
      ..quadraticBezierTo(0.62, 0.8, 0.5, 0.84)
      ..quadraticBezierTo(0.38, 0.8, 0.5, 0.68)
      ..close();
    canvas.drawPath(drop, _fill(const Color(0xFFBFE0FF)));
    canvas.drawPath(drop, _stroke(const Color(0xFF7FB8EA), 0.012));
  }

  // ---------------------------------------------------------------- 고양이
  void _cat(Canvas canvas) {
    final fur = tint ?? const Color(0xFFF5A65B);
    final dark = Color.lerp(fur, Colors.black, 0.2)!;
    // 귀
    final ears = Path()
      ..moveTo(0.24, 0.4)
      ..lineTo(0.26, 0.14)
      ..lineTo(0.44, 0.28)
      ..close()
      ..moveTo(0.76, 0.4)
      ..lineTo(0.74, 0.14)
      ..lineTo(0.56, 0.28)
      ..close();
    canvas.drawPath(ears, _fill(fur));
    canvas.drawPath(ears, _stroke(dark, 0.012));
    // 얼굴
    canvas.drawCircle(const Offset(0.5, 0.54), 0.32, _fill(fur));
    // 볼
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0.34, 0.62), width: 0.16, height: 0.12),
      _fill(Colors.white.withValues(alpha: 0.5)),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0.66, 0.62), width: 0.16, height: 0.12),
      _fill(Colors.white.withValues(alpha: 0.5)),
    );
    // 눈
    for (final x in <double>[0.39, 0.61]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 0.5), width: 0.09, height: 0.11),
        _fill(const Color(0xFF3B4048)),
      );
      canvas.drawCircle(
        Offset(x + 0.02, 0.47),
        0.018,
        _fill(Colors.white),
      );
    }
    // 코와 입
    canvas.drawPath(
      Path()
        ..moveTo(0.46, 0.6)
        ..lineTo(0.54, 0.6)
        ..lineTo(0.5, 0.65)
        ..close(),
      _fill(const Color(0xFFE8767C)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0.5, 0.65)
        ..lineTo(0.5, 0.69)
        ..moveTo(0.5, 0.69)
        ..quadraticBezierTo(0.44, 0.73, 0.42, 0.68)
        ..moveTo(0.5, 0.69)
        ..quadraticBezierTo(0.56, 0.73, 0.58, 0.68),
      _stroke(dark, 0.012),
    );
    // 수염
    for (final dy in <double>[-0.03, 0.03]) {
      canvas.drawPath(
        Path()
          ..moveTo(0.36, 0.64 + dy)
          ..lineTo(0.14, 0.6 + dy * 2),
        _stroke(dark.withValues(alpha: 0.7), 0.01),
      );
      canvas.drawPath(
        Path()
          ..moveTo(0.64, 0.64 + dy)
          ..lineTo(0.86, 0.6 + dy * 2),
        _stroke(dark.withValues(alpha: 0.7), 0.01),
      );
    }
  }

  // ---------------------------------------------------------------- 공
  void _ball(Canvas canvas) {
    final color = tint ?? const Color(0xFFFF6F91);
    canvas.drawCircle(const Offset(0.5, 0.5), 0.4, _fill(color));
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: const Offset(0.5, 0.5), radius: 0.4)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-0.1, 0.72)
        ..quadraticBezierTo(0.5, 0.36, 1.1, 0.72)
        ..lineTo(1.1, 0.86)
        ..quadraticBezierTo(0.5, 0.52, -0.1, 0.86)
        ..close(),
      _fill(Colors.white.withValues(alpha: 0.85)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-0.1, 0.24)
        ..quadraticBezierTo(0.5, -0.06, 1.1, 0.24)
        ..lineTo(1.1, 0.36)
        ..quadraticBezierTo(0.5, 0.08, -0.1, 0.36)
        ..close(),
      _fill(const Color(0xFFFFD86B)),
    );
    canvas.restore();
    canvas.drawCircle(
      const Offset(0.5, 0.5),
      0.4,
      _stroke(Color.lerp(color, Colors.black, 0.25)!, 0.014),
    );
    canvas.drawCircle(
      const Offset(0.36, 0.34),
      0.06,
      _fill(Colors.white.withValues(alpha: 0.65)),
    );
  }

  // ---------------------------------------------------------------- 강아지
  void _dog(Canvas canvas) {
    final fur = tint ?? const Color(0xFFC89A6B);
    final dark = Color.lerp(fur, Colors.black, 0.28)!;
    // 귀
    final ears = Path()
      ..moveTo(0.22, 0.34)
      ..quadraticBezierTo(0.08, 0.5, 0.16, 0.72)
      ..quadraticBezierTo(0.28, 0.66, 0.3, 0.44)
      ..close()
      ..moveTo(0.78, 0.34)
      ..quadraticBezierTo(0.92, 0.5, 0.84, 0.72)
      ..quadraticBezierTo(0.72, 0.66, 0.7, 0.44)
      ..close();
    canvas.drawPath(ears, _fill(dark));
    // 얼굴
    canvas.drawCircle(const Offset(0.5, 0.5), 0.31, _fill(fur));
    // 주둥이
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0.5, 0.64), width: 0.34, height: 0.24),
      _fill(Color.lerp(fur, Colors.white, 0.45)!),
    );
    // 눈
    for (final x in <double>[0.38, 0.62]) {
      canvas.drawCircle(Offset(x, 0.46), 0.045, _fill(const Color(0xFF3B4048)));
      canvas.drawCircle(Offset(x + 0.015, 0.445), 0.016, _fill(Colors.white));
    }
    // 코
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0.5, 0.58), width: 0.12, height: 0.09),
      _fill(const Color(0xFF3B4048)),
    );
    // 입과 혀
    canvas.drawPath(
      Path()
        ..moveTo(0.5, 0.62)
        ..lineTo(0.5, 0.68)
        ..moveTo(0.5, 0.68)
        ..quadraticBezierTo(0.42, 0.74, 0.38, 0.68)
        ..moveTo(0.5, 0.68)
        ..quadraticBezierTo(0.58, 0.74, 0.62, 0.68),
      _stroke(dark, 0.014),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0.5, 0.76), width: 0.1, height: 0.08),
      _fill(const Color(0xFFFF8A9B)),
    );
  }

  // ---------------------------------------------------------------- 하트
  void _heart(Canvas canvas, Offset center, double size) {
    final color = tint ?? const Color(0xFFFF5A78);
    final path = heartPath(center, size);
    canvas.drawPath(path, _fill(color));
    canvas.drawPath(
      path,
      _stroke(Color.lerp(color, Colors.black, 0.2)!, 0.012),
    );
    canvas.drawCircle(
      Offset(center.dx - size * 0.28, center.dy - size * 0.3),
      size * 0.1,
      _fill(Colors.white.withValues(alpha: 0.5)),
    );
  }

  static Path heartPath(Offset center, double size) {
    final path = Path()
      ..moveTo(center.dx, center.dy + size * 0.86)
      ..cubicTo(
        center.dx - size * 1.4,
        center.dy - size * 0.1,
        center.dx - size * 0.6,
        center.dy - size * 0.95,
        center.dx,
        center.dy - size * 0.32,
      )
      ..cubicTo(
        center.dx + size * 0.6,
        center.dy - size * 0.95,
        center.dx + size * 1.4,
        center.dy - size * 0.1,
        center.dx,
        center.dy + size * 0.86,
      )
      ..close();
    return path;
  }

  // ---------------------------------------------------------------- 기본 도형
  void _shapeCircle(Canvas canvas) {
    final color = tint ?? const Color(0xFF3FA9F5);
    canvas.drawCircle(const Offset(0.5, 0.5), 0.36, _fill(color));
    canvas.drawCircle(
      const Offset(0.5, 0.5),
      0.36,
      _stroke(Color.lerp(color, Colors.black, 0.2)!, 0.014),
    );
  }

  void _shapeTriangle(Canvas canvas) {
    final color = tint ?? const Color(0xFF63C46E);
    final path = Path()
      ..moveTo(0.5, 0.12)
      ..lineTo(0.9, 0.84)
      ..lineTo(0.1, 0.84)
      ..close();
    canvas.drawPath(path, _fill(color));
    canvas.drawPath(
      path,
      _stroke(Color.lerp(color, Colors.black, 0.2)!, 0.014),
    );
  }

  void _shapeSquare(Canvas canvas) {
    final color = tint ?? const Color(0xFFFFA94D);
    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTRB(0.16, 0.16, 0.84, 0.84),
      const Radius.circular(0.06),
    );
    canvas.drawRRect(rect, _fill(color));
    canvas.drawRRect(
      rect,
      _stroke(Color.lerp(color, Colors.black, 0.2)!, 0.014),
    );
  }

  @override
  bool shouldRepaint(covariant PicturePainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.tint != tint;
}
