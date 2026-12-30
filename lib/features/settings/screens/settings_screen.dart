import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../core/utils/error_utils.dart';
import '../../../shared/widgets/app_ui.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  Future<void> _showAutoBackupsSheet(BuildContext context) async {
    final service = ref.read(backupServiceProvider);
    final backups = await service.listAutoBackups();
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Automatic Local Backups',
                style: Theme.of(sheetCtx).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              if (backups.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No automatic backups created yet.'),
                )
              else
                ...backups.map(
                  (b) => ListTile(
                    leading: const Icon(Icons.archive_outlined),
                    title: Text(DateFormat.yMMMd().add_jm().format(b.createdAt)),
                    subtitle: Text(
                      '${b.name} · ${formatFileSizeBytes(b.sizeBytes)}',
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        Navigator.pop(sheetCtx);
                        try {
                          await service.restoreFromFile(b.file);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Backup restored successfully.'),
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
                                    fallback: 'Could not restore auto-backup.',
                                  ),
                                ),
                              ),
                            );
                          }
                        }
                      },
                      child: const Text('Restore'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showPomodoroPicker(BuildContext context) async {
    final settings = ref.read(settingsProvider);
    int work = settings.pomodoroWorkMinutes;
    int shortBreak = settings.pomodoroBreakMinutes;
    int longBreak = settings.pomodoroLongBreakMinutes;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Pomodoro Durations'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _DurationSliderRow(
                label: 'Focus',
                value: work,
                min: 10,
                max: 60,
                onChanged: (v) => setDialogState(() => work = v),
              ),
              _DurationSliderRow(
                label: 'Short Break',
                value: shortBreak,
                min: 3,
                max: 15,
                onChanged: (v) => setDialogState(() => shortBreak = v),
              ),
              _DurationSliderRow(
                label: 'Long Break',
                value: longBreak,
                min: 10,
                max: 30,
                onChanged: (v) => setDialogState(() => longBreak = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                ref.read(settingsProvider.notifier).updatePomodoroSettings(
                      workMinutes: work,
                      breakMinutes: shortBreak,
                      longBreakMinutes: longBreak,
                    );
                Navigator.pop(dialogCtx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          const AppSectionLabel('Appearance'),
          AppListGroup(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.contrast_rounded,
                      size: 21,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 15),
                    const Expanded(
                      child: Text(
                        'Theme',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _ThemeSegment(
                            icon: Icons.brightness_auto_rounded,
                            tooltip: 'System theme',
                            isSelected: settings.themeMode == ThemeMode.system,
                            onTap: () => settingsNotifier
                                .updateThemeMode(ThemeMode.system),
                          ),
                          _ThemeSegment(
                            icon: Icons.light_mode_outlined,
                            tooltip: 'Light theme',
                            isSelected: settings.themeMode == ThemeMode.light,
                            onTap: () => settingsNotifier
                                .updateThemeMode(ThemeMode.light),
                          ),
                          _ThemeSegment(
                            icon: Icons.dark_mode_outlined,
                            tooltip: 'Dark theme',
                            isSelected: settings.themeMode == ThemeMode.dark,
                            onTap: () => settingsNotifier
                                .updateThemeMode(ThemeMode.dark),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const AppSectionLabel('Study Goals & Timer'),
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
                  settings.dailyGoalMinutes,
                ),
              ),
              AppListRow(
                icon: Icons.av_timer_rounded,
                title: 'Pomodoro Intervals',
                subtitle:
                    '${settings.pomodoroWorkMinutes}m focus · ${settings.pomodoroBreakMinutes}m break · ${settings.pomodoroLongBreakMinutes}m long',
                onTap: () => _showPomodoroPicker(context),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const AppSectionLabel('Notifications'),
          AppListGroup(
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                secondary: Icon(
                  Icons.notifications_none_rounded,
                  size: 21,
                  color: scheme.onSurfaceVariant,
                ),
                title: const Text(
                  'Daily Reminders',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Digest of due reviews',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                value: settings.dailyRemindersEnabled,
                onChanged: (bool value) async {
                  if (value) {
                    await NotificationService()
                        .requestPermissions(requestExactAlarms: true);
                  }
                  await settingsNotifier.updateDailyRemindersEnabled(value);
                },
              ),
              if (settings.dailyRemindersEnabled)
                AppListRow(
                  title: 'Reminder Time',
                  showChevron: false,
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Text(
                      settings.dailyReminderTime,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  onTap: () async {
                    final parts = settings.dailyReminderTime.split(':');
                    final initialTime = TimeOfDay(
                      hour: int.tryParse(parts[0]) ?? 9,
                      minute:
                          int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
                    );

                    final newTime = await showTimePicker(
                      context: context,
                      initialTime: initialTime,
                    );

                    if (newTime != null) {
                      final formattedTime =
                          '${newTime.hour.toString().padLeft(2, '0')}:${newTime.minute.toString().padLeft(2, '0')}';
                      await settingsNotifier
                          .updateDailyReminderTime(formattedTime);
                    }
                  },
                ),
            ],
          ),
          const SizedBox(height: 24),
          const AppSectionLabel('Data & Backup'),
          AppListGroup(
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                secondary: Icon(
                  Icons.history_rounded,
                  size: 21,
                  color: scheme.onSurfaceVariant,
                ),
                title: const Text(
                  'Daily Auto-Backup',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Keeps latest 3 local ZIP snapshots',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                value: settings.autoBackupEnabled,
                onChanged: (v) => settingsNotifier.updateAutoBackupEnabled(v),
              ),
              AppListRow(
                title: 'Restore Auto-Backup',
                onTap: () => _showAutoBackupsSheet(context),
              ),
              AppListRow(
                icon: Icons.file_download_outlined,
                title: 'Export Backup (.zip)',
                subtitle: 'Database and attached materials',
                onTap: () async {
                  try {
                    await ref.read(backupServiceProvider).exportDatabase();
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            userFriendlyError(
                              e,
                              fallback:
                                  'Could not export backup. Please try again.',
                            ),
                          ),
                        ),
                      );
                    }
                  }
                },
              ),
              AppListRow(
                icon: Icons.file_upload_outlined,
                iconColor: AppColors.error,
                title: 'Import Backup (.zip / .sqlite)',
                titleColor: AppColors.error,
                subtitle: 'Replaces current database and materials',
                onTap: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (dialogCtx) => AlertDialog(
                      title: const Text('Import Backup?'),
                      content: const Text(
                        'This replaces your current StudyMap database with the selected backup. This cannot be undone.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dialogCtx).pop(false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(dialogCtx).pop(true),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.error,
                          ),
                          child: const Text('Import & Replace'),
                        ),
                      ],
                    ),
                  );

                  if (confirm != true || !context.mounted) return;

                  try {
                    final success =
                        await ref.read(backupServiceProvider).importDatabase();
                    if (success && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Backup restored successfully.'),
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
                                  'Could not import backup. Make sure you picked a valid StudyMap backup.',
                            ),
                          ),
                        ),
                      );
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

  void _showDailyGoalPicker(BuildContext context, int currentGoal) {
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
}

class _ThemeSegment extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeSegment({
    required this.icon,
    required this.tooltip,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? scheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
            border: isSelected
                ? Border.all(color: scheme.outlineVariant)
                : null,
          ),
          child: Icon(
            icon,
            size: 17,
            color: isSelected ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _DurationSliderRow extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const _DurationSliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 84, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.toDouble().clamp(min.toDouble(), max.toDouble()),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: max - min,
            activeColor: Theme.of(context).colorScheme.primary,
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '${value}m',
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
