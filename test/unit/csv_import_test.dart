import 'package:flutter_test/flutter_test.dart';
import 'package:studymap/core/utils/csv_import_utils.dart';

void main() {
  group('parseFlashcardsCsv', () {
    test('parses basic CSV and skips obvious header row', () {
      const raw = '''
front,back,hint
What is velocity?,Displacement over time,Vector
What is speed?,Distance over time,
''';
      final rows = parseFlashcardsCsv(raw);
      expect(rows.length, 2);
      expect(rows[0].front, 'What is velocity?');
      expect(rows[0].back, 'Displacement over time');
      expect(rows[0].hint, 'Vector');
      expect(rows[1].front, 'What is speed?');
      expect(rows[1].back, 'Distance over time');
      expect(rows[1].hint, isNull);
    });

    test('auto-detects TSV delimiter', () {
      const raw = 'Force\tmass x acceleration\tNewton 2nd\nWork\tF · d';
      final rows = parseFlashcardsCsv(raw);
      expect(rows.length, 2);
      expect(rows[0].front, 'Force');
      expect(rows[0].back, 'mass x acceleration');
      expect(rows[0].hint, 'Newton 2nd');
      expect(rows[1].hint, isNull);
    });

    test('supports RFC-4180 quoted commas, escaped quotes, and newlines', () {
      const raw =
          '"Newton, Isaac","Defined ""three"" laws\nof motion","Classic mechanics"\n'
          '\n'
          'IncompleteRowWithoutBack\n'
          'Valid,Answer';
      final rows = parseFlashcardsCsv(raw);
      expect(rows.length, 2);
      expect(rows[0].front, 'Newton, Isaac');
      expect(rows[0].back, 'Defined "three" laws\nof motion');
      expect(rows[0].hint, 'Classic mechanics');
      expect(rows[1].front, 'Valid');
      expect(rows[1].back, 'Answer');
    });

    test('returns empty list for blank input', () {
      expect(parseFlashcardsCsv('   \r\n  '), isEmpty);
    });
  });
}

