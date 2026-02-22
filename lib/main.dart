import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as ws_status;

import 'local_chess.dart';
import 'story_data.dart';
import 'story_progress.dart';
import 'story_data.dart';
import 'story_progress.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  runApp(const ChessApp());
}

String resolveWsUrl() {
  if (Platform.isAndroid) {
    return 'ws://10.1.206.195:8080/ws';
  }
  return 'ws://10.1.206.195:8080/ws';
}

class ChessApp extends StatefulWidget {
  const ChessApp({super.key});

  @override
  State<ChessApp> createState() => _ChessAppState();
}

class _ChessAppState extends State<ChessApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme(bool isDark) {
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    final baseLightTheme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF0F766E),
        brightness: Brightness.light,
      ),
      useMaterial3: true,
    );
    final baseDarkTheme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF0F766E),
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
    );

    return MaterialApp(
      title: 'Chess Arena',
      debugShowCheckedModeBanner: false,
      theme: baseLightTheme.copyWith(
        textTheme: GoogleFonts.playfairDisplayTextTheme(
          baseLightTheme.textTheme,
        ),
        scaffoldBackgroundColor: const Color(0xFFF6F1E9),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF6F1E9),
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      darkTheme: baseDarkTheme.copyWith(
        textTheme: GoogleFonts.playfairDisplayTextTheme(
          baseDarkTheme.textTheme,
        ),
        scaffoldBackgroundColor: const Color(0xFF0F1115),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F1115),
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      themeMode: _themeMode,
      home: MainMenuScreen(
        isDark: _themeMode == ThemeMode.dark,
        onThemeChanged: _toggleTheme,
      ),
    );
  }
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) {
      return;
    }
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _plugin.initialize(settings);
    await _requestPermissions();
    _initialized = true;
  }

  Future<void> _requestPermissions() async {
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    await ios?.requestPermissions(alert: true, badge: true, sound: true);

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
  }

  Future<void> showTurnNotification({required String opponentName}) async {
    const androidDetails = AndroidNotificationDetails(
      'turn_notifications',
      'Turn Notifications',
      channelDescription: 'Alerts when it is your turn to move',
      importance: Importance.max,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    final id = DateTime.now().millisecondsSinceEpoch.remainder(100000);
    await _plugin.show(
      id,
      'Your turn',
      'It is your move against $opponentName',
      details,
    );
  }
}

enum RoomMode { public, private, bot }

class MainMenuScreen extends StatelessWidget {
  const MainMenuScreen({
    super.key,
    required this.isDark,
    required this.onThemeChanged,
  });

  final bool isDark;
  final ValueChanged<bool> onThemeChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? const [Color(0xFF0F1115), Color(0xFF1B1F27)]
                : const [Color(0xFFF6F1E9), Color(0xFFE7DCC8)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                Text(
                  'Chess Arena',
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? const Color(0xFFE5E7EB)
                        : const Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Play fast matches or invite a friend.',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: isDark
                        ? const Color(0xFF9CA3AF)
                        : const Color(0xFF4B5563),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Icon(
                      isDark ? Icons.dark_mode : Icons.light_mode,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      isDark ? 'Dark Mode' : 'Light Mode',
                      style: theme.textTheme.titleMedium,
                    ),
                    const Spacer(),
                    Switch(value: isDark, onChanged: onThemeChanged),
                  ],
                ),
                const Spacer(),
                MenuButton(
                  label: 'Play Public Match',
                  subtitle: 'Join the live queue',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const WaitingRoomScreen(mode: RoomMode.public),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                MenuButton(
                  label: 'Invite a Friend',
                  subtitle: 'Create a private room',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const WaitingRoomScreen(mode: RoomMode.private),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                MenuButton(
                  label: 'Start Local Board',
                  subtitle: 'Practice on device',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const GameBoardScreen(localOnly: true),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                MenuButton(
                  label: 'Play vs Bot',
                  subtitle: 'Solo training match',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const WaitingRoomScreen(mode: RoomMode.bot),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                MenuButton(
                  label: 'Play vs Bot (Offline)',
                  subtitle: 'No internet required',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const GameBoardScreen(
                        localOnly: true,
                        localBot: true,
                        opponentName: 'Bot',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                MenuButton(
                  label: 'Story Mode',
                  subtitle: 'Progress through chapters',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const StoryModeScreen()),
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WaitingRoomScreen extends StatefulWidget {
  const WaitingRoomScreen({super.key, required this.mode, this.storyTitle});

  final RoomMode mode;
  final String? storyTitle;

  @override
  State<WaitingRoomScreen> createState() => _WaitingRoomScreenState();
}

class _WaitingRoomScreenState extends State<WaitingRoomScreen> {
  late final WebSocketChannel channel;
  StreamSubscription? subscription;
  Stream<dynamic>? broadcastStream;
  final TextEditingController nameController = TextEditingController(
    text: 'Player',
  );
  final TextEditingController codeController = TextEditingController();

  String? roomId;
  String? roomCode;
  String status = 'Connecting...';
  bool closeOnDispose = true;

  @override
  void initState() {
    super.initState();
    channel = WebSocketChannel.connect(Uri.parse(resolveWsUrl()));
    broadcastStream = channel.stream.asBroadcastStream();
    subscription = broadcastStream!.listen(
      handleMessage,
      onError: (error) {
        setState(() => status = 'Connection error');
      },
      onDone: () {
        setState(() => status = 'Disconnected');
      },
    );

    if (widget.mode == RoomMode.public) {
      send({
        'type': 'join_public',
        'data': {'name': nameController.text},
      });
      setState(() => status = 'Waiting in public queue...');
    } else if (widget.mode == RoomMode.private) {
      send({
        'type': 'create_private',
        'data': {'name': nameController.text},
      });
      setState(() => status = 'Creating private room...');
    } else {
      send({
        'type': 'play_bot',
        'data': {'name': nameController.text},
      });
      setState(() => status = 'Starting bot match...');
    }
  }

  @override
  void dispose() {
    if (closeOnDispose) {
      channel.sink.add(jsonEncode({'type': 'leave'}));
      channel.sink.close(ws_status.goingAway);
    }
    subscription?.cancel();
    nameController.dispose();
    codeController.dispose();
    super.dispose();
  }

  void send(Map<String, dynamic> payload) {
    channel.sink.add(jsonEncode(payload));
  }

  void handleMessage(dynamic message) {
    final Map<String, dynamic> decoded = jsonDecode(message as String);
    final type = decoded['type'] as String?;
    final data = decoded['data'] as Map<String, dynamic>? ?? {};

    switch (type) {
      case 'room_created':
        setState(() {
          roomId = data['roomId'] as String?;
          roomCode = data['code'] as String?;
          status = 'Share code $roomCode with a friend';
        });
        break;
      case 'queue_status':
        setState(() => status = data['message'] as String? ?? status);
        break;
      case 'room_joined':
        final room = data['roomId'] as String?;
        if (room == null) {
          return;
        }
        closeOnDispose = false;
        subscription?.cancel();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => GameBoardScreen(
              roomId: room,
              playerColor: data['color'] as String? ?? 'white',
              opponentName: data['opponentName'] as String? ?? 'Opponent',
              channel: channel,
              stream: broadcastStream,
            ),
          ),
        );
        break;
      case 'error':
        setState(() => status = data['message'] as String? ?? 'Error');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Waiting Room')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.mode == RoomMode.public
                  ? 'Public Queue'
                  : widget.mode == RoomMode.private
                  ? 'Private Room'
                  : widget.storyTitle ?? 'Bot Match',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                hintText: 'Your name',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onSubmitted: (_) {
                if (widget.mode == RoomMode.public) {
                  send({
                    'type': 'join_public',
                    'data': {'name': nameController.text},
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            if (widget.mode == RoomMode.private) ...[
              Text(
                'Invite Code',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  roomCode ?? 'Generating...',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: codeController,
                decoration: InputDecoration(
                  hintText: 'Enter code to join',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  send({
                    'type': 'join_private',
                    'data': {
                      'name': nameController.text,
                      'code': codeController.text.trim(),
                    },
                  });
                },
                child: const Text('Join Private Room'),
              ),
            ],
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF2E6D2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.hourglass_bottom),
                  const SizedBox(width: 12),
                  Expanded(child: Text(status)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GameBoardScreen extends StatefulWidget {
  const GameBoardScreen({
    super.key,
    this.roomId,
    this.playerColor = 'white',
    this.opponentName = 'Opponent',
    this.channel,
    this.stream,
    this.localOnly = false,
    this.localBot = false,
    this.localGameOverride,
    this.statusOverride,
    this.onLocalMove,
    this.onRestartLocal,
    this.hideLocalActions = false,
  });

  final String? roomId;
  final String playerColor;
  final String opponentName;
  final WebSocketChannel? channel;
  final Stream<dynamic>? stream;
  final bool localOnly;
  final bool localBot;
  final LocalChessGame? localGameOverride;
  final String? statusOverride;
  final void Function(String from, String to)? onLocalMove;
  final VoidCallback? onRestartLocal;
  final bool hideLocalActions;

  @override
  State<GameBoardScreen> createState() => _GameBoardScreenState();
}

class _GameBoardScreenState extends State<GameBoardScreen> {
  late List<List<String>> board;
  StreamSubscription? subscription;
  String turn = 'white';
  String status = 'Game on';
  String? selected;
  String? lastNotifiedTurn;
  bool gameOver = false;
  String resultMessage = '';
  LocalChessGame? localGame;
  LocalBot? localBot;

  @override
  void initState() {
    super.initState();
    board = buildInitialBoard();
    subscription = widget.stream?.listen(handleMessage);
    if (widget.localOnly || widget.localBot) {
      localGame = widget.localGameOverride ?? LocalChessGame();
      board = localGame!.board;
      turn = localGame!.turn;
      status = widget.localBot ? 'Offline bot match' : 'Local game';
      if (widget.statusOverride != null) {
        status = widget.statusOverride!;
      }
      if (widget.localBot) {
        localBot = LocalBot(color: 'black');
      }
      if (widget.localBot && localGame!.turn == localBot!.color) {
        _runLocalBotTurn();
      }
    }
  }

  void handleMessage(dynamic message) {
    final Map<String, dynamic> decoded = jsonDecode(message as String);
    final type = decoded['type'] as String?;
    final data = decoded['data'] as Map<String, dynamic>? ?? {};

    switch (type) {
      case 'game_state':
        final incoming = data['board'] as List<dynamic>? ?? [];
        setState(() {
          board = incoming
              .map(
                (row) => (row as List<dynamic>)
                    .map((cell) => cell as String)
                    .toList(),
              )
              .toList();
          turn = data['turn'] as String? ?? turn;
          gameOver = data['over'] as bool? ?? gameOver;
          if (!gameOver) {
            resultMessage = '';
            status = 'Game on';
          }
        });
        notifyIfMyTurn();
        break;
      case 'turn':
        setState(() => turn = data['turn'] as String? ?? turn);
        notifyIfMyTurn();
        break;
      case 'game_over':
        final result = data['result'] as String? ?? 'Game over';
        setState(() {
          gameOver = true;
          resultMessage = result;
          status = resultMessage;
        });
        showGameOverDialog();
        break;
      case 'info':
        setState(() => status = data['message'] as String? ?? status);
        break;
      case 'error':
        setState(() => status = data['message'] as String? ?? status);
        break;
      case 'opponent_left':
        setState(() {
          gameOver = true;
          resultMessage = 'Opponent left: you win';
          status = resultMessage;
        });
        showOpponentLeftDialog();
        break;
    }
  }

  List<List<String>> buildInitialBoard() {
    return [
      ['r', 'n', 'b', 'q', 'k', 'b', 'n', 'r'],
      ['p', 'p', 'p', 'p', 'p', 'p', 'p', 'p'],
      ['', '', '', '', '', '', '', ''],
      ['', '', '', '', '', '', '', ''],
      ['', '', '', '', '', '', '', ''],
      ['', '', '', '', '', '', '', ''],
      ['P', 'P', 'P', 'P', 'P', 'P', 'P', 'P'],
      ['R', 'N', 'B', 'Q', 'K', 'B', 'N', 'R'],
    ];
  }

  void sendMove(String from, String to) {
    if (widget.channel == null || widget.roomId == null) {
      return;
    }
    widget.channel!.sink.add(
      jsonEncode({
        'type': 'make_move',
        'data': {'roomId': widget.roomId, 'from': from, 'to': to},
      }),
    );
  }

  void handleTap(int row, int col) {
    final isGameOver = widget.localGameOverride?.gameOver ?? gameOver;
    if (isGameOver) {
      return;
    }
    final square = '${String.fromCharCode('a'.codeUnitAt(0) + col)}${8 - row}';
    if (selected == null) {
      setState(() => selected = square);
      return;
    }
    final from = selected!;
    setState(() => selected = null);
    if (widget.localOnly || widget.localBot) {
      if (widget.onLocalMove != null) {
        widget.onLocalMove!(from, square);
      } else {
        final success = localGame?.applyMove(from, square) ?? false;
        if (!success) {
          setState(() => status = 'Illegal move');
          return;
        }
        setState(() {
          board = localGame!.board;
          turn = localGame!.turn;
          gameOver = localGame!.gameOver;
          resultMessage = localGame!.result;
          status = gameOver ? resultMessage : '$turn to move';
        });
        if (gameOver) {
          showGameOverDialog();
          return;
        }
        if (widget.localBot) {
          _runLocalBotTurn();
        }
      }
      return;
    }
    if (!widget.localOnly) {
      sendMove(from, square);
    }
  }

  void _runLocalBotTurn() {
    if (localGame == null || localBot == null) return;
    if (localGame!.gameOver) return;
    if (localGame!.turn != localBot!.color) return;
    final move = localBot!.pickMove(localGame!);
    if (move == null) return;
    localGame!.applyMove(move.$1, move.$2);
    setState(() {
      board = localGame!.board;
      turn = localGame!.turn;
      gameOver = localGame!.gameOver;
      resultMessage = localGame!.result;
      status = gameOver ? resultMessage : '$turn to move';
    });
    if (gameOver) {
      showGameOverDialog();
    }
  }

  void restartGame() {
    if (widget.localOnly || widget.localBot) {
      if (widget.onRestartLocal != null) {
        widget.onRestartLocal!();
        return;
      }
    }
    if (widget.localOnly) {
      setState(() {
        if (localGame != null) {
          localGame!.reset();
          board = localGame!.board;
          turn = localGame!.turn;
        } else {
          board = buildInitialBoard();
          turn = 'white';
        }
        status = widget.localBot ? 'Offline bot match' : 'New game started';
        if (widget.statusOverride != null) {
          status = widget.statusOverride!;
        }
        gameOver = false;
        resultMessage = '';
        selected = null;
      });
      return;
    }
    if (widget.localBot) {
      if (widget.onRestartLocal != null) {
        widget.onRestartLocal!();
      } else {
        setState(() {
          localGame?.reset();
          board = localGame?.board ?? buildInitialBoard();
          turn = localGame?.turn ?? 'white';
          status = 'Offline bot match';
          if (widget.statusOverride != null) {
            status = widget.statusOverride!;
          }
          gameOver = false;
          resultMessage = '';
          selected = null;
        });
      }
      return;
    }
    if (widget.channel == null || widget.roomId == null) {
      return;
    }
    widget.channel!.sink.add(
      jsonEncode({
        'type': 'restart',
        'data': {'roomId': widget.roomId},
      }),
    );
  }

  void notifyIfMyTurn() {
    if (widget.localOnly || widget.localBot) {
      return;
    }
    if (gameOver) {
      return;
    }
    if (turn == widget.playerColor && lastNotifiedTurn != turn) {
      lastNotifiedTurn = turn;
      setState(() => status = 'Your turn');
      NotificationService.instance.showTurnNotification(
        opponentName: widget.opponentName,
      );
    }
  }

  void resignGame() {
    if (gameOver) {
      return;
    }
    if (widget.localOnly) {
      final winner = turn == 'white' ? 'black' : 'white';
      setState(() {
        gameOver = true;
        resultMessage = 'resignation: $winner wins';
        status = resultMessage;
      });
      showGameOverDialog();
      return;
    }
    if (widget.localBot) {
      setState(() {
        gameOver = true;
        resultMessage = 'resignation: black wins';
        status = resultMessage;
      });
      showGameOverDialog();
      return;
    }
    if (widget.channel == null || widget.roomId == null) {
      return;
    }
    widget.channel!.sink.add(
      jsonEncode({
        'type': 'resign',
        'data': {'roomId': widget.roomId},
      }),
    );
  }

  void leaveGame() {
    if (!widget.localOnly && !widget.localBot && widget.channel != null) {
      widget.channel!.sink.add(jsonEncode({'type': 'leave'}));
      widget.channel!.sink.close(ws_status.goingAway);
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void showGameOverDialog() {
    if (!mounted) {
      return;
    }
    final title = _resolveOutcomeTitle(resultMessage);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(resultMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  String _resolveOutcomeTitle(String result) {
    if (widget.localOnly || widget.localBot) {
      return 'Game Over';
    }
    final lower = result.toLowerCase();
    final winner = lower.contains('white wins')
        ? 'white'
        : lower.contains('black wins')
            ? 'black'
            : null;
    if (winner == null) {
      return 'Draw';
    }
    if (winner == widget.playerColor) {
      return 'You Win';
    }
    return 'You Lose';
  }

  void showOpponentLeftDialog() {
    if (!mounted) {
      return;
    }
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('You Win'),
        content: Text(resultMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              leaveGame();
            },
            child: const Text('Leave'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final boardSize = size.width < 520 ? size.width - 40 : 480.0;
    final displayBoard = widget.localGameOverride?.board ?? board;
    final displayTurn = widget.localGameOverride?.turn ?? turn;
    final displayStatus = widget.statusOverride ?? status;

    return WillPopScope(
      onWillPop: () async {
        leaveGame();
        return false;
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Game Board')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.circle, size: 12, color: Color(0xFF0F766E)),
                const SizedBox(width: 8),
                Text(
                  '$displayTurn to move',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                Text(
                  displayStatus,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Center(
              child: SizedBox(
                width: boardSize,
                height: boardSize,
                child: GridView.builder(
                  itemCount: 64,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 8,
                  ),
                  itemBuilder: (context, index) {
                    final row = index ~/ 8;
                    final col = index % 8;
                    final isDark = (row + col) % 2 == 1;
                    final piece = displayBoard[row][col];
                    final square =
                        '${String.fromCharCode('a'.codeUnitAt(0) + col)}${8 - row}';
                    final isSelected = selected == square;
                    return GestureDetector(
                      onTap: () => handleTap(row, col),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF9C7A54)
                              : const Color(0xFFF2E6D2),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF0F766E)
                                : const Color(0xFFB99C7A),
                            width: isSelected ? 2 : 0.5,
                          ),
                        ),
                        child: Text(
                          piece,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: piece.isEmpty
                                    ? const Color(0xFF1F2937)
                                    : piece == piece.toUpperCase()
                                    ? const Color(0xFF1F2937)
                                    : const Color(0xFF6B3F1D),
                              ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (widget.localOnly || widget.localBot) ...[
                  if (!widget.hideLocalActions) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: restartGame,
                        child: const Text('Restart'),
                      ),
                    ),
                    if (widget.onRestartLocal == null) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: resignGame,
                          child: const Text('Resign'),
                        ),
                      ),
                    ],
                  ],
                ] else ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: leaveGame,
                      child: const Text('Leave'),
                    ),
                  ),
                ],
              ],
            ),
          ],
          ),
        ),
      ),
    );
  }
}

class MenuButton extends StatelessWidget {
  const MenuButton({
    super.key,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A000000),
              blurRadius: 12,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: const Color(0xFF0F766E),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.sports_esports, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

class StoryModeScreen extends StatefulWidget {
  const StoryModeScreen({super.key});

  @override
  State<StoryModeScreen> createState() => _StoryModeScreenState();
}

class _StoryModeScreenState extends State<StoryModeScreen> {
  late Future<List<bool>> _progressFuture;

  @override
  void initState() {
    super.initState();
    _progressFuture = _loadProgress();
  }

  Future<List<bool>> _loadProgress() async {
    final progress = StoryProgress();
    final completed = <bool>[];
    for (final chapter in storyChapters) {
      completed.add(await progress.isCompleted(chapter.id));
    }
    return completed;
  }

  Future<void> _openChapter(StoryChapter chapter) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoryGameScreen(chapter: chapter),
      ),
    );
    setState(() {
      _progressFuture = _loadProgress();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Story Mode')),
      body: FutureBuilder<List<bool>>(
        future: _progressFuture,
        builder: (context, snapshot) {
          final completed =
              snapshot.data ?? List.filled(storyChapters.length, false);
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: storyChapters.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final chapter = storyChapters[index];
              final isCompleted = completed[index];
              final isUnlocked = index == 0 || completed[index - 1];
              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListTile(
                  title: Text(
                    chapter.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(chapter.description),
                  trailing: isCompleted
                      ? const Icon(Icons.check_circle, color: Color(0xFF0F766E))
                      : isUnlocked
                      ? const Icon(Icons.arrow_forward_ios, size: 16)
                      : const Icon(Icons.lock, size: 18),
                  onTap: isUnlocked ? () => _openChapter(chapter) : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class StoryGameScreen extends StatefulWidget {
  const StoryGameScreen({super.key, required this.chapter});

  final StoryChapter chapter;

  @override
  State<StoryGameScreen> createState() => _StoryGameScreenState();
}

class _StoryGameScreenState extends State<StoryGameScreen> {
  late LocalChessGame localGame;
  LocalBot? localBot;
  int playerMoves = 0;
  String status = '';
  bool completed = false;

  @override
  void initState() {
    super.initState();
    localGame = LocalChessGame();
    localGame.loadFromFen(widget.chapter.fen);
    final botColor = widget.chapter.playerColor == 'white' ? 'black' : 'white';
    localBot = LocalBot(color: botColor);
    status = widget.chapter.goal;

    if (localGame.turn == botColor) {
      _runBotTurn();
    }
  }

  Future<void> _runBotTurn() async {
    if (localGame.gameOver) return;
    final move = localBot?.pickMove(localGame);
    if (move == null) return;
    localGame.applyMove(move.$1, move.$2);
    if (mounted) {
      setState(() {});
      _checkStoryOutcome();
    }
  }

  void _checkStoryOutcome() {
    if (!localGame.gameOver) {
      return;
    }
    final winner = _winnerFromResult(localGame.result);
    final playerWins = winner == widget.chapter.playerColor;
    if (playerWins) {
      completed = true;
      _markComplete();
    }
    _showOutcomeDialog(playerWins);
  }

  String? _winnerFromResult(String result) {
    if (result.startsWith('checkmate: white wins')) return 'white';
    if (result.startsWith('checkmate: black wins')) return 'black';
    if (result.startsWith('resignation: white wins')) return 'white';
    if (result.startsWith('resignation: black wins')) return 'black';
    return null;
  }

  Future<void> _markComplete() async {
    final progress = StoryProgress();
    await progress.complete(widget.chapter.id);
  }

  void _showOutcomeDialog(bool playerWins) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(playerWins ? 'You Win' : 'Try Again'),
        content: Text(widget.chapter.goal),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    ).then((_) {
      if (completed) {
        Navigator.of(context).pop();
      }
    });
  }

  void _handlePlayerMove(String from, String to) {
    if (localGame.gameOver) return;
    final success = localGame.applyMove(from, to);
    if (!success) {
      setState(() => status = 'Illegal move');
      return;
    }
    playerMoves += 1;
    setState(() => status = widget.chapter.goal);
    _checkStoryOutcome();
    if (localGame.gameOver) return;
    if (playerMoves >= widget.chapter.maxPlayerMoves) {
      localGame.gameOver = true;
      localGame.result = 'Goal not met: ${widget.chapter.goal}';
      _showOutcomeDialog(false);
      return;
    }
    _runBotTurn();
  }

  void _restart() {
    setState(() {
      localGame.loadFromFen(widget.chapter.fen);
      playerMoves = 0;
      status = widget.chapter.goal;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GameBoardScreen(
      localOnly: true,
      localBot: false,
      localGameOverride: localGame,
      statusOverride: status,
      opponentName: 'Story Bot',
      onLocalMove: _handlePlayerMove,
      onRestartLocal: _restart,
      hideLocalActions: false,
    );
  }
}
