import 'package:flutter_test/flutter_test.dart';
import 'package:kumbh_app/core/network/dio_client.dart';
import 'package:kumbh_app/features/voice_assistant/services/voice_assistant_service.dart';
import 'package:dio/dio.dart';

class MockDioClient extends DioClient {
  final bool shouldFail;
  final bool shouldTimeout;
  final String? mockAnswer;

  MockDioClient({
    this.shouldFail = false,
    this.shouldTimeout = false,
    this.mockAnswer,
  });

  @override
  Future<Response> postAIQuery(String prompt) async {
    if (shouldTimeout) {
      await Future.delayed(const Duration(milliseconds: 100));
      throw DioException(
        requestOptions: RequestOptions(path: '/ai/query'),
        type: DioExceptionType.connectionTimeout,
        error: 'Connection timeout',
      );
    }
    if (shouldFail) {
      throw DioException(
        requestOptions: RequestOptions(path: '/ai/query'),
        response: Response(
          requestOptions: RequestOptions(path: '/ai/query'),
          statusCode: 500,
          data: {'success': false, 'error': {'code': 'SERVER_ERROR'}},
        ),
      );
    }
    return Response(
      requestOptions: RequestOptions(path: '/ai/query'),
      statusCode: 200,
      data: {
        'success': true,
        'answer': mockAnswer ?? 'Verified response from cloud AI.',
        'language': 'english',
        'isLocalKnowledge': false,
        'source': 'openai',
      },
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Multilingual Voice Assistant Tests', () {
    late VoiceAssistantService service;

    setUp(() {
      service = VoiceAssistantService(null); // Offline test mode without DioClient
    });

    test('LanguageDetector identifies pure Marathi Devanagari text accurately', () {
      expect(LanguageDetector.detectLanguage('रामकुंड कुठे आहे?'), equals('Marathi'));
      expect(LanguageDetector.detectLanguage('त्र्यंबकेश्वर दर्शन कसे करावे?'), equals('Marathi'));
      expect(LanguageDetector.detectLanguage('सिंहस्थ कुंभमेळा कधी सुरू होणार?'), equals('Marathi'));
      expect(LanguageDetector.detectLanguage('पोलीस मदत केंद्र कुठे आहे?'), equals('Marathi'));
      expect(LanguageDetector.detectLanguage('मला शाही स्नानाची वेळ सांगा'), equals('Marathi'));
      expect(LanguageDetector.detectLanguage('रामकुंड बद्दल माहिती द्या'), equals('Marathi'));
    });

    test('LanguageDetector identifies Marathi code-switching and transliterated queries', () {
      expect(LanguageDetector.detectLanguage('Ramkundala kase jayche?'), equals('Marathi'));
      expect(LanguageDetector.detectLanguage('Kumbhache darshan kuthe ahe?'), equals('Marathi'));
      expect(LanguageDetector.detectLanguage('Police madat kendra kuthe ahe?'), equals('Marathi'));
      expect(LanguageDetector.detectLanguage('Ramkund baddal mahiti dya'), equals('Marathi'));
    });

    test('LanguageDetector identifies pure Hindi Devanagari text accurately', () {
      expect(LanguageDetector.detectLanguage('रामकुंड कहाँ है?'), equals('Hindi'));
      expect(LanguageDetector.detectLanguage('शाही स्नान कब है?'), equals('Hindi'));
      expect(LanguageDetector.detectLanguage('कुंभ मेला क्या है?'), equals('Hindi'));
      expect(LanguageDetector.detectLanguage('मुझे अस्पताल जाना है'), equals('Hindi'));
      expect(LanguageDetector.detectLanguage('रामकुंड के बारे में बताओ'), equals('Hindi'));
    });

    test('LanguageDetector identifies Hindi code-switching queries', () {
      expect(LanguageDetector.detectLanguage('Ramkund kahan hai?'), equals('Hindi'));
      expect(LanguageDetector.detectLanguage('Shahi snan kab hoga?'), equals('Hindi'));
      expect(LanguageDetector.detectLanguage('Madad chahiye'), equals('Hindi'));
      expect(LanguageDetector.detectLanguage('Mujhe Ramkund ki information do'), equals('Hindi'));
    });

    test('LanguageDetector identifies English queries accurately', () {
      expect(LanguageDetector.detectLanguage('Tell me about Ramkund.'), equals('English'));
      expect(LanguageDetector.detectLanguage('Where is Ramkund Ghat?'), equals('English'));
      expect(LanguageDetector.detectLanguage('What is Kumbh Mela?'), equals('English'));
      expect(LanguageDetector.detectLanguage('Emergency helpline numbers'), equals('English'));
    });

    test('LanguageDetector gracefully handles empty and short inputs', () {
      expect(LanguageDetector.detectLanguage(''), equals('English'));
      expect(LanguageDetector.detectLanguage('   '), equals('English'));
    });

    test('Service responds with Ramkund local knowledge across all 5 test phrases', () async {
      // 1. English
      final enRes = await service.processQuery('Tell me about Ramkund.', 'English');
      expect(enRes['language'], equals('English'));
      expect(enRes['text'], contains('Ramkund'));
      expect(enRes['isLocal'], isTrue);

      // 2. Hindi Devanagari
      final hiDevRes = await service.processQuery('रामकुंड के बारे में बताओ', 'Hindi');
      expect(hiDevRes['language'], equals('Hindi'));
      expect(hiDevRes['text'], contains('रामकुंड'));
      expect(hiDevRes['isLocal'], isTrue);

      // 3. Marathi Devanagari
      final mrDevRes = await service.processQuery('रामकुंड बद्दल माहिती द्या', 'Marathi');
      expect(mrDevRes['language'], equals('Marathi'));
      expect(mrDevRes['text'], contains('रामकुंड'));
      expect(mrDevRes['isLocal'], isTrue);

      // 4. Romanized Hindi
      final hiRomRes = await service.processQuery('Mujhe Ramkund ki information do', 'Hindi');
      expect(hiRomRes['language'], equals('Hindi'));
      expect(hiRomRes['text'], contains('रामकुंड'));
      expect(hiRomRes['isLocal'], isTrue);

      // 5. Romanized Marathi
      final mrRomRes = await service.processQuery('Ramkund baddal mahiti dya', 'Marathi');
      expect(mrRomRes['language'], equals('Marathi'));
      expect(mrRomRes['text'], contains('रामकुंड'));
      expect(mrRomRes['isLocal'], isTrue);
    });

    test('Session language switching: switches from Marathi to English correctly', () async {
      // Step 1: Marathi query
      final marathiRes = await service.processQuery('रामकुंड कुठे आहे?', 'English');
      expect(marathiRes['language'], equals('Marathi'));
      expect(marathiRes['text'], contains('गोदावरी'));

      // Step 2: English query in the same session
      final englishRes = await service.processQuery('Tell me about Trimbakeshwar', 'Marathi');
      expect(englishRes['language'], equals('English'));
      expect(englishRes['text'], contains('Trimbakeshwar'));
    });

    test('Offline fallback returns language-specific helpline guidance on unknown query', () async {
      final marathiUnknown = await service.processQuery('अनोळखी प्रश्न ज्याची माहिती नाही', 'Marathi');
      expect(marathiUnknown['language'], equals('Marathi'));
      expect(marathiUnknown['text'], contains('१९२४'));

      final hindiUnknown = await service.processQuery('अजीब सवाल जिसकी जानकारी नहीं है', 'Hindi');
      expect(hindiUnknown['language'], equals('Hindi'));
      expect(hindiUnknown['text'], contains('१९२४'));

      final englishUnknown = await service.processQuery('Some obscure request without facts', 'English');
      expect(englishUnknown['language'], equals('English'));
      expect(englishUnknown['text'], contains('1924'));
    });

    test('Online AI response is preferred when available', () async {
      final mockDio = MockDioClient(mockAnswer: 'Special live darshan timing for Ramkund.');
      final onlineService = VoiceAssistantService(mockDio);

      final result = await onlineService.processQuery('Where is Ramkund?', 'English');
      expect(result['text'], equals('Special live darshan timing for Ramkund.'));
      expect(result['source'], equals('online_ai'));
      expect(result['isLocal'], isFalse);
    });

    test('Gracefully falls back to local knowledge when online AI times out or fails', () async {
      final timeoutDio = MockDioClient(shouldTimeout: true);
      final fallbackService = VoiceAssistantService(timeoutDio);

      final result = await fallbackService.processQuery('Where is Ramkund?', 'English');
      expect(result['text'], contains('Ramkund is the holy bathing ghat'));
      expect(result['source'], equals('local_knowledge'));
      expect(result['isLocal'], isTrue);
    });

    test('Listening cancellation and state cleanup', () async {
      expect(service.isListening, isFalse);
      await service.cancelListening();
      expect(service.isListening, isFalse);
    });

    test('TTS locale mapping resolves correct language tags', () async {
      expect(await service.resolveLocale('Marathi'), contains('mr'));
      expect(await service.resolveLocale('Hindi'), contains('hi'));
      expect(await service.resolveLocale('English'), contains('en'));
    });
  });
}
