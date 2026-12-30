import 'package:material_ui/material_ui.dart' hide Feedback;

import '../l10n/app_localizations.dart';
import '../services/analytics.dart';
import '../services/feedback.dart';
import '../services/purchases.dart';
import '../services/store.dart';
import '../theme/skins.dart';
import '../theme/tokens.dart';
import 'skin_case.dart';
import 'skins.dart';

/// A short message at the bottom of the screen.
void showNotice(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      backgroundColor: AppColors.ink,
      duration: NoticeTokens.shown,
      content: Text(text, style: AppText.body.copyWith(color: AppColors.card)),
    ),
  );
}

/// Asks the store for an earlier purchase and says how that went.
Future<void> restorePurchases(
  BuildContext context,
  Purchases purchases,
  Feedback feedback,
) async {
  feedback.tap();
  final answer = await purchases.restore();
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context);
  showNotice(context, switch (answer) {
    Ownership.owned => l10n.proRestored,
    Ownership.pending => l10n.proPending,
    Ownership.none => l10n.proNothingToRestore,
    Ownership.unknown => l10n.proUnavailable,
  });
}

/// What Pro gives, its price from the store, and the two ways to get it.
class ProScreen extends StatefulWidget {
  const ProScreen({
    super.key,
    required this.store,
    required this.feedback,
    required this.purchases,
    required this.source,
  });

  final Store store;
  final Feedback feedback;
  final Purchases purchases;
  final ProSource source;

  @override
  State<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends State<ProScreen> {
  late final Purchases _purchases = widget.purchases;

  @override
  void initState() {
    super.initState();
    _purchases
      ..pageOpened(widget.source)
      ..loadPrice();
  }

  void _retry() {
    widget.feedback.tap();
    // Loading says nothing before the answer, so the spinner is drawn here.
    setState(() {
      _purchases.loadPrice();
    });
  }

  Future<void> _buy() async {
    widget.feedback.tap();
    final result = await _purchases.buy(widget.source);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    switch (result) {
      case BuyResult.failed:
        showNotice(context, l10n.proBuyFailed);
      case BuyResult.restored:
        showNotice(context, l10n.proRestored);
      // The page itself shows these, and a cancelled purchase shows nothing.
      case BuyResult.bought || BuyResult.pending || BuyResult.canceled:
    }
  }

  Widget _benefit(IconData icon, String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: Space.sm,
    children: [
      Icon(icon, color: AppColors.ink),
      Expanded(child: Text(text, style: AppText.body)),
    ],
  );

  List<Widget> _offer(AppLocalizations l10n) {
    if (widget.store.pro) {
      return [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: Space.sm,
          children: [
            const Icon(Icons.check_circle, color: AppColors.success),
            Flexible(child: Text(l10n.proOwned, style: AppText.heading)),
          ],
        ),
      ];
    }
    final price = _purchases.price;
    final busy = _purchases.busy;
    return [
      if (price == null && _purchases.unavailable) ...[
        Text(l10n.proUnavailable, style: AppText.body),
        const SizedBox(height: Space.md),
        FilledButton(onPressed: _retry, child: Text(l10n.retry)),
      ] else if (price == null)
        FilledButton(
          onPressed: null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: Space.sm,
            children: [
              const SizedBox.square(
                dimension: ProTokens.spinner,
                child: CircularProgressIndicator(
                  strokeWidth: ProTokens.spinnerWidth,
                  color: AppColors.inkDisabled,
                ),
              ),
              Flexible(child: Text(l10n.proLoading)),
            ],
          ),
        )
      else ...[
        if (_purchases.pending) ...[
          Text(l10n.proPending, style: AppText.body),
          const SizedBox(height: Space.md),
        ],
        FilledButton(
          onPressed: _purchases.pending || busy ? null : _buy,
          child: Text(l10n.proBuy(price)),
        ),
      ],
      const SizedBox(height: Space.md),
      OutlinedButton(
        onPressed: busy
            ? null
            : () => restorePurchases(context, _purchases, widget.feedback),
        child: Text(l10n.restorePurchases),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.wall,
        leading: IconButton(
          // Back leads to wherever this page was opened from.
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back, color: AppColors.ink),
          onPressed: () {
            widget.feedback.tap();
            Navigator.of(context).pop();
          },
        ),
        title: Text(l10n.pro, style: AppText.title),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([widget.store, _purchases]),
          builder: (_, _) => ListView(
            padding: const EdgeInsets.all(Space.lg),
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                spacing: Space.md,
                runSpacing: Space.md,
                children: [
                  for (final skin in Skin.values)
                    if (skin.isPro)
                      Semantics(
                        label: skinName(l10n, skin),
                        child: SkinCase(skin),
                      ),
                ],
              ),
              const SizedBox(height: Space.lg),
              _benefit(Icons.block, l10n.proNoAds),
              const SizedBox(height: Space.sm),
              _benefit(Icons.palette, l10n.proSkins),
              const SizedBox(height: Space.sm),
              _benefit(Icons.science, l10n.proLab),
              const SizedBox(height: Space.sm),
              _benefit(Icons.calendar_month, l10n.proArchive),
              const SizedBox(height: Space.sm),
              Text(
                l10n.proOnce,
                style: AppText.caption.copyWith(color: AppColors.inkMuted),
              ),
              const SizedBox(height: Space.lg),
              ..._offer(l10n),
            ],
          ),
        ),
      ),
    );
  }
}
