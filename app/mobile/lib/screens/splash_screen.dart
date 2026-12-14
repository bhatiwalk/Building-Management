import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

/// Splash (flash) screen shown for 5 seconds on app start:
/// navy gradient, the Sadguru Heights logo in the center with the
/// name below it, loading dots and the developer credit.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
        child: Stack(
          children: <Widget>[
            Positioned(
              top: -60,
              right: -40,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Positioned(
              bottom: -70,
              left: -50,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _SplashLogo(),
                  SizedBox(height: 22),
                  Text(
                    'SADGURU',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontFamilyFallback: <String>['serif'],
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 3,
                      color: Color(0xFFE9C767),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'HEIGHTS',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontFamilyFallback: <String>['serif'],
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 8,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'BUILDING MANAGEMENT',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 3,
                      color: Color(0xFFB9C6E0),
                    ),
                  ),
                  SizedBox(height: 44),
                  _LoadingDots(),
                ],
              ),
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 26,
              child: Text(
                'DEVELOPED BY MICROKERNEL IT SERVICES',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1,
                  color: Color(0xFF7D8DB1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashLogo extends StatelessWidget {
  const _SplashLogo();

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.asset(
        'assets/logo.png',
        width: 170,
        height: 170,
        fit: BoxFit.cover,
      ),
    );
  }
}

class _LoadingDots extends StatefulWidget {
  const _LoadingDots();

  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _opacityFor(int index) {
    final phase = (_controller.value + index * 0.33) % 1.0;
    final wave = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
    return 0.3 + wave * 0.7;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < 3; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 8),
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFE9C767).withValues(alpha: _opacityFor(i)),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
