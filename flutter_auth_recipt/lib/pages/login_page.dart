import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../main.dart';
import 'signup_page.dart';

// ===== Shared palette (same as Signup) =====
const kLightBg1 = Color(0xFFFDFCFB);
const kLightBg2 = Color(0xFFF5FBFF);
const kMint     = Color(0xFF47C5AE);
const kLavender = Color(0xFF9C8CF5);
const kPeach    = Color(0xFFFFC6A5);
const kInk      = Color(0xFF2F2F38);
const kInkSoft  = Color(0xFF4A4A55);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with SingleTickerProviderStateMixin {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  final _emailFocus = FocusNode();
  final _passFocus = FocusNode();

  bool isLoading = false;
  bool _obscurePassword = true;

  late final AnimationController _bgCtrl;
  late final Animation<double> _bgAnim;

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 10))
      ..repeat(reverse: true);
    _bgAnim = CurvedAnimation(parent: _bgCtrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    emailController.dispose();
    passwordController.dispose();
    _emailFocus.dispose();
    _passFocus.dispose();
    super.dispose();
  }

  LinearGradient get _brandGrad => const LinearGradient(
    colors: [kLavender, kMint],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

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

  Future<void> signIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );
      if (!mounted) return;
      HapticFeedback.lightImpact();
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomePage()));
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text(e.message ?? 'Login failed')),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> signInWithGoogle() async {
    setState(() => isLoading = true);
    try {
      final googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
      final currentUser = await googleSignIn.signInSilently();
      if (currentUser != null) {
        await googleSignIn.signOut(); // force account chooser
      }
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        setState(() => isLoading = false);
        return;
      }
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
      if (!mounted) return;
      HapticFeedback.lightImpact();
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomePage()));
    } on PlatformException catch (e) {
      final message = e.code == 'sign_in_failed'
          ? 'Google Sign-In is not configured correctly. Check:\n1) SHA-1 in Firebase Console\n2) Google provider enabled\n3) google-services.json added'
          : (e.message ?? 'Google sign-in failed');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Google sign-in failed'), behavior: SnackBarBehavior.floating),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('An unexpected error occurred. Please try again.'), behavior: SnackBarBehavior.floating),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => _FrostDialog(
        title: 'Reset Password',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter your email address and we\'ll send you a password reset link.',
              style: TextStyle(fontSize: 14.5, color: kInkSoft),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        onConfirm: () async {
          final email = ctrl.text.trim();
          if (email.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Please enter your email')),
            );
            return;
          }
          try {
            await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
            if (!mounted) return;
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: const [
                    Icon(Icons.check_circle, color: Colors.white),
                    SizedBox(width: 12),
                    Expanded(child: Text('Password reset email sent!')),
                  ],
                ),
                backgroundColor: Colors.green,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );
          } on FirebaseAuthException catch (e) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.white),
                    const SizedBox(width: 12),
                    Expanded(child: Text(e.message ?? 'Failed to send reset email')),
                  ],
                ),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;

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

          // Pastel glow blobs
          Positioned(
            left: -60,
            top: -40,
            child: _GlowBlob(size: 200, color: kLavender.withOpacity(.10), blur: 60, spread: 30),
          ),
          Positioned(
            right: -50,
            bottom: -50,
            child: _GlowBlob(size: 220, color: kMint.withOpacity(.10), blur: 60, spread: 30),
          ),
          Positioned(
            right: 40,
            top: 80,
            child: _GlowBlob(size: 110, color: kPeach.withOpacity(.12), blur: 40, spread: 20),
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
                      if (isWide)
                        Expanded(
                          child: _HeroPanel(
                            brandGrad: _brandGrad,
                            title: "Welcome back!",
                            subtitle:
                            "Pick up where you left off — secure login with a clean, distraction-free design.",
                          ),
                        ),
                      Expanded(
                        child: _SurfaceCard(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
                            child: Form(
                              key: _formKey,
                              child: _buildFormContent(),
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
                              child: _buildFormContent(),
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

  Widget _buildFormContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Logo + title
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
              'Sign in',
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
            'Use your email & password',
            style: const TextStyle(fontSize: 14.5).copyWith(color: kInkSoft.withOpacity(.80)),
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
              decoration: _inputDecoration(label: 'Email', icon: Icons.email_outlined),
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
              textInputAction: TextInputAction.done,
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
                    color: kLavender.withOpacity(.85),
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (v) => (v ?? '').isEmpty ? 'Password is required' : null,
              onFieldSubmitted: (_) => signIn(),
            ),
          ),
        ),

        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _showForgotPasswordDialog,
            child: const Text('Forgot Password?', style: TextStyle(color: kLavender)),
          ),
        ),

        const SizedBox(height: 10),

        // Sign in CTA (gradient)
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
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: isLoading ? null : signIn,
              child: isLoading
                  ? const SizedBox(
                height: 24, width: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
              )
                  : const Text('Sign In', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Divider
        Row(
          children: [
            Expanded(child: Container(height: 1, color: const Color(0xFFE7E7F0))),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('OR', style: TextStyle(color: kInkSoft, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
            ),
            Expanded(child: Container(height: 1, color: const Color(0xFFE7E7F0))),
          ],
        ),

        const SizedBox(height: 16),

        // Google button (outlined, white surface)
        SizedBox(
          height: 54,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFFE9E9F2)),
              backgroundColor: Colors.white,
              foregroundColor: kInk,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: isLoading ? null : signInWithGoogle,
            icon: const Icon(Icons.g_mobiledata, size: 28),
            label: const Text('Sign in with Google', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),

        const SizedBox(height: 18),
        const Opacity(
          opacity: .9,
          child: Text(
            'By continuing you agree to our Terms & Privacy Policy.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: kInkSoft),
          ),
        ),

        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Don't have an account? ", style: TextStyle(color: kInkSoft)),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignupPage())),
              child: const Text(
                'Sign Up',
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
    );
  }
}

// ===== Helper widgets (same style as Signup) =====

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
              BoxShadow(color: Color(0x1A2F2F38), blurRadius: 28, offset: Offset(0, 16)),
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
  const _GlowBlob({required this.size, required this.color, this.blur = 50, this.spread = 30});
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

class _FrostDialog extends StatelessWidget {
  final String title;
  final Widget child;
  final VoidCallback onConfirm;
  const _FrostDialog({required this.title, required this.child, required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            decoration: BoxDecoration(color: Colors.white.withOpacity(.92), borderRadius: BorderRadius.circular(18)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kInk)),
                const SizedBox(height: 12),
                child,
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: kInkSoft))),
                    const SizedBox(width: 8),
                    FilledButton(onPressed: onConfirm, child: const Text('Send Reset Link')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Left hero panel (wide screens)
class _HeroPanel extends StatelessWidget {
  final Gradient brandGrad;
  final String title;
  final String subtitle;
  const _HeroPanel({required this.brandGrad, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 20, bottom: 20),
      child: Container(
        height: 520,
        decoration: BoxDecoration(
          gradient: brandGrad,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Color(0x1A2F2F38), blurRadius: 28, offset: Offset(0, 16))],
        ),
        child: Stack(
          children: [
            Positioned(top: -20, right: -10, child: _GlowBlob(size: 140, color: Colors.white.withOpacity(.18), blur: 60, spread: 20)),
            Positioned(bottom: -30, left: -20, child: _GlowBlob(size: 160, color: Colors.white.withOpacity(.14), blur: 60, spread: 22)),
            Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 30),
                  const SizedBox(height: 18),
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 28, height: 1.2, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(.95), fontSize: 14.5)),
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
                        Text('Secure by Firebase', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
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
