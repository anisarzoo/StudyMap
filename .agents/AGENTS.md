Project: StudyMap

Build a polished Flutter mobile application that acts as a personal learning operating system.

The app combines:

- Subject and topic organization
- Topic/subtopic indexing
- Study-session tracking
- Highly focused study timers
- Activity tracking: reading, writing, problem solving, flashcards, etc.
- Flashcards
- Spaced-repetition review scheduling
- Automatic reminders
- Study-time analytics
- Daily study planning
- Progress tracking

The most important product principle is:

«Everything should feel like one connected study universe, not a collection of unrelated features.»

A user should be able to move naturally from:

Subject → Topic → Study → Timer → Flashcards → Review Schedule → Reminder → Revision → Analytics

without feeling lost.

---

1. Product Vision

The application should help a student answer four questions:

1. What do I need to study?
2. What should I study right now?
3. When should I revise what I already studied?
4. How much time have I actually spent learning?

The application must reduce cognitive overhead.

The user should not have to manually remember:

- what topic they studied,
- when they studied it,
- when to revise it,
- how much time they spent,
- what type of work they performed,
- or what they should study next.

The system should handle these automatically wherever possible.

---

2. Core UX Philosophy

2.1 One connected world

Do NOT design the app as disconnected modules.

Bad:

Timer
Flashcards
Subjects
Reminders
Analytics

Good:

Physics
  └── Mechanics
       └── Kinematics
            ├── Study
            ├── Timer
            ├── Flashcards
            ├── Notes
            ├── Review schedule
            └── Study history

Every major object should be connected.

A topic is the central learning unit.

---

3. Core Hierarchy

The fundamental hierarchy is:

Workspace
  └── Subject
       └── Section / Chapter
            └── Topic
                 └── Subtopic
                      ├── Notes
                      ├── Flashcards
                      ├── Study Sessions
                      ├── Review Schedule
                      └── Progress

Example:

Physics
├── Mechanics
│   ├── Kinematics
│   │   ├── Distance & Displacement
│   │   ├── Speed & Velocity
│   │   └── Equations of Motion
│   ├── Laws of Motion
│   └── Work, Energy & Power
│
└── Electromagnetism
    ├── Electric Field
    └── Magnetic Field

The hierarchy must be flexible.

Do not hard-code a maximum depth unless there is a strong UX reason.

---

4. Main Navigation

Use a clean bottom navigation structure.

Recommended:

Home
Subjects
Focus
Reviews
More

Where:

Home

The user's daily command center.

Show:

- Today's study plan
- Current/recommended topic
- Due reviews
- Recently studied topics
- Today's study time
- Quick-start actions
- Progress summary

Subjects

The complete knowledge hierarchy.

Focus

The focused timer and current study session.

Reviews

Spaced-repetition queue.

More

Secondary features:

- Analytics
- Flashcards
- Settings
- Backup/export
- App preferences

Avoid putting every feature into bottom navigation.

---

5. Home Screen

The Home screen should answer:

«"What should I do right now?"»

Possible layout:

Good morning 👋

Today's Progress
████████░░ 3h 20m / 5h

NEXT UP
────────────────
Physics
Kinematics
Problem Solving

[ Start Focus ]

REVIEWS DUE
────────────────
3 topics
24 flashcards

TODAY
────────────────
✓ Chemistry — Reading
✓ Physics — Kinematics
○ Biology — Cell Division

RECENTLY STUDIED
────────────────
...

The most important action should be visually obvious.

---

6. Subjects

Users must be able to:

- Create subject
- Rename subject
- Delete subject
- Reorder subjects
- Choose subject color/icon
- Archive subject
- Open subject
- See subject progress
- See total study time
- See due reviews

Subject page:

Physics

Progress
███████░░░ 72%

Study time
42h 18m

Sections

01 Mechanics
02 Electromagnetism
03 Optics
04 Modern Physics

[ + Add Section ]

---

7. Sections

Sections organize large subjects.

Examples:

Physics
├── Mechanics
├── Electromagnetism
├── Optics
└── Modern Physics

A section can contain:

- Topics
- Subtopics
- Aggregate study statistics

Section statistics should be calculated from child topics.

---

8. Topics

Topics are the primary learning units.

A topic should contain:

Topic
├── Metadata
├── Notes
├── Flashcards
├── Study sessions
├── Review schedule
├── Progress
└── Statistics

Example topic page:

Kinematics

Physics → Mechanics → Kinematics

Progress
██████░░░░ 60%

Study time
2h 45m

Flashcards
18

Next review
Tomorrow

Activities
Reading       45m
Writing       30m
Problems      1h 10m
Flashcards    20m

[ Start Focus ]
[ Review Flashcards ]
[ Add Flashcard ]

---

9. Topic Index

The user explicitly wants indexing because it makes large subjects easier to navigate.

Every subject/section should support an index/tree view.

Example:

01 Mechanics
   01.01 Kinematics
   01.02 Laws of Motion
   01.03 Work & Energy

02 Electromagnetism
   02.01 Electric Field
   02.02 Potential
   02.03 Current Electricity

The index should:

- Automatically generate numbering
- Update numbering when items move
- Support manual ordering
- Support drag-and-drop where appropriate
- Allow collapse/expand
- Allow quick navigation

Do not permanently store calculated display indexes unless necessary.

Prefer calculating indexes from sibling ordering.

---

10. Study Activities

A study session must have an activity type.

Initial activity types:

reading
writing
problemSolving
flashcards
revision
other

Represent these as a type-safe enum.

Do not use arbitrary strings throughout the application.

Example:

enum StudyActivityType {
  reading,
  writing,
  problemSolving,
  flashcards,
  revision,
  other,
}

Future activity types should be easy to add.

---

11. Focus Timer

The timer is one of the most important features.

The product principle is:

«When the user starts a Focus session, the app knows exactly what they are studying.»

A session should be associated with:

Subject
Section
Topic
Activity

Example:

Physics
→ Mechanics
→ Kinematics
→ Problem Solving

45:00

The user should not start a generic timer if a topic is available.

---

12. Focus Screen

Example:

PHYSICS

Mechanics
Kinematics

Problem Solving

        42:18

[ Pause ]

────────────────

Session
Started 10:20 AM

Activity
Problem Solving

Topic
Kinematics

Actions:

- Start
- Pause
- Resume
- Finish
- Cancel
- Change topic (with confirmation)
- Change activity (with confirmation)

If the user tries to navigate away while a session is active:

Focus session is running.

Are you sure you want to leave?

[ Continue Session ]
[ Leave ]

Never silently lose timing data.

---

13. Timer Requirements

The timer must be accurate.

Do NOT rely solely on incrementing an integer every second.

Instead:

elapsed = currentTime - startedAt - pausedDuration

Store timestamps.

Required session state:

startedAt
pausedAt
endedAt
totalPausedDuration
status

Possible statuses:

enum StudySessionStatus {
  active,
  paused,
  completed,
  cancelled,
}

The timer must recover correctly if:

- App goes into background
- Screen locks
- App is reopened
- Device sleeps
- User receives a notification
- App is temporarily suspended

When returning to the app, calculate elapsed time from timestamps.

---

14. Session Completion

When a user finishes:

Session Complete 🎉

Physics
Kinematics
Problem Solving

47 minutes

[ Done ]
[ Start Another Session ]
[ Review Topic ]

Save the session permanently.

Update:

- Topic statistics
- Section statistics
- Subject statistics
- Daily statistics
- Review schedule if applicable

---

15. Automatic Review Scheduling

The application must implement spaced repetition.

Default review intervals:

1 day
3 days
7 days
30 days
60 days
90 days

Example:

If the user studies a topic on:

August 9

Schedule:

August 10   → 1-day review
August 12   → 3-day review
August 16   → 7-day review
September 8 → 30-day review
October 8   → 60-day review
November 7  → 90-day review

Do not hard-code calendar dates.

Calculate them from the original review anchor date.

---

16. Review Model

A topic can have a review schedule.

Example:

ReviewSchedule
├── topicId
├── anchorDate
├── currentStage
├── nextReviewDate
├── completedStages
└── status

Possible stages:

enum ReviewStage {
  oneDay,
  threeDays,
  sevenDays,
  thirtyDays,
  sixtyDays,
  ninetyDays,
}

Possible status:

enum ReviewStatus {
  scheduled,
  due,
  completed,
  paused,
  archived,
}

---

17. Important Review Behavior

Do NOT assume that simply opening a review means it was completed.

A review should be marked complete only when the user explicitly finishes the review.

Example:

Kinematics

7-day review

[ Start Review ]

After completion:

Review complete ✓

Next review:
30 days from now

---

18. Review Queue

The Reviews screen should group items clearly.

Example:

Reviews

OVERDUE
────────────────
Kinematics
3 days overdue

Thermodynamics
1 day overdue

TODAY
────────────────
Cell Division
7-day review

TOMORROW
────────────────
Laws of Motion
3-day review

Priority order:

1. Overdue
2. Due today
3. Upcoming soon

The user should be able to start a review directly.

---

19. Flashcards

Flashcards are a first-class feature but must remain connected to topics.

A flashcard belongs to a topic.

Data:

Flashcard
├── id
├── topicId
├── front
├── back
├── hint
├── createdAt
├── updatedAt
├── dueAt
├── reviewCount
├── correctCount
├── incorrectCount
└── status

Do not create completely isolated flashcards with no context.

---

20. Flashcard UI

Example:

Kinematics

Card 7 / 20

┌─────────────────────────┐
│                         │
│ What is displacement?   │
│                         │
└─────────────────────────┘

[ Show Answer ]

After revealing:

┌─────────────────────────┐
│ Displacement is the     │
│ change in position...   │
└─────────────────────────┘

Again     Hard     Good     Easy

The exact spaced-repetition algorithm can initially be simple, but the architecture must allow a more sophisticated algorithm later.

---

21. Flashcard Review vs Topic Review

Keep these concepts distinct.

Topic Review

Reviews the knowledge/topic as a whole.

Flashcard Review

Reviews individual flashcards.

They can both exist under the same topic.

Example:

Kinematics
├── Topic Review
└── Flashcard Review

Do not merge them into one confusing workflow.

---

22. Flashcard Section

Provide a dedicated Flashcards area.

Possible structure:

Flashcards

Due Today
24

New
12

Learning
31

Mastered
84

Subjects

Physics
Chemistry
Biology

Allow filtering by:

- Subject
- Section
- Topic
- Due status

---

23. Study Analytics

Analytics must answer:

«"Where did my study time actually go?"»

Track time at multiple levels.

Subject

Physics       12h 30m
Chemistry      8h 45m
Biology        6h 20m

Topic

Kinematics      2h 45m
Thermodynamics  1h 50m
Optics          1h 20m

Activity

Reading          8h 20m
Writing          4h 15m
Problems         9h 40m
Flashcards       3h 10m
Revision         2h 50m

---

24. Analytics Time Rules

Study time should be derived from completed study sessions.

Do not maintain multiple independent counters that can become inconsistent.

Prefer:

StudySession records
        ↓
Aggregation
        ↓
Analytics

This gives one source of truth.

Analytics can be cached for performance later.

---

25. Daily Statistics

Track:

Today's study time
Weekly study time
Monthly study time
Sessions completed
Topics studied
Reviews completed
Flashcards reviewed

Optional future metrics:

- Study streak
- Average session length
- Most productive time of day
- Activity distribution
- Subject distribution

Do not gamify aggressively.

The application should prioritize learning over points and badges.

---

26. Data Model

Use immutable/domain-oriented models where practical.

Core entities:

Subject
Section
Topic
Flashcard
StudySession
ReviewSchedule
ReviewAttempt
DailyStudySummary

Recommended relationships:

Subject
  └── Sections

Section
  └── Topics

Topic
  ├── Flashcards
  ├── StudySessions
  └── ReviewSchedule

---

27. IDs

Every persisted entity must have a unique ID.

Prefer UUIDs.

Do not use list indexes as IDs.

Indexes are for ordering/display only.

---

28. Timestamps

Persist timestamps for all relevant entities.

Use UTC internally where practical.

Convert to local time only for presentation.

Important fields:

createdAt
updatedAt
startedAt
endedAt
dueAt
completedAt

Avoid relying on formatted date strings for business logic.

---

29. Persistence

The application should be local-first.

The core study experience must work without an internet connection.

The user must be able to:

- Create subjects offline
- Create topics offline
- Study offline
- Use timer offline
- Review flashcards offline
- Schedule reminders offline
- View analytics offline

Cloud sync can be added later.

Do not make the initial architecture dependent on a remote backend.

---

30. Recommended Flutter Architecture

Use a clean, maintainable layered architecture.

Recommended:

lib/
├── app/
│   ├── app.dart
│   ├── router/
│   ├── theme/
│   └── providers/
│
├── core/
│   ├── constants/
│   ├── errors/
│   ├── extensions/
│   ├── utils/
│   └── services/
│
├── features/
│   ├── home/
│   ├── subjects/
│   ├── topics/
│   ├── focus/
│   ├── flashcards/
│   ├── reviews/
│   ├── analytics/
│   └── settings/
│
├── data/
│   ├── models/
│   ├── repositories/
│   └── datasources/
│
└── shared/
    ├── widgets/
    ├── components/
    └── layouts/

Keep business logic out of widgets.

---

31. State Management

Use one consistent state-management approach throughout the application.

Preferred:

Riverpod

Use providers for:

- Subjects
- Topics
- Active study session
- Timer state
- Review queue
- Flashcards
- Analytics
- Settings

Avoid mixing multiple state-management frameworks.

Do not use global mutable singleton state for core application data.

---

32. Routing

Use declarative routing.

Recommended:

go_router

Routes should represent meaningful application destinations.

Example:

/home

/subjects

/subjects/:subjectId

/subjects/:subjectId/sections/:sectionId

/topics/:topicId

/focus

/reviews

/flashcards

/analytics

/settings

Deep links should be possible later.

---

33. Database

Use a local persistent database appropriate for Flutter.

A recommended option is:

Drift

Use repositories between UI/business logic and the database.

Do not expose raw database queries throughout feature widgets.

Architecture:

UI
 ↓
Provider / Controller
 ↓
Repository
 ↓
Database

---

34. Notifications

The application must support local notifications.

Use notifications for:

- Due reviews
- Upcoming reviews
- Optional daily study plan
- Optional scheduled study sessions

Notifications must deep-link into the relevant content where possible.

Example:

🔔 Review due

Kinematics
7-day review

[ Review now ]

Tapping should open the relevant review.

---

35. Notification Rules

Do not spam users.

Multiple due reviews should be intelligently grouped.

Bad:

9:00 — Review Physics
9:01 — Review Chemistry
9:02 — Review Biology
9:03 — Review History

Better:

You have 4 reviews due today.
Physics, Chemistry, Biology + 1 more.

Allow users to configure notification preferences.

---

36. Date Handling

Be careful with:

- Time zones
- Daylight saving time
- Midnight boundaries
- Device clock changes
- Notifications
- Date-only values vs timestamps

A review scheduled for "tomorrow" means the user's local calendar day, not necessarily exactly 24 hours.

For review dates, distinguish:

Instant timestamp

from:

Local calendar date

---

37. Theme

Design should feel:

- Calm
- Focused
- Modern
- Academic
- Minimal
- Premium
- Non-distracting

Avoid excessive gradients, gamification, animations, badges, and visual noise.

The user should feel:

«"I know exactly what I need to do."»

not:

«"There are 20 things competing for my attention."»

Support:

- Light mode
- Dark mode
- System theme

---

38. Color System

Use semantic colors.

Example:

Primary
Secondary
Background
Surface
TextPrimary
TextSecondary
Success
Warning
Error
Info
Divider

Subject colors can be customizable, but they should not override accessibility.

Do not scatter raw hex values throughout the codebase.

---

39. Typography

Use a consistent type scale.

Recommended hierarchy:

Display
Headline
Title
Body
Label
Caption

Avoid using font sizes randomly in individual widgets.

---

40. Reusable Components

Create reusable components for:

SubjectCard
TopicCard
ProgressBar
StudyTimeLabel
FocusTimer
ReviewCard
FlashcardView
EmptyState
SectionHeader
PrimaryButton
SecondaryButton
ConfirmationDialog

Do not duplicate identical UI implementations across screens.

---

41. Empty States

Every major list must have a meaningful empty state.

Example:

No subjects yet

Create your first subject and start building
your study universe.

[ Create Subject ]

For reviews:

You're all caught up 🎉

No reviews are due right now.

For flashcards:

No flashcards yet

Create flashcards from your topics
to start active recall.

---

42. Error Handling

Errors must be user-friendly.

Never show raw exceptions to users.

Bad:

SqliteException: UNIQUE constraint failed...

Good:

We couldn't save that change.
Please try again.

Log technical details separately.

---

43. Destructive Actions

Deleting:

- Subject
- Section
- Topic
- Flashcards

must require confirmation.

Where possible, prefer archive over destructive deletion.

If deleting a parent entity affects child entities, clearly explain what will happen.

Example:

Delete Physics?

This will also remove:
• 4 sections
• 28 topics
• 142 flashcards
• Study history

[ Cancel ]
[ Delete ]

---

44. Search

The application should eventually support global search.

Search across:

- Subjects
- Sections
- Topics
- Flashcards
- Notes

Search results should show hierarchy context.

Example:

Kinematics
Physics → Mechanics → Kinematics

This is important because topic names can repeat across subjects.

---

45. Sorting and Ordering

Subjects, sections, and topics should have explicit ordering.

Store:

sortOrder

Do not use creation date as an implicit permanent ordering.

Support manual reorder.

---

46. Progress Calculation

Progress must be explainable.

Do not invent arbitrary percentages.

For topics, possible progress signals include:

- Review completion
- Flashcard mastery
- User-defined completion
- Study activity

Initially use a simple explicit model.

Example:

Topic status:

Not started
In progress
Completed

Do not automatically mark a topic "completed" merely because the user spent time on it.

---

47. Topic Status

Use:

enum TopicStatus {
  notStarted,
  inProgress,
  completed,
}

A user can manually mark a topic completed.

Completion should not prevent future revision.

---

48. Study Session vs Review Session

Keep these separate conceptually.

A normal study session:

Learning something

A review session:

Revisiting previously learned material

Both can record study time.

A review may optionally create a "StudySession" with:

activityType = revision

---

49. Focus Session Flow

Recommended flow:

User selects Topic
       ↓
Select Activity
       ↓
Start Focus
       ↓
Timer running
       ↓
Pause/Resume
       ↓
Finish
       ↓
Save StudySession
       ↓
Update statistics
       ↓
Offer relevant next action

After completion, show:

Nice work.

47 minutes studied.

Kinematics
Problem Solving

Next:
Review tomorrow

[ Done ]

---

50. Quick Start

The Home screen should provide a fast path.

Example:

Continue studying

Physics
→ Kinematics
→ Problem Solving

[ Start ]

Do not force users through multiple configuration screens every time.

Remember recent choices.

---

51. "What Should I Study Now?"

This is a key intelligent feature.

The system should eventually