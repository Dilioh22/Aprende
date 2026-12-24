import 'package:go_router/go_router.dart';
import 'package:silabilandia/features/lesson/lesson_screen.dart';
import 'package:silabilandia/features/map/map_screen.dart';
import 'package:silabilandia/features/parents/parents_screen.dart';
import 'package:silabilandia/features/players/players_screen.dart';

final router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (_, _) => const MapScreen()),
    GoRoute(path: '/players', builder: (_, _) => const PlayersScreen()),
    GoRoute(path: '/parents', builder: (_, _) => const ParentsScreen()),
    GoRoute(
      path: '/level/:id',
      builder: (_, state) => LessonScreen(levelId: state.pathParameters['id']!),
    ),
  ],
);
