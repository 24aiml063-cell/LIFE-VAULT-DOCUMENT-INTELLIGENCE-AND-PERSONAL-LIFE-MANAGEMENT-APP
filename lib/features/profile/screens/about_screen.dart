import 'package:flutter/material.dart';
import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About LifeVault')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── App logo / brand ──
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryDeepNavy, AppTheme.primaryRoyalBlue],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(
                    Icons.shield_rounded,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppConstants.appName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Version ${AppConstants.appVersion} (Build ${AppConstants.appBuildNumber})',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppConstants.appDescription,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Features ──
          Text('Features', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          ..._features.map((f) => _FeatureItem(feature: f)),
          const SizedBox(height: 24),

          // ── Tech stack ──
          Text('Built With', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  _TechChip('Flutter'),
                  _TechChip('Dart'),
                  _TechChip('SQLite'),
                  _TechChip('Provider'),
                  _TechChip('Gemini AI'),
                  _TechChip('Local Notifications'),
                  _TechChip('Secure Storage'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ── Legal ──
          Text('Legal', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                _InfoTile(
                  icon: Icons.privacy_tip_outlined,
                  label: 'Privacy Policy',
                  subtitle: 'Your data stays on your device',
                ),
                const Divider(height: 1, indent: 56),
                _InfoTile(
                  icon: Icons.security_rounded,
                  label: 'Security',
                  subtitle: 'Passwords are hashed and never stored in plain text',
                ),
                const Divider(height: 1, indent: 56),
                _InfoTile(
                  icon: Icons.storage_rounded,
                  label: 'Data Storage',
                  subtitle: 'All data is stored locally using SQLite',
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // ── Copyright ──
          Center(
            child: Text(
              '© 2026 LifeVault. All rights reserved.',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  static const _features = [
    _Feature(
        icon: Icons.folder_rounded,
        color: Color(0xFF2563EB),
        title: 'Document Intelligence',
        desc: 'Store, organize, and track document expiry'),
    _Feature(
        icon: Icons.notifications_rounded,
        color: Color(0xFF0891B2),
        title: 'Smart Reminders',
        desc: 'Never miss a deadline or important date'),
    _Feature(
        icon: Icons.task_alt_rounded,
        color: Color(0xFF059669),
        title: 'Task Management',
        desc: 'Organize tasks with priorities and deadlines'),
    _Feature(
        icon: Icons.auto_awesome_rounded,
        color: Color(0xFF7C3AED),
        title: 'AI Assistant',
        desc: 'Powered by Google Gemini for smart assistance'),
    _Feature(
        icon: Icons.note_alt_rounded,
        color: Color(0xFFEC4899),
        title: 'Notes',
        desc: 'Capture ideas and important information'),
    _Feature(
        icon: Icons.lock_rounded,
        color: Color(0xFF6B7280),
        title: 'Secure & Private',
        desc: 'All data stored locally on your device'),
  ];
}

class _Feature {
  final IconData icon;
  final Color color;
  final String title;
  final String desc;
  const _Feature(
      {required this.icon,
      required this.color,
      required this.title,
      required this.desc});
}

class _FeatureItem extends StatelessWidget {
  final _Feature feature;
  const _FeatureItem({required this.feature});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: feature.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(feature.icon, color: feature.color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(feature.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                Text(feature.desc,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TechChip extends StatelessWidget {
  final String label;
  const _TechChip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.accentElectricBlue.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: AppTheme.accentElectricBlue.withOpacity(0.2)),
      ),
      child: Text(label,
          style: const TextStyle(
              fontSize: 12,
              color: AppTheme.accentElectricBlue,
              fontWeight: FontWeight.w500)),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  const _InfoTile(
      {required this.icon, required this.label, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.textSecondary, size: 22),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontWeight: FontWeight.w500, fontSize: 14)),
                Text(subtitle,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
