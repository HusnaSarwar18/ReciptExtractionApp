import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../main.dart'; // HomePage

// ===== Palette (file-level so all widgets can use them) =====
const kLightBg1 = Color(0xFFFDFCFB);
const kLightBg2 = Color(0xFFF5FBFF);
const kMint     = Color(0xFF47C5AE);
const kLavender = Color(0xFF9C8CF5);
const kPeach    = Color(0xFFFFC6A5);
const kInk      = Color(0xFF2F2F38);
const kInkSoft  = Color(0xFF4A4A55);

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});
  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  final _emailFocus = FocusNode();
  final _passFocus = FocusNode();
  final _confirmFocus = FocusNode();

  bool isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  late final AnimationController _bgCtrl;
  late final Animation<double> _bgAnim;

  double _pwdStrength = 0.0;
  String _pwdHint = '';

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 10))
      ..repeat(reverse: true);
    _bgAnim = CurvedAnimation(parent: _bgCtrl, curve: Curves.easeInOut);
    passwordController.addListener(_recalcStrength);
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    _emailFocus.dispose();
    _passFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  LinearGradient get _brandGrad => const LinearGradient(
    colors: [kLavender, kMint],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  void _recalcStrength() {
    final p = passwordController.text;
    double score = 0;
    if (p.length >= 8) score += .25;
    if (RegExp(r'[A-Z]').hasMatch(p)) score += .25;
    if (RegExp(r'[0-9]').hasMatch(p)) score += .25;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-]').hasMatch(p)) score += .25;

    String hint;
    if (score < .25) {
      hint = 'Too weak — add length, numbers, symbols';
    } else if (score < .5) {
      hint = 'Weak — add uppercase & symbols';
    } else if (score < .75) {
      hint = 'Good — add one more variation';
    } else {
      hint = 'Strong password ✅';
    }
    setState(() {
      _pwdStrength = score.clamp(0.0, 1.0);
      _pwdHint = hint;
    });
  }

  Future<void> signUp() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => isLoading = true);
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomePage()),
        );
      }
    } on FirebaseAuthException catch (e) {
      final msg = e.message ?? 'Signup failed';
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isWide = media.size.width >= 900;

    return Scaffold(
      body: Stack(
        children: [
          // Light animated background
          AnimatedBuilder(
            animation: _bgAnim,
            builder: (_, __) {
              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color.lerp(kLightBg1, Colors.white, _bgAnim.value)!,
                      Color.lerp(kLightBg2, const Color(0xFFF7FFF9), 1 - _bgAnim.value)!,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              );
            },
          ),

          // Subtle blobs
          Positioned(
            left: -60,
            top: -40,
            child: _GlowBlob(
              size: 200,
              color: kLavender.withOpacity(.10),
              blur: 60,
              spread: 30,
            ),
          ),
          Positioned(
            right: -50,
            bottom: -50,
            child: _GlowBlob(
              size: 220,
              color: kMint.withOpacity(.10),
              blur: 60,
              spread: 30,
            ),
          ),
          Positioned(
            right: 40,
            top: 80,
            child: _GlowBlob(
              size: 110,
              color: kPeach.withOpacity(.12),
              blur: 40,
              spread: 20,
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: MediaQuery.of(context).size.width < 600 ? 16 : 24,
                  vertical: 20,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isWide ? 840 : 560,
                    minHeight: MediaQuery.of(context).size.height - MediaQuery.of(context).padding.top - MediaQuery.of(context).padding.bottom - 40,
                  ),
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _HeroPanel(
                                brandGrad: _brandGrad,
                                title: "Join in, stay organized.",
                                subtitle:
                                "Create your account in seconds. Clean design, strong security, zero hassle.",
                              ),
                            ),
                            Expanded(
                              child: _SurfaceCard(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
                                  child: Form(
                                    key: _formKey,
                                    child: SingleChildScrollView(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          // Logo + headline
                                          Align(
                                            alignment: Alignment.center,
                                            child: Container(
                                              width: 84,
                                              height: 84,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                gradient: _brandGrad,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: kLavender.withOpacity(.22),
                                                    blurRadius: 18,
                                                    offset: const Offset(0, 8),
                                                  ),
                                                ],
                                              ),
                                              child: const Icon(Icons.receipt_long, color: Colors.white, size: 40),
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          Align(
                                            alignment: Alignment.center,
                                            child: ShaderMask(
                                              shaderCallback: (rect) =>
                                                  _brandGrad.createShader(Rect.fromLTWH(0, 0, rect.width, rect.height)),
                                              child: const Text(
                                                'Create Account',
                                                style: TextStyle(
                                                  fontSize: 30,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white, // masked
                                                  letterSpacing: .2,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Align(
                                            alignment: Alignment.center,
                                            child: Text(
                                              'Sign up to get started',
                                              style: const TextStyle(fontSize: 14.5).copyWith(
                                                color: kInkSoft.withOpacity(.75),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 26),

                                          // Email
                                          _FieldShell(
                                            focused: _emailFocus.hasFocus,
                                            child: Focus(
                                              onFocusChange: (_) => setState(() {}),
                                              child: TextFormField(
                                                controller: emailController,
                                                focusNode: _emailFocus,
                                                keyboardType: TextInputType.emailAddress,
                                                textInputAction: TextInputAction.next,
                                                style: const TextStyle(fontSize: 16, color: kInk),
                                                cursorColor: kLavender,
                                                decoration: _inputDecoration(
                                                  label: 'Email',
                                                  icon: Icons.email_outlined,
                                                ),
                                                validator: (v) {
                                                  final val = (v ?? '').trim();
                                                  if (val.isEmpty) return 'Email is required';
                                                  final ok = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(val);
                                                  if (!ok) return 'Enter a valid email';
                                                  return null;
                                                },
                                                onFieldSubmitted: (_) => _passFocus.requestFocus(),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 14),

                                          // Password
                                          _FieldShell(
                                            focused: _passFocus.hasFocus,
                                            child: Focus(
                                              onFocusChange: (_) => setState(() {}),
                                              child: TextFormField(
                                                controller: passwordController,
                                                focusNode: _passFocus,
                                                obscureText: _obscurePassword,
                                                textInputAction: TextInputAction.next,
                                                style: const TextStyle(fontSize: 16, color: kInk),
                                                cursorColor: kLavender,
                                                decoration: _inputDecoration(
                                                  label: 'Password',
                                                  icon: Icons.lock_outline,
                                                  suffix: IconButton(
                                                    splashRadius: 22,
                                                    icon: Icon(
                                                      _obscurePassword
                                                          ? Icons.visibility_outlined
                                                          : Icons.visibility_off_outlined,
                                                      color: kLavender.withOpacity(.8),
                                                    ),
                                                    onPressed: () =>
                                                        setState(() => _obscurePassword = !_obscurePassword),
                                                  ),
                                                ),
                                                validator: (v) {
                                                  final val = v ?? '';
                                                  if (val.length < 8) return 'Use at least 8 characters';
                                                  return null;
                                                },
                                                onFieldSubmitted: (_) => _confirmFocus.requestFocus(),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 8),

                                          // Strength
                                          _StrengthBar(strength: _pwdStrength, hint: _pwdHint),

                                          const SizedBox(height: 14),

                                          // Confirm Password
                                          _FieldShell(
                                            focused: _confirmFocus.hasFocus,
                                            child: Focus(
                                              onFocusChange: (_) => setState(() {}),
                                              child: TextFormField(
                                                controller: confirmController,
                                                focusNode: _confirmFocus,
                                                obscureText: _obscureConfirmPassword,
                                                textInputAction: TextInputAction.done,
                                                style: const TextStyle(fontSize: 16, color: kInk),
                                                cursorColor: kLavender,
                                                decoration: _inputDecoration(
                                                  label: 'Confirm Password',
                                                  icon: Icons.verified_user_outlined,
                                                  suffix: IconButton(
                                                    splashRadius: 22,
                                                    icon: Icon(
                                                      _obscureConfirmPassword
                                                          ? Icons.visibility_outlined
                                                          : Icons.visibility_off_outlined,
                                                      color: kLavender.withOpacity(.8),
                                                    ),
                                                    onPressed: () => setState(
                                                          () => _obscureConfirmPassword = !_obscureConfirmPassword,
                                                    ),
                                                  ),
                                                ),
                                                validator: (v) {
                                                  if (v != passwordController.text) return 'Passwords do not match';
                                                  return null;
                                                },
                                                onFieldSubmitted: (_) => signUp(),
                                              ),
                                            ),
                                          ),

                                          const SizedBox(height: 22),

                                          // CTA
                                          SizedBox(
                                            height: 54,
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: _brandGrad,
                                                borderRadius: BorderRadius.circular(14),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: kMint.withOpacity(.25),
                                                    blurRadius: 20,
                                                    offset: const Offset(0, 10),
                                                  ),
                                                ],
                                              ),
                                              child: ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  elevation: 0,
                                                  backgroundColor: Colors.transparent,
                                                  foregroundColor: Colors.white,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(14),
                                                  ),
                                                ),
                                                onPressed: isLoading ? null : signUp,
                                                child: isLoading
                                                    ? const SizedBox(
                                                  width: 24,
                                                  height: 24,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2.5,
                                                    color: Colors.white,
                                                  ),
                                                )
                                                    : const Text(
                                                  'Create Account',
                                                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                                                ),
                                              ),
                                            ),
                                          ),

                                          const SizedBox(height: 14),
                                          Opacity(
                                            opacity: .9,
                                            child: Text(
                                              'By continuing you agree to our Terms & Privacy Policy.',
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(fontSize: 12.5, color: kInkSoft),
                                            ),
                                          ),

                                          const SizedBox(height: 18),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              const Text('Already have an account? ',
                                                  style: TextStyle(color: kInkSoft)),
                                              GestureDetector(
                                                onTap: () => Navigator.pop(context),
                                                child: const Text(
                                                  'Sign In',
                                                  style: TextStyle(
                                                    color: kLavender,
                                                    fontWeight: FontWeight.w700,
                                                    decoration: TextDecoration.underline,
                                                    // decorationColor is non-const when using opacity, keep simple:
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : _SurfaceCard(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
                            child: Form(
                              key: _formKey,
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Logo + headline
                                    Align(
                                      alignment: Alignment.center,
                                      child: Container(
                                        width: 84,
                                        height: 84,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: _brandGrad,
                                          boxShadow: [
                                            BoxShadow(
                                              color: kLavender.withOpacity(.22),
                                              blurRadius: 18,
                                              offset: const Offset(0, 8),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(Icons.receipt_long, color: Colors.white, size: 40),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Align(
                                      alignment: Alignment.center,
                                      child: ShaderMask(
                                        shaderCallback: (rect) =>
                                            _brandGrad.createShader(Rect.fromLTWH(0, 0, rect.width, rect.height)),
                                        child: const Text(
                                          'Create Account',
                                          style: TextStyle(
                                            fontSize: 30,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                            letterSpacing: .2,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Align(
                                      alignment: Alignment.center,
                                      child: Text(
                                        'Sign up to get started',
                                        style: const TextStyle(fontSize: 14.5).copyWith(
                                          color: kInkSoft.withOpacity(.75),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 26),
                                    // Email
                                    _FieldShell(
                                      focused: _emailFocus.hasFocus,
                                      child: Focus(
                                        onFocusChange: (_) => setState(() {}),
                                        child: TextFormField(
                                          controller: emailController,
                                          focusNode: _emailFocus,
                                          keyboardType: TextInputType.emailAddress,
                                          textInputAction: TextInputAction.next,
                                          style: const TextStyle(fontSize: 16, color: kInk),
                                          cursorColor: kLavender,
                                          decoration: _inputDecoration(
                                            label: 'Email',
                                            icon: Icons.email_outlined,
                                          ),
                                          validator: (v) {
                                            final val = (v ?? '').trim();
                                            if (val.isEmpty) return 'Email is required';
                                            final ok = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(val);
                                            if (!ok) return 'Enter a valid email';
                                            return null;
                                          },
                                          onFieldSubmitted: (_) => _passFocus.requestFocus(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    // Password
                                    _FieldShell(
                                      focused: _passFocus.hasFocus,
                                      child: Focus(
                                        onFocusChange: (_) => setState(() {}),
                                        child: TextFormField(
                                          controller: passwordController,
                                          focusNode: _passFocus,
                                          obscureText: _obscurePassword,
                                          textInputAction: TextInputAction.next,
                                          style: const TextStyle(fontSize: 16, color: kInk),
                                          cursorColor: kLavender,
                                          decoration: _inputDecoration(
                                            label: 'Password',
                                            icon: Icons.lock_outline,
                                            suffix: IconButton(
                                              splashRadius: 22,
                                              icon: Icon(
                                                _obscurePassword
                                                    ? Icons.visibility_outlined
                                                    : Icons.visibility_off_outlined,
                                                color: kLavender.withOpacity(.8),
                                              ),
                                              onPressed: () =>
                                                  setState(() => _obscurePassword = !_obscurePassword),
                                            ),
                                          ),
                                          validator: (v) {
                                            final val = v ?? '';
                                            if (val.length < 8) return 'Use at least 8 characters';
                                            return null;
                                          },
                                          onFieldSubmitted: (_) => _confirmFocus.requestFocus(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    // Strength
                                    _StrengthBar(strength: _pwdStrength, hint: _pwdHint),
                                    const SizedBox(height: 14),
                                    // Confirm Password
                                    _FieldShell(
                                      focused: _confirmFocus.hasFocus,
                                      child: Focus(
                                        onFocusChange: (_) => setState(() {}),
                                        child: TextFormField(
                                          controller: confirmController,
                                          focusNode: _confirmFocus,
                                          obscureText: _obscureConfirmPassword,
                                          textInputAction: TextInputAction.done,
                                          style: const TextStyle(fontSize: 16, color: kInk),
                                          cursorColor: kLavender,
                                          decoration: _inputDecoration(
                                            label: 'Confirm Password',
                                            icon: Icons.verified_user_outlined,
                                            suffix: IconButton(
                                              splashRadius: 22,
                                              icon: Icon(
                                                _obscureConfirmPassword
                                                    ? Icons.visibility_outlined
                                                    : Icons.visibility_off_outlined,
                                                color: kLavender.withOpacity(.8),
                                              ),
                                              onPressed: () => setState(
                                                    () => _obscureConfirmPassword = !_obscureConfirmPassword,
                                              ),
                                            ),
                                          ),
                                          validator: (v) {
                                            if (v != passwordController.text) return 'Passwords do not match';
                                            return null;
                                          },
                                          onFieldSubmitted: (_) => signUp(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 22),
                                    // CTA
                                    SizedBox(
                                      height: 54,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: _brandGrad,
                                          borderRadius: BorderRadius.circular(14),
                                          boxShadow: [
                                            BoxShadow(
                                              color: kMint.withOpacity(.25),
                                              blurRadius: 20,
                                              offset: const Offset(0, 10),
                                            ),
                                          ],
                                        ),
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            elevation: 0,
                                            backgroundColor: Colors.transparent,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(14),
                                            ),
                                          ),
                                          onPressed: isLoading ? null : signUp,
                                          child: isLoading
                                              ? const SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.5,
                                              color: Colors.white,
                                            ),
                                          )
                                              : const Text(
                                            'Create Account',
                                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Opacity(
                                      opacity: .9,
                                      child: Text(
                                        'By continuing you agree to our Terms & Privacy Policy.',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 12.5, color: kInkSoft),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Text('Already have an account? ',
                                            style: TextStyle(color: kInkSoft)),
                                        GestureDetector(
                                          onTap: () => Navigator.pop(context),
                                          child: const Text(
                                            'Sign In',
                                            style: TextStyle(
                                              color: kLavender,
                                              fontWeight: FontWeight.w700,
                                              decoration: TextDecoration.underline,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: kInkSoft),
      floatingLabelStyle: const TextStyle(
        color: kInk,
        fontWeight: FontWeight.w600,
      ),
      prefixIcon: Icon(icon, color: kLavender),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE9E9F2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kLavender, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }
}

// ===== Helper widgets =====
class _SurfaceCard extends StatelessWidget {
  final Widget child;
  const _SurfaceCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(.90),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF0F1F6)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A2F2F38),
                blurRadius: 28,
                offset: Offset(0, 16),
              )
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  final double size;
  final Color color;
  final double blur;
  final double spread;
  const _GlowBlob({
    required this.size,
    required this.color,
    this.blur = 50,
    this.spread = 30,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: [BoxShadow(color: color, blurRadius: blur, spreadRadius: spread)],
        ),
      ),
    );
  }
}

class _FieldShell extends StatelessWidget {
  final Widget child;
  final bool focused;
  const _FieldShell({required this.child, this.focused = false});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: (focused ? kLavender : Colors.black12).withOpacity(focused ? .18 : .06),
            blurRadius: focused ? 16 : 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _StrengthBar extends StatelessWidget {
  final double strength; // 0..1
  final String hint;
  const _StrengthBar({required this.strength, required this.hint});

  Color _barColor(double v) {
    if (v < .25) return Colors.red.shade400;
    if (v < .5) return Colors.orange.shade500;
    if (v < .75) return Colors.amber.shade600;
    return Colors.green.shade600;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: strength,
            minHeight: 8,
            color: _barColor(strength),
            backgroundColor: const Color(0xFFEAEAF2),
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            hint,
            style: const TextStyle(fontSize: 12.5, color: kInkSoft),
          ),
        ),
      ],
    );
  }
}

class _HeroPanel extends StatelessWidget {
  final Gradient brandGrad;
  final String title;
  final String subtitle;
  const _HeroPanel({
    required this.brandGrad,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 20, bottom: 20),
      child: Container(
        height: 520,
        decoration: BoxDecoration(
          gradient: brandGrad,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(color: Color(0x1A2F2F38), blurRadius: 28, offset: Offset(0, 16)),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: -20,
              right: -10,
              child: _GlowBlob(size: 140, color: Colors.white.withOpacity(.18), blur: 60, spread: 20),
            ),
            Positioned(
              bottom: -30,
              left: -20,
              child: _GlowBlob(size: 160, color: Colors.white.withOpacity(.14), blur: 60, spread: 22),
            ),
            Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 30),
                  const SizedBox(height: 18),
                  const Text(
                    "Join in, stay organized.",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Create your account in seconds. Clean design, strong security, zero hassle.",
                    style: TextStyle(
                      color: Colors.white.withOpacity(.95),
                      fontSize: 14.5,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(.28)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.lock_rounded, color: Colors.white, size: 18),
                        SizedBox(width: 8),
                        Text('Your data is encrypted',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
