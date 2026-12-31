import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_info.dart';
import '../../../shared/widgets/app_ui.dart';
import '../providers/settings_provider.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  Future<void> _openUrl(BuildContext context, String urlString) async {
    try {
      final url = Uri.parse(urlString);
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open link.')),
          );
        }
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Action not supported on this device.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final rawName = settings.displayName.trim();
    final userName = rawName.isEmpty ? 'Local Profile' : rawName;
    final userInitial = rawName.isEmpty ? 'S' : rawName[0].toUpperCase();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          AppCard(
            padding: const EdgeInsets.all(16),
            onTap: () => context.go('/more/profile'),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: scheme.surfaceContainerHigh,
                  child: Text(
                    userInitial,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        settings.studentStatus,
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const AppSectionLabel('Study Tools'),
          AppListGroup(
            children: [
              AppListRow(
                icon: Icons.bar_chart_rounded,
                title: 'Analytics',
                onTap: () => context.go('/more/analytics'),
              ),
              AppListRow(
                icon: Icons.style_outlined,
                title: 'Flashcards',
                onTap: () => context.push('/flashcards'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const AppSectionLabel('Workspace'),
          AppListGroup(
            children: [
              AppListRow(
                icon: Icons.inventory_2_outlined,
                title: 'Archived Subjects',
                onTap: () => context.go('/more/archived-subjects'),
              ),
              AppListRow(
                icon: Icons.settings_outlined,
                title: 'Settings',
                onTap: () => context.go('/more/settings'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const AppSectionLabel('Support'),
          AppListGroup(
            children: [
              AppListRow(
                icon: Icons.help_outline_rounded,
                title: 'Help & Feedback',
                onTap: () => context.go('/more/help-feedback'),
              ),
              AppListRow(
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy Policy',
                onTap: () => _openUrl(context, AppInfo.privacyPolicyUrl),
              ),
              AppListRow(
                icon: Icons.info_outline_rounded,
                title: 'About StudyMap',
                showChevron: false,
                trailing: Text(
                  AppInfo.displayVersion,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                onTap: () {
                  showAboutDialog(
                    context: context,
                    applicationName: AppInfo.appName,
                    applicationVersion: AppInfo.displayVersion,
                    applicationIcon: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/images/logo.png',
                        width: 44,
                        height: 44,
                      ),
                    ),
                    children: const [
                      Text('A calm, local-first learning operating system by Zillica.'),
                    ],
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
