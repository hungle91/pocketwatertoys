import 'package:material_ui/material_ui.dart' hide Feedback;

import '../l10n/app_localizations.dart';
import '../services/ads.dart';
import '../services/analytics.dart';
import '../services/feedback.dart';
import '../services/purchases.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import 'pro.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.feedback,
    required this.purchases,
    required this.ads,
    required this.readout,
  });

  final Store store;
  final Feedback feedback;
  final Purchases purchases;
  final Ads ads;

  /// Test numbers for the owner, at the end of the page.
  final String readout;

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
          listenable: Listenable.merge([store, purchases, ads]),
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
                ListTile(
                  title: Text(
                    store.pro ? l10n.proOwned : l10n.settingRemoveAds,
                    style: AppText.heading,
                  ),
                  trailing: store.pro
                      ? const Icon(Icons.check_circle, color: AppColors.success)
                      : const Icon(Icons.chevron_right, color: AppColors.ink),
                  onTap: () {
                    feedback.tap();
                    Navigator.of(context)
                        .pushNamed('/pro', arguments: ProSource.settings);
                  },
                ),
                ListTile(
                  title: Text(l10n.restorePurchases, style: AppText.heading),
                  enabled: !purchases.busy,
                  onTap: () => restorePurchases(context, purchases, feedback),
                ),
                _switch(
                  l10n.settingStatistics,
                  settings.statistics,
                  (on) => settings.copyWith(statistics: on),
                ),
                if (ads.privacyOptions)
                  ListTile(
                    title: Text(l10n.settingPrivacy, style: AppText.heading),
                    onTap: () {
                      feedback.tap();
                      ads.showPrivacyOptions();
                    },
                  ),
                Padding(
                  padding: const EdgeInsets.all(Space.lg),
                  child: Text(
                    readout,
                    textAlign: TextAlign.center,
                    style: AppText.caption.copyWith(color: AppColors.inkMuted),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
