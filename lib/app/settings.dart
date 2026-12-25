import 'package:material_ui/material_ui.dart' hide Feedback;

import '../l10n/app_localizations.dart';
import '../services/feedback.dart';
import '../services/store.dart';
import '../theme/tokens.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.feedback,
  });

  final Store store;
  final Feedback feedback;

  Widget _switch(String label, bool value, Settings Function(bool on) change) =>
      SwitchListTile(
        title: Text(label, style: AppText.heading),
        value: value,
        onChanged: (on) {
          // Saved first, so that switching vibration on is felt.
          store.settings = change(on);
          feedback.tap();
        },
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.wall,
        leading: IconButton(
          tooltip: l10n.backToShelf,
          icon: const Icon(Icons.arrow_back, color: AppColors.ink),
          onPressed: () {
            feedback.tap();
            Navigator.of(context).pop();
          },
        ),
        title: Text(l10n.settingsTitle, style: AppText.title),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final settings = store.settings;
            return ListView(
              children: [
                _switch(
                  l10n.settingSound,
                  settings.sound,
                  (on) => settings.copyWith(sound: on),
                ),
                _switch(
                  l10n.settingHaptics,
                  settings.haptics,
                  (on) => settings.copyWith(haptics: on),
                ),
                _switch(
                  l10n.settingReduceMotion,
                  settings.reduceMotion,
                  (on) => settings.copyWith(reduceMotion: on),
                ),
                ListTile(
                  title: Text(l10n.settingTutorial, style: AppText.heading),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.ink,
                  ),
                  onTap: () {
                    feedback.tap();
                    Navigator.of(context).pushNamed('/tutorial');
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
