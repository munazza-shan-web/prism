import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/platform.dart';
import '../core/profile.dart';

enum Info {
  about('About'),
  privacy('Privacy Policy'),
  terms('Terms and Conditions'),
  contact('Contact Us');

  const Info(this.title);
  final String title;
}

class Brand extends StatelessWidget {
  const Brand({super.key, this.small = false, this.splash = false});
  final bool small;
  final bool splash;

  @override
  Widget build(BuildContext context) => Center(
    child: Image.asset(
      splash
          ? 'assets/logos/logo-splash.png'
          : small
          ? 'assets/logos/logo-small.png'
          : 'assets/logos/logo.png',
      width: small ? 160 : 282,
      semanticLabel: gameName,
    ),
  );
}

class InfoPage extends StatelessWidget {
  const InfoPage({super.key, required this.info, required this.profile});
  final Info info;
  final Profile profile;

  Future<void> email(BuildContext context, String subject) async {
    if (profile.sound) platformAction('sound', 'button');
    final opened = await platformAction('email', {
      'address': supportEmail,
      'subject': '$gameName: $subject',
      'body':
          'Hello,\n\n[Describe your $subject here.]\n\nGame version: $versionName',
    });
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No email app could open. You can copy the support address.',
          ),
        ),
      );
    }
  }

  void open(BuildContext context, Info target) {
    if (profile.sound) platformAction('sound', 'button');
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InfoPage(info: target, profile: profile),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(info.title)),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: switch (info) {
            Info.about => ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Brand(small: true),
                const SizedBox(height: 12),
                const Text(
                  'An offline arcade game with twenty levels. Keep the ball in play, break the bricks, and beat your best score.',
                ),
                const SizedBox(height: 16),
                const Text(
                  'Version $versionName\nPublished by $publisher\n© 2026 $publisher',
                ),
                const SizedBox(height: 12),
                for (final target in [Info.privacy, Info.terms, Info.contact])
                  ListTile(
                    title: Text(target.title),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => open(context, target),
                  ),
              ],
            ),
            Info.contact => ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  gameName,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const Text('Support from $publisher'),
                const SizedBox(height: 12),
                if (!supportConfigured)
                  const Text(
                    'The developer must add a support email address before these options can open an email draft.',
                  ),
                const SizedBox(height: 10),
                for (final purpose in [
                  'Feedback',
                  'Report a problem',
                  'Suggestions',
                ])
                  ListTile(
                    leading: const Icon(Icons.email_outlined),
                    title: Text(purpose),
                    enabled: supportConfigured,
                    onTap: supportConfigured
                        ? () => email(context, purpose)
                        : null,
                  ),
                TextButton.icon(
                  icon: const Icon(Icons.copy),
                  label: const Text(supportEmail),
                  onPressed: () async {
                    await Clipboard.setData(
                      const ClipboardData(text: supportEmail),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Support address copied.'),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
            Info.privacy || Info.terms => LegalText(
              asset: info == Info.privacy ? 'privacy' : 'terms',
            ),
          },
        ),
      ),
    ),
  );
}

class LegalText extends StatefulWidget {
  const LegalText({super.key, required this.asset});
  final String asset;

  @override
  State<LegalText> createState() => _LegalTextState();
}

class _LegalTextState extends State<LegalText> {
  late final Future<String> content = rootBundle.loadString(
    'assets/legal/${widget.asset}.txt',
  );

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: content,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Center(child: Text('This document could not be opened.'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final line in snapshot.data!.trim().split('\n'))
            if (line.startsWith('# '))
              Padding(
                padding: const EdgeInsets.only(top: 15, bottom: 5),
                child: Text(
                  line.substring(2),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              )
            else if (line.isNotEmpty)
              SelectableText(
                line
                    .replaceAll('{{publisher}}', publisher)
                    .replaceAll('{{support}}', supportEmail),
              ),
        ],
      );
    },
  );
}
