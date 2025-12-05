import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/preferences_service.dart';
import 'login_page.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingContent> _pages = [
    OnboardingContent(
      title: 'Scan Your Receipts',
      description:
      'Simply snap a photo or upload receipt images from your gallery in seconds.',
      icon: Icons.camera_alt_rounded,
      color: const Color(0xFF6A5AE0),
    ),
    OnboardingContent(
      title: 'Auto Extract Data',
      description:
      'Our AI reads your receipts and auto-fills merchant, date, amount, and category.',
      icon: Icons.auto_awesome_rounded,
      color: const Color(0xFF47C5AE),
    ),
    OnboardingContent(
      title: 'Track Your Spending',
      description:
      'Visual insights, trends, and analytics to keep your spending under control.',
      icon: Icons.analytics_rounded,
      color: const Color(0xFFFFC857),
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final backgroundGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const [
        Color(0xFF050816),
        Color(0xFF0F172A),
        Color(0xFF020617),
      ]
          : const [
        Color(0xFFF6F7FB),
        Color(0xFFE8F0FF),
        Color(0xFFFDFCFB),
      ],
    );

    final textColor =
    isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328);
    final mutedColor =
    isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
    final accentColor =
    isDark ? const Color(0xFF3D8BFF) : const Color(0xFF6A5AE0);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(gradient: backgroundGradient),
        child: Stack(
          children: [
            // Decorative blurred circles (glow orbs)
            Positioned(
              top: -60,
              left: -30,
              child: _GlowCircle(
                size: 180,
                color: isDark
                    ? const Color(0xFF3D8BFF).withOpacity(0.3)
                    : const Color(0xFF6A5AE0).withOpacity(0.2),
              ),
            ),
            Positioned(
              bottom: -50,
              right: -40,
              child: _GlowCircle(
                size: 200,
                color: isDark
                    ? const Color(0xFF22C55E).withOpacity(0.25)
                    : const Color(0xFF47C5AE).withOpacity(0.18),
              ),
            ),
            Positioned(
              top: 140,
              right: -20,
              child: _GlowCircle(
                size: 120,
                color: isDark
                    ? const Color(0xFFF97316).withOpacity(0.25)
                    : const Color(0xFFFFC857).withOpacity(0.2),
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                  // Top bar with app “logo”/title + Skip
                  Padding(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Row(
                      children: [
                        // App mini-logo/title
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: isDark
                                ? Colors.white.withOpacity(0.04)
                                : Colors.white.withOpacity(0.8),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withOpacity(0.08)
                                  : Colors.black.withOpacity(0.04),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: [
                                      accentColor,
                                      const Color(0xFF47C5AE),
                                    ],
                                  ),
                                ),
                                child: const Icon(
                                  Icons.receipt_long_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Receipt Extractor',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: textColor.withOpacity(0.9),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: _completeOnboarding,
                          child: Text(
                            'Skip',
                            style: TextStyle(
                              color: mutedColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Headline & subheadline
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Smarter receipts.\nCleaner finances.',
                          style: TextStyle(
                            fontSize: 28,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Let AI handle the boring stuff so you can focus on what really matters.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: mutedColor,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Main card with PageView
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              color: isDark
                                  ? const Color(0xFF020617).withOpacity(0.7)
                                  : Colors.white.withOpacity(0.9),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withOpacity(0.07)
                                    : Colors.black.withOpacity(0.04),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(
                                      isDark ? 0.45 : 0.10),
                                  blurRadius: 26,
                                  offset: const Offset(0, 18),
                                  spreadRadius: -8,
                                )
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 16,
                              ),
                              child: Column(
                                children: [
                                  const SizedBox(height: 8),
                                  Expanded(
                                    child: PageView.builder(
                                      controller: _pageController,
                                      onPageChanged: (index) {
                                        setState(() {
                                          _currentPage = index;
                                        });
                                      },
                                      itemCount: _pages.length,
                                      itemBuilder: (context, index) {
                                        final content = _pages[index];
                                        final isActive =
                                            index == _currentPage;
                                        return _buildPage(
                                          content,
                                          isActive: isActive,
                                        );
                                      },
                                    ),
                                  ),

                                  const SizedBox(height: 8),

                                  // Page indicators + progress label
                                  Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                        MainAxisAlignment.center,
                                        children: List.generate(
                                          _pages.length,
                                              (index) {
                                            final isActive =
                                                index == _currentPage;
                                            return AnimatedContainer(
                                              duration: const Duration(
                                                  milliseconds: 260),
                                              curve: Curves.easeOut,
                                              margin:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 4),
                                              height: 8,
                                              width: isActive ? 26 : 8,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                BorderRadius.circular(999),
                                                gradient: isActive
                                                    ? LinearGradient(
                                                  colors: [
                                                    accentColor,
                                                    const Color(
                                                        0xFF47C5AE)
                                                        .withOpacity(0.9),
                                                  ],
                                                )
                                                    : null,
                                                color: isActive
                                                    ? null
                                                    : (isDark
                                                    ? Colors.white
                                                    .withOpacity(0.18)
                                                    : Colors
                                                    .grey.shade300),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        '${_currentPage + 1} of ${_pages.length}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          letterSpacing: 0.6,
                                          color: mutedColor,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 18),

                                  // Next / Get Started button
                                  SizedBox(
                                    width: double.infinity,
                                    height: 56,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        elevation: 0,
                                        padding: EdgeInsets.zero,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(18),
                                        ),
                                        backgroundColor: Colors.transparent,
                                      ),
                                      onPressed: () {
                                        if (_currentPage <
                                            _pages.length - 1) {
                                          _pageController.nextPage(
                                            duration: const Duration(
                                                milliseconds: 330),
                                            curve: Curves.easeInOutCubic,
                                          );
                                        } else {
                                          _completeOnboarding();
                                        }
                                      },
                                      child: Ink(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                          BorderRadius.circular(18),
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              accentColor,
                                              const Color(0xFF47C5AE),
                                            ],
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            _currentPage < _pages.length - 1
                                                ? 'Next'
                                                : 'Get Started',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage(
      OnboardingContent content, {
        required bool isActive,
      }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor =
    isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328);
    final mutedColor =
    isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: SingleChildScrollView(
        key: ValueKey<String>(content.title),
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 12),
            // Icon circle
            AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              width: isActive ? 180 : 160,
              height: isActive ? 180 : 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    content.color.withOpacity(isDark ? 0.3 : 0.22),
                    content.color.withOpacity(isDark ? 0.05 : 0.06),
                  ],
                ),
              ),
              child: Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDark
                        ? const Color(0xFF020617)
                        : Colors.white.withOpacity(0.95),
                    boxShadow: [
                      BoxShadow(
                        color: content.color.withOpacity(0.35),
                        blurRadius: 26,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Icon(
                    content.icon,
                    size: 44,
                    color: content.color,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              content.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                height: 1.3,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
                color: textColor,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              content.description,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                height: 1.6,
                color: mutedColor,
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _completeOnboarding() async {
    final prefs = await PreferencesService.getInstance();
    prefs.isFirstLaunch = false;
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    }
  }
}

class OnboardingContent {
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  OnboardingContent({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });
}

class _GlowCircle extends StatelessWidget {
  final double size;
  final Color color;

  const _GlowCircle({
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color,
              color.withOpacity(0.0),
            ],
          ),
        ),
      ),
    );
  }
}
