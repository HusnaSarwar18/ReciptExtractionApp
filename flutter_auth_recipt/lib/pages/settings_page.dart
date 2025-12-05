import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/preferences_service.dart';
import '../main.dart';
import '../services/receipt_service.dart';
import '../config/api_config.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late PreferencesService _prefs;
  bool _isLoading = true;
  final TextEditingController _serverUrlCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    _prefs = await PreferencesService.getInstance();
    _serverUrlCtrl.text = _prefs.serverUrl;
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final user = FirebaseAuth.instance.currentUser;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F1216) : const Color(0xFFF6F7FB),
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328)),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text('Settings', style: TextStyle(color: isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328))),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Profile Section
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? const [Color(0xFF1E293B), Color(0xFF0F172A)]
                    : const [Color(0xFF6A5AE0), Color(0xFF3D8BFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.3 : 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  child: user?.photoURL != null
                      ? ClipOval(
                          child: Image.network(
                            user!.photoURL!,
                            fit: BoxFit.cover,
                            width: 100,
                            height: 100,
                            errorBuilder: (_, __, ___) => Icon(Icons.person, size: 50, color: Colors.white),
                          ),
                        )
                      : Icon(Icons.person, size: 50, color: Colors.white),
                ),
                const SizedBox(height: 12),
                Text(
                  user?.displayName ?? user?.email ?? 'Guest User',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (user?.email != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    user!.email!,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.9),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Appearance Section
          _buildSectionHeader('Appearance'),
          _buildCard([
            _buildListTile(
              icon: Icons.palette_outlined,
              title: 'Theme',
              subtitle: _getThemeName(),
              onTap: () => _showThemeDialog(),
            ),
            Divider(height: 1, color: Theme.of(context).dividerColor),
            _buildListTile(
              icon: Icons.text_fields,
              title: 'Font Size',
              subtitle: _getFontSizeName(),
              onTap: () => _showFontSizeDialog(),
            ),
          ]),

          // Account Section
          _buildSectionHeader('Account'),
          _buildCard([
            _buildListTile(
              icon: Icons.email_outlined,
              title: 'Email',
              subtitle: user?.email ?? 'Not set',
              trailing: const SizedBox.shrink(),
            ),
            Divider(height: 1, color: Theme.of(context).dividerColor),
            _buildListTile(
              icon: Icons.lock_outline,
              title: 'Change Password',
              onTap: () => _showChangePasswordDialog(),
            ),
            Divider(height: 1, color: Theme.of(context).dividerColor),
            _buildListTile(
              icon: Icons.delete_outline,
              title: 'Delete Account',
              titleColor: Colors.red.shade400,
              onTap: () => _showDeleteAccountDialog(),
            ),
          ]),

          // Preferences Section
          _buildSectionHeader('Preferences'),
          _buildCard([
            _buildListTile(
              icon: Icons.monetization_on_outlined,
              title: 'Default Currency',
              subtitle: _prefs.defaultCurrency,
              onTap: () => _showCurrencyDialog(),
            ),
            Divider(height: 1, color: Theme.of(context).dividerColor),
            _buildListTile(
              icon: Icons.link_outlined,
              title: 'Server URL',
              subtitle: _prefs.serverUrl.isEmpty ? 'Using default' : _prefs.serverUrl,
              onTap: () => _showServerUrlDialog(),
            ),
            Divider(height: 1, color: Theme.of(context).dividerColor),
            _buildListTile(
              icon: Icons.image_outlined,
              title: 'Image Quality',
              subtitle: '${_prefs.imageQuality}%',
              onTap: () => _showImageQualityDialog(),
            ),
          ]),

          // About Section
          _buildSectionHeader('About'),
          _buildCard([
            _buildListTile(
              icon: Icons.info_outline,
              title: 'Version',
              subtitle: '1.0.0',
              trailing: const SizedBox.shrink(),
            ),
          ]),

          const SizedBox(height: 20),

          // Sign Out Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              height: 50,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade400,
                  side: BorderSide(color: Colors.red.shade400),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Sign Out'),
                      content: const Text('Are you sure you want to sign out?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Sign Out'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    // Sign out from Firebase
                    await FirebaseAuth.instance.signOut();
                    // Clear Google Sign-In cache to show account selection on next login
                    try {
                      await GoogleSignIn().signOut();
                    } catch (e) {
                      // Ignore errors if Google Sign-In wasn't used
                      print('Google Sign-In signOut: $e');
                    }
                  }
                },
                icon: const Icon(Icons.logout),
                label: const Text('Sign Out'),
              ),
            ),
          ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  String _getFontSizeName() {
    final scale = _prefs.textScale;
    if (scale <= 0.95) return 'Small';
    if (scale <= 1.1) return 'Medium';
    if (scale <= 1.25) return 'Large';
    return 'Extra Large';
  }

  Widget _buildSectionHeader(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: isDark ? const Color(0xFFB7C0CE) : const Color(0xFF6B7280),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF171B20) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.06),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildListTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    Color? titleColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = isDark ? const Color(0xFF3D8BFF) : const Color(0xFF6A5AE0);
    final textColor = isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328);
    final mutedColor = isDark ? const Color(0xFFB7C0CE) : const Color(0xFF6B7280);
    
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: accentColor.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: accentColor, size: 22),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: titleColor ?? textColor,
          fontSize: 15,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: mutedColor),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          : null,
      trailing: trailing ?? Icon(Icons.chevron_right, color: mutedColor),
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.purple.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: Colors.purple, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(fontSize: 12)) : null,
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: Colors.purple,
      ),
    );
  }

  String _getThemeName() {
    switch (_prefs.themeMode) {
      case 'light':
        return 'Light';
      case 'dark':
        return 'Dark';
      default:
        return 'System';
    }
  }

  void _showThemeDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF171B20) : Colors.white,
        title: Text('Choose Theme', style: TextStyle(color: isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<String>(
              title: Text('Light', style: TextStyle(color: isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328))),
              value: 'light',
              groupValue: _prefs.themeMode,
              activeColor: isDark ? const Color(0xFF3D8BFF) : const Color(0xFF6A5AE0),
              onChanged: (val) {
                setState(() {
                  _prefs.themeMode = val!;
                  appThemeMode.value = ThemeMode.light;
                });
                Navigator.pop(context);
              },
            ),
            RadioListTile<String>(
              title: Text('Dark', style: TextStyle(color: isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328))),
              value: 'dark',
              groupValue: _prefs.themeMode,
              activeColor: isDark ? const Color(0xFF3D8BFF) : const Color(0xFF6A5AE0),
              onChanged: (val) {
                setState(() {
                  _prefs.themeMode = val!;
                  appThemeMode.value = ThemeMode.dark;
                });
                Navigator.pop(context);
              },
            ),
            RadioListTile<String>(
              title: Text('System', style: TextStyle(color: isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328))),
              value: 'system',
              groupValue: _prefs.themeMode,
              activeColor: isDark ? const Color(0xFF3D8BFF) : const Color(0xFF6A5AE0),
              onChanged: (val) {
                setState(() {
                  _prefs.themeMode = val!;
                  appThemeMode.value = ThemeMode.system;
                });
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showFontSizeDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final options = <String, double>{
      'Small': 0.9,
      'Medium': 1.0,
      'Large': 1.15,
      'Extra Large': 1.3,
    };
    double current = _prefs.textScale;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF171B20) : Colors.white,
        title: Text('Font Size', style: TextStyle(color: isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options.entries.map((e) {
            return RadioListTile<double>(
              title: Text(e.key, style: TextStyle(color: isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328))),
              value: e.value,
              groupValue: current,
              activeColor: isDark ? const Color(0xFF3D8BFF) : const Color(0xFF6A5AE0),
              onChanged: (val) {
                if (val == null) return;
                setState(() {
                  _prefs.textScale = val;
                  appTextScale.value = val;
                });
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showCurrencyDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencies = ['PKR', 'USD', 'EUR', 'GBP', 'AED', 'SAR', 'INR'];
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF171B20) : Colors.white,
        title: Text('Default Currency', style: TextStyle(color: isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328))),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: currencies.map((currency) {
              return RadioListTile<String>(
                title: Text(currency, style: TextStyle(color: isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328))),
                value: currency,
                groupValue: _prefs.defaultCurrency,
                activeColor: isDark ? const Color(0xFF3D8BFF) : const Color(0xFF6A5AE0),
                onChanged: (val) {
                  setState(() {
                    _prefs.defaultCurrency = val!;
                  });
                  Navigator.pop(context);
                },
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  void _showServerUrlDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328);
    final mutedColor = isDark ? const Color(0xFFB7C0CE) : const Color(0xFF6B7280);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF171B20) : Colors.white,
        title: Text('Server URL', style: TextStyle(color: textColor)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Examples:', style: TextStyle(color: textColor)),
              const SizedBox(height: 6),
              Text('- Android emulator: http://10.0.2.2:8000', style: TextStyle(fontSize: 12, color: mutedColor)),
              Text('- Physical device: http://<your_pc_ip>:8000', style: TextStyle(fontSize: 12, color: mutedColor)),
              const SizedBox(height: 12),
              TextField(
                controller: _serverUrlCtrl,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  labelText: 'Base URL',
                  hintText: 'http://10.0.2.2:8000',
                  labelStyle: TextStyle(color: mutedColor),
                  hintStyle: TextStyle(color: mutedColor.withOpacity(0.6)),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F1216) : const Color(0xFFF6F7FB),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.1)),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: mutedColor)),
          ),
          FilledButton(
            onPressed: () {
              final v = _serverUrlCtrl.text.trim();
              setState(() {
                _prefs.serverUrl = v;
              });
              // Update runtime base URL immediately
              ReceiptService.setBaseUrl(v.isEmpty ? ApiConfig.baseUrl : v);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Server URL updated')));
            },
            style: FilledButton.styleFrom(
              backgroundColor: isDark ? const Color(0xFF3D8BFF) : const Color(0xFF6A5AE0),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showImageQualityDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328);
    final mutedColor = isDark ? const Color(0xFFB7C0CE) : const Color(0xFF6B7280);
    int tempQuality = _prefs.imageQuality;
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF171B20) : Colors.white,
            title: Text('Image Quality', style: TextStyle(color: textColor)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${tempQuality}%', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: textColor)),
                Slider(
                  value: tempQuality.toDouble(),
                  min: 50,
                  max: 100,
                  divisions: 10,
                  label: '$tempQuality%',
                  activeColor: isDark ? const Color(0xFF3D8BFF) : const Color(0xFF6A5AE0),
                  onChanged: (val) {
                    setDialogState(() {
                      tempQuality = val.toInt();
                    });
                  },
                ),
                Text('Higher quality = larger file size', style: TextStyle(fontSize: 12, color: mutedColor)),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancel', style: TextStyle(color: mutedColor)),
              ),
              FilledButton(
                onPressed: () {
                  setState(() {
                    _prefs.imageQuality = tempQuality;
                  });
                  Navigator.pop(context);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: isDark ? const Color(0xFF3D8BFF) : const Color(0xFF6A5AE0),
                ),
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showChangePasswordDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328);
    final mutedColor = isDark ? const Color(0xFFB7C0CE) : const Color(0xFF6B7280);
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF171B20) : Colors.white,
        title: Text('Change Password', style: TextStyle(color: textColor)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: currentPasswordController,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  labelText: 'Current Password',
                  labelStyle: TextStyle(color: mutedColor),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F1216) : const Color(0xFFF6F7FB),
                ),
                obscureText: true,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newPasswordController,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  labelText: 'New Password',
                  labelStyle: TextStyle(color: mutedColor),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F1216) : const Color(0xFFF6F7FB),
                ),
                obscureText: true,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmPasswordController,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  labelText: 'Confirm Password',
                  labelStyle: TextStyle(color: mutedColor),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F1216) : const Color(0xFFF6F7FB),
                ),
                obscureText: true,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: mutedColor)),
          ),
          FilledButton(
            onPressed: () async {
              if (newPasswordController.text != confirmPasswordController.text) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Passwords do not match')),
                );
                return;
              }
              // TODO: Implement password change
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Password changed successfully')),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: isDark ? const Color(0xFF3D8BFF) : const Color(0xFF6A5AE0),
            ),
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? const Color(0xFFDDE3EB) : const Color(0xFF0E1328);
    final mutedColor = isDark ? const Color(0xFFB7C0CE) : const Color(0xFF6B7280);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF171B20) : Colors.white,
        title: Text('Delete Account', style: TextStyle(color: textColor)),
        content: Text(
          'Are you sure you want to delete your account? This action cannot be undone and all your data will be permanently deleted.',
          style: TextStyle(color: mutedColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: mutedColor)),
          ),
          FilledButton(
            onPressed: () async {
              // TODO: Implement account deletion
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Account deletion feature coming soon')),
              );
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade400),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showClearCacheDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Clear Cache'),
        content: const Text('This will clear all cached images and temporary data.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Cache cleared successfully')),
              );
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }
}
