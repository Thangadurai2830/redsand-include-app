import 'package:cloudflare_turnstile/cloudflare_turnstile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../../core/config/app_config.dart';
import '../../../../../core/di/injection_container.dart' as di;
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../register/presentation/pages/register_page.dart';
import '../bloc/login_bloc.dart';

final _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);

class LoginPage extends StatelessWidget {
  final UserRole? selectedRole;

  const LoginPage({super.key, this.selectedRole});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => di.sl<LoginBloc>(),
      child: _LoginView(selectedRole: selectedRole),
    );
  }
}

class _LoginView extends StatefulWidget {
  final UserRole? selectedRole;
  const _LoginView({this.selectedRole});

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;
  String? _turnstileToken;
  bool _turnstileReady = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _submitLogin() {
    if (!_formKey.currentState!.validate()) return;
    if (!_turnstileReady || _turnstileToken == null) return;
    context.read<LoginBloc>().add(LoginSubmitted(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
          selectedRole: widget.selectedRole,
          cfToken: _turnstileToken,
        ));
  }

  Future<void> _submitGoogleLogin() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) return;
      final auth = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null || !mounted) return;
      context.read<LoginBloc>().add(LoginWithGoogleRequested(idToken: idToken));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Google Sign-In failed. Please try again.'),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  void _navigateToDashboard(UserRole role) {
    final route = switch (role) {
      UserRole.admin   => AppRoutes.adminDashboard,
      UserRole.owner   => AppRoutes.ownerDashboard,
      UserRole.seller  => AppRoutes.sellerDashboard,
      UserRole.company => AppRoutes.companyDashboard,
      _                => AppRoutes.userDashboard,
    };
    Navigator.of(context).pushNamedAndRemoveUntil(
      route,
      (_) => false,
      arguments: route == AppRoutes.userDashboard ? false : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: BlocListener<LoginBloc, LoginState>(
        listener: (context, state) {
          if (state is LoginFailure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red.shade600,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            );
          }
          if (state is LoginSuccess) _navigateToDashboard(state.role);
        },
        child: _ScrollableLoginBody(
          formKey: _formKey,
          emailCtrl: _emailCtrl,
          passwordCtrl: _passwordCtrl,
          obscurePassword: _obscurePassword,
          turnstileReady: _turnstileReady,
          onToggleObscure: () =>
              setState(() => _obscurePassword = !_obscurePassword),
          onSubmitLogin: _submitLogin,
          onSubmitGoogle: _submitGoogleLogin,
          selectedRole: widget.selectedRole,
          onBack: () => Navigator.of(context).maybePop(),
          onTurnstileToken: (token) => setState(() {
            _turnstileToken = token;
            if (token != null) _turnstileReady = true;
          }),
        ),
      ),
    );
  }
}

class _ScrollableLoginBody extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final bool obscurePassword;
  final bool turnstileReady;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmitLogin;
  final VoidCallback onSubmitGoogle;
  final UserRole? selectedRole;
  final VoidCallback onBack;
  final void Function(String?) onTurnstileToken;

  const _ScrollableLoginBody({
    required this.formKey,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.obscurePassword,
    required this.turnstileReady,
    required this.onToggleObscure,
    required this.onSubmitLogin,
    required this.onSubmitGoogle,
    required this.selectedRole,
    required this.onBack,
    required this.onTurnstileToken,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const ClampingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: _HeroHeader(
            onBack: onBack,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.25), width: 1),
                  ),
                  child: const Icon(Icons.lock_rounded,
                      color: Colors.white, size: 28),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Welcome\nBack',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sign in to your account to continue',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 14,
                      height: 1.5),
                ),
              ],
            ),
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PasswordForm(
                  formKey: formKey,
                  emailCtrl: emailCtrl,
                  passwordCtrl: passwordCtrl,
                  obscurePassword: obscurePassword,
                  turnstileReady: turnstileReady,
                  onToggleObscure: onToggleObscure,
                  onSubmit: onSubmitLogin,
                  onTurnstileToken: onTurnstileToken,
                ),
                const SizedBox(height: 8),
                const _Divider(label: 'or continue with'),
                const SizedBox(height: 16),
                BlocBuilder<LoginBloc, LoginState>(
                  builder: (context, state) {
                    final loading = state is LoginLoading &&
                        state.source == LoginLoadingSource.google;
                    final anyLoading = state is LoginLoading;
                    return _SocialButton(
                      label: 'Continue with Google',
                      isLoading: loading,
                      onPressed: anyLoading ? null : onSubmitGoogle,
                    );
                  },
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Don't have an account? ",
                        style: TextStyle(
                            color: Colors.grey.shade500, fontSize: 13)),
                    GestureDetector(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => RegisterPage(selectedRole: selectedRole))),
                      child: const Text(
                        'Sign Up',
                        style: TextStyle(
                            color: AppColors.mainPurple,
                            fontWeight: FontWeight.w700,
                            fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PasswordForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final bool obscurePassword;
  final bool turnstileReady;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmit;
  final void Function(String?) onTurnstileToken;

  const _PasswordForm({
    required this.formKey,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.obscurePassword,
    required this.turnstileReady,
    required this.onToggleObscure,
    required this.onSubmit,
    required this.onTurnstileToken,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          _AuthField(
            controller: emailCtrl,
            label: 'Email Address',
            hint: 'you@example.com',
            icon: Icons.alternate_email_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Email is required';
              if (!v.contains('@')) return 'Enter a valid email';
              return null;
            },
          ),
          const SizedBox(height: 14),
          _AuthField(
            controller: passwordCtrl,
            label: 'Password',
            hint: '••••••••',
            icon: Icons.lock_outline_rounded,
            obscureText: obscurePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => onSubmit(),
            suffixIcon: GestureDetector(
              onTap: onToggleObscure,
              child: Icon(
                obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
                color: Colors.grey.shade400,
              ),
            ),
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Password is required' : null,
          ),
          const SizedBox(height: 12),
          CloudFlareTurnstile(
            siteKey: AppConfig.cloudflareTurnstileSiteKey,
            onTokenRecived: onTurnstileToken,
            onTokenExpired: () => onTurnstileToken(null),
          ),
          const SizedBox(height: 12),
          BlocBuilder<LoginBloc, LoginState>(
            builder: (context, state) {
              final loading = state is LoginLoading &&
                  state.source == LoginLoadingSource.password;
              final anyLoading = state is LoginLoading;
              final canSubmit = turnstileReady && !anyLoading;
              return _PrimaryButton(
                label: 'Sign In',
                isLoading: loading,
                onPressed: canSubmit ? onSubmit : null,
              );
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  final Widget child;
  final VoidCallback? onBack;

  const _HeroHeader({required this.child, this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.6, 1.0],
          colors: [Color(0xFF4C3FC1), Color(0xFF7B72F5), Color(0xFF9D94FF)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned(
              top: -40,
              right: -40,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.07)),
              ),
            ),
            Positioned(
              bottom: 20,
              right: 20,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.05)),
              ),
            ),
            Positioned(
              bottom: -60,
              left: -60,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.06)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 8, 32, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (onBack != null) ...[
                    GestureDetector(
                      onTap: onBack,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.chevron_left,
                                color: Colors.white, size: 18),
                            SizedBox(width: 2),
                            Text('Back',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  child,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final void Function(String)? onFieldSubmitted;

  const _AuthField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.suffixIcon,
    this.validator,
    this.onFieldSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
              color: Color(0xFF4B4880),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onFieldSubmitted: onFieldSubmitted,
          validator: validator,
          style: const TextStyle(fontSize: 14, color: Color(0xFF1A1640)),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF9290B8), fontSize: 14),
            prefixIcon: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Icon(icon, size: 18, color: const Color(0xFF9290B8)),
            ),
            suffixIcon: suffixIcon != null
                ? Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: suffixIcon)
                : null,
            filled: true,
            fillColor: const Color(0xFFFAFAFE),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFFE8E5FF), width: 1.5)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFFE8E5FF), width: 1.5)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFF5B50E8), width: 1.5)),
            errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.red.shade400, width: 1.5)),
            focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.red.shade400, width: 1.5)),
          ),
        ),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _PrimaryButton(
      {required this.label, required this.isLoading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: onPressed != null
              ? const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xFF4C3FC1), Color(0xFF7B72F5)],
                )
              : null,
          color: onPressed == null ? const Color(0xFFB4ADEF) : null,
          borderRadius: BorderRadius.circular(12),
          boxShadow: onPressed != null
              ? [
                  BoxShadow(
                      color: const Color(0xFF5B50E8).withOpacity(0.4),
                      blurRadius: 24,
                      offset: const Offset(0, 8))
                ]
              : null,
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5))
              : Text(label,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: 0.2)),
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  final String label;
  const _Divider({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: Color(0xFFEAE8FF), thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(label,
              style: const TextStyle(
                  color: Color(0xFF9290B8),
                  fontSize: 12,
                  fontWeight: FontWeight.w500)),
        ),
        const Expanded(child: Divider(color: Color(0xFFEAE8FF), thickness: 1)),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _SocialButton(
      {required this.label, required this.isLoading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFE8E5FF), width: 1.5),
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    color: Color(0xFF9290B8), strokeWidth: 2))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RichText(
                    text: const TextSpan(
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      children: [
                        TextSpan(
                            text: 'G',
                            style: TextStyle(color: Color(0xFF4285F4))),
                        TextSpan(
                            text: 'o',
                            style: TextStyle(color: Color(0xFFEA4335))),
                        TextSpan(
                            text: 'o',
                            style: TextStyle(color: Color(0xFFFBBC05))),
                        TextSpan(
                            text: 'g',
                            style: TextStyle(color: Color(0xFF4285F4))),
                        TextSpan(
                            text: 'l',
                            style: TextStyle(color: Color(0xFF34A853))),
                        TextSpan(
                            text: 'e',
                            style: TextStyle(color: Color(0xFFEA4335))),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text('Continue with Google',
                      style: TextStyle(
                          color: Color(0xFF1A1640),
                          fontWeight: FontWeight.w600,
                          fontSize: 14)),
                ],
              ),
      ),
    );
  }
}
