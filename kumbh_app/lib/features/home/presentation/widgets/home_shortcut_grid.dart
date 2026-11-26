import 'package:flutter/material.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';
import 'home_shortcut_illustrations.dart';

class HomeShortcutGrid extends StatelessWidget {
  final VoidCallback onNavigateToPlaces;
  final VoidCallback onNavigateToEvents;
  final VoidCallback onNavigateToMap;
  final VoidCallback onNavigateToSos;
  final VoidCallback onNavigateToLostFound;
  final VoidCallback onNavigateToDelicacies;

  const HomeShortcutGrid({
    super.key,
    required this.onNavigateToPlaces,
    required this.onNavigateToEvents,
    required this.onNavigateToMap,
    required this.onNavigateToSos,
    required this.onNavigateToLostFound,
    required this.onNavigateToDelicacies,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.88,
        children: [
          _GridCard(
            label: l10n.placeToVisit,
            illustration: const PlaceToVisitIllustration(size: 72),
            onTap: onNavigateToPlaces,
          ),
          _GridCard(
            label: l10n.events,
            illustration: const EventsIllustration(size: 72),
            onTap: onNavigateToEvents,
          ),
          _GridCard(
            label: l10n.mapsLabel,
            illustration: const MapsIllustration(size: 72),
            onTap: onNavigateToMap,
          ),
          _GridCard(
            label: l10n.sos,
            illustration: const SosIllustration(size: 72),
            onTap: onNavigateToSos,
          ),
          _GridCard(
            label: l10n.lostAndFound,
            illustration: const LostFoundIllustration(size: 72),
            onTap: onNavigateToLostFound,
          ),
          _GridCard(
            label: l10n.bestDelicacies,
            illustration: const DelicaciesIllustration(size: 72),
            onTap: onNavigateToDelicacies,
          ),
        ],
      ),
    );
  }
}

class _GridCard extends StatelessWidget {
  final String label;
  final Widget illustration;
  final VoidCallback onTap;

  const _GridCard({
    required this.label,
    required this.illustration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEBE6DC), width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Center(
                  child: illustration,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF221E1B),
                  letterSpacing: -0.1,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
