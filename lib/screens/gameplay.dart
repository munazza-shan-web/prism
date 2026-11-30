import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core/platform.dart';
import '../core/profile.dart';
import '../game/board.dart';
import '../game/engine.dart';
import '../game/levels.dart';

class Gameplay extends StatefulWidget {
  const Gameplay({super.key, required this.level, required this.profile});
  final int level;
  final Profile profile;

  @override
  State<Gameplay> createState() => _GameplayState();
}

class _GameplayState extends State<Gameplay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late Breaker game = Breaker(widget.level);
  late final Ticker ticker;
  final repaint = ValueNotifier(0);
  Duration previous = Duration.zero;
  bool foreground = true;

  @override
  void initState() {
    super.initState();
    ticker = createTicker(tick);
    WidgetsBinding.instance.addObserver(this);
    widget.profile.addListener(syncMusic);
  }

  void tick(Duration elapsed) {
    final oldPhase = game.phase;
    final oldScore = game.score;
    final oldAttempts = game.attempts;
    game.advance((elapsed - previous).inMicroseconds / 1000000);
    previous = elapsed;
    for (final event in game.events) {
      if (widget.profile.sound) platformAction('sound', event.name);
      if (widget.profile.vibration &&
          (event == GameEvent.lost || event == GameEvent.complete)) {
        HapticFeedback.mediumImpact();
      }
    }
    game.events.clear();
    if (oldPhase != game.phase && game.phase == Phase.complete) {
      widget.profile.finish(game.level, game.score);
    } else if (oldScore != game.score) {
      widget.profile.recordScore(game.score);
    }
    if (oldPhase != game.phase ||
        oldAttempts != game.attempts ||
        oldScore != game.score) {
      setState(() {});
      syncMusic();
    }
    repaint.value++;
    syncTicker();
  }

  void syncTicker() {
    if (game.active && foreground) {
      if (!ticker.isActive) {
        previous = Duration.zero;
        ticker.start();
      }
    } else if (ticker.isActive) {
      ticker.stop();
    }
  }

  void syncMusic() {
    platformAction(
      'music',
      widget.profile.music &&
          foreground &&
          (game.phase == Phase.playing || game.phase == Phase.lost),
    );
  }

  void change(VoidCallback action) {
    if (widget.profile.sound) platformAction('sound', 'button');
    setState(action);
    repaint.value++;
    syncTicker();
    syncMusic();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (!foreground && (game.active || game.phase == Phase.ready)) {
      change(game.pause);
    } else {
      syncMusic();
    }
  }

  @override
  void dispose() {
    widget.profile.removeListener(syncMusic);
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    repaint.dispose();
    platformAction('music', false);
    super.dispose();
  }

  void menu() {
    final navigator = Navigator.of(context);
    // Explicit Main Menu also dismisses the level grid when it opened this game.
    navigator.pop();
    navigator.popUntil((route) => route.isFirst);
  }

  void reset([int? level]) => change(() {
    game = Breaker(level ?? game.level);
  });

  void move(double localX, double width) {
    game.aim(localX / width * Breaker.width);
    repaint.value++;
  }

  @override
  Widget build(BuildContext context) {
    final phase = game.phase;
    return PopScope(
      canPop:
          phase == Phase.paused ||
          phase == Phase.complete ||
          phase == Phase.over,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) change(game.pause);
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text('Level ${game.level} / ${layouts.length}'),
          actions: [
            IconButton(
              tooltip: 'Pause',
              onPressed: game.active || phase == Phase.ready
                  ? () => change(game.pause)
                  : null,
              icon: const Icon(Icons.pause_rounded),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 5,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Score  ${game.score}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Semantics(
                      label: '${game.attempts} attempts remaining',
                      child: ExcludeSemantics(
                        child: Row(
                          children: List.generate(
                            3,
                            (i) => Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Icon(
                                i < game.attempts
                                    ? Icons.circle
                                    : Icons.circle_outlined,
                                size: 14,
                                color: i < game.attempts ? aqua : violet,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = math.max(
                      0.0,
                      math.min(
                        constraints.maxWidth - 20,
                        (constraints.maxHeight - 10) * 2 / 3,
                      ),
                    );
                    return Center(
                      child: SizedBox(
                        width: width,
                        height: width * 1.5,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapUp: (event) {
                                if (game.phase != Phase.ready) return;
                                move(event.localPosition.dx, width);
                                change(game.launch);
                              },
                              onHorizontalDragStart: (event) =>
                                  move(event.localPosition.dx, width),
                              onHorizontalDragUpdate: (event) =>
                                  move(event.localPosition.dx, width),
                              child: CustomPaint(
                                painter: BoardPainter(game, repaint),
                              ),
                            ),
                            if (phase == Phase.ready)
                              Align(
                                alignment: const Alignment(0, .3),
                                child: FilledButton.icon(
                                  onPressed: () => change(game.launch),
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('Launch'),
                                ),
                              ),
                            if (phase == Phase.lost)
                              const IgnorePointer(
                                child: Center(
                                  child: Chip(label: Text('Ball lost')),
                                ),
                              ),
                            if (phase == Phase.paused ||
                                phase == Phase.complete ||
                                phase == Phase.over)
                              ColoredBox(
                                color: const Color(0xe80b1123),
                                child: Center(
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.all(9),
                                    child: result(phase),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (phase == Phase.ready || phase == Phase.playing)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    phase == Phase.ready
                        ? 'Drag to aim · Tap to launch'
                        : 'Drag to move the paddle',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget result(Phase phase) {
    final paused = phase == Phase.paused;
    final complete = phase == Phase.complete;
    final title = paused
        ? 'Paused'
        : complete
        ? 'Level complete'
        : 'Game over';
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      child: Column(
        key: ValueKey(phase),
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (!paused)
            Text(
              'Level ${game.level} · Score ${game.score}',
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 10),
          if (paused)
            FilledButton(
              onPressed: () => change(game.resume),
              child: const Text('Resume'),
            ),
          if (complete)
            FilledButton(
              onPressed: game.level == layouts.length
                  ? menu
                  : () => reset(game.level + 1),
              child: Text(
                game.level == layouts.length ? 'Finish campaign' : 'Continue',
              ),
            ),
          OutlinedButton(
            onPressed: () => reset(),
            child: Text(
              paused
                  ? 'Restart Level'
                  : complete
                  ? 'Replay'
                  : 'Retry',
            ),
          ),
          if (paused)
            ListenableBuilder(
              listenable: widget.profile,
              builder: (_, _) => TextButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => SoundDialog(profile: widget.profile),
                ),
                icon: const Icon(Icons.tune),
                label: const Text('Sound Settings'),
              ),
            ),
          TextButton(onPressed: menu, child: const Text('Main Menu')),
        ],
      ),
    );
  }
}

class SoundDialog extends StatelessWidget {
  const SoundDialog({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Sound Settings'),
    content: ListenableBuilder(
      listenable: profile,
      builder: (_, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            title: const Text('Sound'),
            value: profile.sound,
            onChanged: (value) => profile.settings(effects: value),
          ),
          SwitchListTile(
            title: const Text('Music'),
            value: profile.music,
            onChanged: (value) => profile.settings(soundtrack: value),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Done'),
      ),
    ],
  );
}
