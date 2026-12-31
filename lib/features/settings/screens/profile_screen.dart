import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_ui.dart';
import '../../../shared/widgets/premium_dialog.dart';
import '../../analytics/providers/analytics_providers.dart';
import '../providers/settings_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final rawName = settings.displayName.trim();
    final userName = rawName.isEmpty ? 'Local Profile' : rawName;
    final userInitial = rawName.isEmpty ? 'S' : rawName[0].toUpperCase();
    final lifetimeStatsAsync = ref.watch(lifetimeStatsProvider);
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
                  child: Text(
                    userInitial,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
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
                  'Stored locally on this device',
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
                icon: Icons.person_outline_rounded,
                title: 'Display Name',
                trailing: Text(
                  rawName.isEmpty ? 'Set name' : rawName,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: rawName.isEmpty
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                ),
                onTap: () => _showDisplayNameDialog(context, ref, rawName),
              ),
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
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 19,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No account required. Your subjects, notes, flashcards, and study history stay private on this device. Use Export Backup in Settings to save or move your data.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showDisplayNameDialog(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final controller = TextEditingController(text: currentName);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => PremiumDialog(
        title: 'Display Name',
        content: PremiumDialogTextField(
          controller: controller,
          labelText: 'Name',
          hintText: 'Used for your Home greeting',
          autofocus: true,
          onSubmitted: (val) => Navigator.pop(dialogCtx, val),
        ),
        actions: [
          PremiumDialogButton(
            text: 'Cancel',
            isPrimary: false,
            onPressed: () => Navigator.pop(dialogCtx),
          ),
          PremiumDialogButton(
            text: 'Save',
            isPrimary: true,
            onPressed: () => Navigator.pop(dialogCtx, controller.text),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) {
      await ref.read(settingsProvider.notifier).updateDisplayName(result);
    }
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
