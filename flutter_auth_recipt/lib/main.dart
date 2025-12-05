import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'pages/login_page.dart';
import 'pages/receipt_page.dart';
import 'pages/saved_receipts_page.dart';
import 'pages/settings_page.dart';
import 'pages/onboarding_page.dart';
import 'pages/insights_page.dart';

import 'services/preferences_service.dart';
import 'services/receipt_database_service.dart';
import 'services/currency_service.dart';
import 'services/receipt_service.dart';

import 'models/saved_receipt_model.dart';
import 'widgets/currency_selection_dialog.dart';

/// -------------------- Brand --------------------
class Brand {
  // Soft pastels (for LIGHT mode)
  static const lilac    = Color(0xFFEAE6FF);
  static const babyBlue = Color(0xFFE6F2FF);
  static const mint     = Color(0xFFE6FFF8);
  static const rose     = Color(0xFFFFEAE9);
  static const peach    = Color(0xFFFFF1E6);
  static const sand     = Color(0xFFF5F6FA);

  // Accents
  static const purple = Color(0xFF6A5AE0);
  static const blue   = Color(0xFF3D8BFF);
  static const teal   = Color(0xFF14B8A6);
  static const coral  = Color(0xFFFF7A6E);

  // App backgrounds
  static const lightBg = Color(0xFFF6F7FB);
  static const darkBg  = Color(0xFF0F1114);

  // LIGHT gradients
  static LinearGradient auroraSoft() => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [lilac, babyBlue, mint],
  );
  static LinearGradient sunsetSoft() => const LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [rose, peach, lilac],
  );
  static LinearGradient mintSoft() => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [mint, babyBlue],
  );

  // DARK gradients (moody, high-contrast)
  static LinearGradient auroraDark() => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF263042), Color(0xFF1F2731), Color(0xFF16352F)],
  );
  static LinearGradient sunsetDark() => const LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF3B2B32), Color(0xFF30243A), Color(0xFF243144)],
  );
  static LinearGradient mintDark() => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF133933), Color(0xFF1D3A54)],
  );
}

/// Global UI controls
final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier(ThemeMode.light);
final ValueNotifier<double> appTextScale = ValueNotifier(1.0);

void toggleAppTheme() {
  appThemeMode.value =
  appThemeMode.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  final prefs = await PreferencesService.getInstance();
  if (prefs.serverUrl.isNotEmpty) {
    ReceiptService.setBaseUrl(prefs.serverUrl);
  }
  appTextScale.value = prefs.textScale;
  runApp(App(showOnboarding: prefs.isFirstLaunch));
}

/// -------------------- Theming --------------------
const double kRadius = 16;
const double kCardRadius = 18;
const double kPadding = 24;

ThemeData _lightTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.purple,
    brightness: Brightness.light,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Brand.lightBg,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: scheme.onSurface,
    ),
    textTheme: Typography.blackCupertino.copyWith(
      titleLarge: const TextStyle(fontWeight: FontWeight.w800, fontSize: 24),
      titleMedium: const TextStyle(fontWeight: FontWeight.w700),
      bodyMedium: const TextStyle(height: 1.35, fontSize: 15),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
        side: BorderSide(color: const Color(0xFF000000).withOpacity(0.06)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadius),
        borderSide: BorderSide(color: scheme.outline.withOpacity(0.2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadius),
        borderSide: BorderSide(color: scheme.outline.withOpacity(0.2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadius),
        borderSide: BorderSide(color: Brand.blue, width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius)),
      tileColor: Colors.white,
      iconColor: Brand.purple,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.white,
      contentTextStyle: TextStyle(color: scheme.onSurface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outline.withOpacity(0.12)),
      ),
      elevation: 4,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Brand.sand,
      labelStyle: TextStyle(color: scheme.onSurface),
      shape: StadiumBorder(
        side: BorderSide(color: scheme.outline.withOpacity(0.25)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      indicatorColor: Brand.purple.withOpacity(.12),
      backgroundColor: Colors.white,
      elevation: 1,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: MaterialStateProperty.resolveWith((states) {
        final selected = states.contains(MaterialState.selected);
        return IconThemeData(color: selected ? Brand.purple : scheme.outline);
      }),
    ),
    visualDensity: VisualDensity.adaptivePlatformDensity,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
    }),
  );
}

ThemeData _darkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.purple,
    brightness: Brightness.dark,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Brand.darkBg,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: scheme.onSurface,
    ),
    textTheme: Typography.whiteCupertino.copyWith(
      titleLarge: const TextStyle(fontWeight: FontWeight.w800, fontSize: 24),
      titleMedium: const TextStyle(fontWeight: FontWeight.w700),
      bodyMedium: const TextStyle(height: 1.35, fontSize: 15),
    ),
    cardTheme: CardThemeData(
      color: const Color(0xFF171B20),
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
        side: BorderSide(color: Colors.white.withOpacity(0.04)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF171B20),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadius),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadius),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(kRadius)),
        borderSide: BorderSide(color: Brand.blue, width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius)),
      tileColor: const Color(0xFF171B20),
      iconColor: Brand.blue,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF1B1F24),
      contentTextStyle: TextStyle(color: scheme.onSurface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.white.withOpacity(0.05)),
      ),
      elevation: 4,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFF232832),
      labelStyle: const TextStyle(color: Colors.white),
      shape: StadiumBorder(
        side: BorderSide(color: Colors.white.withOpacity(0.10)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      indicatorColor: Brand.blue.withOpacity(.18),
      backgroundColor: const Color(0xFF111317),
      elevation: 1,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: MaterialStateProperty.resolveWith((states) {
        final selected = states.contains(MaterialState.selected);
        return IconThemeData(color: selected ? Brand.blue : scheme.outline);
      }),
    ),
    visualDensity: VisualDensity.adaptivePlatformDensity,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
    }),
  );
}

/// -------------------- App Root --------------------
class App extends StatelessWidget {
  final bool showOnboarding;
  const App({super.key, this.showOnboarding = false});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, themeMode, _) {
        return ValueListenableBuilder<double>(
          valueListenable: appTextScale,
          builder: (context, scale, __) {
            return MaterialApp(
              title: 'Receipt Extractor',
              theme: _lightTheme(),
              darkTheme: _darkTheme(),
              themeMode: themeMode,
              home: showOnboarding ? const OnboardingPage() : const AuthGate(),
              routes: {
                '/saved': (_) => const SavedReceiptsPage(),
                '/home': (_) => const HomePage(),
              },
              builder: (context, child) {
                final mq = MediaQuery.of(context);
                return MediaQuery(
                  data: mq.copyWith(
                    textScaler: TextScaler.linear(scale.clamp(0.95, 1.35)),
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
            );
          },
        );
      },
    );
  }
}

/// -------------------- Auth Gate --------------------
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasData) return const HomePage();
        return const LoginPage();
      },
    );
  }
}

/// -------------------- Home --------------------
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;
  final ScrollController _homeScroll = ScrollController();
  bool _currencyDialogShown = false;
  String _displayCurrency = 'PKR';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndShowCurrencyDialog());
    _loadCurrency();
  }

  Future<void> _loadCurrency() async {
    final prefs = await PreferencesService.getInstance();
    if (!mounted) return;
    setState(() => _displayCurrency = prefs.defaultCurrency);
  }

  Future<void> _checkAndShowCurrencyDialog() async {
    if (_currencyDialogShown) return;
    final prefs = await PreferencesService.getInstance();
    if (!prefs.currencySelected && mounted) {
      _currencyDialogShown = true;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const CurrencySelectionDialog(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeTab(context),
      const SavedReceiptsPage(),
      const InsightsPage(),
      _buildUploadTab(context),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: KeyedSubtree(key: ValueKey(_currentIndex), child: pages[_currentIndex]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Saved'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Insights'),
          NavigationDestination(icon: Icon(Icons.add_a_photo_outlined), selectedIcon: Icon(Icons.add_a_photo), label: 'Upload'),
        ],
      ),
    );
  }

  /// -------- Home Tab --------
  Widget _buildHomeTab(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName ?? user?.email?.split('@').first ?? 'User';

    return SafeArea(
      child: CustomScrollView(
        controller: _homeScroll,
        slivers: [
          // Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(kPadding, kPadding, kPadding, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_getGreeting(), style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6))),
                        const SizedBox(height: 4),
                        Text(displayName, style: Theme.of(context).textTheme.titleLarge?.copyWith(letterSpacing: -0.2)),
                      ],
                    ),
                  ),
                  IconButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsPage())), icon: const Icon(Icons.settings_outlined)),
                  IconButton(onPressed: toggleAppTheme, icon: Icon(Theme.of(context).brightness == Brightness.dark ? Icons.light_mode : Icons.dark_mode)),
                  IconButton(
                    onPressed: () async {
                      // Sign out from Firebase
                      await FirebaseAuth.instance.signOut();
                      // Clear Google Sign-In cache to show account selection on next login
                      try {
                        await GoogleSignIn().signOut();
                      } catch (e) {
                        // Ignore errors if Google Sign-In wasn't used
                        print('Google Sign-In signOut: $e');
                      }
                    },
                    icon: const Icon(Icons.logout),
                  ),
                ],
              ),
            ),
          ),

          // Currency hero
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: kPadding),
              child: _SoftPanel(
                tone: GradientTone.aurora,
                title: 'Your default currency',
                value: _displayCurrency,
                leadingIcon: Icons.account_balance_wallet,
                trailing: FilledButton.tonalIcon(
                  onPressed: () => showDialog(context: context, builder: (_) => const CurrencySelectionDialog()),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Change'),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          // Dashboard stream
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: kPadding),
              child: StreamBuilder<List<SavedReceipt>>(
                stream: ReceiptDatabaseService().getSavedReceipts(),
                builder: (context, snapshot) {
                  final receipts = snapshot.data ?? const <SavedReceipt>[];

                  double sumToday = 0, sumMonth = 0;
                  final Map<String, double> catToday = {};
                  final Map<String, double> catMonth = {};
                  final now = DateTime.now();

                  for (final r in receipts) {
                    final d = r.savedAt;
                    double amount = r.totalAmount ?? 0;
                    amount = CurrencyService.convert(amount, r.currency ?? _displayCurrency, _displayCurrency);
                    if (!d.isBefore(DateTime(now.year, now.month, now.day))) {
                      sumToday += amount;
                      catToday[r.category] = (catToday[r.category] ?? 0) + amount;
                    }
                    if (d.year == now.year && d.month == now.month) {
                      sumMonth += amount;
                      catMonth[r.category] = (catMonth[r.category] ?? 0) + amount;
                    }
                  }

                  final unedited = receipts.where((r) => r.totalAmount == null || r.currency == null || r.date == null).toList();
                  final recent = receipts.take(3).toList();

                  return Column(
                    children: [
                      _MetricCard(
                        tone: GradientTone.sunset,
                        icon: Icons.today,
                        label: 'Today',
                        value: '${CurrencyService.symbol(_displayCurrency)} ${sumToday.toStringAsFixed(0)}',
                      ),
                      const SizedBox(height: 10),
                      _MetricCard(
                        tone: GradientTone.mint,
                        icon: Icons.calendar_month,
                        label: 'This Month',
                        value: '${CurrencyService.symbol(_displayCurrency)} ${sumMonth.toStringAsFixed(0)}',
                      ),
                      const SizedBox(height: 12),

                      if (unedited.isNotEmpty)
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.warning_amber_rounded, color: Brand.coral),
                            title: const Text('Receipts need attention'),
                            subtitle: Text('${unedited.length} missing date/amount/currency'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => setState(() => _currentIndex = 1),
                          ),
                        ),

                      const SizedBox(height: 10),
                      _CategoryCard(
                        tone: GradientTone.aurora,
                        title: 'Today by Category',
                        data: catToday,
                        currencySymbol: CurrencyService.symbol(_displayCurrency),
                      ),
                      const SizedBox(height: 10),
                      _CategoryCard(
                        tone: GradientTone.sunset,
                        title: 'This Month by Category',
                        data: catMonth,
                        currencySymbol: CurrencyService.symbol(_displayCurrency),
                      ),

                      if (recent.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Align(alignment: Alignment.centerLeft, child: Text('Recent', style: Theme.of(context).textTheme.titleMedium)),
                        const SizedBox(height: 6),
                        ...recent.map((r) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.receipt_long),
                            title: Text(r.merchant ?? r.file, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text('${r.date ?? '—'}  •  ${r.totalAmount?.toStringAsFixed(2) ?? '-'} ${r.currency ?? ''}'),
                            onTap: () => setState(() => _currentIndex = 1),
                          ),
                        )),
                      ],

                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 56,
                              child: FilledButton.icon(
                                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReceiptPage())),
                                icon: const Icon(Icons.add_a_photo_outlined),
                                label: const Text('Add Receipt'),
                                style: ButtonStyle(
                                  backgroundColor: MaterialStateProperty.all(Brand.purple),
                                  foregroundColor: MaterialStateProperty.all(Colors.white),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 56,
                              child: OutlinedButton.icon(
                                onPressed: () => setState(() => _currentIndex = 1),
                                icon: const Icon(Icons.history),
                                label: const Text('Saved Receipts'),
                                style: ButtonStyle(
                                  side: MaterialStateProperty.all(const BorderSide(color: Brand.blue, width: 1.2)),
                                  foregroundColor: MaterialStateProperty.all(Brand.blue),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  /// -------- Upload Tab --------
  Widget _buildUploadTab(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(kPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Upload Receipt', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 26)),
            const SizedBox(height: 16),
            Card(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(kCardRadius),
                  gradient: _resolveGradient(context, GradientTone.aurora),
                  border: Border.all(color: _borderColor(context)),
                ),
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(Icons.add_a_photo_outlined, size: 36, color: _baseText(context)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        'Quickly capture or pick from gallery to start extraction.',
                        style: TextStyle(fontSize: 16, color: _baseText(context)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReceiptPage())),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Start Upload'),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

/// -------------------- Gradient Tone --------------------
enum GradientTone { aurora, sunset, mint }

LinearGradient _resolveGradient(BuildContext context, GradientTone tone) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  switch (tone) {
    case GradientTone.aurora:
      return isDark ? Brand.auroraDark() : Brand.auroraSoft();
    case GradientTone.sunset:
      return isDark ? Brand.sunsetDark() : Brand.sunsetSoft();
    case GradientTone.mint:
      return isDark ? Brand.mintDark() : Brand.mintSoft();
  }
}

/// -------------------- Reusable Pieces --------------------
class _SoftPanel extends StatelessWidget {
  final GradientTone tone;
  final IconData leadingIcon;
  final String title;
  final String value;
  final Widget trailing;

  const _SoftPanel({
    required this.tone,
    required this.leadingIcon,
    required this.title,
    required this.value,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final g = _resolveGradient(context, tone);
    final baseText = _baseText(context);
    final subText = isDark
        ? Colors.white.withOpacity(.85)
        : Theme.of(context).colorScheme.onSurface.withOpacity(.75);
    final tileBg = isDark ? Colors.white.withOpacity(.12) : Colors.white.withOpacity(.70);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(kCardRadius + 6),
        gradient: g,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.35 : 0.04),
            blurRadius: isDark ? 22 : 16,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: _borderColor(context)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Row(
        children: [
          Container(
            width: 44, height: 44, alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tileBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _borderColor(context)),
            ),
            child: Icon(leadingIcon, color: baseText),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: subText, fontSize: 12)),
                const SizedBox(height: 2),
                Text(value, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: baseText)),
              ],
            ),
          ),
          Theme(
            data: Theme.of(context).copyWith(
              filledButtonTheme: FilledButtonThemeData(
                style: ButtonStyle(
                  backgroundColor: MaterialStateProperty.all(
                    isDark ? Colors.white.withOpacity(.12) : Colors.white,
                  ),
                  foregroundColor: MaterialStateProperty.all(baseText),
                ),
              ),
            ),
            child: trailing,
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final GradientTone tone;
  final IconData icon;
  final String label;
  final String value;

  const _MetricCard({
    required this.tone,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final g = _resolveGradient(context, tone);
    final baseText = _baseText(context);
    final subText = isDark
        ? Colors.white.withOpacity(.85)
        : Theme.of(context).colorScheme.onSurface.withOpacity(.75);

    return Card(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(kCardRadius),
          gradient: g,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.35 : 0.03),
              blurRadius: isDark ? 20 : 12,
              offset: const Offset(0, 6),
            ),
          ],
          border: Border.all(color: _borderColor(context)),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44, height: 44, alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(.12) : Colors.white.withOpacity(.70),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _borderColor(context)),
              ),
              child: Icon(icon, color: baseText),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(color: subText, fontSize: 12)),
                  const SizedBox(height: 2),
                  Text(value, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: baseText)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final GradientTone tone;
  final String title;
  final Map<String, double> data;
  final String currencySymbol;

  const _CategoryCard({
    required this.tone,
    required this.title,
    required this.data,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;

    if (data.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.category, color: isDark ? Colors.white : Brand.purple),
              const SizedBox(width: 12),
              Text(
                '$title: No data',
                style: TextStyle(color: (isDark ? Colors.white : cs.onSurface).withOpacity(0.6)),
              ),
            ],
          ),
        ),
      );
    }

    final g = _resolveGradient(context, tone);
    final baseText = _baseText(context);

    final entries = data.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = entries.take(4).toList();
    final rest = entries.skip(4).fold<double>(0, (s, e) => s + e.value);

    Color chipBg(int i) {
      if (!isDark) {
        const lightBgs = [Brand.lilac, Brand.babyBlue, Brand.mint, Brand.rose];
        return lightBgs[i % lightBgs.length];
      }
      const darkBgs = [Color(0xFF232832), Color(0xFF222A30), Color(0xFF1E2E2A), Color(0xFF2F2433)];
      return darkBgs[i % darkBgs.length];
    }

    return Card(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(kCardRadius),
          gradient: g,
          border: Border.all(color: _borderColor(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.35 : 0.03),
              blurRadius: isDark ? 20 : 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.category, color: isDark ? Colors.white : Brand.purple),
              const SizedBox(width: 8),
              Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: baseText)),
            ]),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ...List.generate(top.length, (i) {
                  final e = top[i];
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: chipBg(i),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: _borderColor(context)),
                    ),
                    child: Text(
                      '${e.key} • $currencySymbol ${e.value.toStringAsFixed(0)}',
                      style: TextStyle(color: baseText, fontWeight: FontWeight.w600),
                    ),
                  );
                }),
                if (rest > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF252A30) : Brand.sand,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: _borderColor(context)),
                    ),
                    child: Text(
                      'other • $currencySymbol ${rest.toStringAsFixed(0)}',
                      style: TextStyle(color: baseText, fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// helpers for colors per theme
Color _baseText(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? Colors.white : Theme.of(context).colorScheme.onSurface;

Color _borderColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(.08) : Colors.black.withOpacity(.05);
