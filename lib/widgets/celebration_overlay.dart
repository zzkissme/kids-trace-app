import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 한 글자를 다 썼을 때 나오는 축하 화면. 별이 팡 터지고 트로피가 통통 튄다.
class CelebrationOverlay extends StatefulWidget {
  const CelebrationOverlay({
    super.key,
    required this.symbol,
    required this.name,
    required this.stars,
    required this.strokeCount,
    required this.onNext,
    required this.onRetry,
    required this.onClose,
    this.detail,
    this.nextLabel = '다음 글자',
  });

  final String symbol;
  final String name;
  final int stars;
  final int strokeCount;
  final VoidCallback onNext;
  final VoidCallback onRetry;

  /// 팝업만 닫는다. 글자를 옮기거나 획을 지우지 않는다.
  final VoidCallback onClose;

  /// 획수 대신 보여 줄 설명 (퀴즈 정답 등). 없으면 `기역 · 기역  1획 완성!`
  final String? detail;

  /// 오른쪽 버튼 이름
  final String nextLabel;

  @override
  State<CelebrationOverlay> createState() => _CelebrationOverlayState();
}

class _CelebrationOverlayState extends State<CelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();
    final random = math.Random(7);
    _particles = List<_Particle>.generate(70, (index) {
      final angle = -math.pi / 2 + (random.nextDouble() - 0.5) * math.pi * 1.5;
      return _Particle(
        angle: angle,
        speed: 0.25 + random.nextDouble() * 0.75,
        size: 4 + random.nextDouble() * 9,
        color: AppTheme.rainbow[index % AppTheme.rainbow.length],
        spin: (random.nextDouble() - 0.5) * 6,
        delay: random.nextDouble() * 0.15,
        shape: index % 3,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final appear = Curves.easeOut.transform((t / 0.35).clamp(0.0, 1.0));
          final cardT = Curves.easeOutBack.transform(
            (t / 0.45).clamp(0.0, 1.0),
          );
          // 카드는 화면 전체(부모 Stack) 위에 띄운다. 예전에는 따라쓰기 판(정사각형) 안에
          // 그려서, 폰처럼 판이 낮은 화면에서는 카드가 판 밖으로 넘쳐 버튼이 눌리지 않았다.
          // 창 높이가 아주 낮아도 FittedBox가 카드 전체를 줄여 화면 안에 넣는다.
          final screenWidth = MediaQuery.sizeOf(context).width;
          return Stack(
            children: <Widget>[
              // 카드 바깥 여백을 누르면 팝업만 닫힌다(뒤 글자판에는 손이 닿지 않는다).
              Positioned.fill(
                child: ModalBarrier(
                  dismissible: true,
                  onDismiss: widget.onClose,
                  color: AppTheme.navy.withValues(alpha: 0.28 * appear),
                  semanticsLabel: '축하 화면',
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ConfettiPainter(particles: _particles, time: t),
                  ),
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Transform.scale(
                      scale: 0.7 + 0.3 * cardT,
                      child: Opacity(
                        opacity: cardT.clamp(0.0, 1.0),
                        child: SizedBox(
                          width: math.min(430.0, screenWidth - 32),
                          child: _buildCard(context, t),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCard(BuildContext context, double t) {
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(34),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppTheme.navy.withValues(alpha: 0.18),
                blurRadius: 32,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: 84,
                height: 84,
                child: CustomPaint(painter: _TrophyPainter(bounce: t)),
              ),
              const SizedBox(height: 6),
              const Text(
                '참 잘했어요!',
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.coralDeep,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.detail ??
                    '${widget.symbol} · ${widget.name}  ${widget.strokeCount}획 완성!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.softNavy,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(3, (index) {
                  final filled = index < widget.stars;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: filled ? 1 : 0),
                      duration: Duration(milliseconds: 420 + index * 180),
                      curve: Curves.elasticOut,
                      builder: (context, value, child) => Transform.scale(
                        scale: 0.5 + value * 0.5,
                        child: Icon(
                          filled
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: filled
                              ? AppTheme.sun
                              : const Color(0xFFE2E6EE),
                          size: 46,
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextButton(
                      onPressed: widget.onRetry,
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.softNavy,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const Text(
                        '한 번 더',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: widget.onNext,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.coral,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: Text(
                        widget.nextLabel,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // 오른쪽 위 X — 아이도 한 번에 누를 수 있게 크게 둔다.
        Positioned(
          top: 4,
          right: 4,
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            elevation: 2,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: widget.onClose,
              child: const Padding(
                padding: EdgeInsets.all(9),
                child: Icon(
                  Icons.close_rounded,
                  size: 26,
                  color: AppTheme.softNavy,
                  semanticLabel: '축하 창 닫기',
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Particle {
  const _Particle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.color,
    required this.spin,
    required this.delay,
    required this.shape,
  });

  final double angle;
  final double speed;
  final double size;
  final Color color;
  final double spin;
  final double delay;
  final int shape;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.particles, required this.time});

  final List<_Particle> particles;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.52);
    final maxDistance = size.shortestSide * 0.85;
    for (final particle in particles) {
      final t = ((time - particle.delay) / (1 - particle.delay)).clamp(
        0.0,
        1.0,
      );
      if (t <= 0) continue;
      final distance =
          maxDistance * particle.speed * Curves.easeOutCubic.transform(t);
      final gravity = size.height * 0.28 * t * t;
      final position =
          origin +
          Offset(
            math.cos(particle.angle) * distance * 1.3,
            math.sin(particle.angle) * distance,
          ) +
          Offset(0, gravity);
      final opacity = t < 0.7 ? 1.0 : (1 - (t - 0.7) / 0.3).clamp(0.0, 1.0);
      final paint = Paint()..color = particle.color.withValues(alpha: opacity);
      canvas.save();
      canvas.translate(position.dx, position.dy);
      canvas.rotate(particle.spin * t);
      switch (particle.shape) {
        case 0:
          canvas.drawPath(_starPath(particle.size), paint);
        case 1:
          canvas.drawCircle(Offset.zero, particle.size * 0.55, paint);
        default:
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset.zero,
                width: particle.size,
                height: particle.size * 0.5,
              ),
              const Radius.circular(1.5),
            ),
            paint,
          );
      }
      canvas.restore();
    }
  }

  Path _starPath(double radius) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? radius : radius * 0.45;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.time != time;
}

class _TrophyPainter extends CustomPainter {
  _TrophyPainter({required this.bounce});

  final double bounce;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wobble = math.sin(bounce * math.pi * 6) * 2.5 * (1 - bounce);
    canvas.translate(0, wobble);

    final gold = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[Color(0xFFFFE27A), Color(0xFFFFB300)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    // 컵
    final cup = Path()
      ..moveTo(w * 0.22, h * 0.18)
      ..lineTo(w * 0.78, h * 0.18)
      ..lineTo(w * 0.72, h * 0.52)
      ..quadraticBezierTo(w * 0.5, h * 0.68, w * 0.28, h * 0.52)
      ..close();
    canvas.drawPath(cup, gold);

    // 손잡이
    final handlePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFFB300);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(w * 0.2, h * 0.33), radius: w * 0.16),
      -math.pi * 0.55,
      math.pi * 1.1,
      false,
      handlePaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset(w * 0.8, h * 0.33), radius: w * 0.16),
      math.pi * 0.45,
      math.pi * 1.1,
      false,
      handlePaint,
    );

    // 기둥과 받침
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.64),
        width: w * 0.11,
        height: h * 0.16,
      ),
      gold,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.8),
          width: w * 0.42,
          height: h * 0.13,
        ),
        Radius.circular(h * 0.05),
      ),
      gold,
    );

    // 반짝이
    final sparkle = Paint()..color = Colors.white.withValues(alpha: 0.9);
    canvas.drawCircle(Offset(w * 0.38, h * 0.3), w * 0.03, sparkle);
    canvas.drawCircle(Offset(w * 0.42, h * 0.24), w * 0.015, sparkle);
  }

  @override
  bool shouldRepaint(covariant _TrophyPainter oldDelegate) =>
      oldDelegate.bounce != bounce;
}
