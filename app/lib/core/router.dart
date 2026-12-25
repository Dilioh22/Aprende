import 'package:go_router/go_router.dart';
import 'package:silabilandia/features/board/board_screen.dart';
import 'package:silabilandia/features/extras/player_letters.dart';
import 'package:silabilandia/features/lesson/lesson_screen.dart';
import 'package:silabilandia/features/map/map_screen.dart';
import 'package:silabilandia/features/parents/parents_screen.dart';
import 'package:silabilandia/features/players/players_screen.dart';
import 'package:silabilandia/features/songs/song_screen.dart';
import 'package:silabilandia/features/songs/songs_screen.dart';
import 'package:silabilandia/features/stories/stories_screen.dart';
import 'package:silabilandia/features/stories/story_screen.dart';

final router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (_, _) => const MapScreen()),
    GoRoute(path: '/players', builder: (_, _) => const PlayersScreen()),
    GoRoute(path: '/parents', builder: (_, _) => const ParentsScreen()),
    GoRoute(
      path: '/level/:id',
      builder: (_, state) => LessonScreen(levelId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/pizarra',
      builder: (_, _) => const PlayerLetters(child: BoardScreen()),
    ),
    GoRoute(path: '/cuentos', builder: (_, _) => const StoriesScreen()),
    GoRoute(
      path: '/cuento/:id',
      builder: (_, state) => PlayerLetters(
        child: StoryScreen(storyId: state.pathParameters['id']!),
      ),
    ),
    GoRoute(path: '/canciones', builder: (_, _) => const SongsScreen()),
    GoRoute(
      path: '/cancion/:id',
      builder: (_, state) => PlayerLetters(
        child: SongScreen(songId: state.pathParameters['id']!),
      ),
    ),
  ],
);
