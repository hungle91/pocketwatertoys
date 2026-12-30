import 'package:material_ui/material_ui.dart' hide Feedback;

import '../game/daily.dart';
import '../game/tank_config.dart';
import '../l10n/app_localizations.dart';
import '../services/analytics.dart';
import '../services/feedback.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import 'skins.dart';

const archiveRoute = '/archive';

/// The first day whose tank `test/daily_test.dart` keeps from changing.
final _firstDay = DateTime(2027);

/// Below [archiveRoute], so that Back leads there, also when the app opens on
/// it.
String pastRoute(Toy toy, int day) => '$archiveRoute/${toy.name}.$day';

/// The toy and the day of a [pastRoute]; null for any other route, and for a
/// toy without daily tanks.
(Toy, int)? parsePastRoute(String? route) {
  final match = RegExp('^$archiveRoute/(\\w+)\\.(\\d+)\$')
      .firstMatch(route ?? '');
  final toy = Toy.values.asNameMap()[match?[1]];
  return toy == null || toy.freeOnly ? null : (toy, int.parse(match![2]!));
}

/// The daily tanks of the days gone by. Everyone can look; only an owner of Pro
/// can play.
class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({
    super.key,
    required this.store,
    required this.feedback,
    required this.clock,
  });

  final Store store;
  final Feedback feedback;
  final DateTime Function() clock;

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  /// Both stay when midnight passes on this screen.
  late final DateTime _today = widget.clock();
  late final _yesterday = DateTime(_today.year, _today.month, _today.day - 1);

  /// A clock that has not reached [_firstDay] still leaves one day.
  late final _first = _yesterday.isBefore(_firstDay) ? _yesterday : _firstDay;

  late DateTime _picked = _lastPlayed ?? _yesterday;

  /// The day of the unfinished round that was stored last: playing another day
  /// would replace it.
  DateTime? get _lastPlayed {
    final day = [
      for (final round in widget.store.rounds.unfinished.entries)
        if (round.key.endsWith('.${Mode.archive.name}')) round.value['day'],
    ].lastOrNull;
    if (day is! int) return null;
    final date = DateUtils.dateOnly(dateOf(day));
    return date.isBefore(_first) || date.isAfter(_yesterday) ? null : date;
  }

  /// The day of the round of [toy] that playing the picked day would replace.
  /// One that was never pumped is no loss.
  int? _replaced(Toy toy) =>
      switch (widget.store.rounds.unfinished[Mode.archive.keyOf(toy)]) {
        {'day': final int day, 'presses': final int presses}
            when widget.store.pro && presses > 0 && day != dayKey(_picked) =>
          day,
        _ => null,
      };

  void _play(Toy toy) {
    widget.feedback.tap();
    final navigator = Navigator.of(context);
    if (widget.store.pro) {
      navigator.pushNamed(pastRoute(toy, dayKey(_picked)));
    } else {
      navigator.pushNamed('/pro', arguments: ProSource.archive);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.wall,
        leading: IconButton(
          tooltip: l10n.backToShelf,
          icon: const Icon(Icons.arrow_back, color: AppColors.ink),
          onPressed: () {
            widget.feedback.tap();
            Navigator.of(context).pop();
          },
        ),
        title: Text(l10n.archive, style: AppText.title),
      ),
      body: SafeArea(
        child: ListView(
          children: [
            Theme(
              // On Android the calendar vibrates by itself, whatever the
              // settings of the app say.
              data: theme.copyWith(
                platform: TargetPlatform.iOS,
                colorScheme: theme.colorScheme.copyWith(
                  onSurface: AppColors.ink,
                  onSurfaceVariant: AppColors.inkMuted,
                ),
                datePickerTheme: const DatePickerThemeData(
                  subHeaderForegroundColor: AppColors.inkMuted,
                ),
              ),
              child: CalendarDatePicker(
                initialDate: _picked,
                firstDate: _first,
                lastDate: _yesterday,
                currentDate: _today,
                onDateChanged: (day) {
                  widget.feedback.tap();
                  setState(() => _picked = day);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.lg,
                0,
                Space.lg,
                Space.lg,
              ),
              child: ListenableBuilder(
                listenable: widget.store,
                builder: (context, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Space.sm,
                  children: [
                    Text(
                      MaterialLocalizations.of(context).formatFullDate(_picked),
                      textAlign: TextAlign.center,
                      style: AppText.heading,
                    ),
                    for (final (toy, name) in [
                      (Toy.rings, l10n.toyRings),
                      (Toy.hoops, l10n.toyHoops),
                    ])
                      FilledButton(
                        onPressed: () => _play(toy),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: Space.sm,
                          children: [
                            Flexible(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // First, so that no screen cuts off the note alone.
                                  if (_replaced(toy) case final day?)
                                    Text(
                                      l10n.archiveReplaces(
                                        MaterialLocalizations.of(context)
                                            .formatShortDate(dateOf(day)),
                                      ),
                                      textAlign: TextAlign.center,
                                      style: AppText.caption.copyWith(
                                        color: AppColors.onAction,
                                      ),
                                    ),
                                  Text(name, textAlign: TextAlign.center),
                                ],
                              ),
                            ),
                            if (!widget.store.pro) const ProBadge(),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
