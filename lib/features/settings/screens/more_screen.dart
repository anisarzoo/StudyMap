import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_info.dart';
import '../../auth/services/auth_service.dart';
import '../providers/settings_provider.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final rawName = user?.robustDisplayName;
    final userName =
        (rawName == null || rawName.trim().isEmpty) ? 'Guest' : rawName;
    final userInitial = userName.isNotEmpty ? userName[0].toUpperCase() : 'G';
    final rawPhoto = user?.robustPhotoUrl;
    final settings = ref.watch(settingsProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'More',
          style: TextStyle(fontWeight: FontWeight.w500, fontSize: 24),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => context.go('/more/profile'),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.12),
                        backgroundImage:
                            rawPhoto != null ? NetworkImage(rawPhoto) : null,
                        onBackgroundImageError:
                            rawPhoto != null ? (_, _) {} : null,
                        child: rawPhoto == null
                            ? Text(
                                userInitial,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              settings.studentStatus,
                              style: TextStyle(
                                fontSize: 14,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          const Padding(
            padding: EdgeInsets.only(left: 8.0, bottom: 8.0),
            child: Text(
              'STUDY TOOLS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),
          _buildSettingsGroup(context, [
            _SettingsItem(
              icon: Icons.bar_chart_rounded,
              iconColor: AppColors.info,
              title: 'Analytics',
              onTap: () => context.go('/more/analytics'),
            ),
            _SettingsItem(
              icon: Icons.style_rounded,
              iconColor: AppColors.warning,
              title: 'Flashcards',
              onTap: () => context.push('/flashcards'),
            ),
          ]),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.only(left: 8.0, bottom: 8.0),
            child: Text(
              'PREFERENCES',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),
          _buildSettingsGroup(context, [
            _SettingsItem(
              icon: Icons.inventory_2_outlined,
              iconColor: Colors.blueGrey.shade400,
              title: 'Archived Subjects',
              onTap: () => context.go('/more/archived-subjects'),
            ),
            _SettingsItem(
              icon: Icons.settings_rounded,
              iconColor: colorScheme.onSurfaceVariant,
              title: 'Settings',
              onTap: () => context.go('/more/settings'),
            ),
          ]),
          const SizedBox(height: 24),
          _buildSettingsGroup(context, [
            _SettingsItem(
              icon: Icons.help_outline_rounded,
              iconColor: Colors.teal.shade400,
              title: 'Help & Feedback',
              onTap: () => context.go('/more/help-feedback'),
            ),
            _SettingsItem(
              icon: Icons.info_outline_rounded,
              iconColor: AppColors.primary,
              title: 'About StudyMap',
              onTap: () {
                showAboutDialog(
                  context: context,
                  applicationName: AppInfo.appName,
                  applicationVersion: AppInfo.displayVersion,
                  applicationIcon: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 48,
                      height: 48,
                    ),
                  ),
                  children: const [
                    Text('StudyMap is a personal learning operating system.'),
                  ],
                );
              },
              showChevron: false,
              trailing: Text(
                AppInfo.displayVersion,
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ),
          ]),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSettingsGroup(BuildContext context, List<_SettingsItem> items) {
    final dividerColor = Theme.of(context).dividerColor.withValues(alpha: 0.25);
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final isLast = entry.key == items.length - 1;
          return Column(
            children: [
              entry.value,
              if (!isLast) Divider(height: 1, indent: 64, color: dividerColor),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _SettingsItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;
  final bool showChevron;
  final Widget? trailing;

  const _SettingsItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.onTap,
    this.showChevron = true,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            ?trailing,
            if (showChevron) const Icon(Icons.chevron_right, size: 20),
          ],
        ),
      ),
    );
  }
}
