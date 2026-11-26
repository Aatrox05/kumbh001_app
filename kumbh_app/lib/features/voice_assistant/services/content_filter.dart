/// Content filtering and moderation for AI responses
class ContentFilter {
  static const Set<String> _blockedKeywords = {
    'politics', 'political', 'election', 'vote', 'party',
    'religion debate', 'religious comparison', 'which religion',
    'better than', 'superior', 'inferior',
    'fake news', 'rumor', 'misinformation',
    'modern commentary', 'opinion', 'speculation',
  };

  static const Set<String> _kumbhRelatedKeywords = {
    // English keywords
    'kumbh', 'mela', 'nashik', 'godavari', 'ghat', 'temple',
    'bath', 'snan', 'aarti', 'puja', 'pilgrimage', 'holy',
    'samudra manthan', 'amrita', 'nectar', 'devas', 'asuras',
    'simhastha', 'jupiter', 'leo', 'zodiac',
    'event', 'timing', 'schedule', 'location',
    'safety', 'emergency', 'help', 'lost', 'found',
    'route', 'direction', 'navigation', 'map',
    'history', 'mythology', 'story', 'origin', 'significance',
    'ramkund', 'trimbakeshwar', 'sadhugram', 'tapovan', 'muktidham',
    'panchavati', 'kalaram', 'darshan', 'helpline', 'parking', 'hospital',

    // Transliterated & Romanized Indic keywords (Hindi & Marathi)
    'mandir', 'baddal', 'mahiti', 'jankari', 'dya', 'sanga', 'batao',
    'bataiye', 'bataye', 'kuthe', 'kahan', 'kasa', 'kaise', 'kab', 'kadhi',
    'shahi', 'akhada', 'sadhu', 'kushavart', 'jyotirlinga', 'prasad',
    'police', 'madat', 'madad', 'sahayata', 'aarogya',
    'aarati', 'snana', 'chahiye', 'pahije', 'information',

    // Indic keywords (Marathi & Hindi)
    'कुंभ', 'मेळा', 'मेला', 'कुंभमेळा', 'सिंहस्थ', 'नाशिक', 'नासिक', 'गोदावरी',
    'रामकुंड', 'त्र्यंबकेश्वर', 'घाट', 'मंदिर', 'स्नान', 'शाही', 'पूजा', 'आरती',
    'दर्शन', 'मार्ग', 'पोलीस', 'पुलिस', 'मदत', 'मदद', 'हेल्पलाइन', 'पार्किंग',
    'रुग्णालय', 'दवाखाना', 'अस्पताल', 'तपोवन', 'साधुग्राम', 'आखाडा', 'अखाड़ा',
    'काळाराम', 'कालाराम', 'पंचवटी', 'मुक्तिधाम', 'आणीबाणी', 'आपातकाल',
    'हरवले', 'सापडले', 'खोया', 'पाया', 'बद्दल', 'माहिती', 'द्या', 'सांगा',
    'बारे', 'बताओ', 'बताइए', 'जानकारी', 'तिथी', 'वेळ', 'कुठे', 'कहाँ',
  };

  /// Check if content should be blocked
  static bool shouldBlock(String content) {
    final lowerContent = content.toLowerCase();
    for (final keyword in _blockedKeywords) {
      if (lowerContent.contains(keyword)) {
        return true;
      }
    }
    return false;
  }

  /// Check if content is Kumbh-related
  static bool isKumbhRelated(String content) {
    final lowerContent = content.toLowerCase();
    for (final keyword in _kumbhRelatedKeywords) {
      if (lowerContent.contains(keyword)) {
        return true;
      }
    }
    return false;
  }

  /// Filter and moderate response with language awareness
  static String moderateResponse(String response, String originalQuery, [String language = 'English']) {
    if (shouldBlock(response)) {
      return getSafeResponse(language);
    }

    if (!isKumbhRelated(originalQuery)) {
      return getGeneralResponse(language);
    }

    return response;
  }

  /// Public safe fallback response
  static String getSafeResponse([String language = 'English']) {
    final lang = language.toLowerCase();
    if (lang == 'marathi') {
      return 'मी फक्त सिंहस्थ कुंभमेळ्याशी संबंधित धार्मिक स्थळे, स्नान तिथी, सुरक्षा आणि तीर्थक्षेत्राविषयी माहिती देऊ शकतो. कृपया या विषयांवर प्रश्न विचारा.';
    } else if (lang == 'hindi') {
      return 'मैं केवल कुंभ मेला, स्नान तिथियों, सुरक्षा और तीर्थयात्रा से संबंधित विषयों की जानकारी दे सकता हूँ। कृपया इनसे संबंधित प्रश्न पूछें।';
    }
    return 'I\'m sorry, I can only provide information about Kumbh Mela events, history, safety guidance, and pilgrimage-related topics. Please ask about these subjects.';
  }

  /// Public general guidance response
  static String getGeneralResponse([String language = 'English']) {
    final lang = language.toLowerCase();
    if (lang == 'marathi') {
      return 'या विषयावर अधिकृत माहिती उपलब्ध नाही. कृपया अधिकृत नियंत्रण कक्ष हेल्पलाइन १९२४ वर संपर्क साधा.';
    } else if (lang == 'hindi') {
      return 'इस विषय पर आधिकारिक जानकारी उपलब्ध नहीं है। कृपया आधिकारिक नियंत्रण कक्ष हेल्पलाइन १९२४ पर संपर्क करें।';
    }
    return 'I don\'t have verified official information for this. Please contact the 24x7 Kumbh Helpline at 1924 or check the app\'s main sections.';
  }
}
