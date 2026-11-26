import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kumbh_app/app/providers.dart';
import 'package:kumbh_app/core/config/api_config.dart';
import 'package:kumbh_app/features/more/data/lost_found_report_model.dart';
import 'package:kumbh_app/features/more/data/models/public_lost_report.dart';
import 'package:kumbh_app/features/home/presentation/widgets/submitter_report_status_banner.dart';
import 'package:kumbh_app/features/more/presentation/widgets/report_detail_modal.dart';

void main() {
  group('ApiConfig Environment & BaseUrl Tests', () {
    test('ApiConfig provides non-empty default base URL', () {
      final url = ApiConfig.baseUrl;
      expect(url.isNotEmpty, isTrue);
      expect(url.endsWith('/api/v1'), isTrue);
    });
  });

  group('LostFoundReport Model & Serialization Tests', () {
    test('toMap and fromMap preserve cloud tracking fields', () {
      final createdTime = DateTime(2026, 10, 31, 15, 0, 0);
      final report = LostFoundReport(
        id: 42,
        serverId: 108,
        clientReferenceId: 'lfr_test_uuid_123',
        name: 'Ganesh Shinde',
        age: 55,
        gender: 'Male',
        location: 'Kalaram Mandir',
        contact: '+919876543210',
        description: 'Wearing blue kurta and white topi',
        isLost: true,
        synced: true,
        status: 'PENDING_REVIEW',
        imageUrl: '/uploads/lost-found/photo.jpg',
        createdAt: createdTime,
      );

      final map = report.toMap();
      expect(map['server_id'], 108);
      expect(map['client_reference_id'], 'lfr_test_uuid_123');
      expect(map['status'], 'PENDING_REVIEW');
      expect(map['image_url'], '/uploads/lost-found/photo.jpg');

      final reconstructed = LostFoundReport.fromMap(map);
      expect(reconstructed.serverId, 108);
      expect(reconstructed.clientReferenceId, 'lfr_test_uuid_123');
      expect(reconstructed.status, 'PENDING_REVIEW');
      expect(reconstructed.imageUrl, '/uploads/lost-found/photo.jpg');
      expect(reconstructed.synced, isTrue);
      expect(reconstructed.name, 'Ganesh Shinde');
    });

    test('toApiPayload prepares sanitized backend request', () {
      final report = LostFoundReport(
        clientReferenceId: 'lfr_payload_test',
        name: 'Lost Shoulder Bag',
        age: 0,
        gender: '',
        location: 'Tapovan Ghat',
        contact: '+919988776655',
        description: 'Black leather shoulder bag with water bottle',
        isLost: true,
        imageUrl: '/uploads/bag.jpg',
      );

      final payload = report.toApiPayload();
      expect(payload['client_reference_id'], 'lfr_payload_test');
      expect(payload['report_type'], 'MISSING_PERSON');
      expect(payload['contact_phone'], '+919988776655');
      expect(payload['image_url'], '/uploads/bag.jpg');
      // Status is NOT present in payload so client cannot force APPROVED
      expect(payload.containsKey('status'), isFalse);
    });
  });

  group('SubmitterReportStatusBanner Tests', () {
    testWidgets('renders nothing when user has no submitted reports on device', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            lostFoundNotifierProvider.overrideWith((ref) => MockLostFoundNotifier([])),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SubmitterReportStatusBanner(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byType(SubmitterReportStatusBanner), findsOneWidget);
      expect(find.text('Private to you'), findsNothing);
      expect(find.text('Your report is awaiting verification'), findsNothing);
    });

    testWidgets('displays pending verification status when report is submitted', (tester) async {
      final myReport = LostFoundReport(
        id: 1,
        serverId: 55,
        clientReferenceId: 'lfr_device_001',
        name: 'Ramesh Kulkarni',
        age: 60,
        gender: 'Male',
        location: 'Ramkund Step 2',
        contact: '+919876543210',
        description: 'Testing submitter private card',
        isLost: true,
        synced: true,
        status: 'PENDING_REVIEW',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            lostFoundNotifierProvider.overrideWith((ref) => MockLostFoundNotifier([myReport])),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SubmitterReportStatusBanner(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Ramesh Kulkarni'), findsOneWidget);
      expect(find.text('Private to you'), findsOneWidget);
      expect(find.text('Your report is awaiting verification'), findsOneWidget);
    });

    testWidgets('displays approved and published status when report is approved', (tester) async {
      final approvedReport = LostFoundReport(
        id: 1,
        serverId: 55,
        clientReferenceId: 'lfr_device_001',
        name: 'Ramesh Kulkarni',
        age: 60,
        gender: 'Male',
        location: 'Ramkund Step 2',
        contact: '+919876543210',
        description: 'Testing submitter private card',
        isLost: true,
        synced: true,
        status: 'APPROVED',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            lostFoundNotifierProvider.overrideWith((ref) => MockLostFoundNotifier([approvedReport])),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SubmitterReportStatusBanner(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Approved & Published in Community Feed'), findsOneWidget);
    });
  });

  group('Emergency Contacts Verification Tests', () {
    test('LostFoundContacts does not contain unverified 1924', () {
      final numbers = LostFoundContacts.verified.map((c) => c.number).toList();
      expect(numbers.contains('1924'), isFalse, reason: '1924 helpline must not be presented without official confirmation');
    });

    test('LostFoundContacts contains verified police (100) and national emergency (112)', () {
      final numbers = LostFoundContacts.verified.map((c) => c.number).toList();
      expect(numbers.contains('100'), isTrue);
      expect(numbers.contains('112'), isTrue);
    });

    test('LostFoundContacts contains NTKMA office telephone', () {
      final hasNtkma = LostFoundContacts.verified.any((c) => c.label.contains('NTKMA') || c.number.contains('0253'));
      expect(hasNtkma, isTrue);
    });
  });

  group('Report Location Labels & Distinction Tests', () {
    test('Missing Person uses Last seen at', () {
      const r = PublicLostReport(
        id: 1,
        reportType: 'MISSING_PERSON',
        personOrItemName: 'Person A',
        lastSeenLocation: 'Ghat 1',
        description: 'Desc',
        status: 'APPROVED',
      );
      expect(r.locationLabel, 'Last seen at');
    });

    test('Found Person uses Found at', () {
      const r = PublicLostReport(
        id: 2,
        reportType: 'FOUND_PERSON',
        personOrItemName: 'Person B',
        lastSeenLocation: 'Booth 2',
        description: 'Desc',
        status: 'APPROVED',
      );
      expect(r.locationLabel, 'Found at');
    });

    test('Lost Item uses Last seen / lost at', () {
      const r = PublicLostReport(
        id: 3,
        reportType: 'LOST_ITEM',
        personOrItemName: 'Item C',
        lastSeenLocation: 'Parking P1',
        description: 'Desc',
        status: 'APPROVED',
      );
      expect(r.locationLabel, 'Last seen / lost at');
    });

    test('Found Item uses Found at', () {
      const r = PublicLostReport(
        id: 4,
        reportType: 'FOUND_ITEM',
        personOrItemName: 'Item D',
        lastSeenLocation: 'Helpdesk 3',
        description: 'Desc',
        status: 'APPROVED',
      );
      expect(r.locationLabel, 'Found at');
    });
  });
}

class MockLostFoundNotifier extends StateNotifier<List<LostFoundReport>>
    implements LostFoundNotifier {
  MockLostFoundNotifier(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
