 import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';
import 'package:kumbh_app/features/more/presentation/family_safety_screen.dart';
import 'package:kumbh_app/features/more/presentation/lost_found_screen.dart';
import 'package:kumbh_app/features/sos/authority_responder_screen.dart';
import 'package:kumbh_app/features/home/presentation/widgets/language_selector.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF6E9),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 100),
          children: [
            const SizedBox(height: 16),
            const LanguageSelector(),
            const SizedBox(height: 16),
            _heroHelpCard(l10n),
            const SizedBox(height: 16),
            Text(l10n.helpAndSafety,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            _primaryCard(
              context,
              title: l10n.familySafety,
              subtitle: l10n.stayConnectedSafe,
              icon: Icons.family_restroom_rounded,
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const FamilySafetyScreen())),
            ),
            const SizedBox(height: 12),
            _primaryCard(
              context,
              title: l10n.lostAndFound,
              subtitle: l10n.lostFoundSubtitle,
              icon: Icons.search_rounded,
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const LostFoundScreen())),
            ),
            const SizedBox(height: 12),
            _primaryCard(
              context,
              title: l10n.authoritySosDesk,
              subtitle: l10n.policeDispatch,
              icon: Icons.shield_rounded,
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AuthorityResponderScreen())),
            ),
            const SizedBox(height: 16),
            Text(l10n.quickLinks,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFF7A00)),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 8)
                ],
              ),
              child: Column(
                children: [
                  _listItem(context, l10n.events, Icons.calendar_month_rounded,
                      onTap: () => Navigator.pushNamed(context, '/events')),
                  const Divider(height: 1),
                  _listItem(context, l10n.doSAndDonTs, Icons.fact_check_rounded,
                      onTap: () => Navigator.pushNamed(context, '/content',
                          arguments: 'Do\'s & Don\'ts')),
                  const Divider(height: 1),
                  _listItem(context, l10n.keyAnnouncement, Icons.campaign_rounded,
                      onTap: () => Navigator.pushNamed(context, '/content',
                          arguments: 'Key Announcement')),
                  const Divider(height: 1),
                  _listItem(context, l10n.faqs, Icons.help_outline_rounded,
                      onTap: () => Navigator.pushNamed(context, '/content',
                          arguments: 'FAQs')),
                  const Divider(height: 1),
                  _listItem(context, l10n.studyOnKumbh, Icons.school_rounded,
                      onTap: () => Navigator.pushNamed(context, '/content',
                          arguments: 'Study on Kumbh')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _listItem(BuildContext context, String title, IconData icon,
      {VoidCallback? onTap}) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: Color(0xFFEEEEEE),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.grey[600], size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFFFF7A00)),
        onTap: onTap,
      ),
    );
  }

  Widget _heroHelpCard(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.helpAndSafety,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(l10n.weAreHereToHelp,
                    style: const TextStyle(color: Colors.black54)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 84,
            height: 60,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEEEEE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const Align(
                  alignment: Alignment.center,
                  child: Icon(Icons.support_agent_rounded,
                      color: Colors.black87, size: 32),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _primaryCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: Color(0xFFEEEEEE),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.black87),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        style: const TextStyle(color: Colors.black54)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFFFF7A00)),
            ],
          ),
        ),
      ),
    );
  }
}
