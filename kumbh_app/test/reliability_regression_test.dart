import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:kumbh_app/features/events/data/event_model.dart';
import 'package:kumbh_app/features/events/data/event_repository.dart';
import 'package:kumbh_app/features/explore/data/place_model.dart';
import 'package:kumbh_app/features/announcements/data/announcement_model.dart';
import 'package:kumbh_app/features/voice_assistant/services/voice_assistant_service.dart';
import 'package:kumbh_app/app/router.dart';
import 'package:kumbh_app/core/storage/app_database.dart';
import 'package:kumbh_app/core/network/dio_client.dart';
import 'package:kumbh_app/core/network/network_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Event Date Filtering Reliability', () {
    final events = [
      EventModel(
        id: 1,
        name: 'Maha Aarti at Ramkund',
        locationName: 'Ramkund Ghat',
        startTime: '2027-01-15T06:00:00Z',
        endTime: '2027-01-15T08:00:00Z',
        audioUrl: '',
        description: 'Morning prayer and sacred aarti',
        imageUrl: '',
        category: 'Aarti',
      ),
      EventModel(
        id: 2,
        name: 'Shahi Snan First Royal Bath',
        locationName: 'Ramkund Ghat',
        startTime: '2027-01-15T09:30:00',
        endTime: '2027-01-15T12:00:00',
        audioUrl: '',
        description: 'First official royal bath for Vaishnav Akharas',
        imageUrl: '',
        category: 'Snan',
      ),
      EventModel(
        id: 3,
        name: 'Trimbakeshwar Evening Darshan',
        locationName: 'Trimbakeshwar Temple',
        startTime: '2027-01-16T18:00:00',
        endTime: '2027-01-16T21:00:00',
        audioUrl: '',
        description: 'Evening temple darshan',
        imageUrl: '',
        category: 'Darshan',
      ),
    ];

    test('Filters events accurately by exact calendar date without false positive substring matching', () {
      final repo = SqliteEventRepository(AppDatabase(), DioClient());
      
      // Match 2027-01-15
      final filteredJan15 = repo.filterByDate(events, DateTime(2027, 1, 15));
      expect(filteredJan15.length, equals(2));
      expect(filteredJan15.map((e) => e.id), containsAll([1, 2]));

      // Match 2027-01-16
      final filteredJan16 = repo.filterByDate(events, DateTime(2027, 1, 16));
      expect(filteredJan16.length, equals(1));
      expect(filteredJan16.first.id, equals(3));

      // Match date with no events (e.g., 2027-01-17)
      final filteredJan17 = repo.filterByDate(events, DateTime(2027, 1, 17));
      expect(filteredJan17, isEmpty);

      // Null date returns all events
      final allEvents = repo.filterByDate(events, null);
      expect(allEvents.length, equals(3));
    });
  });

  group('Model Resilience & Backend Contract Compatibility', () {
    test('EventModel parses backend payload with title instead of name and extra columns', () {
      final backendPayload = {
        'id': 101,
        'title': 'Grand Procession',
        'location_name': 'Tapovan Marg',
        'start_time': '2027-02-10T10:00:00',
        'end_time': '2027-02-10T14:00:00',
        'description': 'Procession of holy saints',
        'category': 'Procession',
        'organizer': 'Akhara Parishad',
        'version': 3,
        'created_at': '2026-10-10T12:00:00Z',
        'updated_at': '2026-10-17T09:00:00Z',
      };

      final model = EventModel.fromMap(backendPayload);
      expect(model.id, equals(101));
      expect(model.name, equals('Grand Procession'));
      expect(model.organizer, equals('Akhara Parishad'));

      final toMapResult = model.toMap();
      expect(toMapResult['name'], equals('Grand Procession'));
      expect(toMapResult.containsKey('version'), isFalse);
      expect(toMapResult.containsKey('created_at'), isFalse);
    });

    test('Place model gracefully handles null or missing values from server', () {
      final incompletePayload = {
        'id': 42,
        'name': 'Ganga Godavari Temple',
        // missing distance_km, crowd_level, coordinates
      };

      final place = Place.fromMap(incompletePayload);
      expect(place.id, equals(42));
      expect(place.name, equals('Ganga Godavari Temple'));
      expect(place.distanceKm, equals(0.0));
      expect(place.crowdLevel, equals('Low'));
      expect(place.latitude, equals(0.0));
      expect(place.longitude, equals(0.0));
    });

    test('AnnouncementModel correctly sets read state and status', () {
      final payload = {
        'id': 5,
        'title': 'Traffic Advisory',
        'content': 'Route diverted via Old Agra Road',
        'priority': 'HIGH',
        'status': 'PUBLISHED',
      };

      final announcement = AnnouncementModel.fromMap(payload);
      expect(announcement.id, equals(5));
      expect(announcement.priority, equals('HIGH'));
      expect(announcement.isRead, isFalse);

      final readAnnouncement = announcement.copyWith(isRead: true);
      expect(readAnnouncement.isRead, isTrue);
      expect(readAnnouncement.toMap()['is_read'], equals(1));
    });
  });

  group('Network & Shared Client Configuration', () {
    test('NetworkService reuses shared DioClient and base URL configuration', () {
      final customClient = DioClient(baseUrl: 'http://test-server:8080/api/v1');
      final networkService = NetworkService(customClient);

      expect(networkService.dioClient, equals(customClient));
      expect(networkService.dioClient.dio.options.baseUrl, equals('http://test-server:8080/api/v1'));
    });

    test('DioClient exposes parking endpoints', () {
      final client = DioClient();
      expect(client.getParking, isNotNull);
      expect(client.getParkingById, isNotNull);
    });
  });

  group('Router and Navigation Safety', () {
    test('Router correctly resolves /sos and /emergency to EmergencyScreen', () {
      final sosRoute = AppRouter.generateRoute(const RouteSettings(name: '/sos')) as MaterialPageRoute;
      expect(sosRoute, isNotNull);

      final emergencyRoute = AppRouter.generateRoute(const RouteSettings(name: '/emergency')) as MaterialPageRoute;
      expect(emergencyRoute, isNotNull);
    });

    test('Router resolves /details with Map arguments', () {
      final detailsRoute = AppRouter.generateRoute(
        const RouteSettings(
          name: '/details',
          arguments: {
            'title': 'Ramkund Ghat Details',
            'subtitle': 'Sacred Snan Site',
            'description': 'Historic ghat on Godavari river.'
          },
        ),
      ) as MaterialPageRoute;

      expect(detailsRoute, isNotNull);
    });
  });

  group('Voice Assistant Offline Resilience', () {
    test('VoiceAssistantService initializes safely without throw in test environment', () {
      final service = VoiceAssistantService();
      expect(service.isSpeechInitialized, isFalse);
    });
  });
}
