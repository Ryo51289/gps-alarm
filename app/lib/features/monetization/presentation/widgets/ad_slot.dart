import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:napstop/app/router/app_routes.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/monetization/data/monetization_flags.dart';
import 'package:napstop/features/monetization/domain/ad_decision.dart';
import 'package:napstop/features/monetization/domain/ad_report_email.dart';
import 'package:napstop/features/monetization/domain/ads_config.dart';
import 'package:napstop/features/monetization/domain/ads_consent.dart';
import 'package:napstop/features/monetization/presentation/ad_report_action.dart';
import 'package:napstop/features/monetization/presentation/monetization_providers.dart';
import 'package:napstop/features/monetization/presentation/widgets/ad_consent_card.dart';
import 'package:napstop/features/monetization/presentation/widgets/ad_label_row.dart';
import 'package:napstop/features/monetization/presentation/widgets/house_ad_card.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

/// Height of the fake network banner (P0, dev only).
const double kFakeAdNetworkHeight = 50;

/// The ad slot (T42.1 §5.1, D4): the LAST item of a scrolling list. Shows
/// what `adDecisionProvider` says; nothing (no space) for `AdNone`.
class AdSlot extends ConsumerStatefulWidget {
  const new({required this.slot, super.key});

  final AdSlotId slot;

  @override
  ConsumerState<AdSlot> createState() => _AdSlotState();
}

class _AdSlotState extends ConsumerState<AdSlot> {
  /// A report is reading device details / opening the composer.
  bool _reportBusy = false;

  /// A consent answer is being stored.
  bool _consentBusy = false;

  /// Showings of every ad slot so far; [_visit] takes the next one.
  static int _showings = 0;

  /// This showing of the slot: a new one when it mounts and on each return
  /// on screen after a full-screen route covered it (test report #1). Unique
  /// across slots and mounts, so a slot remounted in the frame it returns
  /// (review round 2 #2) never shares the snapshot of the element it
  /// replaces. Each showing needs a fresh trip snapshot before an ad shows.
  int _visit = ++_showings;

  /// [TickerMode] at the last dependency change; false while covered.
  bool? _onScreen;

  AdSlotVisit get _key => (slot: widget.slot, visit: _visit);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Riverpod pauses the providers of a covered slot through the same
    // TickerMode, so this runs in the very frame the slot shows again,
    // before any stale value can be painted.
    final onScreen = TickerMode.valuesOf(context).enabled;
    if (_onScreen == false && onScreen) {
      _visit = ++_showings;
    }
    _onScreen = onScreen;
  }

  void _report(AdKind kind) {
    if (_reportBusy) {
      return;
    }
    setState(() => _reportBusy = true);
    unawaited(
      openAdReport(context, ref, slot: widget.slot, kind: kind).whenComplete(
        () {
          if (mounted) {
            setState(() => _reportBusy = false);
          }
        },
      ),
    );
  }

  void _openPro() => unawaited(context.openPro());

  Future<void> _answer(AdsConsentChoice choice) async {
    if (_consentBusy) {
      return;
    }
    final failed = AppLocalizations.of(context).adConsentSaveFailed;
    setState(() => _consentBusy = true);
    try {
      await ref.read(adsConsentProvider.notifier).set(choice);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(failed), persist: false));
      }
    } finally {
      if (mounted) {
        setState(() => _consentBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // ADR-004 QĐ 3 / W02: the running trip is also watched directly, so the
    // slot empties in the same frame the trip appears (the decision
    // provider alone may take one more frame to recompute). After a return
    // on screen (or a remount) the followed value may be stale: wait for the
    // recheck, which reads the snapshot again on every change of the trip.
    if (ref.watch(monetizationUiProvider)) {
      final trip = trustedTripPresence(
        followedTripPresence(ref.watch(activeTripProvider)),
        recheck: recheckedTripPresence(ref.watch(adTripRecheckProvider(_key))),
      );
      if (trip != TripPresence.none) {
        return const SizedBox.shrink();
      }
    }
    final decision = ref.watch(adDecisionProvider(_key));
    final Widget content;
    switch (decision) {
      case AdNone():
        return const SizedBox.shrink();
      case AdHouse():
        content = HouseAdCard(
          onReport: () => _report(AdKind.house),
          onRemove: _openPro,
          reportBusy: _reportBusy,
        );
      case AdConsentPrompt():
        content = AdConsentCard(
          onAllow: () => unawaited(_answer(AdsConsentChoice.granted)),
          onDeny: () => unawaited(_answer(AdsConsentChoice.denied)),
          onRemove: _openPro,
          busy: _consentBusy,
        );
      case AdNetwork():
        content = _FakeNetworkBanner(
          onReport: () => _report(AdKind.network),
          reportBusy: _reportBusy,
        );
    }
    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.only(top: NapSpace.section),
        child: content,
      ),
    );
  }
}

/// P0 stand-in for an AdMob banner (`FakeAdNetwork`, dev only). T42.3
/// replaces it with the real banner.
class _FakeNetworkBanner extends StatelessWidget {
  const new({required this.onReport, required this.reportBusy});

  final VoidCallback onReport;
  final bool reportBusy;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdLabelRow(onReport: onReport, reportBusy: reportBusy),
        Semantics(
          label: l.adLabel,
          child: Container(
            key: const ValueKey('fake-ad-network-banner'),
            height: kFakeAdNetworkHeight,
            color: context.napColors.fill,
          ),
        ),
      ],
    );
  }
}
