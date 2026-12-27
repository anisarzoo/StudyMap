<div align="center">

# StudyMap

**Your Personal Learning Operating System**

Flutter & Dart · Drift (SQLite) · Riverpod · GoRouter · Android

</div>

StudyMap turns scattered study workflows into **one connected learning workspace**. Instead of juggling separate timer apps, flashcard tools, PDF folders, and calendar reminders, StudyMap organizes your entire syllabus around a single central unit: the **Topic**.

```text
Subject → Section → Topic
                     ├── Study Materials (Offline PDFs & Web Links)
                     ├── Focused Study Timer (reading, writing, problemSolving, etc.)
                     ├── In-Topic Flashcards (Active Recall & Spaced Repetition)
                     ├── Spaced Repetition Schedule (1d, 3d, 7d, 30d, 60d, 90d)
                     ├── Topic Notes & Status Tracking
                     └── Time Analytics & Activity Breakdown
```

---

## Screenshots

<p align="center">
  <img src="assets/screenshots/home.png" alt="Home Dashboard" width="19%" />
  <img src="assets/screenshots/focus.png" alt="Focus Session Timer" width="19%" />
  <img src="assets/screenshots/reviews.png" alt="Spaced-Repetition Reviews Queue" width="19%" />
  <img src="assets/screenshots/subjects.png" alt="Subjects Library" width="19%" />
  <img src="assets/screenshots/more.png" alt="More & Settings" width="19%" />
</p>

---

## Features

### 1. Structured Knowledge Hierarchy & Index Tree
- Organize large syllabi into `Subject → Section → Topic`.
- Expand sections inline with real-time status indicators (*Completed*, *In Progress*, *Not Started*).
- Automatic decimal numbering (e.g., `01.01 Kinematics`, `01.02 Laws of Motion`) and drag-and-drop reordering.

### 2. Organized Study Materials (PDFs & Web Links)
- **Offline Document Sandbox:** Attach lecture slides, problem sets, and textbook PDFs directly to any topic (stored locally under `app_documents/materials/{topicId}/`).
- **Web Bookmarks:** Save lecture playlists, papers, Notion pages, and docs alongside your notes.
- **Native Viewing & Sharing:** One-tap PDF opening (`open_filex`) and sharing (`share_plus`).

### 3. Focused Study Timer & Session Protection
- Context-aware sessions linked to the active Subject, Section, Topic, and activity type (`reading`, `writing`, `problemSolving`, `flashcards`, `revision`, `other`).
- Accurate timestamp math (`currentTime - startedAt - pausedDuration`) that survives backgrounding, sleep, and restarts.
- `PopScope` exit protection, ambient sound player, and a session completion summary with quick review actions.

### 4. Flashcards & Active Recall
- Create, flip, and practice flashcards directly inside a topic or across your global due deck.
- Spaced-repetition ratings (*Again*, *Hard*, *Good*, *Easy*) automatically schedule the next review date.

### 5. Spaced-Repetition Review Queue
- Automated review ladder: **1d → 3d → 7d → 30d → 60d → 90d**.
- Grouped into *Overdue*, *Today*, and *Tomorrow & Later* with one-tap focus review or offline completion.

### 6. Study Analytics & Daily Command Center
- Home dashboard shows today's progress ring, recommended next topic, due reviews, today's plan, and recent sessions.
- Aggregates time directly from completed `StudySession` records by Subject, Topic, and Activity across daily, weekly, and monthly ranges.

### 7. Global Search
- Instant search across Subjects, Sections, Topics, Notes, and Flashcards with hierarchy breadcrumbs.

---

## Architecture & Tech Stack

| Layer | Technology |
| :--- | :--- |
| **Framework** | [Flutter 3.x](https://flutter.dev) (Dart 3.x) |
| **Architecture** | Feature-first (`core`, `data`, `features`, `shared`) |
| **State Management** | [Riverpod](https://riverpod.dev) |
| **Local Database** | [Drift](https://drift.simonbinder.eu/) (SQLite with compile-time verified queries & migrations) |
| **Routing** | [GoRouter](https://pub.dev/packages/go_router) |
| **Code Generation** | [Freezed](https://pub.dev/packages/freezed) & `build_runner` |
| **Documents & Links** | `open_filex`, `file_picker`, `share_plus`, `url_launcher` |

```text
lib/
├── app/                  # App bootstrap, GoRouter routes, theme system
├── core/                 # Enums, extensions, constants, notifications, audio & lifecycle
├── data/                 # Drift SQLite database, Freezed models, repositories
└── features/
    ├── analytics/        # Daily/weekly statistics & charts
    ├── auth/             # Guest & profile flow
    ├── flashcards/       # Flashcard management, ratings & review sessions
    ├── focus/            # Active study timer, ambient audio & completion summary
    ├── home/             # Daily dashboard, notifications & today's plan
    ├── reviews/          # Spaced-repetition review queue
    ├── search/           # Global hierarchical search
    ├── settings/         # Preferences, daily goals & profile
    ├── subjects/         # Subject list, accordion index tree & sections
    └── topics/           # Topic detail, materials, notes & status tracking
```

---

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`^3.12.2` or later)
- Android SDK & JDK 17+

```bash
git clone https://github.com/anisarzoo/StudyMap.git
cd StudyMap
flutter pub get
dart run build_runner build --delete-conflicting-outputs  # when editing models/DB
flutter analyze
flutter test
flutter build apk --target-platform android-arm64 --release
```

The release APK is written to `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`.

### Release Signing (Optional)
Create `android/key.properties` (never commit it) with `storeFile`, `storePassword`, `keyAlias`, and `keyPassword`. When present, `android/app/build.gradle.kts` automatically signs release builds and enables R8 shrinking using `android/app/proguard-rules.pro`.
