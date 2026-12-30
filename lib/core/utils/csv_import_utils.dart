class ParsedFlashcardRow {
  final String front;
  final String back;
  final String? hint;

  const ParsedFlashcardRow({
    required this.front,
    required this.back,
    this.hint,
  });
}

/// Parses CSV or TSV flashcard content (`front,back[,hint]`).
/// Supports RFC-4180 double-quoted fields, embedded commas/newlines, and
/// skips blank lines and an obvious header row (`front,back`).
List<ParsedFlashcardRow> parseFlashcardsCsv(String raw) {
  final normalized = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
  if (normalized.isEmpty) return const [];

  // Auto-detect delimiter from the first non-empty line.
  final firstLine = normalized.split('\n').firstWhere(
        (l) => l.trim().isNotEmpty,
        orElse: () => '',
      );
  final delimiter =
      firstLine.contains('\t') && !firstLine.contains(',') ? '\t' : ',';

  final rows = _splitDelimitedRows(normalized, delimiter);
  final parsed = <ParsedFlashcardRow>[];

  for (int i = 0; i < rows.length; i++) {
    final fields = rows[i];
    if (fields.length < 2) continue;

    final front = fields[0].trim();
    final back = fields[1].trim();
    final hint = fields.length >= 3 ? fields[2].trim() : '';

    if (front.isEmpty || back.isEmpty) continue;

    if (i == 0 &&
        front.toLowerCase() == 'front' &&
        back.toLowerCase() == 'back') {
      continue;
    }

    parsed.add(
      ParsedFlashcardRow(
        front: front,
        back: back,
        hint: hint.isEmpty ? null : hint,
      ),
    );
  }

  return parsed;
}

List<List<String>> _splitDelimitedRows(String input, String delimiter) {
  final rows = <List<String>>[];
  var currentRow = <String>[];
  final buffer = StringBuffer();
  var inQuotes = false;

  for (int i = 0; i < input.length; i++) {
    final char = input[i];

    if (inQuotes) {
      if (char == '"') {
        if (i + 1 < input.length && input[i + 1] == '"') {
          buffer.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        buffer.write(char);
      }
    } else {
      if (char == '"' && buffer.isEmpty) {
        inQuotes = true;
      } else if (char == delimiter) {
        currentRow.add(buffer.toString());
        buffer.clear();
      } else if (char == '\n') {
        currentRow.add(buffer.toString());
        buffer.clear();
        if (currentRow.any((c) => c.trim().isNotEmpty)) {
          rows.add(currentRow);
        }
        currentRow = <String>[];
      } else {
        buffer.write(char);
      }
    }
  }

  currentRow.add(buffer.toString());
  if (currentRow.any((c) => c.trim().isNotEmpty)) {
    rows.add(currentRow);
  }

  return rows;
}

