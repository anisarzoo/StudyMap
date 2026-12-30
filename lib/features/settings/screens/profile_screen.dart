import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/error_utils.dart';
import '../../../shared/widgets/app_ui.dart';
import '../../analytics/providers/analytics_providers.dart';
import '../../auth/services/auth_service.dart';
import '../providers/settings_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isLinking = false;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final rawName = user?.robustDisplayName;
    final userName =
        (rawName == null || rawName.trim().isEmpty) ? 'Guest' : rawName;
    final rawEmail = user?.robustEmail;
    final userEmail =
        (rawEmail == null || rawEmail.trim().isEmpty) ? 'Not signed in' : rawEmail;
    final userInitial = userName.isNotEmpty ? userName[0].toUpperCase() : 'G';
    final rawPhoto = user?.robustPhotoUrl;

    final lifetimeStatsAsync = ref.watch(lifetimeStatsProvider);
    final settings = ref.watch(settingsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: scheme.surfaceContainerHigh,
                  backgroundImage:
                      rawPhoto != null ? NetworkImage(rawPhoto) : null,
                  onBackgroundImageError: rawPhoto != null ? (_, _) {} : null,
                  child: rawPhoto == null
                      ? Text(
                          userInitial,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                Text(
                  userName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  userEmail,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                Divider(height: 1, color: scheme.outlineVariant),
                const SizedBox(height: 16),
                lifetimeStatsAsync.when(
                  data: (stats) => Row(
                    children: [
                      AppMetricCell(
                        label: 'Streak',
                        value: '${stats.currentStreak}d',
                      ),
                      AppMetricCell(
                        label: 'Hours',
                        value:
                            (stats.totalStudySeconds / 3600).toStringAsFixed(1),
                      ),
                      AppMetricCell(
                        label: 'Sessions',
                        value: '${stats.totalSessions}',
                      ),
                    ],
                  ),
                  loading: () => const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                  error: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const AppSectionLabel('Study Preferences'),
          AppListGroup(
            children: [
              AppListRow(
                icon: Icons.flag_outlined,
                title: 'Daily Goal',
                trailing: Text(
                  '${settings.dailyGoalMinutes} min',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: scheme.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                onTap: () => _showDailyGoalPicker(
                  context,
                  ref,
                  settings.dailyGoalMinutes,
                ),
              ),
              AppListRow(
                icon: Icons.school_outlined,
                title: 'Student Status',
                trailing: Text(
                  settings.studentStatus,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                onTap: () => _showStudentStatusPicker(
                  context,
                  ref,
                  settings.studentStatus,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const AppSectionLabel('Account'),
          AppListGroup(
            children: [
              AppListRow(
                icon: (user?.isAnonymous ?? true)
                    ? Icons.link_rounded
                    : Icons.logout_rounded,
                iconColor: (user?.isAnonymous ?? true)
                    ? scheme.primary
                    : AppColors.error,
                title: (user?.isAnonymous ?? true)
                    ? 'Link Google Account'
                    : 'Sign Out',
                titleColor: (user?.isAnonymous ?? true)
                    ? scheme.primary
                    : AppColors.error,
                showChevron: false,
                trailing: _isLinking
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : null,
                onTap: _isLinking
                    ? null
                    : () async {
                        if (user?.isAnonymous ?? true) {
                          final authService = ref.read(authServiceProvider);
                          setState(() => _isLinking = true);
                          try {
                            final linked = await authService.linkWithGoogle();
                            if (linked && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Google account linked.'),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    userFriendlyError(
                                      e,
                                      fallback:
                                          'Could not link Google account. Please try again.',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _isLinking = false);
                          }
                        } else {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (dialogCtx) => AlertDialog(
                              title: const Text('Sign Out?'),
                              content: const Text(
                                'You will return to a local Guest account.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(dialogCtx).pop(false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(dialogCtx).pop(true),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                  ),
                                  child: const Text('Sign Out'),
                                ),
                              ],
                            ),
                          );

                          if (confirm == true && mounted) {
                            setState(() => _isLinking = true);
                            try {
                              await ref.read(authServiceProvider).signOut();
                              if (context.mounted && context.canPop()) {
                                context.pop();
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      userFriendlyError(
                                        e,
                                        fallback:
                                            'Could not sign out. Please try again.',
                                      ),
                                    ),
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) setState(() => _isLinking = false);
                            }
                          }
                        }
                      },
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDailyGoalPicker(
    BuildContext context,
    WidgetRef ref,
    int currentGoal,
  ) {
    const options = [30, 60, 90, 120, 150, 180, 240, 300, 360, 420, 480, 600, 720];
    showModalBottomSheet(
      context: context,
      builder: (sheetCtx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Daily Study Goal',
                  style: Theme.of(sheetCtx).textTheme.titleLarge,
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (context, index) {
                    final mins = options[index];
                    final isSelected = mins == currentGoal;
                    return ListTile(
                      title: Text(
                        '$mins minutes',
                        style: TextStyle(
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_rounded,
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : null,
                      onTap: () {
                        ref
                            .read(settingsProvider.notifier)
                            .updateDailyGoalMinutes(mins);
                        Navigator.pop(sheetCtx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showStudentStatusPicker(
    BuildContext context,
    WidgetRef ref,
    String currentStatus,
  ) {
    const options = [
      'Middle School',
      'High School',
      'Undergraduate',
      'Graduate',
      'Self-Taught',
      'Professional',
      'Other',
    ];
    showModalBottomSheet(
      context: context,
      builder: (sheetCtx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Student Status',
                  style: Theme.of(sheetCtx).textTheme.titleLarge,
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (context, index) {
                    final status = options[index];
                    final isSelected = status == currentStatus;
                    return ListTile(
                      title: Text(
                        status,
                        style: TextStyle(
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_rounded,
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : null,
                      onTap: () {
                        ref
                            .read(settingsProvider.notifier)
                            .updateStudentStatus(status);
                        Navigator.pop(sheetCtx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
