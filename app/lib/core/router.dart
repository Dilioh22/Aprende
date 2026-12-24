import 'package:go_router/go_router.dart';
import 'package:silabilandia/features/lesson/lesson_screen.dart';
import 'package:silabilandia/features/map/map_screen.dart';
import 'package:silabilandia/features/players/players_screen.dart';
import 'package:silabilandia/features/songs/song_screen.dart';
import 'package:silabilandia/features/songs/songs_screen.dart';
import 'package:silabilandia/features/stories/stories_screen.dart';
import 'package:silabilandia/features/stories/story_screen.dart';

final router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (_, _) => const MapScreen()),
    GoRoute(path: '/players', builder: (_, _) => const PlayersScreen()),
    GoRoute(
      path: '/level/:id',
      builder: (_, state) => LessonScreen(levelId: state.pathParameters['id']!),
    ),
    GoRoute(path: '/cuentos', builder: (_, _) => const StoriesScreen()),
    GoRoute(
      path: '/cuento/:id',
      builder: (_, state) => StoryScreen(storyId: state.pathParameters['id']!),
    ),
    GoRoute(path: '/canciones', builder: (_, _) => const SongsScreen()),
    GoRoute(
      path: '/cancion/:id',
      builder: (_, state) => SongScreen(songId: state.pathParameters['id']!),
    ),
  ],
);
