import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() => _error = null));
  }

  @override
  void dispose() {
    _tabController.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _googleSignIn() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authServiceProvider).signInWithGoogle();
    } catch (e) {
      if (mounted) setState(() => _error = _fmt(e.toString()));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _emailAction() async {
    if (_emailCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty) {
      setState(() => _error = 'Please fill in all fields');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final svc = ref.read(authServiceProvider);
      if (_tabController.index == 0) {
        await svc.signInWithEmail(_emailCtrl.text, _passCtrl.text);
      } else {
        if (_passCtrl.text.length < 6) {
          setState(() => _error = 'Password must be at least 6 characters');
          return;
        }
        await svc.registerWithEmail(_emailCtrl.text, _passCtrl.text);
      }
    } catch (e) {
      if (mounted) setState(() => _error = _fmt(e.toString()));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _fmt(String e) {
    if (e.contains('user-not-found') || e.contains('invalid-credential')) {
      return 'Email or password is incorrect';
    }
    if (e.contains('wrong-password')) return 'Incorrect password';
    if (e.contains('email-already-in-use')) return 'Email already in use';
    if (e.contains('weak-password')) return 'Password too weak (min 6 chars)';
    if (e.contains('invalid-email')) return 'Invalid email address';
    if (e.contains('network')) return 'Network error. Check connection.';
    if (e.contains('canceled')) return 'Sign in was cancelled';
    return 'Something went wrong. Please try again.';
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(currentThemeProvider);
    final size = MediaQuery.of(context).size;
    final isSmall = size.width < 500;
    final hPad = isSmall ? 20.0 : (size.width - 420) / 2;

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: size.height - MediaQuery.of(context).padding.top - 48,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 24),
                _buildLogo(t),
                const SizedBox(height: 32),
                _buildThemeSelector(t),
                const SizedBox(height: 24),
                _buildCard(t),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo(AppThemeColors t) {
    return Column(
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: t.gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: t.primary.withValues(alpha: 0.4),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: t.hasGlitter
              ? _GlitterIcon(colors: t.gradient)
              : Icon(
                  t.hasShimmer ? Icons.auto_awesome : Icons.auto_awesome,
                  color: Colors.white,
                  size: 32,
                ),
        ),
        const SizedBox(height: 18),
        RichText(
          text: TextSpan(
            style: GoogleFonts.inter(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: t.textPrimary,
            ),
            children: [
              const TextSpan(text: 'ARZU'),
              TextSpan(
                text: ' AI Studio',
                style: TextStyle(
                  fontWeight: FontWeight.w300,
                  color: t.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Your AI-powered coding assistant',
          style: GoogleFonts.inter(
              fontSize: 13, color: t.textTertiary),
        ),
      ],
    );
  }

  Widget _buildThemeSelector(AppThemeColors current) {
    return Column(
      children: [
        Text(
          'Choose your style',
          style: GoogleFonts.inter(
            fontSize: 12,
            color: current.textTertiary,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: AppThemes.all.map((theme) {
            final mode = AppThemes.modeFromId(theme.id);
            final isSelected = current.id == theme.id;
            return GestureDetector(
              onTap: () => ref.read(themeProvider.notifier).setTheme(mode),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 6),
                width: isSelected ? 64 : 52,
                height: isSelected ? 64 : 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: theme.gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: isSelected ? Colors.white : Colors.transparent,
                    width: 2.5,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: theme.primary.withValues(alpha: 0.5),
                            blurRadius: 16,
                            spreadRadius: 2,
                          )
                        ]
                      : [],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      theme.emoji,
                      style: TextStyle(fontSize: isSelected ? 22 : 18),
                    ),
                    if (isSelected)
                      const Icon(Icons.check_circle,
                          color: Colors.white, size: 12),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: AppThemes.all.map((theme) {
            final isSelected = current.id == theme.id;
            return SizedBox(
              width: 70,
              child: Center(
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: GoogleFonts.inter(
                    fontSize: isSelected ? 11 : 10,
                    color: isSelected ? current.primaryLight : current.textTertiary,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                  child: Text(theme.name),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCard(AppThemeColors t) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.border),
        boxShadow: [
          BoxShadow(
            color: t.primary.withValues(alpha: 0.05),
            blurRadius: 24,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTabBar(t),
          const SizedBox(height: 24),
          _buildGoogleButton(t),
          const SizedBox(height: 20),
          _buildDivider(t),
          const SizedBox(height: 20),
          _buildEmailField(t),
          const SizedBox(height: 12),
          _buildPasswordField(t),
          const SizedBox(height: 20),
          _buildSubmitButton(t),
          if (_error != null) ...[
            const SizedBox(height: 14),
            _buildError(t),
          ],
        ],
      ),
    );
  }

  Widget _buildTabBar(AppThemeColors t) {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: t.surface2,
        borderRadius: BorderRadius.circular(10),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          gradient: LinearGradient(
            colors: [t.primary.withValues(alpha: 0.3), t.primary.withValues(alpha: 0.1)],
          ),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: t.primary.withValues(alpha: 0.4)),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: t.textPrimary,
        unselectedLabelColor: t.textSecondary,
        labelStyle:
            GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
        dividerColor: Colors.transparent,
        tabs: const [Tab(text: 'Sign In'), Tab(text: 'Register')],
      ),
    );
  }

  Widget _buildGoogleButton(AppThemeColors t) {
    return SizedBox(
      height: 50,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: t.surface2,
          side: BorderSide(color: t.border),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: _loading ? null : _googleSignIn,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(
                  color: Colors.white, shape: BoxShape.circle),
              child: const Center(
                child: Text(
                  'G',
                  style: TextStyle(
                    color: Color(0xFF4285F4),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    height: 1.0,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Continue with Google',
              style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: t.textPrimary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider(AppThemeColors t) {
    return Row(
      children: [
        Expanded(
            child: Divider(color: t.border, height: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text('or',
              style: GoogleFonts.inter(
                  fontSize: 12, color: t.textTertiary)),
        ),
        Expanded(child: Divider(color: t.border, height: 1)),
      ],
    );
  }

  Widget _buildEmailField(AppThemeColors t) {
    return TextField(
      controller: _emailCtrl,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      style: GoogleFonts.inter(color: t.textPrimary, fontSize: 14),
      decoration: _dec(t, 'Email address', Icons.email_outlined),
    );
  }

  Widget _buildPasswordField(AppThemeColors t) {
    return TextField(
      controller: _passCtrl,
      obscureText: _obscure,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _emailAction(),
      style: GoogleFonts.inter(color: t.textPrimary, fontSize: 14),
      decoration: _dec(
        t,
        'Password',
        Icons.lock_outlined,
        suffix: IconButton(
          icon: Icon(
            _obscure
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: t.textTertiary,
            size: 18,
          ),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }

  InputDecoration _dec(AppThemeColors t, String hint, IconData icon,
      {Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(color: t.textTertiary, fontSize: 14),
      prefixIcon: Icon(icon, color: t.textTertiary, size: 18),
      suffixIcon: suffix,
      filled: true,
      fillColor: t.surface2,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: t.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: t.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: t.primary, width: 1.5),
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  Widget _buildSubmitButton(AppThemeColors t) {
    final isSignIn = _tabController.index == 0;
    return SizedBox(
      height: 50,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: t.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        onPressed: _loading ? null : _emailAction,
        child: _loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2),
              )
            : Text(
                isSignIn ? 'Sign In' : 'Create Account',
                style: GoogleFonts.inter(
                    fontSize: 14, fontWeight: FontWeight.w600),
              ),
      ),
    );
  }

  Widget _buildError(AppThemeColors t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF3C1010),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF8B1A1A)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline,
              color: Color(0xFFEA4335), size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _error!,
              style: GoogleFonts.inter(
                  color: const Color(0xFFEA4335), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlitterIcon extends StatefulWidget {
  final List<Color> colors;
  const _GlitterIcon({required this.colors});

  @override
  State<_GlitterIcon> createState() => _GlitterIconState();
}

class _GlitterIconState extends State<_GlitterIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => CustomPaint(
        painter: _SparkPainter(_ctrl.value, widget.colors),
        child: const Icon(Icons.auto_awesome, color: Colors.white, size: 30),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  final double t;
  final List<Color> colors;
  _SparkPainter(this.t, this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final sparks = [
      Offset(size.width * 0.15, size.height * 0.2),
      Offset(size.width * 0.85, size.height * 0.3),
      Offset(size.width * 0.1, size.height * 0.75),
      Offset(size.width * 0.9, size.height * 0.8),
      Offset(size.width * 0.5, size.height * 0.05),
    ];
    for (int i = 0; i < sparks.length; i++) {
      final phase = (t + i * 0.2) % 1.0;
      final opacity = (0.5 + 0.5 * (phase < 0.5 ? phase * 2 : (1 - phase) * 2)).clamp(0.0, 1.0);
      final radius = 2.0 + phase * 2.0;
      paint.color = colors[i % colors.length].withValues(alpha: opacity);
      canvas.drawCircle(sparks[i], radius, paint);
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.t != t;
}
