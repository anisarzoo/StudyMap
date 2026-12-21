# StudyMap 🗺️

Your Personal Learning Operating System

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![Version](https://img.shields.io/badge/version-1.3.1%2B7-blue.svg)](pubspec.yaml)
[![Platform](https://img.shields.io/badge/platform-Android-lightgrey.svg)](https://flutter.dev)

StudyMap transforms scattered learning workflows into **one connected study universe**. Instead of juggling disjointed timer apps, flashcard tools, PDF folders, and calendar reminders, StudyMap coordinates your entire academic syllabus from a single central learning unit: the **Topic**.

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

## ✨ Features

### 📁 1. Structured Knowledge Hierarchy & Index Tree

- **Hierarchical Navigation**: Organize large syllabi into `Subject → Section → Topic`.
- **Accordion Tree View**: Expand sections inline on the Subject page to view all child topics with real-time status indicators (🟢 Completed, 🟠 In Progress, ⚪ Not Started).
- **Automatic Decimal Numbering**: Generates intuitive academic indexes (e.g. `01.01 Kinematics`, `01.02 Laws of Motion`, `02.01 Electric Field`) dynamically based on ordering.
- **Drag-and-Drop Reordering**: Rearrange subjects, sections, and topics naturally.

### 📚 2. Organized Study Materials (PDFs & Web Links)

- **Offline Document Sandbox**: Attach lecture slides, problem sets, and textbook PDFs directly to any topic. Files are copied into persistent, sandboxed app storage (`app_documents/materials/{topicId}/`), making them 100% accessible offline without cell/WiFi service.
- **Web Reference Bookmarks**: Attach YouTube lecture playlists, research papers, Notion pages, and documentation.
- **Native Viewer & Sharing**: 1-tap PDF launching using the system's native viewer (`open_filex`) and native file sharing (`share_plus`).

### ⏱️ 3. Focused Study Timer & Session Protection

- **Context-Aware Sessions**: When you hit *Start Focus*, the timer already knows your Subject, Section, Topic, and Activity type.
- **Type-Safe Study Activities**: Categorize learning sessions into `reading`, `writing`, `problemSolving`, `flashcards`, `revision`, and `other`.
- **Timestamp Accuracy & Persistence**: Calculates elapsed time using `currentTime - startedAt - pausedDuration`, ensuring 100% accuracy even if the app enters the background, device sleeps, or phone restarts.
- **Session Protection**: Guarded by `PopScope` to prevent accidental exits and ensure study time is never lost.
- **Session Complete Celebration**: Modern celebration sheet displaying minutes studied, topic name, activity badge, and direct options to review the topic or finish.

### 🧠 4. Flashcards & Active Recall

- **In-Topic Flashcards**: View, flip, and practice flashcards directly under their parent topic.
- **Spaced Repetition Algorithm**: Rate cards as *Again*, *Hard*, *Good*, or *Easy* to intelligently calculate subsequent review dates.
- **Dual Practice Modes**: Practice cards for a specific topic (e.g. *Kinematics*) or review your global due deck across all subjects.

### 🔄 5. Spaced-Repetition Review Queue

- **Automated Scheduling Ladder**: Automatically schedules review milestones based on study sessions:
  - **Stage 1**: 1 day
  - **Stage 2**: 3 days
  - **Stage 3**: 7 days
  - **Stage 4**: 30 days
  - **Stage 5**: 60 days
  - **Stage 6**: 90 days
- **Queue Prioritization**: Groups reviews into *Overdue*, *Today*, and *Tomorrow & Later*.
- **Connected Action**: Jump straight into topic notes/materials from any review card, or mark offline revision as complete with 1 tap.

### 📊 6. Study Analytics & Daily Command Center

- **Home Command Center**: Answers *"What should I study right now?"* with today's study progress ring, recommended next topic, due reviews, and daily plans.
- **Multi-Level Aggregation**: Analytics are aggregated directly from completed `StudySession` records—no duplicate counters or state drifting.
- **Time Breakdown**: Track study time by Subject, Topic, and Activity type across daily, weekly, and monthly ranges.

### 🔍 7. Global Search

- Instant keyword search across Subjects, Sections, Topics, Notes, and Flashcards with hierarchical context breadcrumbs (e.g., `Physics → Mechanics → Kinematics`).

---

## 🏗️ Architecture & Technology Stack

| Layer | Technology |
| :--- | :--- |
| **Framework** | [Flutter 3.x](https://flutter.dev) (Dart 3.x) |
| **Architecture** | Layered Feature-First Architecture (`core`, `data`, `features`, `shared`) |
| **State Management** | [Flutter Riverpod](https://riverpod.dev) |
| **Local Database** | [Drift](https://drift.simonbinder.eu/) (SQLite with compile-time query verification & migrations) |
| **Declarative Routing** | [GoRouter](https://pub.dev/packages/go_router) with deep-linking support |
| **Code Generation** | [Freezed](https://pub.dev/packages/freezed) & `build_runner` |
| **Document Viewing** | `open_filex`, `file_picker`, `share_plus`, `url_launcher` |

### Project Directory Structure

```text
lib/
├── app/                  # Application bootstrap, routing (GoRouter), theme system
├── core/                 # Enums, extensions, constants, global services
│   ├── enums/            # StudyActivityType, TopicStatus, ReviewStage, StudyMaterialType
│   └── services/         # Notifications, audio, background lifecycle
├── data/                 # Data Layer
│   ├── database/         # Drift SQLite tables, queries, auto-migrations
│   ├── models/           # Freezed domain models (Subject, Topic, StudyMaterial, etc.)
│   └── repositories/     # Repository implementations abstracting the database
└── features/             # Feature Modules
    ├── analytics/        # Daily/weekly statistics & charts
    ├── auth/             # Guest and profile authentication
    ├── flashcards/       # Flashcard management, ratings & review flows
    ├── focus/            # Active study timer, ambient sound player, session completion
    ├── home/             # Daily dashboard, notifications, today's plan
    ├── reviews/          # Spaced repetition review queue & calculations
    ├── search/           # Global hierarchical search
    ├── settings/         # App preferences, goals, profile
    ├── subjects/         # Subject detail, accordion index tree, section views
    └── topics/           # Topic detail, study materials, notes, stats, status switcher
```

---

## 🚀 Getting Started & Build Instructions

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`^3.12.2` or later)
- Android SDK & Java JDK 17+

### 1. Clone the repository

```bash
git clone https://github.com/anisarzoo/StudyMap.git
cd StudyMap
```

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Run code generation (if modifying models/database)

```bash
dart run build_runner build --delete-conflicting-outputs
```

### 4. Run tests & static analysis

```bash
flutter analyze
flutter test
```

### 5. Build Release APK (ARM64)

```bash
flutter build apk --target-platform android-arm64 --release
```

The compiled release APK will be located at:

```text
build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

### Release Signing (Optional)

Create `android/key.properties` (never commit it to git) with `storeFile`, `storePassword`, `keyAlias`, and `keyPassword`. When present, `android/app/build.gradle.kts` automatically signs release builds with it and enables R8 shrinking using `android/app/proguard-rules.pro`.
