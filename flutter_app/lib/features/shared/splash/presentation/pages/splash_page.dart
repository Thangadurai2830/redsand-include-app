import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../bloc/splash_bloc.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  late AnimationController _logoCtrl;
  late AnimationController _orbCtrl;
  late AnimationController _textCtrl;

  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<double> _logoY;
  late Animation<double> _orbRotate;
  late Animation<double> _textFade;
  late Animation<double> _textY;

  @override
  void initState() {
    super.initState();

    _orbCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _textCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _logoScale = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOutBack),
    );
    _logoFade = CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOut);
    _logoY = Tween<double>(begin: 30, end: 0).animate(
      CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOutCubic),
    );

    _orbRotate = Tween<double>(begin: 0, end: 2 * math.pi).animate(_orbCtrl);

    _textFade = CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut);
    _textY = Tween<double>(begin: 16, end: 0).animate(
      CurvedAnimation(parent: _textCtrl, curve: Curves.easeOutCubic),
    );

    _logoCtrl.forward().then((_) => _textCtrl.forward());
    context.read<SplashBloc>().add(const SplashStarted());
  }

  @override
  void dispose() {
    _logoCtrl.dispose();
    _orbCtrl.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  void _navigate(SplashState state) {
    if (!mounted) return;
    final String route;
    if (state is SplashAuthenticated) {
      route = switch (state.role) {
        UserRole.admin   => AppRoutes.adminDashboard,
        UserRole.owner   => AppRoutes.ownerDashboard,
        UserRole.seller  => AppRoutes.sellerDashboard,
        UserRole.company => AppRoutes.companyDashboard,
        _                => AppRoutes.userDashboard,
      };
    } else if (state is SplashNeedsOnboarding) {
      route = AppRoutes.onboarding;
    } else {
      route = AppRoutes.roleSelection;
    }
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SplashBloc, SplashState>(
      listener: (context, state) {
        if (state is SplashAuthenticated ||
            state is SplashUnauthenticated ||
            state is SplashNeedsOnboarding ||
            state is SplashError) {
          _navigate(state);
        }
      },
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            // ── Background gradient ─────────────────────────────────────
            Container(
              decoration: const BoxDecoration(
                gradient: AppColors.splashGradient,
              ),
            ),

            // ── Animated decorative orbs ────────────────────────────────
            AnimatedBuilder(
              animation: _orbRotate,
              builder: (_, __) {
                return Stack(
                  children: [
                    Positioned(
                      top: -120 + 30 * math.sin(_orbRotate.value),
                      right: -120 + 20 * math.cos(_orbRotate.value * 0.7),
                      child: const _Orb(size: 340, opacity: 0.10),
                    ),
                    Positioned(
                      bottom: -80 + 20 * math.cos(_orbRotate.value * 0.5),
                      left: -100 + 15 * math.sin(_orbRotate.value * 0.8),
                      child: const _Orb(size: 280, opacity: 0.08),
                    ),
                    Positioned(
                      top: MediaQuery.of(context).size.height * 0.4 +
                          25 * math.sin(_orbRotate.value * 1.2),
                      right: 40 + 20 * math.cos(_orbRotate.value),
                      child: const _Orb(size: 120, opacity: 0.07),
                    ),
                    Positioned(
                      top: 80 + 15 * math.cos(_orbRotate.value * 0.9),
                      left: 30 + 10 * math.sin(_orbRotate.value),
                      child: const _Orb(size: 80, opacity: 0.06),
                    ),
                  ],
                );
              },
            ),

            // ── Main content ────────────────────────────────────────────
            SafeArea(
              child: Column(
                children: [
                  const Spacer(flex: 3),

                  // Logo
                  AnimatedBuilder(
                    animation: _logoCtrl,
                    builder: (_, __) => Transform.translate(
                      offset: Offset(0, _logoY.value),
                      child: FadeTransition(
                        opacity: _logoFade,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: _LogoMark(),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Brand name + tagline
                  AnimatedBuilder(
                    animation: _textCtrl,
                    builder: (_, __) => Transform.translate(
                      offset: Offset(0, _textY.value),
                      child: FadeTransition(
                        opacity: _textFade,
                        child: Column(
                          children: [
                            const Text(
                              'Redsand',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                height: 1.0,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Find your perfect space',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.65),
                                fontSize: 15,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const Spacer(flex: 3),

                  // Loading indicator
                  BlocBuilder<SplashBloc, SplashState>(
                    builder: (context, state) {
                      return AnimatedOpacity(
                        opacity: state is SplashLoading ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 300),
                        child: Column(
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white.withOpacity(0.7),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Getting things ready...',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.45),
                                fontSize: 12,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 48),

                  // Version tag at bottom
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Text(
                      'v1.0.0',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.25),
                        fontSize: 11,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoMark extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      height: 110,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, AppColors.logoGradientEnd],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 40,
            offset: const Offset(0, 16),
          ),
          BoxShadow(
            color: AppColors.softLavender.withOpacity(0.4),
            blurRadius: 60,
            spreadRadius: -8,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const Center(
        child: Icon(
          Icons.home_work_rounded,
          size: 54,
          color: AppColors.brandPurpleDark,
        ),
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  final double size;
  final double opacity;
  const _Orb({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(opacity),
      ),
    );
  }
}
