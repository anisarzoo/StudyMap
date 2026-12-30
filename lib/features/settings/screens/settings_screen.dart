import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/duration_utils.dart';
import '../../../core/utils/error_utils.dart';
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Automatic Local Backups',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
                    subtitle: Text('${b.name} • ${formatFileSizeBytes(b.sizeBytes)}'),
                    trailing: TextButton(
                      onPressed: () async {
                        Navigator.pop(sheetCtx);
                        try {
                          await service.restoreFromFile(b.file);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Backup restored successfully.'),
                                backgroundColor: AppColors.success,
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
            ElevatedButton(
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

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.w500, fontSize: 24),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 8.0, bottom: 8.0),
            child: Text(
              'APPEARANCE',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),
          _buildSettingsGroup([
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: Icon(
                Icons.dark_mode_rounded,
                color: Colors.purple.shade400,
                size: 28,
              ),
              title: const Text(
                'Theme',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildThemeIconButton(
                    icon: Icons.brightness_auto_rounded,
                    tooltip: 'System theme',
                    mode: ThemeMode.system,
                    currentMode: settings.themeMode,
                    onTap: () =>
                        settingsNotifier.updateThemeMode(ThemeMode.system),
                  ),
                  const SizedBox(width: 8),
                  _buildThemeIconButton(
                    icon: Icons.light_mode_rounded,
                    tooltip: 'Light theme',
                    mode: ThemeMode.light,
                    currentMode: settings.themeMode,
                    onTap: () =>
                        settingsNotifier.updateThemeMode(ThemeMode.light),
                  ),
                  const SizedBox(width: 8),
                  _buildThemeIconButton(
                    icon: Icons.dark_mode_rounded,
                    tooltip: 'Dark theme',
                    mode: ThemeMode.dark,
                    currentMode: settings.themeMode,
                    onTap: () =>
                        settingsNotifier.updateThemeMode(ThemeMode.dark),
                  ),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.only(left: 8.0, bottom: 8.0),
            child: Text(
              'STUDY GOALS & TIMER',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),
          _buildSettingsGroup([
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: const Icon(
                Icons.track_changes_rounded,
                color: AppColors.warning,
                size: 28,
              ),
              title: const Text(
                'Daily Goal',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${settings.dailyGoalMinutes} min',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right),
                ],
              ),
              onTap: () => _showDailyGoalPicker(
                context,
                settings.dailyGoalMinutes,
              ),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: const Icon(
                Icons.av_timer_rounded,
                color: AppColors.primary,
                size: 28,
              ),
              title: const Text(
                'Pomodoro Intervals',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              subtitle: Text(
                '${settings.pomodoroWorkMinutes}m / ${settings.pomodoroBreakMinutes}m / ${settings.pomodoroLongBreakMinutes}m',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showPomodoroPicker(context),
            ),
          ]),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.only(left: 8.0, bottom: 8.0),
            child: Text(
              'NOTIFICATIONS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),
          _buildSettingsGroup([
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              title: const Text(
                'Daily Reminders',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              subtitle: const Text(
                'Remind me about due reviews',
                style: TextStyle(fontSize: 12),
              ),
              secondary: const Icon(
                Icons.notifications_active_rounded,
                color: AppColors.warning,
                size: 28,
              ),
              value: settings.dailyRemindersEnabled,
              activeTrackColor: AppColors.primary.withValues(alpha: 0.5),
              activeThumbColor: AppColors.primary,
              onChanged: (bool value) async {
                if (value) {
                  await NotificationService()
                      .requestPermissions(requestExactAlarms: true);
                }
                await settingsNotifier.updateDailyRemindersEnabled(value);
              },
            ),
            if (settings.dailyRemindersEnabled)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                leading: const SizedBox(width: 28, height: 28),
                title: const Text(
                  'Reminder Time',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    settings.dailyReminderTime,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                onTap: () async {
                  final parts = settings.dailyReminderTime.split(':');
                  final initialTime = TimeOfDay(
                    hour: int.tryParse(parts[0]) ?? 9,
                    minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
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
          ]),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.only(left: 8.0, bottom: 8.0),
            child: Text(
              'DATA & BACKUP',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),
          _buildSettingsGroup([
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              secondary: const Icon(
                Icons.history_rounded,
                color: AppColors.info,
                size: 28,
              ),
              title: const Text(
                'Daily Auto-Backup',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              subtitle: const Text(
                'Keep latest 3 local ZIP snapshots',
                style: TextStyle(fontSize: 12),
              ),
              value: settings.autoBackupEnabled,
              activeThumbColor: AppColors.primary,
              onChanged: (v) => settingsNotifier.updateAutoBackupEnabled(v),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: const SizedBox(width: 28, height: 28),
              title: const Text(
                'Restore Auto-Backup',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showAutoBackupsSheet(context),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: const Icon(
                Icons.cloud_download_rounded,
                color: AppColors.success,
                size: 28,
              ),
              title: const Text(
                'Export Full Backup (.zip)',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              subtitle: const Text(
                'Includes database & attached materials',
                style: TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right),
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
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: const Icon(
                Icons.cloud_upload_rounded,
                color: AppColors.error,
                size: 28,
              ),
              title: const Text(
                'Import Backup (.zip / .sqlite)',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              subtitle: const Text(
                'Restore database and materials from backup',
                style: TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (dialogCtx) => AlertDialog(
                    title: const Text('Import Backup?'),
                    content: const Text(
                      'This will permanently replace your current StudyMap database with the selected backup. This cannot be undone.',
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
                        backgroundColor: AppColors.success,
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
          ]),
        ],
      ),
    );
  }

  void _showDailyGoalPicker(BuildContext context, int currentGoal) {
    const options = [30, 60, 90, 120, 150, 180, 240, 300, 360, 420, 480, 600, 720];
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Daily Study Goal',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
                              isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check, color: AppColors.primary)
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

  Widget _buildSettingsGroup(List<Widget> items) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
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
              if (!isLast) const Divider(height: 1, indent: 64),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildThemeIconButton({
    required IconData icon,
    required String tooltip,
    required ThemeMode mode,
    required ThemeMode currentMode,
    required VoidCallback onTap,
  }) {
    final isSelected = mode == currentMode;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary.withValues(alpha: 0.35)
                  : Colors.transparent,
            ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: isSelected ? AppColors.primary : null,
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
            activeColor: AppColors.primary,
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '${value}m',
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
