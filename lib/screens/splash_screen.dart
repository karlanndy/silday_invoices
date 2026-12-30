import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../data/app_store.dart';
import 'home_shell.dart';

class SplashScreen extends StatefulWidget {
  final AppStore store;

  const SplashScreen({super.key, required this.store});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introCtrl;
  late final AnimationController _glowCtrl;
  late final AnimationController _shimmerCtrl;
  final AudioPlayer _audioPlayer = AudioPlayer();
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();

    _introCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();

    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat(reverse: true);

    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    _playStartupChime();

    _navTimer = Timer(const Duration(milliseconds: 2500), _goToHome);
  }

  Future<void> _playStartupChime() async {
    try {
      await _audioPlayer.setVolume(0.75);
      await _audioPlayer.play(AssetSource('audio/splash_chime.wav'));
    } catch (_) {
      // Ignore audio errors on platforms/tests without audio hardware
    }
  }

  void _goToHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 550),
        pageBuilder: (_, animation, __) => FadeTransition(
          opacity: animation,
          child: HomeShell(store: widget.store),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _introCtrl.dispose();
    _glowCtrl.dispose();
    _shimmerCtrl.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scaleAnim = CurvedAnimation(
      parent: _introCtrl,
      curve: Curves.easeOutBack,
    );
    final fadeAnim = CurvedAnimation(
      parent: _introCtrl,
      curve: Curves.easeOut,
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0A171C),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Metallic dark aqua & silver radial background
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.15),
                radius: 1.05,
                colors: [
                  Color(0xFF143842),
                  Color(0xFF0C2027),
                  Color(0xFF071115),
                ],
              ),
            ),
          ),

          // Soft ambient metallic aqua-silver halo
          AnimatedBuilder(
            animation: _glowCtrl,
            builder: (context, _) {
              final pulse = 0.85 + (_glowCtrl.value * 0.25);
              return Center(
                child: Container(
                  width: 310 * pulse,
                  height: 310 * pulse,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF4DD0E1).withValues(alpha: 0.32),
                        const Color(0xFFCFD8DC).withValues(alpha: 0.14),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // Main centered content
          Center(
            child: FadeTransition(
              opacity: fadeAnim,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Metallic silver-aqua glowing medallion with Silday logo
                  ScaleTransition(
                    scale: scaleAnim,
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_glowCtrl, _shimmerCtrl]),
                      builder: (context, child) {
                        final glowSpread = 12.0 + (_glowCtrl.value * 16.0);
                        final angle = _shimmerCtrl.value * 2 * math.pi;
                        return Container(
                          width: 210,
                          height: 210,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: SweepGradient(
                              transform: GradientRotation(angle),
                              colors: const [
                                Color(0xFFE0F7FA), // bright aqua-silver
                                Color(0xFF00ACC1), // metallic aqua
                                Color(0xFFB0BEC5), // brushed silver
                                Color(0xFFFFFFFF), // chrome highlight
                                Color(0xFF008B94), // deep Silday teal
                                Color(0xFFE0F7FA),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF26C6DA)
                                    .withValues(alpha: 0.45),
                                blurRadius: 34,
                                spreadRadius: glowSpread * 0.4,
                              ),
                              BoxShadow(
                                color: const Color(0xFFECEFF1)
                                    .withValues(alpha: 0.25),
                                blurRadius: 18,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFFFFFFFF),
                                  Color(0xFFE8F4F6),
                                  Color(0xFFD5E4E8),
                                ],
                              ),
                            ),
                            padding: const EdgeInsets.all(22),
                            child: child,
                          ),
                        );
                      },
                      child: Image.asset(
                        'assets/images/logo_silday.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                          Icons.cleaning_services,
                          size: 72,
                          color: Color(0xFF008B94),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Shimmering metallic silver & aqua title
                  AnimatedBuilder(
                    animation: _shimmerCtrl,
                    builder: (context, child) {
                      final slide = (_shimmerCtrl.value * 2.4) - 0.7;
                      return ShaderMask(
                        shaderCallback: (bounds) {
                          return LinearGradient(
                            begin: Alignment(slide - 0.6, -0.2),
                            end: Alignment(slide + 0.6, 0.2),
                            colors: const [
                              Color(0xFFB0BEC5), // metallic silver
                              Color(0xFFE0F7FA), // icy aqua
                              Color(0xFFFFFFFF), // specular shine
                              Color(0xFF4DD0E1), // metallic aqua
                              Color(0xFFB0BEC5),
                            ],
                          ).createShader(bounds);
                        },
                        child: child,
                      );
                    },
                    child: const Text(
                      'SILDAY INVOICES',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3.2,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'SILDAY CLEANING SERVICES',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2.8,
                      color: const Color(0xFFB2EBF2).withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
