import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import '../../../core/network/dio_client.dart';
import 'content_filter.dart';

class VoiceAssistantService {
  final DioClient? _dioClient;
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _speechToText = SpeechToText();
  bool _speechInitialized = false;
  String _lastRecognizedWords = '';
  Completer<String>? _listenCompleter;
  int _speechGeneration = 0;
  Future<void> _ttsQueue = Future<void>.value();
  bool _disposed = false;
  bool _ttsHandlersRegistered = false;

  VoiceAssistantService([this._dioClient]);

  Future<void> _ensureTtsInitialized() async {
    if (_ttsHandlersRegistered) return;
    _ttsHandlersRegistered = true;
    try {
      if (kDebugMode) {
        if (!kIsWeb) {
          final engine = await _tts.getDefaultEngine;
          debugPrint('[TTS-DIAG] init instance=${identityHashCode(_tts)} engine=$engine');
        } else {
          debugPrint('[TTS-DIAG] init instance=${identityHashCode(_tts)} web=true');
        }
      }
      _tts.setStartHandler(() {
        if (kDebugMode) {
          debugPrint('[TTS-DIAG] start gen=$_speechGeneration');
        }
      });
      _tts.setCompletionHandler(() {
        if (kDebugMode) {
          debugPrint('[TTS-DIAG] complete gen=$_speechGeneration');
        }
      });
      _tts.setCancelHandler(() {
        if (kDebugMode) {
          debugPrint('[TTS-DIAG] cancel gen=$_speechGeneration');
        }
      });
      _tts.setErrorHandler((msg) {
        if (kDebugMode) {
          debugPrint('[TTS-DIAG] error gen=$_speechGeneration msg=$msg');
        }
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[TTS-DIAG] handler init error: $e');
      }
    }
  }

  final Map<String, Map<String, String>> _knowledgeBase = {
    'english': {
      'kumbh mela':
          'The Kumbh Mela is a sacred Hindu pilgrimage held every 12 years at four locations. Nashik hosts the Simhastha Kumbh when Jupiter is in Leo.',
      'kumbh':
          'The Kumbh Mela is a sacred Hindu pilgrimage held every 12 years. Nashik-Trimbakeshwar hosts the Simhastha Kumbh along the sacred Godavari River.',
      'simhastha':
          'The Simhastha Kumbh Mela in Nashik occurs once every 12 years when the Sun and Jupiter enter the zodiac sign Leo (Simha).',
      'ramkund':
          'Ramkund is the holy bathing ghat in Panchavati, Nashik on the banks of River Godavari where sacred Snan takes place.',
      'ram kund':
          'Ramkund is the holy bathing ghat in Panchavati, Nashik on the banks of River Godavari where sacred Snan takes place.',
      'trimbakeshwar':
          'Trimbakeshwar is one of the 12 sacred Jyotirlingas, situated 28 km from Nashik at the source of Godavari River.',
      'trimbak':
          'Trimbakeshwar Jyotirlinga is situated 28 km from Nashik at the source of River Godavari in Brahmagiri hills.',
      'snan':
          'The holy Shahi Snan (royal bath) dates are observed at Ramkund for Vaishnav akharas and Trimbakeshwar for Shaiv akharas.',
      'shahi snan':
          'The holy Shahi Snan (royal bath) dates are observed at Ramkund for Vaishnav akharas and Trimbakeshwar for Shaiv akharas.',
      'emergency':
          'In case of emergency, please use the Emergency SOS screen or dial 112 (Police), 108 (Ambulance), 101 (Firefighters), 1091 (Women Helpline), or 1924 (Kumbh Helpline).',
      'helpline':
          'The 24x7 official Kumbh Mela Control Room Helpline is 1924. Police is 112, Ambulance is 108, Firefighters is 101, and Women Helpline is 1091.',
      '1924':
          '1924 is the 24x7 official Simhastha Kumbh Mela Central Helpline for pilgrim assistance and emergency response.',
      'lost and found':
          'If you have lost family members or belongings, visit the nearest Help Center or use the Lost & Found section in the app.',
      'lost':
          'If you have lost family members or belongings, visit the nearest Help Center or use the Lost & Found section in the app.',
      'parking':
          'Major designated parking hubs include Sadhugram Outer Parking P1 and Tapovan Parking P2 with free shuttle services.',
      'hospital':
          'Nashik District Civil Hospital (24x7) and temporary emergency medical posts are stationed at all major ghats.',
      'tapovan':
          'Tapovan is a sacred forest area where sage Lakshmana stayed, located along the Godavari River with pilgrim facilities.',
      'panchavati':
          'Panchavati is the sacred area of five banyan trees where Lord Rama, Sita, and Lakshmana stayed during their exile.',
      'kalaram':
          'Kalaram Temple is a historic black stone temple dedicated to Lord Rama located in the Panchavati area of Nashik.',
    },
    'marathi': {
      'कुंभमेळा':
          'सिंहस्थ कुंभमेळा हा दर १२ वर्षांनी नाशिक-त्र्यंबकेश्वर येथे गोदावरी नदीच्या पवित्र तीरावर भरतो. जेव्हा बृहस्पती सिंह राशीत प्रवेश करतो, तेव्हा हा पवित्र सोहळा होतो.',
      'कुंभ':
          'सिंहस्थ कुंभमेळा हा दर १२ वर्षांनी नाशिक-त्र्यंबकेश्वर येथे गोदावरी नदीच्या पवित्र तीरावर भरतो.',
      'सिंहस्थ':
          'सिंहस्थ कुंभमेळा नाशिक-त्र्यंबकेश्वर येथे बृहस्पती व सूर्य सिंह राशीत असताना साजरा होतो.',
      'kumbh':
          'सिंहस्थ कुंभमेळा हा दर १२ वर्षांनी नाशिक-त्र्यंबकेश्वर येथे गोदावरी नदीच्या पवित्र तीरावर भरतो.',
      'रामकुंड':
          'रामकुंड हे नाशिकच्या पंचवटी भागातील गोदावरी नदीकाठचे अत्यंत पवित्र स्नान घाट आहे, जिथे भाविक आणि साधू-महंत पवित्र शाही स्नान करतात.',
      'ramkund':
          'रामकुंड हे नाशिकच्या पंचवटी भागातील गोदावरी नदीकाठचे अत्यंत पवित्र स्नान घाट आहे, जिथे भाविक आणि साधू-महंत पवित्र शाही स्नान करतात.',
      'ram kund':
          'रामकुंड हे नाशिकच्या पंचवटी भागातील गोदावरी नदीकाठचे अत्यंत पवित्र स्नान घाट आहे, जिथे भाविक आणि साधू-महंत पवित्र शाही स्नान करतात.',
      'ramkundchi':
          'रामकुंड हे नाशिकच्या पंचवटी भागातील गोदावरी नदीकाठचे अत्यंत पवित्र स्नान घाट आहे, जिथे भाविक आणि साधू-महंत पवित्र शाही स्नान करतात.',
      'त्र्यंबकेश्वर':
          'त्र्यंबकेश्वर हे १२ ज्योतिर्लिंगांपैकी एक असून नाशिकपासून २८ किमी अंतरावर गोदावरीच्या उगमाजवळ वसलेले आहे.',
      'trimbakeshwar':
          'त्र्यंबकेश्वर हे १२ ज्योतिर्लिंगांपैकी एक असून नाशिकपासून २८ किमी अंतरावर गोदावरीच्या उगमाजवळ वसलेले आहे.',
      'शाही स्नान':
          'शाही स्नानाच्या मुख्य तिथींना नाशिकच्या रामकुंड आणि त्र्यंबकेश्वरच्या कुशावर्त घाटावर विविध आखाड्यांचे साधू आणि भाविक पवित्र स्नान करतात.',
      'स्नान':
          'पवित्र स्नानासाठी नाशिकमध्ये रामकुंड व पंचवटी घाट तसेच त्र्यंबकेश्वरमध्ये कुशावर्त कुंड हे मुख्य तीर्थस्थान आहे.',
      'snan':
          'शाही स्नानाच्या मुख्य तिथींना नाशिकच्या रामकुंड आणि त्र्यंबकेश्वरच्या कुशावर्त घाटावर विविध आखाड्यांचे साधू आणि भाविक पवित्र स्नान करतात.',
      'shahi snan':
          'शाही स्नानाच्या मुख्य तिथींना नाशिकच्या रामकुंड आणि त्र्यंबकेश्वरच्या कुशावर्त घाटावर विविध आखाड्यांचे साधू आणि भाविक पवित्र स्नान करतात.',
      'आणीबाणी':
          'आणीबाणीच्या प्रसंगी किंवा मदतीसाठी कृपया १०८ (रुग्णवाहिका), ११२ / १०० (पोलीस) किंवा २४ तास कुंभ नियंत्रण कक्ष हेल्पलाइन १९२४ वर संपर्क साधा.',
      'emergency':
          'आणीबाणीच्या प्रसंगी कृपया १०८ (रुग्णवाहिका), ११२ / १०० (पोलीस) किंवा कुंभ हेल्पलाइन १९२४ वर संपर्क साधा.',
      'हेल्पलाइन':
          'सिंहस्थ कुंभमेळा अधिकृत २४ तास नियंत्रण कक्ष हेल्पलाइन १९२४ आहे. पोलीस हेल्पलाइन ११२ / १०० आहे.',
      'helpline':
          'सिंहस्थ कुंभमेळा अधिकृत २४ तास नियंत्रण कक्ष हेल्पलाइन १९२४ आहे. पोलीस हेल्पलाइन ११२ / १०० आहे.',
      '1924':
          '१९२४ ही सिंहस्थ कुंभमेळ्याची अधिकृत २४ तास आपत्कालीन व माहिती नियंत्रण कक्ष हेल्पलाइन आहे.',
      'खोया पाया':
          'कुटुंबातील व्यक्ती किंवा वस्तू हरवल्यास जवळच्या पोलीस साहाय्यता केंद्रात जा किंवा ॲपमधील "Lost & Found" विभागात त्वरित नोंद करा.',
      'हरवले सापडले':
          'कुटुंबातील व्यक्ती किंवा वस्तू हरवल्यास जवळच्या पोलीस साहाय्यता केंद्रात जा किंवा ॲपमधील "Lost & Found" विभागात त्वरित नोंद करा.',
      'lost':
          'कुटुंबातील व्यक्ती किंवा वस्तू हरवल्यास जवळच्या पोलीस साहाय्यता केंद्रात जा किंवा ॲपमधील "Lost & Found" विभागात त्वरित नोंद करा.',
      'पार्किंग':
          'वाहनांसाठी साधुग्राम आउटर पार्किंग P1 आणि तपोवन पार्किंग P2 ही मुख्य अधिकृत ठिकाणे आहेत जिथून मोफत शटल बस सेवा उपलब्ध आहे.',
      'parking':
          'वाहनांसाठी साधुग्राम आउटर पार्किंग P1 आणि तपोवन पार्किंग P2 ही मुख्य अधिकृत ठिकाणे आहेत जिथून मोफत शटल बस सेवा उपलब्ध आहे.',
      'रुग्णालय':
          'नाशिक जिल्हा शासकीय रुग्णालय (२४ तास) तसेच सर्व प्रमुख घाटांवर तात्पुरते प्रथमोपचार केंद्र व फिरती आरोग्य पथके तैनात आहेत.',
      'hospital':
          'नाशिक जिल्हा शासकीय रुग्णालय (२४ तास) तसेच सर्व प्रमुख घाटांवर तात्पुरते प्रथमोपचार केंद्र व फिरती आरोग्य पथके तैनात आहेत.',
      'तपोवन':
          'तपोवन हा गोदावरी तीरावरील पवित्र परिसर आहे, जिथे प्रभू श्रीरामांच्या वनवासातील वास्तव्याच्या पावन स्मृती आहेत.',
      'tapovan':
          'तपोवन हा गोदावरी तीरावरील पवित्र परिसर आहे, जिथे प्रभू श्रीरामांच्या वनवासातील वास्तव्याच्या पावन स्मृती आहेत.',
      'पंचवटी':
          'पंचवटी हे नाशिकमधील गोदावरी नदीकाठचे पावन तीर्थस्थान आहे, जिथे काळाराम मंदिर, सीता गुंफा आणि कपालेश्वर मंदिर आहेत.',
      'panchavati':
          'पंचवटी हे नाशिकमधील गोदावरी नदीकाठचे पावन तीर्थस्थान आहे, जिथे काळाराम मंदिर, सीता गुंफा आणि कपालेश्वर मंदिर आहेत.',
      'काळाराम':
          'काळाराम मंदिर हे पंचवटीतील काळ्या पाषाणातील प्रभू श्रीरामांचे भव्य आणि ऐतिहासिक मंदिर आहे.',
      'kalaram':
          'काळाराम मंदिर हे पंचवटीतील काळ्या पाषाणातील प्रभू श्रीरामांचे भव्य आणि ऐतिहासिक मंदिर आहे.',
    },
    'hindi': {
      'कुंभ मेला':
          'कुंभ मेला हिंदू धर्म की एक पवित्र तीर्थयात्रा है जो हर 12 वर्षों में आयोजित होती है। नासिक सिंहस्थ कुंभ गोदावरी तट पर लगता है।',
      'कुंभ':
          'सिंहस्थ कुंभ मेला नासिक में गोदावरी नदी के पावन तट पर हर 12 वर्षों में आयोजित होता है।',
      'सिंहस्थ':
          'सिंहस्थ कुंभ मेला नासिक और त्र्यंबकेश्वर में तब आयोजित होता है जब बृहस्पति सिंह राशि में प्रवेश करता है।',
      'kumbh':
          'कुंभ मेला हिंदू धर्म की एक पवित्र तीर्थयात्रा है जो हर 12 वर्षों में आयोजित होती है। नासिक सिंहस्थ कुंभ गोदावरी तट पर लगता है।',
      'kumbh mela':
          'कुंभ मेला हिंदू धर्म की एक पवित्र तीर्थयात्रा है जो हर 12 वर्षों में आयोजित होती है। नासिक सिंहस्थ कुंभ गोदावरी तट पर लगता है।',
      'रामकुंड':
          'रामकुंड नासिक के पंचवटी क्षेत्र में गोदावरी नदी के तट पर स्थित अत्यंत पवित्र स्नान घाट है, जहाँ मुख्य शाही स्नान होता है।',
      'राम कुंड':
          'रामकुंड नासिक के पंचवटी क्षेत्र में गोदावरी नदी के तट पर स्थित अत्यंत पवित्र स्नान घाट है, जहाँ मुख्य शाही स्नान होता है।',
      'ramkund':
          'रामकुंड नासिक के पंचवटी क्षेत्र में गोदावरी नदी के तट पर स्थित अत्यंत पवित्र स्नान घाट है, जहाँ मुख्य शाही स्नान होता है।',
      'ram kund':
          'रामकुंड नासिक के पंचवटी क्षेत्र में गोदावरी नदी के तट पर स्थित अत्यंत पवित्र स्नान घाट है, जहाँ मुख्य शाही स्नान होता है।',
      'त्र्यंबकेश्वर':
          'त्र्यंबकेश्वर भगवान शिव के 12 ज्योतिर्लिंगों में से एक है, जो नासिक से 28 किमी दूर गोदावरी के उद्गम पर स्थित है।',
      'trimbakeshwar':
          'त्र्यंबकेश्वर भगवान शिव के 12 ज्योतिर्लिंगों में से एक है, जो नासिक से 28 किमी दूर गोदावरी के उद्गम पर स्थित है।',
      'trimbak':
          'त्र्यंबकेश्वर भगवान शिव के 12 ज्योतिर्लिंगों में से एक है, जो नासिक से 28 किमी दूर गोदावरी के उद्गम पर स्थित है।',
      'शाही स्नान':
          'शाही स्नान की मुख्य तिथियों पर अखाड़ों द्वारा रामकुंड और त्र्यंबकेश्वर में पवित्र डुबकी लगाई जाती है।',
      'स्नान':
          'पवित्र स्नान के लिए नासिक में रामकुंड और त्र्यंबकेश्वर में कुशावर्त कुंड मुख्य तीर्थ स्थल हैं।',
      'snan':
          'शाही स्नान की मुख्य तिथियों पर अखाड़ों द्वारा रामकुंड और त्र्यंबकेश्वर में पवित्र डुबकी लगाई जाती है।',
      'shahi snan':
          'शाही स्नान की मुख्य तिथियों पर अखाड़ों द्वारा रामकुंड और त्र्यंबकेश्वर में पवित्र डुबकी लगाई जाती है।',
      'आपातकाल':
          'आपात स्थिति में कृपया 100 / 112 (पुलिस), 108 (एम्बुलेंस) या कुंभ हेल्पलाइन 1924 पर कॉल करें।',
      'emergency':
          'आपात स्थिति में कृपया 100 / 112 (पुलिस), 108 (एम्बुलेंस) या कुंभ हेल्पलाइन 1924 पर कॉल करें।',
      'हेल्पलाइन':
          'आधिकारिक 24x7 कुंभ मेला नियंत्रण कक्ष हेल्पलाइन 1924 है। पुलिस 100/112 और एम्बुलेंस 108 है।',
      'helpline':
          'आधिकारिक 24x7 कुंभ मेला नियंत्रण कक्ष हेल्पलाइन 1924 है। पुलिस 100/112 और एम्बुलेंस 108 है।',
      '1924':
          '1924 आधिकारिक 24 घंटे की कुंभ मेला नियंत्रण कक्ष और सहायता हेल्पलाइन है।',
      'खोया पाया':
          'अपनों या सामान के खोने पर निकटतम खोया-पाया केंद्र जाएं या ऐप में खोया-पाया रिपोर्ट दर्ज करें।',
      'खोया-पाया':
          'अपनों या सामान के खोने पर निकटतम खोया-पाया केंद्र जाएं या ऐप में खोया-पाया रिपोर्ट दर्ज करें।',
      'lost':
          'अपनों या सामान के खोने पर निकटतम खोया-पाया केंद्र जाएं या ऐप में खोया-पाया रिपोर्ट दर्ज करें।',
      'lost and found':
          'अपनों या सामान के खोने पर निकटतम खोया-पाया केंद्र जाएं या ऐप में खोया-पाया रिपोर्ट दर्ज करें।',
      'पार्किंग':
          'साधुग्राम आउटर पार्किंग P1 और तपोवन पार्किंग P2 मुख्य अधिकृत वाहन पार्किंग स्थल हैं।',
      'parking':
          'साधुग्राम आउटर पार्किंग P1 और तपोवन पार्किंग P2 मुख्य अधिकृत वाहन पार्किंग स्थल हैं।',
      'अस्पताल':
          'नासिक जिला सिविल अस्पताल और सभी प्रमुख घाटों पर 24 घंटे प्राथमिक चिकित्सा केंद्र उपलब्ध हैं।',
      'hospital':
          'नासिक जिला सिविल अस्पताल और सभी प्रमुख घाटों पर 24 घंटे प्राथमिक चिकित्सा केंद्र उपलब्ध हैं।',
      'तपोवन':
          'तपोवन गोदावरी तट पर स्थित एक पावन क्षेत्र है जहाँ लक्ष्मण जी ने तपस्या की थी।',
      'tapovan':
          'तपोवन गोदावरी तट पर स्थित एक पावन क्षेत्र है जहाँ लक्ष्मण जी ने तपस्या की थी।',
      'पंचवटी':
          'पंचवटी नासिक में गोदावरी तट का पावन स्थल है जहाँ भगवान श्री राम, सीता माता और लक्ष्मण जी ने वनवास बिताया था।',
      'panchavati':
          'पंचवटी नासिक में गोदावरी तट का पावन स्थल है जहाँ भगवान श्री राम, सीता माता और लक्ष्मण जी ने वनवास बिताया था।',
      'कालाराम':
          'कालाराम मंदिर पंचवटी नासिक में स्थित काले पत्थर से बना भगवान श्री राम का ऐतिहासिक व प्रसिद्ध मंदिर है।',
      'kalaram':
          'कालाराम मंदिर पंचवटी नासिक में स्थित काले पत्थर से बना भगवान श्री राम का ऐतिहासिक व प्रसिद्ध मंदिर है।',
    },
  };

  double _lastConfidence = 0.85;

  Future<bool> initialize() async {
    try {
      _speechInitialized = await _speechToText.initialize(
        onError: (error) {
          debugPrint('[VoiceAssistantService] Speech init/runtime error: ${error.errorMsg}');
          if (_listenCompleter != null && !_listenCompleter!.isCompleted) {
            _listenCompleter!.completeError(Exception(error.errorMsg));
          }
        },
        onStatus: (status) {
          debugPrint('[VoiceAssistantService] Speech status: $status');
          if ((status == 'done' || status == 'notListening') &&
              _listenCompleter != null &&
              !_listenCompleter!.isCompleted) {
            _listenCompleter!.complete(_lastRecognizedWords);
          }
        },
      );
      debugPrint(
          '[VoiceAssistantService] Speech initialized: $_speechInitialized, hasPermission: ${_speechToText.hasPermission}');
      return _speechInitialized;
    } catch (e) {
      debugPrint('[VoiceAssistantService] Initialization error: $e');
      _speechInitialized = false;
      return false;
    }
  }

  bool get isSpeechInitialized => _speechInitialized;
  Future<bool> get hasPermission async => await _speechToText.hasPermission;
  bool get isListening => _speechToText.isListening;

  Future<List<LocaleName>> getAvailableLocales() async {
    try {
      return await _speechToText.locales();
    } catch (e) {
      debugPrint('[VoiceAssistantService] Failed to query locales: $e');
      return [];
    }
  }

  /// Resolves the best available device speech recognition locale
  Future<String> resolveLocale(String preferredLanguage) async {
    final lang = preferredLanguage.toLowerCase();
    String targetLocaleId;
    if (lang.contains('marathi') || lang == 'mr') {
      targetLocaleId = 'mr_IN';
    } else if (lang.contains('hindi') || lang == 'hi') {
      targetLocaleId = 'hi_IN';
    } else {
      targetLocaleId = 'en_US';
    }

    try {
      final available = await _speechToText.locales();
      if (available.isEmpty) return targetLocaleId;

      // Look for exact match (e.g. mr_IN or mr-IN)
      for (final l in available) {
        if (l.localeId.toLowerCase().replaceAll('-', '_') == targetLocaleId.toLowerCase()) {
          return l.localeId;
        }
      }

      // Look for language prefix match (e.g. mr_*)
      final prefix = targetLocaleId.split('_').first.toLowerCase();
      for (final l in available) {
        if (l.localeId.toLowerCase().startsWith(prefix)) {
          return l.localeId;
        }
      }

      // If Marathi is not installed, fall back to Hindi if available
      if (prefix == 'mr') {
        for (final l in available) {
          if (l.localeId.toLowerCase().startsWith('hi')) {
            return l.localeId;
          }
        }
      }

      return targetLocaleId;
    } catch (_) {
      return targetLocaleId;
    }
  }

  Future<Map<String, dynamic>> startListening({
    String localeId = 'en_US',
    void Function(String words, double confidence)? onInterimResult,
  }) async {
    if (!_speechInitialized) {
      final ok = await initialize();
      if (!ok) {
        final hasPerm = await _speechToText.hasPermission;
        if (!hasPerm) {
          throw Exception('error_permission');
        }
        throw Exception('Speech recognition unavailable on this device');
      }
    }

    // Clean up any stale completer before starting a new listening session
    if (_listenCompleter != null && !_listenCompleter!.isCompleted) {
      _listenCompleter!.complete('');
    }

    _lastRecognizedWords = '';
    _lastConfidence = 0.85;
    _listenCompleter = Completer<String>();

    try {
      await _speechToText.listen(
        onResult: (SpeechRecognitionResult result) {
          _onSpeechResult(result);
          if (onInterimResult != null) {
            onInterimResult(result.recognizedWords, result.confidence);
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: localeId,
          listenFor: const Duration(seconds: 10),
          pauseFor: const Duration(seconds: 3),
          partialResults: true,
          cancelOnError: true,
        ),
      );

      final transcription = await _listenCompleter!.future.timeout(
        const Duration(seconds: 12),
        onTimeout: () => _lastRecognizedWords,
      );
      final language = LanguageDetector.detectLanguage(transcription);

      return {
        'text': transcription,
        'language': language,
        'confidence': _lastConfidence,
      };
    } catch (e) {
      debugPrint('[VoiceAssistantService] startListening error: $e');
      if (_listenCompleter != null && !_listenCompleter!.isCompleted) {
        _listenCompleter!.complete('');
      }
      rethrow;
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    _lastRecognizedWords = result.recognizedWords;
    if (result.hasConfidenceRating && result.confidence > 0) {
      _lastConfidence = result.confidence;
    }
    if (result.finalResult) {
      debugPrint('[VoiceAssistantService] Final result: $_lastRecognizedWords (confidence: $_lastConfidence)');
      if (_listenCompleter != null && !_listenCompleter!.isCompleted) {
        _listenCompleter!.complete(_lastRecognizedWords);
      }
    }
  }

  Future<void> stopListening() async {
    try {
      await _speechToText.stop();
      if (_listenCompleter != null && !_listenCompleter!.isCompleted) {
        _listenCompleter!.complete(_lastRecognizedWords);
      }
    } catch (e) {
      debugPrint('[VoiceAssistantService] stopListening error: $e');
    }
  }

  Future<void> cancelListening() async {
    try {
      await _speechToText.cancel();
      if (_listenCompleter != null && !_listenCompleter!.isCompleted) {
        _listenCompleter!.complete('');
      }
    } catch (e) {
      debugPrint('[VoiceAssistantService] cancelListening error: $e');
    }
  }

  Future<Map<String, dynamic>> processQuery(
    String query,
    String fallbackLanguage,
  ) async {
    try {
      final detectedLanguage = LanguageDetector.detectLanguage(query);

      if (ContentFilter.shouldBlock(query)) {
        return createResponse(
          ContentFilter.getSafeResponse(detectedLanguage),
          detectedLanguage,
          0.0,
          source: 'content_filter_blocked',
          isLocal: true,
        );
      }

      if (!ContentFilter.isKumbhRelated(query)) {
        return createResponse(
          ContentFilter.getGeneralResponse(detectedLanguage),
          detectedLanguage,
          0.0,
          source: 'unrelated_guidance',
          isLocal: true,
        );
      }

      // Try AI backend query first with bounded timeout
      if (_dioClient != null) {
        try {
          final res = await _dioClient!.postAIQuery(query).timeout(
            const Duration(seconds: 6),
          );
          if (res.statusCode == 200 &&
              res.data != null &&
              res.data['success'] == true) {
            final String aiText = res.data['answer'] ?? '';
            final isLocalBackend = res.data['isLocalKnowledge'] == true;
            if (aiText.isNotEmpty) {
              return createResponse(
                aiText,
                detectedLanguage,
                0.95,
                source: isLocalBackend ? 'local_knowledge' : 'online_ai',
                isLocal: isLocalBackend,
              );
            }
          }
        } catch (e) {
          debugPrint(
              '[VoiceAssistantService] AI Backend query failed, using local knowledge fallback: $e');
        }
      }

      // Local Deterministic Knowledge Base fallback
      final langKey = detectedLanguage.toLowerCase();
      final processedQuery = query.toLowerCase();
      final langData = _knowledgeBase[langKey] ?? _knowledgeBase['english']!;

      String response = findBestResponse(processedQuery, langData);

      if (response.isEmpty) {
        if (langKey == 'marathi') {
          response =
              "मला या प्रश्नाची अधिकृत माहिती सापडली नाही. कृपया अधिकृत कुंभ नियंत्रण कक्ष हेल्पलाइन १९२४ वर संपर्क साधा.";
        } else if (langKey == 'hindi') {
          response =
              "मुझे इस प्रश्न की आधिकारिक जानकारी नहीं मिली। कृपया आधिकारिक कुंभ नियंत्रण कक्ष हेल्पलाइन १९२४ पर संपर्क करें।";
        } else {
          response =
              "I do not have verified official information for this query. Please contact the 24x7 Kumbh Helpline at 1924.";
        }
      }

      response = ContentFilter.moderateResponse(response, query, detectedLanguage);

      return createResponse(
        response,
        detectedLanguage,
        0.9,
        source: 'local_knowledge',
        isLocal: true,
      );
    } catch (_) {
      final fallbackKey = fallbackLanguage.toLowerCase();
      String safeMsg = ContentFilter.getGeneralResponse();
      if (fallbackKey == 'marathi') {
        safeMsg = "अधिकृत कुंभ माहितीसाठी कृपया हेल्पलाइन १९२४ वर संपर्क साधा.";
      } else if (fallbackKey == 'hindi') {
        safeMsg = "आधिकारिक कुंभ जानकारी के लिए कृपया हेल्पलाइन १९२४ पर संपर्क करें।";
      }
      return createResponse(
        safeMsg,
        fallbackLanguage,
        0.8,
        source: 'local_knowledge',
        isLocal: true,
      );
    }
  }

  Map<String, dynamic> createResponse(
    String text,
    String language,
    double confidence, {
    String source = 'local_knowledge',
    bool isLocal = true,
  }) {
    return {
      'text': text,
      'language': language,
      'confidence': confidence,
      'source': source,
      'isLocal': isLocal,
    };
  }

  String findBestResponse(
    String query,
    Map<String, String> knowledgeBase,
  ) {
    final cleanQuery = query.toLowerCase().trim();
    final queryTokens =
        cleanQuery.split(RegExp(r'[\s,\.!?]+')).where((t) => t.isNotEmpty).toSet();

    // 1. Exact phrase or substring match
    for (final entry in knowledgeBase.entries) {
      final key = entry.key.toLowerCase();
      if (cleanQuery.contains(key)) {
        return entry.value;
      }
    }

    // 2. Token match on key phrases
    for (final entry in knowledgeBase.entries) {
      final keyWords = entry.key.toLowerCase().split(RegExp(r'\s+'));
      int matches = 0;
      for (final kw in keyWords) {
        if (queryTokens.contains(kw) || cleanQuery.contains(kw)) {
          matches++;
        }
      }
      if (matches > 0 && matches >= (keyWords.length / 2).ceil()) {
        return entry.value;
      }
    }
    return '';
  }

  Future<bool> speak(String text, String language) async {
    if (_disposed) return false;
    final int previousGen = _speechGeneration;
    final int generation = ++_speechGeneration;
    if (kDebugMode) {
      debugPrint(
        '[TTS-DIAG] speak requested id=$generation prev=$previousGen lang=$language len=${text.length}',
      );
    }

    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('[VoiceAssistantService] TTS pre-stop error: $e');
    }

    final completer = Completer<bool>();
    _ttsQueue = _ttsQueue.catchError((_) {}).then((_) async {
      try {
        if (_disposed || generation != _speechGeneration) {
          if (kDebugMode) {
            debugPrint('[TTS-DIAG] speak cancelled before start id=$generation current=$_speechGeneration');
          }
          if (!completer.isCompleted) completer.complete(false);
          return;
        }

        await _ensureTtsInitialized();

        String activeLang = 'en-US';
        final lang = language.toLowerCase();
        if (lang == 'marathi') {
          final res = await _tts.setLanguage('mr-IN');
          activeLang = 'mr-IN';
          if (res != 1 && res != '1') {
            await _tts.setLanguage('hi-IN');
            activeLang = 'hi-IN';
          }
        } else if (lang == 'hindi') {
          final res = await _tts.setLanguage('hi-IN');
          activeLang = 'hi-IN';
          if (res != 1 && res != '1') {
            await _tts.setLanguage('en-US');
            activeLang = 'en-US';
          }
        } else {
          final res = await _tts.setLanguage('en-US');
          activeLang = 'en-US';
          if (res != 1 && res != '1') {
            await _tts.setLanguage('en-IN');
            activeLang = 'en-IN';
          }
        }

        const double targetRate = 0.5;
        await _tts.setSpeechRate(targetRate);
        await _tts.setVolume(1.0);
        await _tts.setPitch(1.0);
        if (!kIsWeb) {
          await _tts.awaitSpeakCompletion(true);
        }

        if (_disposed || generation != _speechGeneration) {
          if (kDebugMode) {
            debugPrint('[TTS-DIAG] speak cancelled after config id=$generation current=$_speechGeneration');
          }
          if (!completer.isCompleted) completer.complete(false);
          return;
        }

        if (kDebugMode) {
          debugPrint('[TTS-DIAG] invoking _tts.speak id=$generation activeLang=$activeLang rate=$targetRate');
        }
        final result = await _tts.speak(text);
        if (!completer.isCompleted) {
          completer.complete(result == 1 || result == '1');
        }
      } catch (e) {
        debugPrint('[VoiceAssistantService] TTS error: $e');
        if (!completer.isCompleted) {
          completer.complete(false);
        }
      }
    });

    return completer.future;
  }

  Future<void> stopSpeaking() async {
    _speechGeneration++;
    if (kDebugMode) {
      debugPrint('[TTS-DIAG] stopSpeaking gen=$_speechGeneration');
    }
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('[VoiceAssistantService] TTS stop error: $e');
    }
  }

  void dispose() {
    _disposed = true;
    _speechGeneration++;
    try {
      _speechToText.cancel();
      _tts.stop();
    } catch (e) {
      debugPrint('[VoiceAssistantService] Disposal error: $e');
    }
  }
}

class LanguageDetector {
  static const List<String> _marathiKeywords = [
    'आहे', 'नाही', 'कसे', 'कुठे', 'कधी', 'करावे', 'काय', 'नमस्कार',
    'मार्ग', 'पोलीस', 'सुविधा', 'दर्शन', 'वेळ', 'सिंहस्थ', 'गोदावरी',
    'पाहावे', 'सांगा', 'सांगावे', 'मला', 'माहित', 'माहिती', 'पाहिजे', 'करायचे',
    'आहेत', 'असावे', 'स्थान', 'असेल', 'होईल', 'कसा', 'झाले', 'गेले',
    'घ्यावे', 'द्यावे', 'द्या', 'त्र्यंबकेश्वर', 'काळाराम', 'पंचवटी', 'साधुग्राम', 'तपोवन',
    'रामकुंड', 'कुंभमेळा', 'बद्दल', 'तिथी', 'दर्शनाची', 'करायची', 'सांग',
    'kuthe', 'kasa', 'kase', 'kadhi', 'kay', 'sang', 'sanga', 'ahe',
    'nahi', 'kumbhache', 'darshanala', 'ramkundala', 'mahiti', 'mala',
    'dya', 'dyave', 'pahije', 'karyache', 'sangava', 'ramkundchi', 'aamhi',
    'aahe', 'ahet', 'baddal', 'jayche', 'karayche'
  ];

  static const List<String> _hindiKeywords = [
    'है', 'नहीं', 'कैसे', 'कहाँ', 'कब', 'करें', 'क्या', 'नमस्ते',
    'बताएं', 'मुझे', 'चाहिए', 'करना', 'स्थान', 'जानकारी', 'कृपया',
    'बताओ', 'होगा', 'स्थानों', 'की', 'का', 'के', 'को', 'में', 'से',
    'दो', 'दीजिए', 'दीजिये', 'कहा', 'किधर', 'किसे', 'रामकुंड', 'कुंभ मेला',
    'बारे', 'बताइए', 'करूं',
    'kahan', 'kaise', 'kab', 'kya', 'bataiye', 'batao', 'bataye', 'chahiye',
    'hoga', 'hogi', 'hai', 'hain', 'kripya', 'madad', 'mujhe', 'humko',
    'sahayata', 'jankari', 'bata', 'dijiye', 'dijie', 'do', 'ki', 'ka', 'ke',
    'ko', 'mein', 'se', 'baare', 'bare'
  ];

  static String detectLanguage(String text) {
    if (text.trim().isEmpty) return 'English';
    final lower = text.toLowerCase();
    final tokens =
        lower.split(RegExp(r'[\s,\.!?]+')).where((t) => t.isNotEmpty).toSet();

    int marathiScore = 0;
    int hindiScore = 0;

    for (final word in _marathiKeywords) {
      if (word.length <= 3) {
        if (tokens.contains(word)) marathiScore += 3;
      } else {
        if (tokens.contains(word) || lower.contains(word)) marathiScore += 2;
      }
    }

    for (final word in _hindiKeywords) {
      if (word.length <= 3) {
        if (tokens.contains(word)) hindiScore += 3;
      } else {
        if (tokens.contains(word) || lower.contains(word)) hindiScore += 2;
      }
    }

    // Explicit Marathi phonetic/script character
    if (text.contains('ळ') || text.contains('ऱ्')) {
      marathiScore += 5;
    }

    if (marathiScore > hindiScore && marathiScore >= 2) {
      return 'Marathi';
    } else if (hindiScore > marathiScore && hindiScore >= 2) {
      return 'Hindi';
    }

    // Generic Devanagari script without strong keyword tilt defaults to Hindi
    if (RegExp(r'[\u0900-\u097F]').hasMatch(text)) {
      return marathiScore > hindiScore ? 'Marathi' : 'Hindi';
    }

    return 'English';
  }
}
