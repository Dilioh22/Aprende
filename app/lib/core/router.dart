import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/domain/create/work.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/features/areas/areas_screen.dart';
import 'package:silabilandia/features/board/board_screen.dart';
import 'package:silabilandia/features/create/create_screen.dart';
import 'package:silabilandia/features/create/drawing_screen.dart';
import 'package:silabilandia/features/create/paint_screen.dart';
import 'package:silabilandia/features/create/scene_screen.dart';
import 'package:silabilandia/features/extras/player_letters.dart';
import 'package:silabilandia/features/games/game_screen.dart';
import 'package:silabilandia/features/games/games_screen.dart';
import 'package:silabilandia/features/home/subjects_screen.dart';
import 'package:silabilandia/features/lesson/lesson_screen.dart';
import 'package:silabilandia/features/map/map_screen.dart';
import 'package:silabilandia/features/math/math_lesson_screen.dart';
import 'package:silabilandia/features/math/math_map_screen.dart';
import 'package:silabilandia/features/math/table_screen.dart';
import 'package:silabilandia/features/math/tables_screen.dart';
import 'package:silabilandia/features/parents/parents_screen.dart';
import 'package:silabilandia/features/players/players_screen.dart';
import 'package:silabilandia/features/songs/song_screen.dart';
import 'package:silabilandia/features/songs/songs_screen.dart';
import 'package:silabilandia/features/stories/stories_screen.dart';
import 'package:silabilandia/features/stories/story_screen.dart';
import 'package:silabilandia/features/trace_free/trace_screen.dart';

final router = GoRouter(
  initialLocation: '/inicio',
  routes: [
    GoRoute(path: '/inicio', builder: (_, _) => const SubjectsScreen()),
    // Español.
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
    // Matemáticas.
    GoRoute(
      path: '/matematicas',
      builder: (_, state) => MathMapScreen(
        world: int.tryParse(state.uri.queryParameters['mundo'] ?? ''),
      ),
    ),
    GoRoute(
      path: '/mate/:id',
      // Con clave: pasar al nivel siguiente empieza una lección nueva.
      builder: (_, state) => MathLessonScreen(
        key: ValueKey(state.pathParameters['id']),
        levelId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(path: '/tablas', builder: (_, _) => const TablesScreen()),
    GoRoute(
      path: '/tabla/:n',
      builder: (_, state) =>
          TableScreen(table: int.parse(state.pathParameters['n']!)),
    ),
    // Juegos.
    GoRoute(path: '/juegos', builder: (_, _) => const GamesScreen()),
    GoRoute(
      path: '/juegos/:game',
      redirect: (_, state) =>
          Game.values.asNameMap().containsKey(state.pathParameters['game'])
          ? null
          : '/juegos',
      builder: (_, state) => GameLevelsScreen(
        game: Game.values.byName(state.pathParameters['game']!),
      ),
    ),
    GoRoute(
      path: '/juego/:id',
      // Con clave: pasar al nivel siguiente empieza un juego nuevo.
      builder: (_, state) => PlayerLetters(
        child: GameScreen(
          key: ValueKey(state.pathParameters['id']),
          levelId: state.pathParameters['id']!,
        ),
      ),
    ),
    // Crear. `extra` es la obra que se abre para seguirla.
    GoRoute(path: '/crear', builder: (_, _) => const CreateScreen()),
    GoRoute(path: '/crear/obras', builder: (_, _) => const WorksScreen()),
    GoRoute(
      path: '/crear/escena',
      builder: (_, state) => SceneScreen(
        work: state.extra is SceneWork ? state.extra! as SceneWork : null,
      ),
    ),
    GoRoute(
      path: '/crear/dibujo',
      builder: (_, state) => DrawingScreen(
        work: state.extra is DrawingWork ? state.extra! as DrawingWork : null,
      ),
    ),
    GoRoute(
      path: '/crear/colorear',
      builder: (_, state) => PaintScreen(
        work: state.extra is PaintWork ? state.extra! as PaintWork : null,
      ),
    ),
    // Trazar letras y números.
    GoRoute(
      path: '/trazar',
      builder: (_, state) => TraceMenuScreen(
        numbers: state.uri.queryParameters.containsKey('numeros'),
      ),
    ),
    GoRoute(
      path: '/trazar/:symbol',
      redirect: (_, state) =>
          [
            ...kTraceLetters,
            ...kTraceNumbers,
          ].contains(state.pathParameters['symbol'])
          ? null
          : '/trazar',
      builder: (_, state) => TraceScreen(
        key: ValueKey(state.pathParameters['symbol']),
        symbol: state.pathParameters['symbol']!,
      ),
    ),
    // Áreas en las que se enfoca un jugador.
    GoRoute(
      path: '/areas/:player',
      builder: (_, state) => AreasScreen(
        playerId: int.parse(state.pathParameters['player']!),
      ),
    ),
  ],
);
