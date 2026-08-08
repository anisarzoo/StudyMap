# StudyMap UI/UX Design Specification

This document bridges the core product rules (`AGENTS.md`) with the approved visual UI mockups. It serves as the single source of truth for front-end development to ensure visual and functional consistency across the application.

## 1. Overall Theme & Vibe
- **Vibe:** Calm, focused, modern, academic, minimal, and premium.
- **Goal:** Reduce cognitive overhead. The interface must never feel cluttered.
- **Style:** Clean white/light gray backgrounds, soft drop shadows for cards, semantic colors for status, and rounded corners (approx. 12px - 16px radius on cards). 
- **Dark Mode:** Must be supported natively with inverted surface colors.

## 2. Design System

### Colors
- **Primary Brand Color:** Deep Violet/Blue (used for active states, primary buttons, and the Focus timer).
- **Surface/Background:** White for cards, off-white/very light gray for app backgrounds to provide contrast.
- **Semantic Colors:**
  - **Success (Green):** Completed items, "Good/Easy" flashcard responses, high progress.
  - **Warning (Orange/Yellow):** "Medium" priority, "Hard" flashcard responses.
  - **Error (Red):** "Again" flashcard responses, overdue reviews.
- **Subject Colors:** Assign soft, distinct pastel/solid colors to different subjects (e.g., Purple for Physics, Green for Chemistry, Orange for Math).

### Typography
- **Typeface:** Modern sans-serif (e.g., Inter, SF Pro, or Roboto).
- **Scale:**
  - **Display/Headline:** Bold, dark text for screen titles (e.g., "Good morning, Alex").
  - **Body:** Regular weight, dark gray for high readability.
  - **Caption/Label:** Smaller, lighter gray for metadata (e.g., "3 topics", "24 flashcards").

## 3. Global Navigation
- **Bottom Navigation Bar:** 5 standard items.
  1. `Home` (House icon)
  2. `Subjects` (Grid/Folder icon)
  3. `Focus` (Prominent central button, distinct styling, Timer icon)
  4. `Reviews` (Checklist/Badge icon)
  5. `More` (Hamburger/Profile icon)

## 4. Key Screen Specifications

### 4.1 Home Screen ("Command Center")
- **Header:** "Good morning, [Name] 👋"
- **Today's Progress:** Bar chart or segmented visual showing hours completed vs. goal (e.g., "3h 20m / 5h").
- **Next Up Card:** Most prominent card on the screen. Deep primary color background. Shows Subject, Topic, Activity, and a clear `[ ▶ Start Focus ]` button.
- **Summary Cards:** Side-by-side metric cards for "Reviews Due" and "Today's Plan".
- **Recently Studied:** A vertical list of recent sessions with subject icon, topic name, activity type, and time spent.

### 4.2 Subject & Topic Hierarchy
- **Subject Screen:** Shows overall progress bar, total study time, due reviews, and a list of expandable/navigable Sections.
- **Topic Screen:** The central learning hub.
  - Breadcrumb navigation at the top (`Subject > Section > Topic`).
  - Tabbed interface (Overview, Content, Stats).
  - Quick action buttons: `[ Start Focus ]`, `[ Flashcards ]`, `[ Notes ]`.
  - Subtopic list with individual completion percentages.

### 4.3 Focus Timer Screen
- **Visuals:** Full-screen immersive mode. Primary brand color background to signal a "focused" state.
- **Context:** Clearly display Subject, Topic, and Activity type above the timer.
- **Timer:** Large, circular, highly legible timer ticking up or down.
- **Controls:** `[ || Pause ]` primary button. `[ Finish ]` secondary action.
- **In-Session Tools:** Buttons for Notes and Flashcards. *(Note: If clicked, these should open as bottom-sheet overlays so the user does not leave the active timer context).*

### 4.4 Reviews & Flashcards
- **Reviews Queue:** Grouped clearly by priority (Overdue, Due Today). Each item shows Subject, Topic, and priority label.
- **Flashcard View:** Clean, distraction-free card centered on screen.
- **Spaced Repetition Buttons:** To align with standard SM-2 algorithms and `AGENTS.md`, implement **4 buttons** instead of 3:
  1. `Again` (Red)
  2. `Hard` (Orange)
  3. `Good` (Blue/Green)
  4. `Easy` (Green)

### 4.5 Analytics
- **Timeframes:** Filters for 7 Days, 30 Days, 90 Days, All Time.
- **Visualizations:**
  - Line graph for daily study time.
  - Donut chart for time distribution by Subject.
- **Metrics:** Total study time, daily average, longest day, total sessions.

## 5. Development Guidelines (Flutter)
- **Components:** Create reusable Flutter widgets for `SubjectCard`, `ProgressIndicator`, `PrimaryButton`, `MetricCard`, and `TopicListItem` to ensure exact visual replication across screens.
- **Empty States:** Ensure beautifully illustrated empty states for screens with no data (e.g., "No reviews due today 🎉").
- **State Management:** Connect these UI components strictly to Riverpod providers as defined in `AGENTS.md`. No hardcoded data in production views.
