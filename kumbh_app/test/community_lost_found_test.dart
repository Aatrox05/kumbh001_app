import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kumbh_app/app/providers.dart';
import 'package:kumbh_app/features/more/data/models/public_lost_report.dart';
import 'package:kumbh_app/features/more/data/public_lost_repository.dart';
import 'package:kumbh_app/features/home/presentation/widgets/community_lost_found_section.dart';
import 'package:kumbh_app/features/more/presentation/all_reports_screen.dart';
import 'package:kumbh_app/features/more/presentation/widgets/report_detail_modal.dart';

class MockPublicLostRepository implements PublicLostRepository {
  final List<PublicLostReport> reports;

  MockPublicLostRepository(this.reports);

  @override
  Future<List<PublicLostReport>> getPublicReports({
    int page = 1,
    int limit = 20,
    String? type,
    String? search,
  }) async {
    return reports.where((r) {
      if (type != null && type.isNotEmpty && type != 'All') {
        final norm = type.toUpperCase().replaceAll(' ', '_');
        if (r.reportType.toUpperCase().replaceAll(' ', '_') != norm) {
          return false;
        }
      }
      if (search != null && search.trim().isNotEmpty) {
        final s = search.toLowerCase();
        final matchesName = r.personOrItemName.toLowerCase().contains(s);
        final matchesLoc = r.lastSeenLocation.toLowerCase().contains(s);
        final matchesDesc = r.description.toLowerCase().contains(s);
        if (!matchesName && !matchesLoc && !matchesDesc) return false;
      }
      return true;
    }).toList();
  }
}

// 1x1 transparent PNG encoded in base64 for testing image decoding
const String testPngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

void main() {
  final testDateTime = DateTime(2026, 10, 31, 14, 30);

  final sampleReports = [
    PublicLostReport(
      id: 1,
      reportType: 'MISSING_PERSON',
      personOrItemName: 'Akash',
      age: 12,
      gender: 'Male',
      lastSeenLocation: 'Ramkund area',
      description: 'Wearing red hoodie and black spectacles. Last seen near Ramkund steps.',
      imageUrl: 'data:image/png;base64,$testPngBase64',
      status: 'APPROVED',
      createdAt: testDateTime,
    ),
    PublicLostReport(
      id: 2,
      reportType: 'FOUND_ITEM',
      personOrItemName: 'Black Leather Wallet',
      lastSeenLocation: 'Tapovan Ghat Helpdesk',
      description: 'Found black leather wallet containing Aadhaar card of Ramesh Patil.',
      imageUrl: null,
      status: 'APPROVED',
      createdAt: testDateTime.subtract(const Duration(hours: 4)),
    ),
  ];

  group('PublicLostReport Model Tests', () {
    test('displayTitle formats person with age correctly', () {
      const r = PublicLostReport(
        id: 1,
        reportType: 'MISSING_PERSON',
        personOrItemName: 'Akash',
        age: 12,
        lastSeenLocation: 'Ramkund',
        description: 'Test',
        status: 'APPROVED',
      );
      expect(r.displayTitle, 'Akash , 12 Year Old');
    });

    test('displayTitle formats item without age correctly', () {
      const r = PublicLostReport(
        id: 2,
        reportType: 'FOUND_ITEM',
        personOrItemName: 'Black Leather Wallet',
        lastSeenLocation: 'Tapovan',
        description: 'Test',
        status: 'APPROVED',
      );
      expect(r.displayTitle, 'Black Leather Wallet');
    });

    test('categoryBadge converts enum names to human labels', () {
      const r1 = PublicLostReport(id: 1, reportType: 'MISSING_PERSON', personOrItemName: 'A', lastSeenLocation: 'L', description: 'D', status: 'APPROVED');
      const r2 = PublicLostReport(id: 2, reportType: 'FOUND_PERSON', personOrItemName: 'B', lastSeenLocation: 'L', description: 'D', status: 'APPROVED');
      const r3 = PublicLostReport(id: 3, reportType: 'LOST_ITEM', personOrItemName: 'C', lastSeenLocation: 'L', description: 'D', status: 'APPROVED');
      const r4 = PublicLostReport(id: 4, reportType: 'FOUND_ITEM', personOrItemName: 'D', lastSeenLocation: 'L', description: 'D', status: 'APPROVED');

      expect(r1.categoryBadge, 'Missing Person');
      expect(r2.categoryBadge, 'Found Person');
      expect(r3.categoryBadge, 'Lost Item');
      expect(r4.categoryBadge, 'Found Item');
    });

    test('locationLabel differentiates distinct report categories', () {
      const r1 = PublicLostReport(id: 1, reportType: 'MISSING_PERSON', personOrItemName: 'A', lastSeenLocation: 'L', description: 'D', status: 'APPROVED');
      const r2 = PublicLostReport(id: 2, reportType: 'FOUND_PERSON', personOrItemName: 'B', lastSeenLocation: 'L', description: 'D', status: 'APPROVED');
      const r3 = PublicLostReport(id: 3, reportType: 'LOST_ITEM', personOrItemName: 'C', lastSeenLocation: 'L', description: 'D', status: 'APPROVED');
      const r4 = PublicLostReport(id: 4, reportType: 'FOUND_ITEM', personOrItemName: 'D', lastSeenLocation: 'L', description: 'D', status: 'APPROVED');

      expect(r1.locationLabel, 'Last seen at');
      expect(r2.locationLabel, 'Found at');
      expect(r3.locationLabel, 'Last seen / lost at');
      expect(r4.locationLabel, 'Found at');
    });

    test('isVerified reflects approval status accurately', () {
      const approved = PublicLostReport(id: 1, reportType: 'MISSING_PERSON', personOrItemName: 'A', lastSeenLocation: 'L', description: 'D', status: 'APPROVED');
      const pending = PublicLostReport(id: 2, reportType: 'MISSING_PERSON', personOrItemName: 'A', lastSeenLocation: 'L', description: 'D', status: 'PENDING_REVIEW');
      const rejected = PublicLostReport(id: 3, reportType: 'MISSING_PERSON', personOrItemName: 'A', lastSeenLocation: 'L', description: 'D', status: 'REJECTED');

      expect(approved.isVerified, isTrue);
      expect(pending.isVerified, isFalse);
      expect(rejected.isVerified, isFalse);
    });

    test('formattedReportedTime uses actual timestamp and relative elapsed time', () {
      final r = PublicLostReport(
        id: 1,
        reportType: 'MISSING_PERSON',
        personOrItemName: 'Akash',
        lastSeenLocation: 'Ramkund',
        description: 'Test',
        status: 'APPROVED',
        createdAt: DateTime(2026, 10, 31, 14, 30),
      );
      expect(r.formattedReportedTime, contains('31 Oct 2026, 02:30 PM'));
    });
  });

  group('ReportDetailModal & Full Photograph Display Tests', () {
    testWidgets('displays complete photograph with BoxFit.contain and neutral background', (tester) async {
      final report = sampleReports[0];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReportDetailModal(report: report),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Check ReportImageWidget with BoxFit.contain
      final imageWidgetFinder = find.byType(ReportImageWidget);
      expect(imageWidgetFinder, findsOneWidget);
      final ReportImageWidget imageWidget = tester.widget(imageWidgetFinder);
      expect(imageWidget.fit, BoxFit.contain);

      // Check tap to expand indicator
      expect(find.text('Tap to expand'), findsOneWidget);

      // Check distinct location label — text is inside RichText TextSpan
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('Last seen at:'),
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('Ramkund area'),
        ),
        findsOneWidget,
      );

      // Check actual formatted timestamp
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('31 Oct 2026'),
        ),
        findsOneWidget,
      );

      // Check person metadata — inside RichText
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('12 years old'),
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('Male'),
        ),
        findsOneWidget,
      );

      // Check full description
      expect(find.text('Wearing red hoodie and black spectacles. Last seen near Ramkund steps.'), findsOneWidget);

      // Check Verified badge
      expect(find.text('Verified Report'), findsOneWidget);

      // Check Emergency helplines — labels come from LostFoundContacts.verified config
      expect(find.text('Police (100)'), findsOneWidget);
      expect(find.text('Emergency (112)'), findsOneWidget);
    });

    testWidgets('tapping image opens FullScreenImageViewer with InteractiveViewer', (tester) async {
      final report = sampleReports[0];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReportDetailModal(report: report),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap on image container
      await tester.tap(find.text('Tap to expand'));
      await tester.pumpAndSettle();

      // FullScreenImageViewer should be pushed
      expect(find.byType(FullScreenImageViewer), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.byIcon(Icons.close), findsOneWidget);

      // Close full-screen viewer
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.byType(FullScreenImageViewer), findsNothing);
    });

    testWidgets('lost item displays item-specific location label and omits age/gender', (tester) async {
      final itemReport = sampleReports[1];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReportDetailModal(report: itemReport),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Item category badge — appears in badge row (and also in fallback image widget text)
      expect(find.text('Found Item'), findsWidgets);
      expect(find.text('Black Leather Wallet'), findsOneWidget);

      // Location label for Found Item must be 'Found at' — inside RichText
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('Found at:'),
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('Tapovan Ghat Helpdesk'),
        ),
        findsOneWidget,
      );

      // Age and Gender must NOT be present — check neither appears in any RichText
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('Age:'),
        ),
        findsNothing,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('Gender:'),
        ),
        findsNothing,
      );

      // Fallback image indicator when no photo uploaded
      expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
    });

    testWidgets('pending review report displays Pending Review badge instead of Verified Report', (tester) async {
      const pendingReport = PublicLostReport(
        id: 99,
        reportType: 'MISSING_PERSON',
        personOrItemName: 'Pending Test',
        lastSeenLocation: 'Sadhugram',
        description: 'Under review',
        status: 'PENDING_REVIEW',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ReportDetailModal(report: pendingReport),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Pending Review'), findsOneWidget);
      expect(find.text('Verified Report'), findsNothing);
    });
  });

  group('CommunityLostFoundSection Widget Tests', () {
    testWidgets('renders section header, report preview, and view all button', (tester) async {
      bool viewAllCalled = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            publicLostRepositoryProvider.overrideWithValue(MockPublicLostRepository(sampleReports)),
            homeCommunityReportsProvider.overrideWith((ref) async => sampleReports),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: CommunityLostFoundSection(
                onViewAll: () {
                  viewAllCalled = true;
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Community Lost & found'), findsOneWidget);
      expect(find.text('View All'), findsOneWidget);
      expect(find.text('Akash , 12 Year Old'), findsOneWidget);
      expect(find.text('Last seen: Ramkund area'), findsOneWidget);
      expect(find.text('Missing Person'), findsOneWidget);
      expect(find.text('1 of 2 reports'), findsOneWidget);
      expect(find.text('View Details'), findsOneWidget);

      await tester.tap(find.text('View All'));
      expect(viewAllCalled, isTrue);
    });

    testWidgets('renders clean empty state when no active reports exist', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            publicLostRepositoryProvider.overrideWithValue(MockPublicLostRepository([])),
            homeCommunityReportsProvider.overrideWith((ref) async => []),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: CommunityLostFoundSection(
                onViewAll: () {},
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('No active community reports'), findsOneWidget);
      expect(find.text('Report a lost person or item →'), findsOneWidget);
    });
  });

  group('AllReportsScreen Widget Tests', () {
    testWidgets('renders page header once, search bar, filter chips, and report cards', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            publicLostRepositoryProvider.overrideWithValue(MockPublicLostRepository(sampleReports)),
            allReportsListProvider.overrideWith((ref) async {
              final cat = ref.watch(allReportsCategoryProvider);
              final query = ref.watch(allReportsSearchQueryProvider);
              final repo = ref.watch(publicLostRepositoryProvider);
              return repo.getPublicReports(type: cat, search: query);
            }),
          ],
          child: const MaterialApp(
            home: AllReportsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('All reports'), findsOneWidget);
      expect(find.text('Search all lost and found report here.'), findsOneWidget);
      expect(find.text('Search Temples, ghats, hotels. . . '), findsOneWidget);

      expect(find.text('All'), findsOneWidget);
      expect(find.text('Missing Person'), findsWidgets);
      expect(find.text('Found Person'), findsOneWidget);
      expect(find.text('Lost Item'), findsOneWidget);
      expect(find.text('Found Item'), findsWidgets);

      expect(find.text('Community Lost & found'), findsNothing);
      expect(find.text('Akash , 12 Year Old'), findsOneWidget);
      expect(find.text('Black Leather Wallet'), findsOneWidget);
    });

    testWidgets('filtering by category chip updates displayed reports', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            publicLostRepositoryProvider.overrideWithValue(MockPublicLostRepository(sampleReports)),
            allReportsListProvider.overrideWith((ref) async {
              final cat = ref.watch(allReportsCategoryProvider);
              final query = ref.watch(allReportsSearchQueryProvider);
              final repo = ref.watch(publicLostRepositoryProvider);
              return repo.getPublicReports(type: cat, search: query);
            }),
          ],
          child: const MaterialApp(
            home: AllReportsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Found Item').first);
      await tester.pumpAndSettle();

      expect(find.text('Akash , 12 Year Old'), findsNothing);
      expect(find.text('Black Leather Wallet'), findsOneWidget);
    });
  });
}
