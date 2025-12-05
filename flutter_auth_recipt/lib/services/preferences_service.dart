import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  static PreferencesService? _instance;
  static SharedPreferences? _preferences;

  static Future<PreferencesService> getInstance() async {
    _instance ??= PreferencesService();
    _preferences ??= await SharedPreferences.getInstance();
    return _instance!;
  }

  // Theme preferences
  String get themeMode => _preferences?.getString('theme_mode') ?? 'system';
  set themeMode(String value) => _preferences?.setString('theme_mode', value);

  // Default currency
  String get defaultCurrency => _preferences?.getString('default_currency') ?? 'PKR';
  set defaultCurrency(String value) => _preferences?.setString('default_currency', value);

  // Currency selection status (has user selected their preferred currency?)
  bool get currencySelected => _preferences?.getBool('currency_selected') ?? false;
  set currencySelected(bool value) => _preferences?.setBool('currency_selected', value);

  // Text scale (font size)
  double get textScale => _preferences?.getDouble('text_scale') ?? 1.0;
  set textScale(double value) => _preferences?.setDouble('text_scale', value);

  // Budget settings
  double get monthlyBudget => _preferences?.getDouble('monthly_budget') ?? 0.0;
  set monthlyBudget(double value) => _preferences?.setDouble('monthly_budget', value);

  Map<String, double> getCategoryBudgets() {
    final keys = _preferences?.getKeys().where((k) => k.startsWith('budget_')) ?? [];
    Map<String, double> budgets = {};
    for (var key in keys) {
      final category = key.replaceFirst('budget_', '');
      budgets[category] = _preferences?.getDouble(key) ?? 0.0;
    }
    return budgets;
  }

  void setCategoryBudget(String category, double amount) {
    _preferences?.setDouble('budget_$category', amount);
  }

  // Notifications
  bool get notificationsEnabled => _preferences?.getBool('notifications_enabled') ?? true;
  set notificationsEnabled(bool value) => _preferences?.setBool('notifications_enabled', value);

  // First launch
  bool get isFirstLaunch => _preferences?.getBool('is_first_launch') ?? true;
  set isFirstLaunch(bool value) => _preferences?.setBool('is_first_launch', value);

  // Server URL
  String get serverUrl => _preferences?.getString('server_url') ?? '';
  set serverUrl(String value) => _preferences?.setString('server_url', value);

  // Auto sync
  bool get autoSync => _preferences?.getBool('auto_sync') ?? true;
  set autoSync(bool value) => _preferences?.setBool('auto_sync', value);

  // Image quality
  int get imageQuality => _preferences?.getInt('image_quality') ?? 85;
  set imageQuality(int value) => _preferences?.setInt('image_quality', value);

  // Clear all preferences
  Future<void> clearAll() async {
    await _preferences?.clear();
  }
}
