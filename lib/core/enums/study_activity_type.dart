enum StudyActivityType {
  reading,
  writing,
  problemSolving,
  flashcards,
  revision,
  other,
}

extension StudyActivityTypeX on StudyActivityType {
  String get displayName {
    switch (this) {
      case StudyActivityType.reading:
        return 'Reading';
      case StudyActivityType.writing:
        return 'Writing';
      case StudyActivityType.problemSolving:
        return 'Problem Solving';
      case StudyActivityType.flashcards:
        return 'Flashcards';
      case StudyActivityType.revision:
        return 'Revision';
      case StudyActivityType.other:
        return 'Other';
    }
  }
}
