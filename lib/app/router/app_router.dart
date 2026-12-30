import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../features/analytics/screens/analytics_screen.dart';
import '../../features/flashcards/screens/create_flashcard_screen.dart';
import '../../features/flashcards/screens/flashcard_review_screen.dart';
import '../../features/flashcards/screens/flashcards_screen.dart';
import '../../features/focus/screens/focus_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/home/screens/notifications_screen.dart';
import '../../features/home/screens/recent_sessions_screen.dart';
import '../../features/home/screens/todays_plan_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/reviews/screens/reviews_screen.dart';
import '../../features/search/screens/search_screen.dart';
import '../../features/settings/providers/settings_provider.dart';
import '../../features/settings/screens/help_and_feedback_screen.dart';
import '../../features/settings/screens/more_screen.dart';
import '../../features/settings/screens/profile_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/subjects/screens/archived_subjects_screen.dart';
import '../../features/subjects/screens/section_detail_screen.dart';
import '../../features/subjects/screens/subject_detail_screen.dart';
import '../../features/subjects/screens/subjects_screen.dart';
import '../../features/topics/screens/topic_detail_screen.dart';
import '../../features/topics/screens/topic_notes_screen.dart';
import '../../shared/widgets/bottom_nav_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _homeNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'home');
final _subjectsNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'subjects');
final _reviewsNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'reviews');
final _moreNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'more');

final goRouterProvider = Provider<GoRouter>((ref) {
  final hasOnboarded = ref.read(settingsProvider).hasCompletedOnboarding;

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: hasOnboarded ? '/home' : '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return BottomNavShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _homeNavigatorKey,
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'notifications',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const NotificationsScreen(),
                  ),
                  GoRoute(
                    path: 'recent-sessions',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const RecentSessionsScreen(),
                  ),
                  GoRoute(
                    path: 'todays-plan',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const TodaysPlanScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _subjectsNavigatorKey,
            routes: [
              GoRoute(
                path: '/subjects',
                builder: (context, state) => const SubjectsScreen(),
                routes: [
                  GoRoute(
                    path: ':subjectId',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) {
                      final subjectId = state.pathParameters['subjectId']!;
                      return SubjectDetailScreen(subjectId: subjectId);
                    },
                    routes: [
                      GoRoute(
                        path: 'sections/:sectionId',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final subjectId = state.pathParameters['subjectId']!;
                          final sectionId = state.pathParameters['sectionId']!;
                          return SectionDetailScreen(
                            subjectId: subjectId,
                            sectionId: sectionId,
                          );
                        },
                      ),
                      GoRoute(
                        path: 'topics/:topicId',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final topicId = state.pathParameters['topicId']!;
                          return TopicDetailScreen(topicId: topicId);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _reviewsNavigatorKey,
            routes: [
              GoRoute(
                path: '/reviews',
                builder: (context, state) => const ReviewsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _moreNavigatorKey,
            routes: [
              GoRoute(
                path: '/more',
                builder: (context, state) => const MoreScreen(),
                routes: [
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => const SettingsScreen(),
                  ),
                  GoRoute(
                    path: 'profile',
                    builder: (context, state) => const ProfileScreen(),
                  ),
                  GoRoute(
                    path: 'help-feedback',
                    builder: (context, state) => const HelpAndFeedbackScreen(),
                  ),
                  GoRoute(
                    path: 'analytics',
                    builder: (context, state) => const AnalyticsScreen(),
                  ),
                  GoRoute(
                    path: 'archived-subjects',
                    builder: (context, state) => const ArchivedSubjectsScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/focus',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const FocusScreen(),
      ),
      GoRoute(
        path: '/flashcards',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const FlashcardsScreen(),
        routes: [
          GoRoute(
            path: 'review',
            parentNavigatorKey: _rootNavigatorKey,
            builder: (context, state) {
              final topicId = state.uri.queryParameters['topicId'];
              final status = state.uri.queryParameters['status'];
              return FlashcardReviewScreen(
                topicId: topicId,
                statusFilter: status,
              );
            },
          ),
          GoRoute(
            path: 'create',
            parentNavigatorKey: _rootNavigatorKey,
            builder: (context, state) => const CreateFlashcardScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/topics/:topicId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final topicId = state.pathParameters['topicId']!;
          return TopicDetailScreen(topicId: topicId);
        },
      ),
      GoRoute(
        path: '/search',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        path: '/topic-notes/:topicId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final topicId = state.pathParameters['topicId']!;
          return TopicNotesScreen(topicId: topicId);
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Not Found')),
      body: Center(
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: () => context.go('/home'),
          child: const Text('Go Home'),
        ),
      ),
    ),
  );
});
