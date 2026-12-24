import 'package:flame/game.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:forge2d/forge2d.dart';
import 'package:material_ui/material_ui.dart';

import 'sim.dart';
import 'tank_game.dart';

/// Phase 0 measurements. H6: share of gameplay frames whose build + raster
/// time fits in 16.7 ms. H1: rounds a tester finishes in one sitting.
class Session {
  static int rounds = 0;
  static int frames = 0, onTime = 0, worstUs = 0, buildUs = 0, rasterUs = 0;
  static bool recording = false;

  static void init() {
    SchedulerBinding.instance.addTimingsCallback((timings) {
      if (!recording) return;
      for (final t in timings) {
        final us = (t.buildDuration + t.rasterDuration).inMicroseconds;
        frames++;
        if (us <= 16700) onTime++;
        if (us > worstUs) worstUs = us;
        buildUs += t.buildDuration.inMicroseconds;
        rasterUs += t.rasterDuration.inMicroseconds;
      }
    });
  }

  static String get frameSummary => frames == 0
      ? 'no frames yet'
      : '${(100 * onTime / frames).toStringAsFixed(1)}% of $frames frames '
            '≤16.7 ms · worst ${(worstUs / 1000).round()} ms\n'
            'avg build ${(buildUs / frames / 1000).toStringAsFixed(1)} ms · '
            'raster ${(rasterUs / frames / 1000).toStringAsFixed(1)} ms';
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await initializeForge2D();
  Session.init();
  runApp(
    const MaterialApp(
      title: 'Pocket Water Toys',
      debugShowCheckedModeBanner: false,
      home: ShelfScreen(),
    ),
  );
}

class ShelfScreen extends StatefulWidget {
  const ShelfScreen({super.key});

  @override
  State<ShelfScreen> createState() => _ShelfScreenState();
}

class _ShelfScreenState extends State<ShelfScreen> {
  Future<void> _play(Toy toy) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => PlayScreen(toy)));
    setState(() {}); // refresh the session numbers
  }

  Widget _shelf(List<Widget> toys) => Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: toys,
      ),
      Container(
        height: 16,
        margin: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFB07A4B),
          borderRadius: BorderRadius.circular(4),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 8,
              offset: Offset(0, 6),
            ),
          ],
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6E7CE),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const SizedBox(height: 12),
              const Text(
                'Pocket Water Toys',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF4A3424),
                ),
              ),
              const Text(
                'Pick up a toy',
                style: TextStyle(fontSize: 16, color: Color(0xFF8A6B52)),
              ),
              const Spacer(),
              _shelf([
                ToyCase(
                  label: 'Ring Toss',
                  color: caseColors[Toy.rings]!,
                  button: buttonColors[Toy.rings]!,
                  icon: Icons.trip_origin,
                  onTap: () => _play(Toy.rings),
                ),
                ToyCase(
                  label: 'Water Hoops',
                  color: caseColors[Toy.hoops]!,
                  button: buttonColors[Toy.hoops]!,
                  icon: Icons.sports_basketball,
                  onTap: () => _play(Toy.hoops),
                ),
              ]),
              const Spacer(),
              _shelf(const [
                ToyCase(
                  label: 'Fishing · soon',
                  color: Color(0xFF7ED6C1),
                  button: Color(0xFFFF9F43),
                  icon: Icons.phishing,
                ),
                ToyCase(
                  label: 'Coin Drop · soon',
                  color: Color(0xFFB39DFF),
                  button: Color(0xFFFFD23F),
                  icon: Icons.savings,
                ),
              ]),
              const Spacer(),
              Text(
                'Rounds finished: ${Session.rounds}\n${Session.frameSummary}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Color(0xFF8A6B52)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A miniature toy standing on the shelf. Without [onTap] it is a preview.
class ToyCase extends StatelessWidget {
  const ToyCase({
    super.key,
    required this.label,
    required this.color,
    required this.button,
    required this.icon,
    this.onTap,
  });

  final String label;
  final Color color, button;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Widget dot() => Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(color: button, shape: BoxShape.circle),
    );
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF4A3424),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: 128,
              height: 176,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF9FE8F5), Color(0xFF1C7FC4)],
                        ),
                      ),
                      child: Center(
                        child: Icon(icon, size: 46, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [dot(), dot()],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PlayScreen extends StatefulWidget {
  const PlayScreen(this.toy, {super.key});

  final Toy toy;

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> {
  late final game = TankGame(widget.toy);

  @override
  void initState() {
    super.initState();
    Session.recording = true;
    game.done.addListener(() {
      if (game.done.value) Session.rounds++;
    });
  }

  @override
  void dispose() {
    Session.recording = false;
    debugPrint('H6 ${Session.frameSummary} · rounds ${Session.rounds}');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF4A3424);
    return Scaffold(
      backgroundColor: caseColors[widget.toy],
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Back to shelf',
                        icon: const Icon(Icons.arrow_back, color: ink),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      ValueListenableBuilder(
                        valueListenable: game.scored,
                        builder: (_, scored, _) => Text(
                          '$scored / ${game.sim.pieces.length}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Start over',
                        icon: const Icon(Icons.refresh, color: ink),
                        onPressed: game.restart,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  // Raw pointers, not taps: both pumps can be held at once and
                  // a sliding thumb does not cancel the hold.
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) =>
                        game.pointerDown(e.pointer, e.localPosition),
                    onPointerUp: (e) => game.pointerUp(e.pointer),
                    onPointerCancel: (e) => game.pointerUp(e.pointer),
                    child: GameWidget(game: game),
                  ),
                ),
              ],
            ),
            ValueListenableBuilder(
              valueListenable: game.done,
              builder: (_, done, _) => done
                  ? Align(
                      alignment: const Alignment(0, -0.2),
                      child: Card(
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'All in!',
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: ink,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${game.sim.time.toStringAsFixed(1)} s · '
                                '${game.sim.presses} pumps',
                              ),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  FilledButton(
                                    onPressed: game.restart,
                                    child: const Text('Again'),
                                  ),
                                  const SizedBox(width: 12),
                                  OutlinedButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                    child: const Text('Shelf'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
