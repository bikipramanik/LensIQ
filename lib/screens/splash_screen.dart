import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/lensiq_theme.dart';
import '../widgets/cosmic_background.dart';
import '../widgets/glass_container.dart';
import 'lens_home_screen.dart';

/// Cinematic cosmic splash screen introducing LensIQ before entering the home screen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _orbitController;

  late final Animation<double> _ringScale;
  late final Animation<double> _ringOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _titleOpacity;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _titleSpacing;
  late final Animation<double> _aboutOpacity;
  late final Animation<Offset> _aboutSlide;
  late final Animation<double> _footerOpacity;

  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    _ringScale = Tween<double>(begin: 0.55, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
      ),
    );
    _ringOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.40, curve: Curves.easeOut),
      ),
    );

    _logoScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.10, 0.55, curve: Curves.easeOutBack),
      ),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.10, 0.45, curve: Curves.easeOut),
      ),
    );

    _titleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.38, 0.72, curve: Curves.easeOut),
      ),
    );
    _titleSlide = Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.38, 0.72, curve: Curves.easeOutCubic),
      ),
    );
    _titleSpacing = Tween<double>(begin: 6.0, end: -0.5).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.38, 0.76, curve: Curves.easeOutCubic),
      ),
    );

    _aboutOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.55, 0.88, curve: Curves.easeOut),
      ),
    );
    _aboutSlide = Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.55, 0.88, curve: Curves.easeOutCubic),
      ),
    );

    _footerOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.72, 1.0, curve: Curves.easeOut),
      ),
    );

    _introController.forward();

    _navigationTimer = Timer(const Duration(milliseconds: 3000), _navigateToHome);
  }

  void _navigateToHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 550),
        pageBuilder: (_, _, _) => const LensHomeScreen(),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.04, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _introController.dispose();
    _orbitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LensIQColors.bgDeep,
      body: CosmicBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              children: [
                const Spacer(flex: 2),
                AnimatedBuilder(
                  animation: Listenable.merge([_introController, _orbitController]),
                  builder: (context, _) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 210,
                          height: 210,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              FadeTransition(
                                opacity: _ringOpacity,
                                child: ScaleTransition(
                                  scale: _ringScale,
                                  child: CustomPaint(
                                    size: const Size(210, 210),
                                    painter: _OrbitingLensRingsPainter(
                                      progress: _orbitController.value,
                                    ),
                                  ),
                                ),
                              ),
                              FadeTransition(
                                opacity: _logoOpacity,
                                child: ScaleTransition(
                                  scale: _logoScale,
                                  child: _GlowingLogoEmblem(
                                    pulse: _orbitController.value,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 26),
                        SlideTransition(
                          position: _titleSlide,
                          child: FadeTransition(
                            opacity: _titleOpacity,
                            child: ShaderMask(
                              shaderCallback: (bounds) => LensIQColors.primaryGlowGradient.createShader(bounds),
                              child: Text(
                                'LensIQ',
                                style: TextStyle(
                                  fontSize: 42,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: _titleSpacing.value,
                                  height: 1.05,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        SlideTransition(
                          position: _aboutSlide,
                          child: FadeTransition(
                            opacity: _aboutOpacity,
                            child: const _AboutAppCard(),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const Spacer(flex: 3),
                FadeTransition(
                  opacity: _footerOpacity,
                  child: AnimatedBuilder(
                    animation: _orbitController,
                    builder: (context, _) => _InitializingFooter(progress: _orbitController.value),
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

class _GlowingLogoEmblem extends StatelessWidget {
  const _GlowingLogoEmblem({required this.pulse});

  final double pulse;

  @override
  Widget build(BuildContext context) {
    final glowBoost = 0.5 + 0.5 * math.sin(pulse * math.pi * 2);
    return Container(
      width: 108,
      height: 108,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: LensIQColors.borderGlowGradient,
        boxShadow: [
          BoxShadow(
            color: LensIQColors.neonViolet.withValues(alpha: 0.45 + glowBoost * 0.2),
            blurRadius: 28 + glowBoost * 10,
            spreadRadius: 2,
          ),
          BoxShadow(
            color: LensIQColors.neonCyan.withValues(alpha: 0.25 + glowBoost * 0.15),
            blurRadius: 24,
            offset: const Offset(4, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: Image.asset(
          'assets/images/logo.png',
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class _AboutAppCard extends StatelessWidget {
  const _AboutAppCard();

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      borderColor: LensIQColors.neonViolet.withValues(alpha: 0.35),
      glowColor: LensIQColors.neonCyan,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: LensIQColors.surfaceGlassLight,
              border: Border.all(
                color: LensIQColors.neonCyan.withValues(alpha: 0.35),
              ),
            ),
            child: const Text(
              'VISUAL AI ASSISTANT',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
                color: LensIQColors.neonCyan,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Solve, summarize, and extract insights from any photo or document in seconds.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: LensIQColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _InitializingFooter extends StatelessWidget {
  const _InitializingFooter({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final shimmerShift = (progress * 2) % 1.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 148,
          height: 3.5,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: LensIQColors.surfaceGlassLight,
          ),
          clipBehavior: Clip.antiAlias,
          child: FractionallySizedBox(
            alignment: Alignment(-1.0 + shimmerShift * 2.0, 0),
            widthFactor: 0.45,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LensIQColors.primaryGlowGradient,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Initializing Visual Intelligence...',
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 0.4,
            color: LensIQColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _OrbitingLensRingsPainter extends CustomPainter {
  const _OrbitingLensRingsPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final angle = progress * math.pi * 2;

    // Outer dashed-like neon arc
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        transform: GradientRotation(angle),
        colors: [
          LensIQColors.neonViolet.withValues(alpha: 0.0),
          LensIQColors.neonViolet.withValues(alpha: 0.75),
          LensIQColors.neonCyan.withValues(alpha: 0.85),
          LensIQColors.neonCyan.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: size.width * 0.47));

    canvas.drawCircle(center, size.width * 0.47, outerPaint);

    // Inner counter-rotating magenta/violet ring
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        transform: GradientRotation(-angle * 1.4),
        colors: [
          LensIQColors.electricMagenta.withValues(alpha: 0.0),
          LensIQColors.electricMagenta.withValues(alpha: 0.65),
          LensIQColors.softCyan.withValues(alpha: 0.45),
          LensIQColors.electricMagenta.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: size.width * 0.38));

    canvas.drawCircle(center, size.width * 0.38, innerPaint);

    // Orbiting neon dot on outer ring
    final dotRadius = size.width * 0.47;
    final dotPos = Offset(
      center.dx + dotRadius * math.cos(angle),
      center.dy + dotRadius * math.sin(angle),
    );
    final dotPaint = Paint()
      ..color = LensIQColors.neonCyan
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(dotPos, 4, dotPaint);
    canvas.drawCircle(dotPos, 2.2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _OrbitingLensRingsPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
