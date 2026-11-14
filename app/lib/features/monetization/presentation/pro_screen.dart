import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/features/destination/presentation/widgets/osm_attribution.dart';
import 'package:napstop/features/monetization/domain/ad_decision.dart';
import 'package:napstop/features/monetization/domain/pro_feature.dart';
import 'package:napstop/features/monetization/domain/purchase_gateway.dart';
import 'package:napstop/features/monetization/presentation/monetization_providers.dart';
import 'package:napstop/features/monetization/presentation/monetization_strings.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

/// Privacy policy (T42.2 checks it before release).
final Uri kProPrivacyUri = Uri.parse('https://napstop.app/privacy');

/// Apple's standard EULA (iOS terms link).
final Uri kAppleStandardEulaUri = Uri.parse(
  'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/',
);

/// Terms link of [platform]: Apple's EULA on iOS; the privacy page elsewhere
/// until T42.4.
Uri proTermsUriFor(TargetPlatform platform) =>
    platform == TargetPlatform.iOS ? kAppleStandardEulaUri : kProPrivacyUri;

/// What the paywall shows (T42.1 §5.3).
enum ProScreenPhase { loading, ready, unavailable, pending, owned }

/// [ProScreenPhase] from the providers and the screen's own `pending` flag.
ProScreenPhase proScreenPhaseOf({
  required ProStatus status,
  required bool pending,
  required AsyncValue<ProProduct?> product,
}) {
  if (status == ProStatus.pro) {
    return ProScreenPhase.owned;
  }
  if (pending) {
    return ProScreenPhase.pending;
  }
  if (!product.hasValue || product.isLoading) {
    return product.hasError
        ? ProScreenPhase.unavailable
        : ProScreenPhase.loading;
  }
  return product.value == null
      ? ProScreenPhase.unavailable
      : ProScreenPhase.ready;
}

enum _Busy { none, buying, restoring }

/// NapStop Pro (T42.1 §5.3): benefits that ship in this build (D11), "free
/// forever" note, buy once, restore, privacy and terms. Opening it never
/// touches a running trip.
class ProScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends ConsumerState<ProScreen> {
  _Busy _busy = _Busy.none;

  /// `PurchaseOutcome.pending` in this visit.
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    // Once per paywall opening (§4 proProductProvider); not during the
    // build that mounts this screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.invalidate(proProductProvider);
      }
    });
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), persist: false));
  }

  Future<void> _buy() async {
    if (_busy != _Busy.none) {
      return;
    }
    final l = AppLocalizations.of(context);
    setState(() => _busy = _Busy.buying);
    final outcome = await ref.read(entitlementProvider.notifier).buy();
    if (!mounted) {
      return;
    }
    setState(() {
      _busy = _Busy.none;
      _pending = outcome == PurchaseOutcome.pending;
    });
    switch (outcome) {
      case PurchaseOutcome.success:
        _snack(l.proThanks);
      case PurchaseOutcome.failed:
        _snack(l.proPurchaseFailed);
      case PurchaseOutcome.unavailable:
        _snack(l.proUnavailable);
      case PurchaseOutcome.cancelled ||
          PurchaseOutcome.pending ||
          PurchaseOutcome.alreadyOwned:
        break;
    }
  }

  Future<void> _restore() async {
    if (_busy != _Busy.none) {
      return;
    }
    final l = AppLocalizations.of(context);
    setState(() => _busy = _Busy.restoring);
    final outcome = await ref.read(entitlementProvider.notifier).restore();
    if (!mounted) {
      return;
    }
    setState(() => _busy = _Busy.none);
    _snack(switch (outcome) {
      RestoreOutcome.restored => l.proRestored,
      RestoreOutcome.nothingFound => l.proRestoreNone,
      RestoreOutcome.failed => l.proUnavailable,
    });
  }

  /// Outside the app; a failure is ignored (nothing to fall back to).
  Future<void> _launch(Uri uri) async {
    try {
      await ref.read(externalUrlLauncherProvider)(uri);
    } on Object {
      // No browser: nothing to do.
    }
  }

  void _open(Uri uri) => unawaited(_launch(uri));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.napColors;
    final entitlement = ref.watch(entitlementProvider);
    final product = ref.watch(proProductProvider);
    final phase = proScreenPhaseOf(
      status: entitlement.status,
      pending: _pending || entitlement.pending,
      product: product,
    );
    final platform = defaultTargetPlatform;
    final loaded = product.value;
    final showFamily =
        platform == TargetPlatform.iOS &&
        loaded != null &&
        loaded.familyShareable;
    final owned = phase == ProScreenPhase.owned;
    final busy = _busy != _Busy.none;
    final secondaryStyle = context.napText.bodyMedium!.copyWith(
      color: c.textSecondary,
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  NapSpace.page,
                  NapSpace.s8,
                  NapSpace.page,
                  NapSpace.s16,
                ),
                children: [
                  NapScreenHeader(
                    title: l.proTitle,
                    onBack: () => context.pop(),
                  ),
                  const SizedBox(height: NapSpace.s16),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: NapIconTile(
                      icon: owned ? NapIcons.check : NapIcons.smart,
                      tone: owned ? NapTone.success : NapTone.accent,
                      size: NapSizes.iconTileLarge,
                    ),
                  ),
                  const SizedBox(height: NapSpace.s12),
                  Text(
                    owned ? l.proOwned : l.proSubtitle,
                    style: context.napText.titleMedium,
                  ),
                  const SizedBox(height: NapSpace.section),
                  for (final f in kShippedProBenefits)
                    Padding(
                      padding: const EdgeInsets.only(bottom: NapSpace.s10),
                      child: Row(
                        spacing: NapSpace.s10,
                        children: [
                          Icon(NapIcons.check, color: c.success),
                          Expanded(
                            child: Text(
                              l.proBenefitLabel(f),
                              style: context.napText.bodyLarge,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: NapSpace.s10),
                  NapBanner(message: l.proFreeForever, tone: NapTone.success),
                  if (showFamily) ...[
                    const SizedBox(height: NapSpace.s12),
                    Text(l.proFamilySharing, style: secondaryStyle),
                  ],
                  if (phase == ProScreenPhase.unavailable) ...[
                    const SizedBox(height: NapSpace.s12),
                    NapBanner(
                      message: l.proUnavailable,
                      tone: NapTone.warning,
                      announce: true,
                      action: NapButton(
                        label: l.commonRetry,
                        variant: NapButtonVariant.secondary,
                        size: NapButtonSize.small,
                        onPressed: () => ref.invalidate(proProductProvider),
                      ),
                    ),
                  ],
                  if (phase == ProScreenPhase.pending) ...[
                    const SizedBox(height: NapSpace.s12),
                    NapBanner(
                      message: l.proPending,
                      tone: NapTone.warning,
                      announce: true,
                    ),
                  ],
                  const SizedBox(height: NapSpace.section),
                  Wrap(
                    spacing: NapSpace.s8,
                    children: [
                      NapButton(
                        label: l.proPrivacy,
                        variant: NapButtonVariant.link,
                        size: NapButtonSize.compact,
                        onPressed: () => _open(kProPrivacyUri),
                      ),
                      NapButton(
                        label: l.proTerms,
                        variant: NapButtonVariant.link,
                        size: NapButtonSize.compact,
                        onPressed: () => _open(proTermsUriFor(platform)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (!owned)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: c.background,
                  border: Border(top: BorderSide(color: c.border)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    NapSpace.page,
                    NapSpace.s12,
                    NapSpace.page,
                    NapSpace.s12,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: NapSpace.s8,
                    children: [
                      _BusyButton(
                        key: const ValueKey('pro-buy'),
                        label: l.proBuyLifetime(loaded?.displayPrice ?? '…'),
                        busy:
                            _busy == _Busy.buying ||
                            phase == ProScreenPhase.loading,
                        onPressed: phase == ProScreenPhase.ready && !busy
                            ? () => unawaited(_buy())
                            : null,
                      ),
                      _BusyButton(
                        key: const ValueKey('pro-restore'),
                        label: l.proRestore,
                        variant: NapButtonVariant.text,
                        busy: _busy == _Busy.restoring,
                        onPressed: busy ? null : () => unawaited(_restore()),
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

/// A [NapButton] with a small progress indicator while [busy].
class _BusyButton extends StatelessWidget {
  const new({
    required this.label,
    required this.onPressed,
    required this.busy,
    this.variant = NapButtonVariant.primary,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final NapButtonVariant variant;

  static const double _indicator = 18;

  @override
  Widget build(BuildContext context) {
    final button = NapButton(
      label: label,
      variant: variant,
      size: variant == NapButtonVariant.primary
          ? NapButtonSize.large
          : NapButtonSize.medium,
      onPressed: busy ? null : onPressed,
    );
    if (!busy) {
      return button;
    }
    return Stack(
      alignment: AlignmentDirectional.centerEnd,
      children: [
        button,
        const Padding(
          padding: EdgeInsetsDirectional.only(end: NapSpace.s16),
          child: SizedBox.square(
            dimension: _indicator,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ],
    );
  }
}
