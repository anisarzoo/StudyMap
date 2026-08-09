import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/settings_provider.dart';
import '../../auth/services/auth_service.dart';
import '../../../core/services/backup_service.dart';
import '../../../app/theme/app_colors.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isLinking = false;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Settings',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w500, fontSize: 24),
        ),
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 8.0, bottom: 8.0),
            child: Text(
              'ACCOUNT',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: Colors.black54,
              ),
            ),
          ),
          _buildSettingsGroup([
            Consumer(
              builder: (context, ref, child) {
                final authState = ref.watch(authStateProvider);
                
                return authState.when(
                  data: (user) {
                    final isAnonymous = user?.isAnonymous ?? true;
                    
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.person_rounded, color: Colors.blue.shade400, size: 20),
                      ),
                      title: Text(isAnonymous ? 'Guest Account' : (user?.robustDisplayName ?? 'Google Account'), style: const TextStyle(fontWeight: FontWeight.w500)),
                      subtitle: Text(isAnonymous ? 'Tap to link with Google' : (user?.robustEmail ?? 'Linked'), style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                      trailing: _isLinking
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(isAnonymous ? Icons.link_rounded : Icons.logout_rounded, color: isAnonymous ? Colors.blue : Colors.red),
                      onTap: _isLinking
                          ? null
                          : () async {
                              final authService = ref.read(authServiceProvider);
                              try {
                                if (isAnonymous) {
                                  setState(() {
                                    _isLinking = true;
                                  });
                                  await authService.linkWithGoogle();
                                } else {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Unlink Google?'),
                                      content: const Text('This will sign you out and convert your account back to a Guest account.'),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.of(context).pop(false),
                                          child: const Text('Cancel'),
                                        ),
                                        TextButton(
                                          onPressed: () => Navigator.of(context).pop(true),
                                          style: TextButton.styleFrom(foregroundColor: Colors.red),
                                          child: const Text('Sign Out'),
                                        ),
                                      ],
                                    ),
                                  );

                                  if (confirm == true) {
                                    setState(() {
                                      _isLinking = true;
                                    });
                                    await authService.signOut();
                                  }
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                                }
                              } finally {
                                if (mounted) {
                                  setState(() {
                                    _isLinking = false;
                                  });
                                }
                              }
                            },
                    );
                  },
                  loading: () => const ListTile(title: Text('Loading account...')),
                  error: (err, stack) => ListTile(title: Text('Auth Error', style: TextStyle(color: Colors.red))),
                );
              },
            ),
          ]),
          
          const SizedBox(height: 24),

          const Padding(
            padding: EdgeInsets.only(left: 8.0, bottom: 8.0),
            child: Text(
              'APPEARANCE',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: Colors.black54,
              ),
            ),
          ),
          _buildSettingsGroup([
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.dark_mode_rounded, color: Colors.purple.shade400, size: 20),
              ),
              title: const Text('Theme', style: TextStyle(fontWeight: FontWeight.w500)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildThemeIconButton(
                    icon: Icons.brightness_auto_rounded,
                    mode: ThemeMode.system,
                    currentMode: settings.themeMode,
                    onTap: () => settingsNotifier.updateThemeMode(ThemeMode.system),
                  ),
                  const SizedBox(width: 8),
                  _buildThemeIconButton(
                    icon: Icons.light_mode_rounded,
                    mode: ThemeMode.light,
                    currentMode: settings.themeMode,
                    onTap: () => settingsNotifier.updateThemeMode(ThemeMode.light),
                  ),
                  const SizedBox(width: 8),
                  _buildThemeIconButton(
                    icon: Icons.dark_mode_rounded,
                    mode: ThemeMode.dark,
                    currentMode: settings.themeMode,
                    onTap: () => settingsNotifier.updateThemeMode(ThemeMode.dark),
                  ),
                ],
              ),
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
                color: Colors.black54,
              ),
            ),
          ),
          _buildSettingsGroup([
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              title: const Text('Daily Reminders', style: TextStyle(fontWeight: FontWeight.w500)),
              subtitle: Text('Remind me about due reviews', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              secondary: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.notifications_active_rounded, color: Colors.orange.shade400, size: 20),
              ),
              value: settings.dailyRemindersEnabled,
              activeTrackColor: AppColors.primary.withValues(alpha: 0.5),
              activeThumbColor: AppColors.primary,
              onChanged: (bool value) {
                settingsNotifier.updateDailyRemindersEnabled(value);
              },
            ),
            if (settings.dailyRemindersEnabled)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const SizedBox(width: 20, height: 20), // Placeholder to align
                ),
                title: const Text('Reminder Time', style: TextStyle(fontWeight: FontWeight.w500)),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    settings.dailyReminderTime,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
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
                    final formattedTime = '${newTime.hour.toString().padLeft(2, '0')}:${newTime.minute.toString().padLeft(2, '0')}';
                    settingsNotifier.updateDailyReminderTime(formattedTime);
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
                color: Colors.black54,
              ),
            ),
          ),
          _buildSettingsGroup([
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.cloud_download_rounded, color: Colors.green.shade400, size: 20),
              ),
              title: const Text('Export Data', style: TextStyle(fontWeight: FontWeight.w500)),
              trailing: const Icon(Icons.chevron_right, color: Colors.black26),
              onTap: () async {
                try {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Preparing export...')),
                  );
                  await ref.read(backupServiceProvider).exportDatabase();
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.cloud_upload_rounded, color: Colors.red.shade400, size: 20),
              ),
              title: const Text('Import Data', style: TextStyle(fontWeight: FontWeight.w500)),
              subtitle: Text('Restore from backup file', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              trailing: const Icon(Icons.chevron_right, color: Colors.black26),
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Import Data?'),
                    content: const Text('This will PERMANENTLY overwrite all your current data with the backup file. This cannot be undone. \n\nYou will need to restart the app after a successful import.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: TextButton.styleFrom(foregroundColor: Colors.red),
                        child: const Text('Import & Overwrite'),
                      ),
                    ],
                  ),
                );

                if (confirm != true) return;

                if (!context.mounted) return;

                try {
                  final success = await ref.read(backupServiceProvider).importDatabase();
                  if (success && context.mounted) {
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (context) => AlertDialog(
                        title: const Text('Import Successful 🎉'),
                        content: const Text('Your data has been restored. Please force close and restart StudyMap to load your data.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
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

  Widget _buildSettingsGroup(List<Widget> items) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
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
              if (!isLast)
                const Divider(height: 1, indent: 64, color: Colors.black12),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildThemeIconButton({
    required IconData icon,
    required ThemeMode mode,
    required ThemeMode currentMode,
    required VoidCallback onTap,
  }) {
    final isSelected = mode == currentMode;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary.withValues(alpha: 0.3) : Colors.transparent,
          ),
        ),
        child: Icon(
          icon,
          size: 20,
          color: isSelected ? AppColors.primary : Colors.black45,
        ),
      ),
    );
  }
}
