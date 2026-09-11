import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/repositories/daily_summary_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:studymap/app/theme/app_colors.dart';
import '../providers/timer_provider.dart';
import '../../../data/repositories/topic_repository.dart';
import '../../../data/repositories/section_repository.dart';
import '../../../data/repositories/subject_repository.dart';
import '../providers/ambient_sound_provider.dart';
import 'start_focus_dialog.dart';

class FocusScreen extends ConsumerWidget {
  const FocusScreen({super.key});

  String _formatTime(int seconds) {
    if (seconds < 0) seconds = 0;
    final m = (seconds / 60).floor().toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timerState = ref.watch(timerProvider);
    final timerNotifier = ref.read(timerProvider.notifier);
    
    int displaySeconds = timerState.elapsedSeconds;
    double progress = 0.0;
    
    if (timerState.hasSession && timerState.currentSession!.targetDurationSeconds != null) {
      final target = timerState.currentSession!.targetDurationSeconds!;
      displaySeconds = target - timerState.elapsedSeconds;
      if (displaySeconds < 0) displaySeconds = 0;
      progress = timerState.elapsedSeconds / target;
      if (progress > 1.0) progress = 1.0;
    }

    final isSessionActive = timerState.hasSession;

    Future<bool> confirmLeave() async {
      final leave = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Focus session is running'),
          content: const Text('Are you sure you want to leave? Your timer will keep running in the background.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Continue Session'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Leave'),
            ),
          ],
        ),
      );
      return leave == true;
    }

    return PopScope(
      canPop: !isSessionActive,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final leave = await confirmLeave();
        if (leave && context.mounted) {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/home');
          }
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.primary,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          iconTheme: const IconThemeData(color: Colors.white),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
            onPressed: () async {
              if (isSessionActive) {
                final leave = await confirmLeave();
                if (leave && context.mounted) {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/home');
                  }
                }
              } else {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/home');
                }
              }
            },
          ),
          title: const Text(
            'Focus Session',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 18),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.music_note, color: Colors.white),
              onPressed: () => _showAmbientSoundPicker(context, ref),
            ),
          ],
        ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 24),
            
            // Topic Info
            if (timerState.hasSession)
                Consumer(
                  builder: (context, ref, child) {
                    final topicId = timerState.currentSession!.topicId;
                    final topicAsync = ref.watch(topicFutureProvider(topicId));
                    return topicAsync.when(
                      data: (topic) {
                        if (topic == null) return const Text('Unknown Topic', style: TextStyle(color: Colors.white));
                        
                        final sectionAsync = ref.watch(sectionFutureProvider(topic.sectionId));
                        return sectionAsync.when(
                          data: (section) {
                            if (section == null) return const SizedBox.shrink();
                            final subjectAsync = ref.watch(subjectFutureProvider(section.subjectId));
                            
                            return subjectAsync.when(
                              data: (subject) {
                                return Column(
                                  children: [
                                    Text(
                                      subject?.name ?? 'Unknown Subject',
                                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      topic.name,
                                      style: const TextStyle(
                                        color: Colors.white, 
                                        fontSize: 28, 
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        timerState.currentSession!.activityType.name,
                                        style: const TextStyle(color: Colors.white, fontSize: 13),
                                      ),
                                    ),
                                  ],
                                );
                              },
                              loading: () => const SizedBox.shrink(),
                              error: (_, _) => const SizedBox.shrink(),
                            );
                          },
                          loading: () => const Center(child: CircularProgressIndicator(color: Colors.white)),
                          error: (_, _) => const Text('Error loading subject', style: TextStyle(color: Colors.white)),
                        );
                      },
                      loading: () => const Center(child: CircularProgressIndicator(color: Colors.white)),
                      error: (_, stack) => const Text('Error loading topic', style: TextStyle(color: Colors.white)),
                    );
                  },
                )
            else
              const Text('No Active Session', style: TextStyle(color: Colors.white, fontSize: 24)),
              
            const Spacer(),
            
            // Timer Circle
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 260,
                  height: 260,
                  child: CircularProgressIndicator(
                    value: timerState.hasSession 
                        ? (timerState.currentSession!.targetDurationSeconds != null ? progress : 0.0) 
                        : 0.0,
                    strokeWidth: 14,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.amber.shade400),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatTime(displaySeconds),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 64,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Focus Time',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ],
                ),
              ],
            ),
            
            const SizedBox(height: 56),
            
            // Play/Pause Button (Only show if there is a session)
            if (timerState.hasSession)
              ElevatedButton.icon(
                onPressed: () {
                  if (timerState.isRunning) {
                    timerNotifier.pause();
                  } else {
                    timerNotifier.resume();
                  }
                },
                icon: Icon(
                  timerState.isRunning ? Icons.pause : Icons.play_arrow,
                  color: AppColors.primary,
                  size: 20,
                ),
                label: Text(
                  timerState.isRunning ? 'Pause' : 'Resume',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              )
            else
              ElevatedButton(
                onPressed: () {
                  StartFocusDialog.show(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  'Choose a Topic to Study',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            
            const Spacer(),
            
            // Session Info
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48.0),
              child: Consumer(
                builder: (context, ref, child) {
                  final todaySummaryAsync = ref.watch(todaySummaryProvider);
                  return todaySummaryAsync.when(
                    data: (summary) {
                      final sessions = summary?.sessionsCompleted ?? 0;
                      final totalSec = summary?.totalStudySeconds ?? 0;
                      
                      String timeStr = '0m';
                      if (totalSec > 0) {
                        final h = totalSec ~/ 3600;
                        final m = (totalSec % 3600) ~/ 60;
                        timeStr = h > 0 ? '${h}h ${m}m' : '${m}m';
                      }

                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            children: [
                              const Text('Sessions', style: TextStyle(color: Colors.white70, fontSize: 12)),
                              const SizedBox(height: 4),
                              Text('$sessions', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          Column(
                            children: [
                              const Text('Today', style: TextStyle(color: Colors.white70, fontSize: 12)),
                              const SizedBox(height: 4),
                              Text(timeStr, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ],
                      );
                    },
                    loading: () => const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        CircularProgressIndicator(color: Colors.white70),
                      ],
                    ),
                    error: (error, stackTrace) => const SizedBox(),
                  );
                },
              ),
            ),
            
            const SizedBox(height: 24),
            const Divider(color: Colors.white24, height: 1),
            
            // Bottom Actions (Only enabled if there is a session)
            Opacity(
              opacity: timerState.hasSession ? 1.0 : 0.5,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _BottomAction(
                          icon: Icons.check_box_outlined,
                          label: 'Finish',
                          onTap: () {
                            if (timerState.hasSession) {
                              _onFinishSession(context, ref, timerState);
                            }
                          },
                        ),
                        _BottomAction(
                          icon: Icons.edit_document,
                          label: 'Notes',
                          onTap: () {
                            if (timerState.hasSession) {
                              final topicId = timerState.currentSession!.topicId;
                              context.push('/topic-notes/$topicId');
                            }
                          },
                        ),
                        _BottomAction(
                          icon: Icons.style_outlined,
                          label: 'Flashcards',
                          onTap: () {
                            context.push('/flashcards');
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54),
                      tooltip: 'Leave session',
                      onPressed: () async {
                        if (isSessionActive) {
                          final leave = await confirmLeave();
                          if (leave && context.mounted) {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go('/home');
                            }
                          }
                        } else {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/home');
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  void _onFinishSession(BuildContext context, WidgetRef ref, TimerState timerState) async {
    final session = timerState.currentSession;
    final elapsed = timerState.elapsedSeconds;
    if (session == null) return;

    final topic = await ref.read(topicRepositoryProvider).getTopic(session.topicId);
    final section = topic != null ? await ref.read(sectionRepositoryProvider).getSection(topic.sectionId) : null;
    final subject = section != null ? await ref.read(subjectRepositoryProvider).getSubject(section.subjectId) : null;

    // Stop timer and persist session
    await ref.read(timerProvider.notifier).stop();

    if (!context.mounted) return;

    final minutes = (elapsed / 60).round();
    final timeDisplay = minutes > 0 ? '$minutes minutes' : '$elapsed seconds';

    await showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Theme.of(sheetCtx).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.celebration_rounded, size: 38, color: Colors.amber),
            ),
            const SizedBox(height: 16),
            const Text(
              'Session Complete! 🎉',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Great work staying focused.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  if (subject != null)
                    Text(
                      subject.name.toUpperCase(),
                      style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    topic?.name ?? 'Study Topic',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          session.activityType.name,
                          style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('•', style: TextStyle(color: Colors.grey.shade400)),
                      const SizedBox(width: 8),
                      Text(
                        timeDisplay,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                if (topic != null && subject != null)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        context.push('/subjects/${subject.id}/topics/${topic.id}');
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('View Topic', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                if (topic != null && subject != null) const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      context.go('/home');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Done', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAmbientSoundPicker(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Consumer(
          builder: (context, ref, _) {
            final state = ref.watch(ambientSoundProvider);
            final notifier = ref.read(ambientSoundProvider.notifier);

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Focus Sounds',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: availableAmbientSounds.length,
                        itemBuilder: (context, index) {
                          final sound = availableAmbientSounds[index];
                          final isSelected = state.selectedSound.id == sound.id;
                          return ListTile(
                            leading: Icon(
                              sound.id == 'none' ? Icons.volume_off_rounded : Icons.music_note_rounded,
                              color: isSelected ? AppColors.primary : Colors.grey,
                            ),
                            title: Text(
                              sound.name,
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected ? AppColors.primary : null,
                              ),
                            ),
                            trailing: isSelected ? const Icon(Icons.check, color: AppColors.primary) : null,
                            onTap: () {
                              notifier.selectSound(sound);
                            },
                          );
                        },
                      ),
                    ),
                    if (state.selectedSound.id != 'none') ...[
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Row(
                          children: [
                            const Icon(Icons.volume_down_rounded, color: Colors.grey),
                            Expanded(
                              child: Slider(
                                value: state.volume,
                                onChanged: (val) => notifier.setVolume(val),
                                activeColor: AppColors.primary,
                              ),
                            ),
                            const Icon(Icons.volume_up_rounded, color: Colors.grey),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _BottomAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _BottomAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      splashColor: Colors.white24,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
