import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kumbh_app/app/providers.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';

class HomeHeaderAndSearch extends ConsumerWidget {
  final VoidCallback onOpenLanguage;
  final VoidCallback onOpenNotifications;
  final VoidCallback onSearchTap;
  final VoidCallback onMicTap;

  const HomeHeaderAndSearch({
    super.key,
    required this.onOpenLanguage,
    required this.onOpenNotifications,
    required this.onSearchTap,
    required this.onMicTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final currentLocale = ref.watch(localeProvider);
    final langCode = currentLocale.languageCode.toUpperCase();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          // Top Row: Greetings & Top Actions
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Titles
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.welcomeToNashik,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E1B18),
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.simhasthaGuide,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E1B18),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.planSimplyTravelSafely,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF757069),
                      ),
                    ),
                  ],
                ),
              ),

              // Right Actions: Language Pill & Notification Bell
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Language Pill (e.g. EN ▾)
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onOpenLanguage,
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4EFE6),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE2DDD3), width: 1.0),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              langCode,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2C2724),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.arrow_drop_down,
                              size: 16,
                              color: Color(0xFF2C2724),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Notification Bell Button
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onOpenNotifications,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4EFE6),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFE2DDD3), width: 1.0),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.notifications_none_outlined,
                            size: 20,
                            color: Color(0xFF2C2724),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Search Bar
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            elevation: 0,
            child: InkWell(
              onTap: onSearchTap,
              borderRadius: BorderRadius.circular(28),
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xFFE4DFD5), width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF9E988F),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.searchTemplesGhatsHotels,
                        style: const TextStyle(
                          color: Color(0xFF9E988F),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w400,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.mic_none_outlined,
                        color: Color(0xFF9E988F),
                        size: 22,
                      ),
                      onPressed: onMicTap,
                      splashRadius: 20,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
