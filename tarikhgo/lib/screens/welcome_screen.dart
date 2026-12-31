import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/lessons_repository.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';

/// Dark obsidian welcome screen with sleek gold and crimson line art.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    this.repository,
    this.progressService,
  });

  final LessonsRepository? repository;
  final ProgressService? progressService;

  static const Color _black = Color(0xFF111214);
  static const Color _surface = Color(0xFF1B1D21);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _red = Color(0xFFC83E37);
  static const Color _ivory = Color(0xFFF5F2EA);
  static const Color _muted = Color(0xFFB7B2A6);
  static const String _heroAsset = 'assets/images/welcome_logo.png';

  void _enterApp(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, animation, _) => HomeScreen(
          repository: repository,
          progressService: progressService,
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: _black,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _GoldCrimsonLinesPainter(),
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final heroSize = math.min(
                    math.min(constraints.maxWidth * 0.72, 290.0),
                    math.max(constraints.maxHeight * 0.40, 185.0),
                  );

                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 20,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Top pill badge
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: _surface.withValues(alpha: 0.92),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: _gold.withValues(alpha: 0.8),
                                    width: 1.2,
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _AccentDot(color: _red),
                                    SizedBox(width: 8),
                                    Text(
                                      '1BAC الجهوي • 2BAC الوطني',
                                      style: TextStyle(
                                        color: _ivory,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        height: 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 18),

                            // Center floating gold emblem + title
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: heroSize,
                                  height: heroSize,
                                  child: Image.asset(
                                    _heroAsset,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.history_edu_rounded,
                                      size: 96,
                                      color: _gold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: RichText(
                                    text: const TextSpan(
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 44,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -1.0,
                                        height: 1.05,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: 'Tarikh',
                                          style: TextStyle(color: _ivory),
                                        ),
                                        TextSpan(
                                          text: 'Go',
                                          style: TextStyle(color: _red),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const _AccentRule(),
                                const SizedBox(height: 8),
                                const Text(
                                  'تاريخ غو',
                                  style: TextStyle(
                                    color: _gold,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 12),
                                  child: Text(
                                    'دروس، ملخصات، مصطلحات واختبارات التاريخ\nدون إنترنت للإعداد للبكالوريا',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: _muted,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w500,
                                      height: 1.6,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),

                            // Bottom arrow CTA
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Semantics(
                                  button: true,
                                  label: 'الدخول إلى التطبيق',
                                  child: Material(
                                    color: _gold,
                                    borderRadius: BorderRadius.circular(40),
                                    elevation: 8,
                                    shadowColor: _gold.withValues(alpha: 0.25),
                                    child: InkWell(
                                      key: const Key('welcome_arrow_button'),
                                      onTap: () => _enterApp(context),
                                      borderRadius: BorderRadius.circular(40),
                                      child: Padding(
                                        padding:
                                            const EdgeInsetsDirectional.fromSTEB(
                                          26,
                                          10,
                                          10,
                                          10,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Text(
                                              'ابدأ الآن',
                                              style: TextStyle(
                                                color: _black,
                                                fontSize: 17,
                                                fontWeight: FontWeight.w800,
                                                height: 1.2,
                                              ),
                                            ),
                                            const SizedBox(width: 18),
                                            Container(
                                              width: 50,
                                              height: 50,
                                              decoration: const BoxDecoration(
                                                color: _red,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.arrow_back_rounded,
                                                color: Colors.white,
                                                size: 26,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 24,
                                      height: 2,
                                      child: ColoredBox(color: _gold),
                                    ),
                                    SizedBox(width: 8),
                                    _AccentDot(color: _red, size: 7),
                                    SizedBox(width: 8),
                                    SizedBox(
                                      width: 24,
                                      height: 2,
                                      child: ColoredBox(color: _gold),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccentDot extends StatelessWidget {
  const _AccentDot({
    required this.color,
    this.size = 8,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _AccentRule extends StatelessWidget {
  const _AccentRule();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 2,
          color: const Color(0xFFD4AF37),
        ),
        const SizedBox(width: 6),
        Container(
          width: 16,
          height: 2,
          color: const Color(0xFFC83E37),
        ),
        const SizedBox(width: 6),
        Container(
          width: 34,
          height: 2,
          color: const Color(0xFFD4AF37),
        ),
      ],
    );
  }
}

/// Paints crisp diagonal and curved luxury lines in gold and crimson across
/// the obsidian black background.
class _GoldCrimsonLinesPainter extends CustomPainter {
  const _GoldCrimsonLinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final goldPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final redPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Top-right sweeping diagonal gold & crimson lines
    for (var i = 0; i < 6; i++) {
      final offset = i * 22.0;
      final isGold = i.isEven;
      final paint = isGold ? goldPaint : redPaint;
      paint
        ..color = (isGold ? const Color(0xFFD4AF37) : const Color(0xFFC83E37))
            .withValues(alpha: (0.72 - i * 0.09).clamp(0.18, 0.72))
        ..strokeWidth = i == 0 ? 2.4 : (i < 3 ? 1.6 : 1.1);

      canvas.drawLine(
        Offset(w * 0.28 + offset, -20),
        Offset(w + 20, h * 0.26 - offset * 0.55),
        paint,
      );
    }

    // Top-left subtle counter-accent lines
    for (var i = 0; i < 3; i++) {
      final offset = i * 18.0;
      final isGold = i != 1;
      final paint = isGold ? goldPaint : redPaint;
      paint
        ..color = (isGold ? const Color(0xFFD4AF37) : const Color(0xFFC83E37))
            .withValues(alpha: 0.42 - i * 0.1)
        ..strokeWidth = 1.2;

      canvas.drawLine(
        Offset(-20, h * 0.12 + offset),
        Offset(w * 0.26 - offset * 0.4, -20),
        paint,
      );
    }

    // Delicate vertical framing tracks along both edges
    goldPaint
      ..color = const Color(0xFFD4AF37).withValues(alpha: 0.22)
      ..strokeWidth = 1.0;
    redPaint
      ..color = const Color(0xFFC83E37).withValues(alpha: 0.25)
      ..strokeWidth = 1.0;

    canvas.drawLine(Offset(14, h * 0.28), Offset(14, h * 0.68), goldPaint);
    canvas.drawLine(Offset(20, h * 0.34), Offset(20, h * 0.62), redPaint);
    canvas.drawLine(Offset(w - 14, h * 0.28), Offset(w - 14, h * 0.68), redPaint);
    canvas.drawLine(Offset(w - 20, h * 0.34), Offset(w - 20, h * 0.62), goldPaint);

    // Bottom sweeping curved ribbon lines in gold & crimson
    for (var i = 0; i < 6; i++) {
      final shift = i * 18.0;
      final isGold = i.isEven;
      final paint = isGold ? goldPaint : redPaint;
      paint
        ..color = (isGold ? const Color(0xFFD4AF37) : const Color(0xFFC83E37))
            .withValues(alpha: (0.78 - i * 0.09).clamp(0.2, 0.78))
        ..strokeWidth = i == 0 ? 2.2 : (i < 3 ? 1.5 : 1.0);

      final path = Path()
        ..moveTo(-20, h * 0.80 + shift)
        ..cubicTo(
          w * 0.28,
          h * 0.71 + shift * 0.85,
          w * 0.68,
          h * 0.90 + shift * 0.65,
          w + 20,
          h * 0.76 + shift,
        );
      canvas.drawPath(path, paint);
    }

    // Bottom-left crisp diagonal intersection
    for (var i = 0; i < 3; i++) {
      final offset = i * 16.0;
      final isRed = i == 0 || i == 2;
      final paint = isRed ? redPaint : goldPaint;
      paint
        ..color = (isRed ? const Color(0xFFC83E37) : const Color(0xFFD4AF37))
            .withValues(alpha: 0.45 - i * 0.1)
        ..strokeWidth = 1.4;

      canvas.drawLine(
        Offset(-20, h * 0.74 - offset),
        Offset(w * 0.38 - offset * 0.3, h + 20),
        paint,
      );
    }

    // Subtle geometric inner glow ring lines behind logo area (not a closed box)
    goldPaint
      ..color = const Color(0xFFD4AF37).withValues(alpha: 0.14)
      ..strokeWidth = 1.0;
    canvas.drawArc(
      Rect.fromCircle(center: Offset(w / 2, h * 0.35), radius: w * 0.38),
      -math.pi * 0.82,
      math.pi * 0.64,
      false,
      goldPaint,
    );
    redPaint
      ..color = const Color(0xFFC83E37).withValues(alpha: 0.18)
      ..strokeWidth = 1.1;
    canvas.drawArc(
      Rect.fromCircle(center: Offset(w / 2, h * 0.35), radius: w * 0.43),
      math.pi * 0.18,
      math.pi * 0.64,
      false,
      redPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
