import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';
import '../data/models/public_lost_report.dart';
import 'widgets/report_detail_modal.dart';

class AllReportsScreen extends ConsumerStatefulWidget {
  const AllReportsScreen({super.key});

  @override
  ConsumerState<AllReportsScreen> createState() => _AllReportsScreenState();
}

class _AllReportsScreenState extends ConsumerState<AllReportsScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  final List<String> _categories = [
    'All',
    'Missing Person',
    'Found Person',
    'Lost Item',
    'Found Item',
  ];

  @override
  void initState() {
    super.initState();
    final currentQuery = ref.read(allReportsSearchQueryProvider);
    _searchController.text = currentQuery;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      ref.read(allReportsSearchQueryProvider.notifier).state = query.trim();
    });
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
    final selectedCategory = ref.watch(allReportsCategoryProvider);
    final reportsAsync = ref.watch(allReportsListProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFFFBF5), // Warm ivory background
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar: Back arrow
            Padding(
              padding: const EdgeInsets.only(left: 12, top: 8),
              child: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: Color(0xFF1C1917)),
                onPressed: () => Navigator.maybePop(context),
              ),
            ),

            // Page Header (Shown once for the whole page)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'All reports',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1C1917),
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Search all lost and found report here.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF78716C),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE7E5E4), width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Search Temples, ghats, hotels. . . ',
                    hintStyle: const TextStyle(
                      color: Color(0xFFA8A29E),
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Color(0xFFA8A29E),
                      size: 22,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 18, color: Color(0xFF78716C)),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                              setState(() {});
                            },
                          )
                        : const Icon(
                            Icons.mic_none,
                            color: Color(0xFFA8A29E),
                            size: 22,
                          ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Category Filter Chips
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _categories.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = _categories[index];
                  final isSelected = cat == selectedCategory;

                  return InkWell(
                    onTap: () {
                      ref.read(allReportsCategoryProvider.notifier).state = cat;
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFEA580C) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected ? const Color(0xFFEA580C) : const Color(0xFFE7E5E4),
                          width: 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          cat,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? Colors.white : const Color(0xFF44403C),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

            // Report Cards List
            Expanded(
              child: reportsAsync.when(
                data: (reports) {
                  if (reports.isEmpty) {
                    return _buildEmptyState(context);
                  }
                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(allReportsListProvider);
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: reports.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final report = reports[index];
                        return _buildReportItemCard(context, report, index, reports.length);
                      },
                    ),
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFEA580C)),
                  ),
                ),
                error: (error, stack) => _buildErrorState(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Individual Report Card without repeating page header
  Widget _buildReportItemCard(
    BuildContext context,
    PublicLostReport report,
    int index,
    int total,
  ) {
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
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => ReportDetailModal.show(context, report),
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Thumbnail (95x95)
                  _buildThumbnail(report),
                  const SizedBox(width: 12),

                  // Info Details
                  Expanded(
                    child: Column(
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
                          'Last seen: ${report.lastSeenLocation}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF78716C),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Reported: ${report.timeAgo}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF78716C),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),

                        // Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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

            // Divider
            const Divider(
              color: Color(0xFFFFEAD5),
              height: 1,
              thickness: 1,
            ),

            // Footer
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${index + 1} of $total ${total == 1 ? "report" : "reports"}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFA8A29E),
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View Details',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFEA580C),
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward,
                        size: 13,
                        color: Color(0xFFEA580C),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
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

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFFD7B2)),
              ),
              child: const Icon(
                Icons.search_off,
                size: 32,
                color: Color(0xFFEA580C),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No reports found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1C1917),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'No community reports match your search query or selected filter.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF78716C),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEA580C),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                _searchController.clear();
                ref.read(allReportsSearchQueryProvider.notifier).state = '';
                ref.read(allReportsCategoryProvider.notifier).state = 'All';
              },
              child: const Text('Reset Filters'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          const Text(
            'Failed to load reports',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEA580C),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              ref.invalidate(allReportsListProvider);
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
