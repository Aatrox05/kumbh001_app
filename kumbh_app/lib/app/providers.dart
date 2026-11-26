import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bootstrap/app_startup.dart'; // contains globalPrefs
import '../core/storage/app_database.dart';
import '../core/network/dio_client.dart';
import '../core/network/network_service.dart';
import '../core/network/connectivity_service.dart';

import '../features/explore/data/place_model.dart';
import '../features/explore/data/place_repository.dart';
import '../features/events/data/event_model.dart';
import '../features/events/data/event_repository.dart';
import '../features/more/data/contact_model.dart';
import '../features/more/data/contact_repository.dart';
import '../features/more/data/lost_found_report_model.dart';
import '../features/more/data/lost_found_repository.dart';
import '../features/announcements/data/announcement_model.dart';
import '../features/announcements/data/announcement_repository.dart';
import '../features/more/data/models/public_lost_report.dart';
import '../features/more/data/public_lost_repository.dart';

import 'dart:async';
import 'dart:convert';

// 1. AppDatabase Provider
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase();
});

// 2. DioClient Provider
final dioClientProvider = Provider<DioClient>((ref) {
  return DioClient();
});

// 3. NetworkService Provider
final networkServiceProvider = Provider<NetworkService>((ref) {
  return NetworkService(ref.watch(dioClientProvider));
});

// 4. ConnectivityService Provider
final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return ConnectivityService();
});

// 5. PlaceRepository Provider
final placeRepositoryProvider = Provider<PlaceRepository>((ref) {
  return SqlitePlaceRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(dioClientProvider),
  );
});

// 6. EventRepository Provider
final eventRepositoryProvider = Provider<EventRepository>((ref) {
  return SqliteEventRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(dioClientProvider),
  );
});

// 7. ContactRepository Provider
final contactRepositoryProvider = Provider<ContactRepository>((ref) {
  return SqliteContactRepository(ref.watch(appDatabaseProvider));
});

// 8. LostFoundRepository Provider
final lostFoundRepositoryProvider = Provider<LostFoundRepository>((ref) {
  return SqliteLostFoundRepository(ref.watch(appDatabaseProvider));
});

// 9. AnnouncementRepository Provider
final announcementRepositoryProvider = Provider<AnnouncementRepository>((ref) {
  return HybridAnnouncementRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(dioClientProvider),
  );
});

// 10. Locale Provider & Notifier
class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier() : super(const Locale('en')) {
    _loadLocale();
  }

  void _loadLocale() {
    final code = globalPrefs.getString('locale_code') ?? 'en';
    state = Locale(code);
  }

  Future<void> setLocale(String languageCode) async {
    await globalPrefs.setString('locale_code', languageCode);
    state = Locale(languageCode);
  }
}

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  return LocaleNotifier();
});

// 11. Contacts Notifier & Provider
class ContactsNotifier extends StateNotifier<List<ContactModel>> {
  final ContactRepository _repo;

  ContactsNotifier(this._repo) : super([]) {
    loadContacts();
  }

  Future<void> loadContacts() async {
    state = await _repo.getContacts();
  }

  Future<void> addContact(String name, String phone) async {
    final contact = ContactModel(name: name, phone: phone);
    await _repo.insertContact(contact);
    await loadContacts();
  }

  Future<void> deleteContact(int id) async {
    await _repo.deleteContact(id);
    await loadContacts();
  }
}

final contactsProvider =
    StateNotifierProvider<ContactsNotifier, List<ContactModel>>((ref) {
  final repo = ref.watch(contactRepositoryProvider);
  return ContactsNotifier(repo);
});

// 12. Places Filters & Query Providers
final placesSearchQueryProvider = StateProvider<String>((ref) => '');
final placesSelectedCategoryProvider = StateProvider<String>((ref) => 'All');
final placesCrowdFilterProvider = StateProvider<String>((ref) => 'All');
final placesVerifiedOnlyProvider = StateProvider<bool>((ref) => true);

// 13. Places List Provider (recomputes when search/filter provider changes)
final placesListProvider = FutureProvider<List<Place>>((ref) {
  final repo = ref.watch(placeRepositoryProvider);
  final query = ref.watch(placesSearchQueryProvider);
  final category = ref.watch(placesSelectedCategoryProvider);
  final crowdLevel = ref.watch(placesCrowdFilterProvider);
  final verifiedOnly = ref.watch(placesVerifiedOnlyProvider);
  return repo.getPlaces(
    query: query,
    category: category,
    crowdLevel: crowdLevel == 'All' ? null : crowdLevel,
    verifiedOnly: verifiedOnly,
  );
});

// 14. Events by Date Provider (selectedDate + Events by date filtering)
final eventsSelectedDateProvider =
    StateProvider<DateTime>((ref) => DateTime.now());

// 14. Events List Provider
final eventsListProvider = FutureProvider<List<EventModel>>((ref) {
  final repo = ref.watch(eventRepositoryProvider);
  final selectedDate = ref.watch(eventsSelectedDateProvider);
  return repo.getEvents(date: selectedDate);
});

// 15. Announcements Filter & List Provider
final announcementsCategoryProvider = StateProvider<String>((ref) => 'All');

final announcementsListProvider =
    FutureProvider<List<AnnouncementModel>>((ref) {
  final repo = ref.watch(announcementRepositoryProvider);
  final category = ref.watch(announcementsCategoryProvider);
  return repo.getAnnouncements(category: category);
});

// 15b. Latest Official Announcements Provider (strictly verified official authority notices)
final latestOfficialAnnouncementsProvider =
    FutureProvider<List<AnnouncementModel>>((ref) async {
  final repo = ref.watch(announcementRepositoryProvider);
  final allOfficial = await repo.getAnnouncements(category: 'Official');
  // Strictly filter for official government source type and take up to 5 newest items
  return allOfficial
      .where((a) => a.sourceType.toUpperCase() == 'OFFICIAL_GOVERNMENT')
      .take(5)
      .toList();
});

// 16. LostFound Notifier & Provider with Connectivity Auto-Sync & Cloud Integration
class LostFoundNotifier extends StateNotifier<List<LostFoundReport>> {
  final LostFoundRepository _repo;
  final ConnectivityService _connectivityService;
  final DioClient _dioClient;
  final Ref _ref;
  StreamSubscription? _subscription;

  LostFoundNotifier(this._repo, this._connectivityService, this._dioClient, this._ref)
      : super([]) {
    loadReports();
    _startConnectivitySyncListener();
  }

  Future<void> loadReports() async {
    state = await _repo.getReports();
  }

  /// Submits a report with offline-first persistence and immediate cloud sync when online
  Future<Map<String, dynamic>> addReport(LostFoundReport report) async {
    // 1. Generate client-side idempotency tracking key if absent
    final clientRefId = report.clientReferenceId ??
        'lfr_${DateTime.now().millisecondsSinceEpoch}_${report.name.hashCode.abs()}';

    // 2. Persist locally to SQLite outbox first (guarantees no data loss)
    final localReport = report.copyWith(
      clientReferenceId: clientRefId,
      status: 'WAITING_TO_UPLOAD',
      synced: false,
      createdAt: report.createdAt ?? DateTime.now(),
    );
    final localId = await _repo.insertReport(localReport);
    await loadReports();

    // 3. If online, immediately perform cloud upload and update local status
    if (await _connectivityService.hasConnection()) {
      try {
        String? remoteImageUrl = report.imageUrl;

        // Step 3a: Upload image bytes to cloud storage if photo attached
        if (report.imageBase64 != null && report.imageBase64!.trim().isNotEmpty) {
          try {
            String base64Str = report.imageBase64!.trim();
            if (base64Str.contains(',')) {
              base64Str = base64Str.split(',')[1];
            }
            final imageBytes = base64Decode(base64Str);
            final uploadRes = await _dioClient.uploadLostFoundImage(
              bytes: imageBytes,
              filename: 'report_photo.jpg',
            );
            if (uploadRes.statusCode == 201 && uploadRes.data?['data']?['imageUrl'] != null) {
              remoteImageUrl = uploadRes.data['data']['imageUrl'];
            }
          } catch (imgErr) {
            debugPrint('[LostFoundNotifier] Image upload failed, proceeding with report payload: $imgErr');
          }
        }

        // Step 3b: Submit report to cloud backend
        final apiPayload = report.copyWith(
          clientReferenceId: clientRefId,
          imageUrl: remoteImageUrl,
        ).toApiPayload();

        final response = await _dioClient.postLostFound(apiPayload);

        if (response.statusCode == 200 || response.statusCode == 201) {
          final resData = response.data is Map ? (response.data['data'] ?? response.data) : null;
          final serverId = resData?['id'] as int?;
          final serverStatus = resData?['status'] as String? ?? 'PENDING_REVIEW';
          final finalImageUrl = resData?['image_url'] as String? ?? remoteImageUrl;

          // Step 3c: Link local queued record with canonical cloud ID & status
          await _repo.markAsSynced(
            localId,
            serverId: serverId,
            status: serverStatus,
            imageUrl: finalImageUrl,
          );

          // Step 3d: Refresh public feeds & local submitter state
          _ref.invalidate(homeCommunityReportsProvider);
          _ref.invalidate(allReportsListProvider);
          await loadReports();

          return {
            'success': true,
            'status': serverStatus,
            'serverId': serverId,
            'isOnline': true,
          };
        }
      } catch (e) {
        debugPrint('[LostFoundNotifier] Online cloud submission error (queued for auto-retry): $e');
      }
    }

    // Offline or network error: remained safely in outbox
    return {
      'success': true,
      'status': 'WAITING_TO_UPLOAD',
      'serverId': null,
      'isOnline': false,
    };
  }

  void _startConnectivitySyncListener() {
    _subscription =
        _connectivityService.connectivityStream.listen((isConnected) {
      if (isConnected) {
        syncPendingReports();
      }
    });
  }

  /// Retries syncing all pending outbox reports when connectivity is restored
  Future<void> syncPendingReports() async {
    final unsynced = await _repo.getUnsyncedReports();
    if (unsynced.isEmpty) return;

    bool hadSuccessfulSync = false;

    for (final report in unsynced) {
      if (report.id == null) continue;
      try {
        String? remoteImageUrl = report.imageUrl;

        // Upload image if imageBase64 is present and no cloud imageUrl yet
        if ((remoteImageUrl == null || remoteImageUrl.isEmpty) &&
            report.imageBase64 != null &&
            report.imageBase64!.trim().isNotEmpty) {
          try {
            String base64Str = report.imageBase64!.trim();
            if (base64Str.contains(',')) {
              base64Str = base64Str.split(',')[1];
            }
            final imageBytes = base64Decode(base64Str);
            final uploadRes = await _dioClient.uploadLostFoundImage(
              bytes: imageBytes,
              filename: 'report_photo.jpg',
            );
            if (uploadRes.statusCode == 201 && uploadRes.data?['data']?['imageUrl'] != null) {
              remoteImageUrl = uploadRes.data['data']['imageUrl'];
            }
          } catch (_) {}
        }

        final response = await _dioClient.postLostFound(
          report.copyWith(imageUrl: remoteImageUrl).toApiPayload(),
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          final resData = response.data is Map ? (response.data['data'] ?? response.data) : null;
          final serverId = resData?['id'] as int?;
          final serverStatus = resData?['status'] as String? ?? 'PENDING_REVIEW';
          final finalImageUrl = resData?['image_url'] as String? ?? remoteImageUrl;

          await _repo.markAsSynced(
            report.id!,
            serverId: serverId,
            status: serverStatus,
            imageUrl: finalImageUrl,
          );
          hadSuccessfulSync = true;
        }
      } catch (e) {
        debugPrint('[LostFoundNotifier] Failed to sync report ${report.id}: $e');
      }
    }

    if (hadSuccessfulSync) {
      _ref.invalidate(homeCommunityReportsProvider);
      _ref.invalidate(allReportsListProvider);
    }
    await loadReports();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final lostFoundNotifierProvider =
    StateNotifierProvider<LostFoundNotifier, List<LostFoundReport>>((ref) {
  final repo = ref.watch(lostFoundRepositoryProvider);
  final conn = ref.watch(connectivityServiceProvider);
  final dio = ref.watch(dioClientProvider);
  return LostFoundNotifier(repo, conn, dio, ref);
});

// 17. Public Community Lost & Found Providers
final publicLostRepositoryProvider = Provider<PublicLostRepository>((ref) {
  return HybridPublicLostRepository(
    ref.watch(dioClientProvider),
    ref.watch(appDatabaseProvider),
  );
});

final homeCommunityReportsProvider =
    FutureProvider<List<PublicLostReport>>((ref) async {
  final repo = ref.watch(publicLostRepositoryProvider);
  return repo.getPublicReports(limit: 20);
});

final allReportsSearchQueryProvider = StateProvider<String>((ref) => '');
final allReportsCategoryProvider = StateProvider<String>((ref) => 'All');

final allReportsListProvider =
    FutureProvider<List<PublicLostReport>>((ref) async {
  final repo = ref.watch(publicLostRepositoryProvider);
  final query = ref.watch(allReportsSearchQueryProvider);
  final category = ref.watch(allReportsCategoryProvider);
  return repo.getPublicReports(
    type: category,
    search: query,
  );
});
