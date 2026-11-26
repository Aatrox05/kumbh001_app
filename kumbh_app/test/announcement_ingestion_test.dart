import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kumbh_app/app/providers.dart';
import 'package:kumbh_app/features/announcements/data/announcement_model.dart';
import 'package:kumbh_app/features/announcements/presentation/announcements_screen.dart';
import 'package:kumbh_app/features/home/presentation/widgets/latest_announcements_card.dart';

void main() {
  group('Announcement Model & Ingestion Tests', () {
    test('Official Government Announcement deserialization & serialization', () {
      final jsonPayload = {
        'id': 101,
        'title': 'Panchavati Ghat Crowd Control Order',
        'content': 'Section 144 movement regulation from 03:00 AM.',
        'priority': 'CRITICAL',
        'category': 'SAFETY',
        'target_group': 'ALL',
        'published_at': '2026-10-17T06:00:00Z',
        'expires_at': null,
        'source_name': 'District Collectorate Nashik (Official Government Portal)',
        'source_url': 'https://nashik.gov.in/notice_category/announcements/',
        'source_type': 'OFFICIAL_GOVERNMENT',
        'document_url': 'https://cdn.s3waas.gov.in/uploads/2026/safety_order.pdf',
        'content_hash': 'a1b2c3d4e5f6',
        'version': 2,
        'is_read': 0,
      };

      final model = AnnouncementModel.fromMap(jsonPayload);

      expect(model.id, 101);
      expect(model.title, 'Panchavati Ghat Crowd Control Order');
      expect(model.sourceType, 'OFFICIAL_GOVERNMENT');
      expect(model.documentUrl, 'https://cdn.s3waas.gov.in/uploads/2026/safety_order.pdf');
      expect(model.contentHash, 'a1b2c3d4e5f6');
      expect(model.isRead, false);

      final dbMap = model.toMap();
      expect(dbMap['source_type'], 'OFFICIAL_GOVERNMENT');
      expect(dbMap['document_url'], 'https://cdn.s3waas.gov.in/uploads/2026/safety_order.pdf');
      expect(dbMap['content_hash'], 'a1b2c3d4e5f6');
    });

    test('Independent Publisher Announcement deserialization & serialization', () {
      final jsonPayload = {
        'id': 102,
        'title': '4500 Special Buses Announced for Simhastha Pilgrims',
        'content': 'MSRTC announces dedicated fleet from key hubs.',
        'priority': 'NORMAL',
        'category': 'TRAFFIC',
        'source_name': 'nashikkumbhmela.org (Independent Informational Publisher)',
        'source_url': 'https://nashikkumbhmela.org/4500-special-buses-announced/',
        'source_type': 'INDEPENDENT_PUBLISHER',
        'document_url': null,
        'content_hash': 'f6e5d4c3b2a1',
        'version': 1,
      };

      final model = AnnouncementModel.fromMap(jsonPayload);

      expect(model.id, 102);
      expect(model.sourceType, 'INDEPENDENT_PUBLISHER');
      expect(model.sourceUrl, 'https://nashikkumbhmela.org/4500-special-buses-announced/');
      expect(model.documentUrl, isNull);
      expect(model.contentHash, 'f6e5d4c3b2a1');
    });
  });

  group('Announcements Screen Widget & Trust Badge Rendering', () {
    testWidgets('Renders Official Notice and News & Updates badges correctly', (WidgetTester tester) async {
      final mockAnnouncements = [
        AnnouncementModel(
          id: 1,
          title: 'Official Police Security Advisory',
          content: 'Keep emergency lanes clear along Sadhugram.',
          priority: 'CRITICAL',
          category: 'SAFETY',
          targetGroup: 'ALL',
          publishedAt: '2026-10-17T08:00:00Z',
          sourceName: 'District Collectorate Nashik (Official)',
          sourceType: 'OFFICIAL_GOVERNMENT',
          documentUrl: 'https://cdn.s3waas.gov.in/doc.pdf',
          version: 1,
        ),
        AnnouncementModel(
          id: 2,
          title: 'Renovation Work Progress at Godaghat',
          content: 'Beautification and ghat expansion under way.',
          priority: 'NORMAL',
          category: 'INFRASTRUCTURE',
          targetGroup: 'ALL',
          publishedAt: '2026-10-17T09:00:00Z',
          sourceName: 'nashikkumbhmela.org',
          sourceUrl: 'https://nashikkumbhmela.org/update',
          sourceType: 'INDEPENDENT_PUBLISHER',
          version: 1,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            announcementsListProvider.overrideWith((ref) => Future.value(mockAnnouncements)),
          ],
          child: const MaterialApp(
            home: AnnouncementsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Screen Title
      expect(find.text('Kumbh Updates & Notices'), findsOneWidget);

      // Verify Search Bar exists
      expect(find.byType(TextField), findsOneWidget);

      // Verify Trust Badges
      expect(find.text('OFFICIAL'), findsOneWidget);
      expect(find.text('NEWS & INFO'), findsOneWidget);

      // Verify Titles rendered
      expect(find.text('Official Police Security Advisory'), findsOneWidget);
      expect(find.text('Renovation Work Progress at Godaghat'), findsOneWidget);

      // Verify PDF indicator tag on official announcement
      expect(find.text('PDF'), findsOneWidget);

      // Test Search query filter
      await tester.enterText(find.byType(TextField), 'Police');
      await tester.pumpAndSettle();

      expect(find.text('Official Police Security Advisory'), findsOneWidget);
      expect(find.text('Renovation Work Progress at Godaghat'), findsNothing);
    });
  });

  group('Home Screen Latest Official Announcements Section Tests', () {
    testWidgets('Displays strictly official announcements and navigates with Official filter', (WidgetTester tester) async {
      final mockOfficial = [
        AnnouncementModel(
          id: 11,
          title: 'Ramkund Water Level Safety Order',
          content: 'Devotees advised to follow marked bathing ghat sectors.',
          priority: 'CRITICAL',
          category: 'SAFETY',
          targetGroup: 'ALL',
          publishedAt: '2026-10-17T09:30:00Z',
          sourceName: 'District Collectorate Nashik',
          sourceType: 'OFFICIAL_GOVERNMENT',
          documentUrl: 'https://cdn.s3waas.gov.in/water_order.pdf',
          version: 1,
        ),
      ];

      // ignore: unused_local_variable
      String? navigatedRoute;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            latestOfficialAnnouncementsProvider.overrideWith((ref) => Future.value(mockOfficial)),
          ],
          child: MaterialApp(
            routes: {
              '/announcements': (context) {
                navigatedRoute = '/announcements';
                return const Scaffold(body: Text('Announcements Screen Mock'));
              },
            },
            home: const Scaffold(
              body: SingleChildScrollView(
                child: LatestAnnouncementsCard(),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Header Section
      expect(find.text('Latest Official Announcements'), findsOneWidget);
      expect(find.text('View all →'), findsOneWidget);

      // Verify Official Item content
      expect(find.text('Ramkund Water Level Safety Order'), findsOneWidget);
      expect(find.text('OFFICIAL'), findsOneWidget);
      expect(find.text('CRITICAL'), findsOneWidget);
      expect(find.text('PDF'), findsOneWidget);
      expect(find.text('District Collectorate Nashik'), findsOneWidget);
      expect(find.text('Read More →'), findsOneWidget);

      // Tap 'View all →' and verify navigation
      await tester.tap(find.text('View all →'));
      await tester.pumpAndSettle();

      expect(find.text('Announcements Screen Mock'), findsOneWidget);
    });
  });
}
