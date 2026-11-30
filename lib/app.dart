import 'package:material_ui/material_ui.dart';

import 'core/platform.dart';
import 'core/profile.dart';
import 'game/board.dart';
import 'game/levels.dart';
import 'screens/gameplay.dart';
import 'screens/info.dart';

class PrismApp extends StatelessWidget {
  const PrismApp({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: gameName,
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: aqua,
        brightness: Brightness.dark,
        primary: aqua,
      ),
      scaffoldBackgroundColor: const Color(0xff101629),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xff101629)),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(100, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(100, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    ),
    home: Home(profile: profile),
  );
}

void openPage(BuildContext context, Widget page, Profile profile) {
  if (profile.sound) platformAction('sound', 'button');
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

class Home extends StatefulWidget {
  const Home({super.key, required this.profile});
  final Profile profile;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with SingleTickerProviderStateMixin {
  late final AnimationController intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 980),
  )..forward();
  Profile get profile => widget.profile;

  @override
  void dispose() {
    intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -.7),
          radius: 1.05,
          colors: [Color(0xff25254d), Color(0xff101629)],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: intro,
            builder: (context, _) => intro.value < .65
                ? Opacity(
                    opacity: (intro.value * 5).clamp(0, 1),
                    child: const Brand(splash: true),
                  )
                : Opacity(
                    opacity: ((intro.value - .65) / .35).clamp(0, 1),
                    child: menu(),
                  ),
          ),
        ),
      ),
    ),
  );

  Widget menu() => ListenableBuilder(
    listenable: profile,
    builder: (context, _) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Brand(small: true),
            const SizedBox(height: 15),
            FilledButton.icon(
              icon: const Icon(Icons.play_arrow_rounded),
              onPressed: () => openPage(
                context,
                Gameplay(level: profile.current, profile: profile),
                profile,
              ),
              label: const Text('Play'),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 58)),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.grid_view_rounded),
              label: const Text('Level Selection'),
              onPressed: () =>
                  openPage(context, LevelSelection(profile: profile), profile),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.settings_outlined),
              label: const Text('Settings'),
              onPressed: () =>
                  openPage(context, Settings(profile: profile), profile),
            ),
            const SizedBox(height: 9),
            Text(
              'Best score  ${profile.best}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: violet,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (profile.saveFailed)
              const Text(
                'Progress could not be saved to this device.',
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final item in Info.values)
                  TextButton(
                    onPressed: () => openPage(
                      context,
                      InfoPage(info: item, profile: profile),
                      profile,
                    ),
                    child: Text(item.title),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class LevelSelection extends StatelessWidget {
  const LevelSelection({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Level Selection')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: profile,
        builder: (context, _) => GridView.builder(
          padding: const EdgeInsets.all(14),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 150,
            mainAxisExtent: 115,
            mainAxisSpacing: 9,
            crossAxisSpacing: 9,
          ),
          itemCount: layouts.length,
          itemBuilder: (context, index) {
            final level = index + 1;
            final unlocked = profile.unlocked(level);
            final cleared = profile.completed(level);
            return Card(
              clipBehavior: Clip.antiAlias,
              margin: EdgeInsets.zero,
              color: unlocked
                  ? const Color(0xff24314c)
                  : const Color(0xff171e30),
              child: InkWell(
                onTap: unlocked
                    ? () => openPage(
                        context,
                        Gameplay(level: level, profile: profile),
                        profile,
                      )
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        cleared
                            ? Icons.check_circle_outline
                            : unlocked
                            ? Icons.play_circle_outline
                            : Icons.lock_outline,
                        color: unlocked ? aqua : violet,
                        size: 19,
                      ),
                      Text(
                        'Level $level',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Flexible(
                        child: Text(
                          levelNames[index],
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class Settings extends StatelessWidget {
  const Settings({super.key, required this.profile});
  final Profile profile;

  Future<void> confirmReset(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset progress?'),
        content: const Text(
          'This clears completed levels and your best score on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (yes == true) await profile.reset();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: profile,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(12),
          children: [
            SwitchListTile(
              title: const Text('Sound'),
              value: profile.sound,
              secondary: const Icon(Icons.volume_up_outlined),
              onChanged: (value) => profile.settings(effects: value),
            ),
            SwitchListTile(
              title: const Text('Music'),
              value: profile.music,
              secondary: const Icon(Icons.music_note_outlined),
              onChanged: (value) => profile.settings(soundtrack: value),
            ),
            SwitchListTile(
              title: const Text('Vibration'),
              value: profile.vibration,
              secondary: const Icon(Icons.vibration),
              onChanged: (value) => profile.settings(haptics: value),
            ),
            ListTile(
              leading: const Icon(Icons.restart_alt),
              title: const Text('Reset Progress'),
              onTap: () => confirmReset(context),
            ),
            if (profile.saveFailed)
              const ListTile(
                title: Text('Changes could not be saved to this device.'),
              ),
            const Divider(),
            for (final item in Info.values)
              ListTile(
                title: Text(item.title),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openPage(
                  context,
                  InfoPage(info: item, profile: profile),
                  profile,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
