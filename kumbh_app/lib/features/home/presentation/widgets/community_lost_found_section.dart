import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';
import '../../../../app/providers.dart';
import '../../../more/data/models/public_lost_report.dart';
import '../../../more/presentation/widgets/report_detail_modal.dart';
import '../../../more/presentation/lost_found_screen.dart';

class CommunityLostFoundSection extends ConsumerStatefulWidget {
  final VoidCallback onViewAll;

  const CommunityLostFoundSection({
    super.key,
    required this.onViewAll,
  });

  @override
  ConsumerState<CommunityLostFoundSection> createState() =>
      _CommunityLostFoundSectionState();
}

class _CommunityLostFoundSectionState
    extends ConsumerState<CommunityLostFoundSection> {
  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Color _badgeBgColor(String type) {
    final norm = type.toUpperCase().replaceAll(' ', '_');
    if (norm.contains('MISSING')) return const Color(0xFFFFEDD5);
    if (norm.contains('FOUND_PERSON')) return const Color(0xFFDCFCE7);
    if (norm.contains('FOUND_ITEM')) return const Color(0xFFE0F2FE);
    return const Color(0xFFF3E8FF);
  }

  Color _badgeTextColor(String type) {
    final norm = type.toUpperCase().replaceAll(' ', '_');
    if (norm.contains('MISSING')) return const Color(0xFFC2410C);
    if (norm.contains('FOUND_PERSON')) return const Color(0xFF15803D);
    if (norm.contains('FOUND_ITEM')) return const Color(0xFF0369A1);
    return const Color(0xFF6B21A8);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final reportsAsync = ref.watch(homeCommunityReportsProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  l10n.communityLostAndFound,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1C1917),
                    letterSpacing: -0.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: widget.onViewAll,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.viewAll,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFEA580C),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward,
                        size: 14,
                        color: Color(0xFFEA580C),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 2. Report Card Preview
          reportsAsync.when(
            data: (reports) {
              if (reports.isEmpty) {
                return _buildEmptyCard(context);
              }
              return _buildReportCarousel(reports);
            },
            loading: () => _buildLoadingCard(),
            error: (err, stack) => _buildEmptyCard(context),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCarousel(List<PublicLostReport> reports) {
    final l10n = AppLocalizations.of(context)!;
    final total = reports.length;
    // Constrain current page within bounds
    final safeCurrent = _currentPage.clamp(0, total - 1);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFFFD7B2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEA580C).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Swipeable preview item
          SizedBox(
            height: 125,
            child: PageView.builder(
              controller: _pageController,
              itemCount: reports.length,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              itemBuilder: (context, index) {
                final report = reports[index];
                return InkWell(
                  onTap: () => ReportDetailModal.show(context, report),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Thumbnail (105x105)
                        _buildThumbnail(report),
                        const SizedBox(width: 12),

                        // Right details column
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    report.displayTitle,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1C1917),
                                      letterSpacing: -0.1,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${l10n.lastSeenLabel}: ${report.lastSeenLocation}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF78716C),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${l10n.reportedLabel}: ${report.timeAgo}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF78716C),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),

                              // Category Badge
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: _badgeBgColor(report.reportType),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  report.categoryBadge,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: _badgeTextColor(report.reportType),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Divider
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14),
            child: Divider(
              color: Color(0xFFFFEAD5),
              height: 1,
              thickness: 1,
            ),
          ),

          // Footer Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '${safeCurrent + 1} of $total ${total == 1 ? "report" : "reports"}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFA8A29E),
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    final report = reports[safeCurrent];
                    ReportDetailModal.show(context, report);
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.viewDetails,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFEA580C),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward,
                          size: 13,
                          color: Color(0xFFEA580C),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThumbnail(PublicLostReport report) {
    if (report.imageUrl != null && report.imageUrl!.trim().isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 95,
          height: 95,
          child: ReportImageWidget(
            imageUrl: report.imageUrl,
            fit: BoxFit.cover,
            width: 95,
            height: 95,
          ),
        ),
      );
    }
    return _buildAvatarFallback(report);
  }

  Widget _buildAvatarFallback(PublicLostReport report) {
    return Container(
      width: 95,
      height: 95,
      decoration: BoxDecoration(
        color: const Color(0xFFFDE68A), // Warm yellow matching 3D avatar mockup
        borderRadius: BorderRadius.circular(14),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              report.isPerson ? Icons.face : Icons.inventory_2_outlined,
              size: 40,
              color: const Color(0xFFD97706),
            ),
            const SizedBox(height: 4),
            Text(
              report.isPerson ? (report.gender ?? 'Person') : 'Item',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Color(0xFF92400E),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCard(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFD7B2), width: 1.2),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.check_circle_outline,
              color: Color(0xFFEA580C),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.noActiveCommunityReports,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1C1917),
                  ),
                ),
                const SizedBox(height: 2),
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LostFoundScreen(),
                      ),
                    );
                  },
                  child: Text(
                    l10n.reportLostPersonOrItem,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFEA580C),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      height: 155,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFD7B2), width: 1.2),
      ),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFEA580C)),
          ),
        ),
      ),
    );
  }
}
