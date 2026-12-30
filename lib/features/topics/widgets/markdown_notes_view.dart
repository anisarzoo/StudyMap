import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

/// Lightweight pure-Dart Markdown renderer for topic notes.
///
/// Supports `#`/`##`/`###` headings, `**bold**`, `*italic*`, `` `code` ``,
/// unordered bullet items (`- ` / `* `), and interactive `- [ ]` / `- [x]`
/// checklist items.
class MarkdownNotesView extends StatelessWidget {
  final String markdown;
  final void Function(int lineIndex, bool checked)? onToggleChecklist;

  const MarkdownNotesView({
    super.key,
    required this.markdown,
    this.onToggleChecklist,
  });

  /// Returns a copy of [source] with the checklist marker on [lineIndex]
  /// toggled to [checked].
  static String toggleChecklistLine(
    String source,
    int lineIndex,
    bool checked,
  ) {
    final usesCrlf = source.contains('\r\n');
    final lines = source.split(RegExp(r'\r?\n'));
    if (lineIndex < 0 || lineIndex >= lines.length) return source;

    final line = lines[lineIndex];
    final updated = line.replaceFirstMapped(
      RegExp(r'^(\s*[-*]\s+)\[[ xX]\]'),
      (match) => '${match.group(1)}[${checked ? 'x' : ' '}]',
    );
    lines[lineIndex] = updated;
    return lines.join(usesCrlf ? '\r\n' : '\n');
  }

  @override
  Widget build(BuildContext context) {
    final lines = markdown.split(RegExp(r'\r?\n'));
    final colorScheme = Theme.of(context).colorScheme;
    final widgets = <Widget>[];

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.trim().isEmpty) {
        widgets.add(const SizedBox(height: 8));
        continue;
      }

      // Checklist item: - [ ] or - [x]
      final checklistMatch =
          RegExp(r'^(\s*)[-*]\s+\[([ xX])\]\s*(.*)$').firstMatch(line);
      if (checklistMatch != null) {
        final indent = (checklistMatch.group(1)?.length ?? 0) * 6.0;
        final isChecked = checklistMatch.group(2)!.toLowerCase() == 'x';
        final text = checklistMatch.group(3) ?? '';
        final lineIndex = i;

        widgets.add(
          Padding(
            padding: EdgeInsets.only(left: indent, bottom: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onToggleChecklist == null
                  ? null
                  : () => onToggleChecklist!(lineIndex, !isChecked),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: isChecked,
                        activeColor: AppColors.primary,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        onChanged: onToggleChecklist == null
                            ? null
                            : (val) =>
                                onToggleChecklist!(lineIndex, val ?? !isChecked),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: _InlineMarkdownText(
                          text: text,
                          baseStyle: TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: isChecked
                                ? colorScheme.onSurfaceVariant
                                : colorScheme.onSurface,
                            decoration: isChecked
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        continue;
      }

      // Headings
      final h3Match = RegExp(r'^###\s+(.*)$').firstMatch(line);
      if (h3Match != null) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: _InlineMarkdownText(
              text: h3Match.group(1)!,
              baseStyle: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                height: 1.4,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        );
        continue;
      }
      final h2Match = RegExp(r'^##\s+(.*)$').firstMatch(line);
      if (h2Match != null) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 6),
            child: _InlineMarkdownText(
              text: h2Match.group(1)!,
              baseStyle: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                height: 1.35,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        );
        continue;
      }
      final h1Match = RegExp(r'^#\s+(.*)$').firstMatch(line);
      if (h1Match != null) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 8),
            child: _InlineMarkdownText(
              text: h1Match.group(1)!,
              baseStyle: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                height: 1.3,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        );
        continue;
      }

      // Unordered bullets: - item or * item
      final bulletMatch = RegExp(r'^(\s*)[-*]\s+(.*)$').firstMatch(line);
      if (bulletMatch != null) {
        final indent = (bulletMatch.group(1)?.length ?? 0) * 6.0;
        widgets.add(
          Padding(
            padding: EdgeInsets.only(left: indent + 6, bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '•  ',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                    height: 1.5,
                  ),
                ),
                Expanded(
                  child: _InlineMarkdownText(
                    text: bulletMatch.group(2)!,
                    baseStyle: TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      // Normal paragraph line
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: _InlineMarkdownText(
            text: line,
            baseStyle: TextStyle(
              fontSize: 15,
              height: 1.6,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }
}

class _InlineMarkdownText extends StatelessWidget {
  final String text;
  final TextStyle baseStyle;

  const _InlineMarkdownText({
    required this.text,
    required this.baseStyle,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final spans = _parseInline(text, baseStyle, colorScheme);
    return Text.rich(TextSpan(children: spans));
  }

  List<InlineSpan> _parseInline(
    String input,
    TextStyle style,
    ColorScheme colorScheme,
  ) {
    final spans = <InlineSpan>[];
    final pattern = RegExp(
      r'(`[^`]+`|\*\*[^*]+\*\*|\*[^*]+\*)',
    );
    int lastEnd = 0;

    for (final match in pattern.allMatches(input)) {
      if (match.start > lastEnd) {
        spans.add(
          TextSpan(text: input.substring(lastEnd, match.start), style: style),
        );
      }

      final token = match.group(0)!;
      if (token.startsWith('`') && token.endsWith('`')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: style.copyWith(
              fontFamily: 'monospace',
              fontSize: (style.fontSize ?? 15) * 0.92,
              backgroundColor:
                  colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
            ),
          ),
        );
      } else if (token.startsWith('**') && token.endsWith('**')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: style.copyWith(fontWeight: FontWeight.bold),
          ),
        );
      } else if (token.startsWith('*') && token.endsWith('*')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: style.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      }
      lastEnd = match.end;
    }

    if (lastEnd < input.length) {
      spans.add(TextSpan(text: input.substring(lastEnd), style: style));
    }

    return spans;
  }
}

