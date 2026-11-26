import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';
import '../../../../app/providers.dart';
import '../../../more/presentation/lost_found_screen.dart';

/// Private status banner on the Home screen for reports submitted by this user.
///
/// Displays the submitter's current moderation and upload status.
/// This information is visible ONLY on this device and NEVER enters the public community feed.
class SubmitterReportStatusBanner extends ConsumerWidget {
  const SubmitterReportStatusBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final myReports = ref.watch(lostFoundNotifierProvider);

    if (myReports.isEmpty) {
      return const SizedBox.shrink();
    }

    // Pick the most recent report submitted on this device
    final latest = myReports.first;

    final String statusText;
    final Color badgeBg;
    final Color badgeFg;
    final IconData statusIcon;

    switch (latest.status.toUpperCase()) {
      case 'APPROVED':
        statusText = l10n.statusApprovedPublished;
        badgeBg = const Color(0xFFDCFCE7);
        badgeFg = const Color(0xFF15803D);
        statusIcon = Icons.check_circle;
        break;
      case 'RESOLVED':
        statusText = l10n.statusResolved;
        badgeBg = const Color(0xFFE0F2FE);
        badgeFg = const Color(0xFF0369A1);
        statusIcon = Icons.task_alt;
        break;
      case 'REJECTED':
        statusText = l10n.statusNotApproved;
        badgeBg = const Color(0xFFFEE2E2);
        badgeFg = const Color(0xFFB91C1C);
        statusIcon = Icons.highlight_off;
        break;
      case 'PENDING_REVIEW':
        statusText = l10n.statusAwaitingVerification;
        badgeBg = const Color(0xFFFEF3C7);
        badgeFg = const Color(0xFFB45309);
        statusIcon = Icons.hourglass_top_rounded;
        break;
      case 'WAITING_TO_UPLOAD':
      default:
        statusText = l10n.statusWaitingQueued;
        badgeBg = const Color(0xFFFFEDD5);
        badgeFg = const Color(0xFFC2410C);
        statusIcon = Icons.cloud_queue_rounded;
        break;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFED7AA), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFEA580C).withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LostFoundScreen()),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: badgeBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(statusIcon, color: badgeFg, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              latest.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1C1917),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F5F4),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                l10n.privateToYou,
                                style: const TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF78716C),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          statusText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: badgeFg,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: Color(0xFFA8A29E),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
