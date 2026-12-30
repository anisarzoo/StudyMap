import 'section.dart';
import 'study_session.dart';
import 'subject.dart';
import 'topic.dart';

/// Joined study session with full hierarchy context to avoid N+1 UI lookups.
class StudySessionWithContext {
  final StudySession session;
  final Subject subject;
  final Section section;
  final Topic topic;

  const StudySessionWithContext({
    required this.session,
    required this.subject,
    required this.section,
    required this.topic,
  });
}

