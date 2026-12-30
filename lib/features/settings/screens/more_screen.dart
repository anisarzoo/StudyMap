import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_info.dart';
import '../../../shared/widgets/app_ui.dart';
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
                  backgroundImage:
                      rawPhoto != null ? NetworkImage(rawPhoto) : null,
                  onBackgroundImageError: rawPhoto != null ? (_, _) {} : null,
                  child: rawPhoto == null
                      ? Text(
                          userInitial,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        )
                      : null,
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
                      Text('A calm, local-first learning operating system.'),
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
