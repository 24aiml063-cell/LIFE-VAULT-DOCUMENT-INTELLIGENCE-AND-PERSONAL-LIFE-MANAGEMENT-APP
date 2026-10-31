import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../providers/theme_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  int _reminderDaysBefore = 7;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsEnabled =
          prefs.getBool(AppConstants.prefKeyNotificationsEnabled) ?? true;
      _reminderDaysBefore =
          prefs.getInt(AppConstants.prefKeyReminderDaysBefore) ?? 7;
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(
        AppConstants.prefKeyNotificationsEnabled, _notificationsEnabled);
    await prefs.setInt(
        AppConstants.prefKeyReminderDaysBefore, _reminderDaysBefore);
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDark;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Appearance ──
          _SectionHeader(title: 'Appearance'),
          _SettingsCard(
            children: [
              SwitchListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                secondary: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F2937).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: const Color(0xFF1F2937),
                    size: 18,
                  ),
                ),
                title: const Text('Dark Mode',
                    style: TextStyle(
                        fontWeight: FontWeight.w500, fontSize: 14)),
                subtitle: Text(
                  isDark ? 'Dark theme active' : 'Light theme active',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                value: isDark,
                onChanged: (_) => themeProvider.toggleTheme(),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Notifications ──
          _SectionHeader(title: 'Notifications'),
          _SettingsCard(
            children: [
              SwitchListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                secondary: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.accentElectricBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.notifications_rounded,
                      color: AppTheme.accentElectricBlue, size: 18),
                ),
                title: const Text('Push Notifications',
                    style: TextStyle(
                        fontWeight: FontWeight.w500, fontSize: 14)),
                subtitle: Text(
                  _notificationsEnabled ? 'Enabled' : 'Disabled',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                value: _notificationsEnabled,
                onChanged: (v) {
                  setState(() => _notificationsEnabled = v);
                  _savePrefs();
                },
              ),
              const Divider(height: 1, indent: 64),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.expiringOrange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.timer_rounded,
                              color: AppTheme.expiringOrange, size: 18),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Expiry Warning',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                      fontSize: 14)),
                              Text(
                                'Warn $_reminderDaysBefore days before expiry',
                                style:
                                    Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Slider(
                      value: _reminderDaysBefore.toDouble(),
                      min: 1,
                      max: 60,
                      divisions: 59,
                      label: '$_reminderDaysBefore days',
                      onChanged: (v) {
                        setState(
                            () => _reminderDaysBefore = v.round());
                      },
                      onChangeEnd: (_) => _savePrefs(),
                    ),
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text('1 day',
                            style: Theme.of(context).textTheme.bodySmall),
                        Text('60 days',
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Storage ──
          _SectionHeader(title: 'Storage'),
          _SettingsCard(
            children: [
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.storage_rounded,
                      color: AppTheme.successGreen, size: 18),
                ),
                title: const Text('Document Storage',
                    style: TextStyle(
                        fontWeight: FontWeight.w500, fontSize: 14)),
                subtitle: Text(
                  'Stored locally on this device',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Privacy ──
          _SectionHeader(title: 'Privacy & Security'),
          _SettingsCard(
            children: [
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C3AED).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.lock_rounded,
                      color: Color(0xFF7C3AED), size: 18),
                ),
                title: const Text('Password Protection',
                    style: TextStyle(
                        fontWeight: FontWeight.w500, fontSize: 14)),
                subtitle: Text(
                  'Your data is protected with a password',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('Active',
                      style: TextStyle(
                          color: AppTheme.successGreen,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: Theme.of(context).textTheme.headlineSmall),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 0),
      child: Column(children: children),
    );
  }
}
