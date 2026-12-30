import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studymap/core/enums/flashcard_status.dart';
import 'package:studymap/data/models/flashcard.dart';
import 'package:studymap/data/models/subject.dart';
import 'package:studymap/data/repositories/flashcard_repository.dart';
import 'package:studymap/data/repositories/subject_repository.dart';
import 'package:studymap/features/flashcards/providers/flashcards_provider.dart';
import 'package:studymap/features/flashcards/screens/flashcard_review_screen.dart';
import 'package:studymap/features/subjects/providers/subject_provider.dart';
import 'package:studymap/features/subjects/screens/archived_subjects_screen.dart';
import 'package:studymap/features/topics/widgets/markdown_notes_view.dart';

class _FakeSubjectRepository implements SubjectRepository {
  final Future<void> Function(String id) onUnarchive;

  _FakeSubjectRepository({required this.onUnarchive});

  @override
  Future<void> unarchiveSubject(String id) => onUnarchive(id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFlashcardRepository implements FlashcardRepository {
  final Future<void> Function(Flashcard card, FlashcardRating rating) onReview;

  _FakeFlashcardRepository({required this.onReview});

  @override
  Future<void> reviewFlashcard(
    Flashcard card,
    FlashcardRating rating, {
    DateTime? nowOverride,
  }) =>
      onReview(card, rating);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('MarkdownNotesView', () {
    testWidgets('renders markdown and triggers checklist toggle callback',
        (tester) async {
      int? toggledLine;
      bool? toggledValue;

      const sample = '# Heading\n- [ ] Read chapter\n- [x] Solve problems';
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MarkdownNotesView(
              markdown: sample,
              onToggleChecklist: (lineIndex, checked) {
                toggledLine = lineIndex;
                toggledValue = checked;
              },
            ),
          ),
        ),
      );

      expect(find.text('Heading'), findsOneWidget);
      expect(find.text('Read chapter'), findsOneWidget);
      expect(find.text('Solve problems'), findsOneWidget);

      await tester.tap(find.text('Read chapter'));
      expect(toggledLine, 1);
      expect(toggledValue, isTrue);

      final updated = MarkdownNotesView.toggleChecklistLine(sample, 1, true);
      expect(updated, '# Heading\n- [x] Read chapter\n- [x] Solve problems');
    });
  });

  group('ArchivedSubjectsScreen', () {
    testWidgets('shows archived subject, restores it, and shows empty state',
        (tester) async {
      final now = DateTime.utc(2026, 6, 1);
      final subject = Subject(
        id: 'sub-1',
        name: 'Astronomy',
        colorIndex: 1,
        iconName: 'public',
        sortOrder: 0,
        isArchived: true,
        createdAt: now,
        updatedAt: now,
      );

      final controller = StreamController<List<Subject>>();
      addTearDown(controller.close);
      String? restoredId;

      final fakeRepo = _FakeSubjectRepository(
        onUnarchive: (id) async {
          restoredId = id;
          controller.add(const []);
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            subjectRepositoryProvider.overrideWithValue(fakeRepo),
            archivedSubjectsProvider.overrideWith((ref) => controller.stream),
          ],
          child: const MaterialApp(home: ArchivedSubjectsScreen()),
        ),
      );

      controller.add([subject]);
      await tester.pumpAndSettle();

      expect(find.text('Astronomy'), findsOneWidget);

      await tester.tap(find.byTooltip('Restore subject'));
      await tester.pumpAndSettle();

      expect(restoredId, 'sub-1');
      expect(find.text('No archived subjects'), findsOneWidget);
    });
  });

  group('FlashcardReviewScreen', () {
    testWidgets(
        'snapshots queue without skipping cards, toggles hint, and flips card',
        (tester) async {
      final now = DateTime.utc(2026, 6, 1);
      final card1 = Flashcard(
        id: 'fc-1',
        topicId: 'top-1',
        front: 'Card One',
        back: 'Answer One',
        hint: 'First hint',
        status: FlashcardStatus.newCard,
        dueAt: now,
        createdAt: now,
        updatedAt: now,
      );
      final card2 = Flashcard(
        id: 'fc-2',
        topicId: 'top-1',
        front: 'Card Two',
        back: 'Answer Two',
        status: FlashcardStatus.newCard,
        dueAt: now,
        createdAt: now,
        updatedAt: now,
      );

      final remaining = <Flashcard>[card1, card2];
      final controller = StreamController<List<Flashcard>>();
      addTearDown(controller.close);
      final reviewed = <(String, FlashcardRating)>[];

      final fakeRepo = _FakeFlashcardRepository(
        onReview: (card, rating) async {
          reviewed.add((card.id, rating));
          // Immediately remove the reviewed card from the live due stream;
          // the review session snapshot must still advance to Card Two.
          remaining.removeWhere((c) => c.id == card.id);
          controller.add(List<Flashcard>.from(remaining));
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            flashcardRepositoryProvider.overrideWithValue(fakeRepo),
            dueFlashcardsProvider.overrideWith((ref) => controller.stream),
          ],
          child: const MaterialApp(home: FlashcardReviewScreen()),
        ),
      );

      controller.add(List<Flashcard>.from(remaining));
      await tester.pumpAndSettle();

      expect(find.text('Card 1 / 2'), findsOneWidget);
      expect(find.text('Card One'), findsOneWidget);

      await tester.tap(find.text('Show Hint'));
      await tester.pumpAndSettle();
      expect(find.text('Hint: First hint'), findsOneWidget);

      await tester.tap(find.text('Show Answer'));
      await tester.pumpAndSettle();
      expect(find.text('Answer One'), findsOneWidget);
      expect(find.text('Good'), findsOneWidget);

      await tester.tap(find.text('Good'));
      await tester.pumpAndSettle();

      expect(find.text('Card 2 / 2'), findsOneWidget);
      expect(find.text('Card Two'), findsOneWidget);

      await tester.tap(find.text('Show Answer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Easy'));
      await tester.pumpAndSettle();

      expect(find.text("You're all caught up!"), findsOneWidget);
      expect(
        reviewed,
        [('fc-1', FlashcardRating.good), ('fc-2', FlashcardRating.easy)],
      );
    });
  });
}
