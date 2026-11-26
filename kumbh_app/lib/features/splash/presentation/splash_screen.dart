import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kumbh_app/bootstrap/app_startup.dart';
import 'package:kumbh_app/features/common/kumbh_vector_graphics.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _fadeOutAnimation;

  @override
  void initState() {
    super.initState();

    // Optimized controller duration: 1100ms total
    // 0–650ms (0.0-0.59): gentle fade-in, scale-in, and subtle mandala rotation
    // 650–850ms (0.59-0.77): hold at full visual clarity
    // 850–1100ms (0.77-1.0): smooth fade-out before navigation
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1100),
      vsync: this,
    )..forward();

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.59, curve: Curves.easeOutCubic),
    );

    _scaleAnimation = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.59, curve: Curves.easeOutBack),
      ),
    );

    _rotationAnimation = Tween<double>(begin: 0.0, end: 0.12).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 1.0, curve: Curves.easeOut),
      ),
    );

    _fadeOutAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.77, 1.0, curve: Curves.easeInCubic),
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _navigateToNextScreen();
      }
    });
  }

  void _navigateToNextScreen() {
    String nextRoute = '/language';
    try {
      final isCompleted = (globalPrefs.getBool('onboarding_completed') ?? false) ||
          globalPrefs.containsKey('has_selected_language');
      if (isCompleted) {
        nextRoute = '/home';
      }
    } catch (_) {
      nextRoute = '/language';
    }

    if (mounted) {
      Navigator.pushReplacementNamed(context, nextRoute);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: const Color(0xFFF04E1E),
      ),
      child: Scaffold(
        body: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => Opacity(
            opacity: _fadeOutAnimation.value,
            child: child,
          ),
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFF5722),
                  Color(0xFFF4511E),
                  Color(0xFFE64A19),
                ],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Top-Right Intricate Mandala Vector Watermark with subtle spiritual rotation
                AnimatedBuilder(
                  animation: _rotationAnimation,
                  builder: (context, child) => Positioned(
                    top: -120,
                    right: -100,
                    child: MandalaBackground(
                      size: 500,
                      color: Colors.white,
                      opacity: 0.08,
                      rotation: 0.2 + _rotationAnimation.value,
                    ),
                  ),
                ),

                // Bottom-Left Intricate Mandala Vector Watermark with counter-rotation
                AnimatedBuilder(
                  animation: _rotationAnimation,
                  builder: (context, child) => Positioned(
                    bottom: -160,
                    left: -120,
                    child: MandalaBackground(
                      size: 540,
                      color: Colors.white,
                      opacity: 0.08,
                      rotation: -0.4 - _rotationAnimation.value,
                    ),
                  ),
                ),

                // Center Content — fade in + scale in
                Center(
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // White circular emblem with Trishul & Kalash
                          Container(
                            width: 130,
                            height: 130,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 20,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const ClipOval(
                              child: KumbhEmblem(
                                size: 114,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),

                          // Title: NASHIK
                          const Text(
                            'NASHIK',
                            style: TextStyle(
                              fontSize: 22,
                              letterSpacing: 4.0,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                              fontFamily: 'serif',
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Subtitle: Kumbh Sahyak
                          const Text(
                            'Kumbh Sahyak',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                              fontFamily: 'serif',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Footer
                Positioned(
                  bottom: 32,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Text(
                      'Power by IronPixel',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0.2,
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
}
