import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/error_utils.dart';
import '../../../data/repositories/topic_repository.dart';

class TopicNotesScreen extends ConsumerStatefulWidget {
  final String topicId;

  const TopicNotesScreen({super.key, required this.topicId});

  @override
  ConsumerState<TopicNotesScreen> createState() => _TopicNotesScreenState();
}

class _TopicNotesScreenState extends ConsumerState<TopicNotesScreen> {
  final _controller = TextEditingController();
  String _initialText = '';
  bool _isSaving = false;
  bool _initialized = false;

  bool get _hasUnsavedChanges => _initialized && _controller.text != _initialText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _wrapSelection(String prefix, String suffix, String placeholder) {
    final value = _controller.value;
    final text = value.text;
    final selection = value.selection;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final selected = start < end ? text.substring(start, end) : placeholder;
    final replacement = '$prefix$selected$suffix';

    final newText = text.replaceRange(start, end, replacement);
    final cursorOffset = start + prefix.length + selected.length;
    _controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }

  void _insertLinePrefix(String prefix) {
    final value = _controller.value;
    final text = value.text;
    final cursor = value.selection.isValid ? value.selection.start : text.length;
    final lineStart = cursor == 0 ? 0 : text.lastIndexOf('\n', cursor - 1) + 1;
    final newText = text.replaceRange(lineStart, lineStart, prefix);
    _controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: cursor + prefix.length),
    );
  }

  Future<bool> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Discard unsaved changes?'),
        content: const Text('You have unsaved edits to these notes.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Keep Editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return discard == true;
  }

  Future<void> _saveNotes() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final topic =
          await ref.read(topicRepositoryProvider).getTopic(widget.topicId);
      if (topic != null) {
        final updatedTopic = topic.copyWith(notes: _controller.text);
        await ref.read(topicRepositoryProvider).updateTopic(updatedTopic);
        _initialText = _controller.text;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notes saved.')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFriendlyError(
                e,
                fallback: 'Could not save notes. Please try again.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final topicAsync = ref.watch(topicFutureProvider(widget.topicId));
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await _confirmDiscard();
        if (discard && context.mounted) {
          context.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              if (_hasUnsavedChanges) {
                final discard = await _confirmDiscard();
                if (discard && context.mounted) {
                  context.pop();
                }
              } else {
                context.pop();
              }
            },
          ),
          title: const Text(
            'Topic Notes',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            if (_isSaving)
              const Padding(
                padding: EdgeInsets.only(right: 16.0),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else
              TextButton(
                onPressed: _saveNotes,
                child: const Text(
                  'Save',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        body: topicAsync.when(
          data: (topic) {
            if (topic == null) {
              return const Center(child: Text('Topic not found.'));
            }

            if (!_initialized) {
              _initialText = topic.notes ?? '';
              _controller.text = _initialText;
              _initialized = true;
            }

            return Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: TextField(
                      controller: _controller,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      decoration: InputDecoration(
                        hintText:
                            'Write Markdown notes for ${topic.name} here...\nUse # Heading, **bold**, - bullet, - [ ] checklist',
                        hintStyle: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        border: InputBorder.none,
                      ),
                      style: const TextStyle(fontSize: 16, height: 1.5),
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.45),
                      border: Border(
                        top: BorderSide(
                          color: Theme.of(context)
                              .dividerColor
                              .withValues(alpha: 0.3),
                        ),
                      ),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _ToolbarButton(
                            label: 'H',
                            tooltip: 'Heading',
                            onTap: () => _insertLinePrefix('## '),
                          ),
                          _ToolbarButton(
                            label: 'B',
                            tooltip: 'Bold',
                            bold: true,
                            onTap: () => _wrapSelection('**', '**', 'bold'),
                          ),
                          _ToolbarButton(
                            label: 'I',
                            tooltip: 'Italic',
                            italic: true,
                            onTap: () => _wrapSelection('*', '*', 'italic'),
                          ),
                          _ToolbarButton(
                            icon: Icons.code_rounded,
                            tooltip: 'Inline code',
                            onTap: () => _wrapSelection('`', '`', 'code'),
                          ),
                          _ToolbarButton(
                            icon: Icons.check_box_outlined,
                            tooltip: 'Checklist item',
                            onTap: () => _insertLinePrefix('- [ ] '),
                          ),
                          _ToolbarButton(
                            icon: Icons.format_list_bulleted_rounded,
                            tooltip: 'Bullet item',
                            onTap: () => _insertLinePrefix('- '),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Center(
            child: Text('Could not load notes. Please try again.'),
          ),
        ),
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final String tooltip;
  final bool bold;
  final bool italic;
  final VoidCallback onTap;

  const _ToolbarButton({
    this.label,
    this.icon,
    required this.tooltip,
    this.bold = false,
    this.italic = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: icon != null
          ? Icon(icon, size: 20)
          : Text(
              label!,
              style: TextStyle(
                fontSize: 16,
                fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
                fontStyle: italic ? FontStyle.italic : FontStyle.normal,
              ),
            ),
    );
  }
}
