const OpenAI = require('openai');
const db = require('../config/database');

class AIService {
  constructor() {
    this.apiKey = process.env.AI_API_KEY;
    this.openai = this.apiKey ? new OpenAI({ apiKey: this.apiKey }) : null;
  }

  healthCheck() {
    return {
      status: this.openai ? 'configured' : 'missing_credentials',
      provider: 'openai'
    };
  }

  async getContextData(type = 'GENERAL') {
    try {
      let contextStr = "VERIFIED KUMBH MELA INFORMATION:\n\n";

      if (type === 'GENERAL' || type === 'TRIP') {
        const places = await db.query("SELECT * FROM places WHERE is_verified = 1 LIMIT 50");
        contextStr += "PLACES & ATTRACTIONS:\n";
        places.forEach(p => {
          contextStr += `- ${p.name} (${p.category}): ${p.description}. Crowd Level: ${p.crowd_level}\n`;
        });
        
        const announcements = await db.query("SELECT * FROM announcements WHERE status = 'PUBLISHED' LIMIT 20");
        contextStr += "\nOFFICIAL ANNOUNCEMENTS:\n";
        announcements.forEach(a => {
          contextStr += `- ${a.title}: ${a.content}\n`;
        });
      }

      if (type === 'GENERAL' || type === 'EMERGENCY') {
        const emergency = await db.query("SELECT * FROM emergency_facilities WHERE is_verified = 1 LIMIT 30");
        contextStr += "\nEMERGENCY FACILITIES & CONTACTS:\n";
        emergency.forEach(e => {
          contextStr += `- ${e.name} (${e.type}): Phone: ${e.phone}, Address: ${e.address}\n`;
        });
      }

      return contextStr;
    } catch (err) {
      console.error("Error retrieving AI context", err);
      return "Verified information for this request is currently unavailable.";
    }
  }

  detectLanguage(text) {
    if (!text || typeof text !== 'string') return 'english';
    const lower = text.toLowerCase();
    const tokens = new Set(lower.split(/[\s,\.!?]+/).filter(Boolean));
    
    // Check Marathi specific markers (Devanagari and Latin transliteration)
    const marathiMarkers = [
      'आहे', 'नाही', 'कसे', 'कुठे', 'कधी', 'करावे', 'काय', 'नमस्कार',
      'मार्ग', 'पोलीस', 'सुविधा', 'दर्शन', 'वेळ', 'सिंहस्थ', 'गोदावरी',
      'पाहावे', 'सांगा', 'सांगावे', 'मला', 'माहित', 'माहिती', 'पाहिजे', 'करायचे',
      'आहेत', 'असावे', 'स्थान', 'असेल', 'होईल', 'कसा', 'झाले', 'गेले',
      'घ्यावे', 'द्यावे', 'द्या', 'त्र्यंबकेश्वर', 'काळाराम', 'पंचवटी', 'साधुग्राम', 'तपोवन',
      'बद्दल', 'तिथी', 'दर्शनाची', 'करायची',
      'kuthe', 'kasa', 'kase', 'kadhi', 'kay', 'sang', 'sanga', 'ahe',
      'nahi', 'kumbhache', 'darshanala', 'ramkundala', 'mahiti', 'mala',
      'dya', 'dyave', 'pahije', 'karyache', 'sangava', 'ramkundchi', 'aamhi',
      'aahe', 'ahet', 'baddal', 'jayche', 'karayche'
    ];

    // Check Hindi specific markers
    const hindiMarkers = [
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

    let marathiScore = 0;
    let hindiScore = 0;

    for (const marker of marathiMarkers) {
      if (marker.length <= 3) {
        if (tokens.has(marker)) marathiScore += 3;
      } else {
        if (tokens.has(marker) || lower.includes(marker)) marathiScore += 2;
      }
    }

    for (const marker of hindiMarkers) {
      if (marker.length <= 3) {
        if (tokens.has(marker)) hindiScore += 3;
      } else {
        if (tokens.has(marker) || lower.includes(marker)) hindiScore += 2;
      }
    }

    if (text.includes('ळ') || text.includes('ऱ्')) {
      marathiScore += 5;
    }

    if (marathiScore > hindiScore && marathiScore >= 2) {
      return 'marathi';
    } else if (hindiScore > marathiScore && hindiScore >= 2) {
      return 'hindi';
    }

    // Generic Devanagari
    if (/[\u0900-\u097F]/.test(text)) {
      return marathiScore > hindiScore ? 'marathi' : 'hindi';
    }

    return 'english';
  }

  getDeterministicMultilingualAnswer(query, lang) {
    const q = query.toLowerCase();
    
    const kb = {
      marathi: {
        'रामकुंड': 'रामकुंड हे नाशिकच्या पंचवटी भागातील गोदावरी नदीकाठचे अत्यंत पवित्र स्नान घाट आहे, जिथे भाविक आणि साधू-महंत पवित्र शाही स्नान करतात.',
        'ramkund': 'रामकुंड हे नाशिकच्या पंचवटी भागातील गोदावरी नदीकाठचे अत्यंत पवित्र स्नान घाट आहे, जिथे भाविक आणि साधू-महंत पवित्र शाही स्नान करतात.',
        'ram kund': 'रामकुंड हे नाशिकच्या पंचवटी भागातील गोदावरी नदीकाठचे अत्यंत पवित्र स्नान घाट आहे, जिथे भाविक आणि साधू-महंत पवित्र शाही स्नान करतात.',
        'ramkundchi': 'रामकुंड हे नाशिकच्या पंचवटी भागातील गोदावरी नदीकाठचे अत्यंत पवित्र स्नान घाट आहे, जिथे भाविक आणि साधू-महंत पवित्र शाही स्नान करतात.',
        'त्र्यंबकेश्वर': 'त्र्यंबकेश्वर हे १२ ज्योतिर्लिंगांपैकी एक असून नाशिकपासून २८ किमी अंतरावर गोदावरीच्या उगमाजवळ वसलेले आहे.',
        'trimbakeshwar': 'त्र्यंबकेश्वर हे १२ ज्योतिर्लिंगांपैकी एक असून नाशिकपासून २८ किमी अंतरावर गोदावरीच्या उगमाजवळ वसलेले आहे.',
        'शाही स्नान': 'सिंहस्थ कुंभमेळ्यात मुख्य शाही स्नानाच्या तिथींना नाशिकच्या रामकुंड आणि त्र्यंबकेश्वरच्या कुशावर्त घाटावर पवित्र स्नान होते.',
        'snan': 'सिंहस्थ कुंभमेळ्यात मुख्य शाही स्नानाच्या तिथींना नाशिकच्या रामकुंड आणि त्र्यंबकेश्वरच्या कुशावर्त घाटावर पवित्र स्नान होते.',
        'shahi snan': 'सिंहस्थ कुंभमेळ्यात मुख्य शाही स्नानाच्या तिथींना नाशिकच्या रामकुंड आणि त्र्यंबकेश्वरच्या कुशावर्त घाटावर पवित्र स्नान होते.',
        'कुंभ': 'सिंहस्थ कुंभमेळा हा दर १२ वर्षांनी नाशिक-त्र्यंबकेश्वर येथे गोदावरी नदीच्या पवित्र तीरावर भरतो.',
        'kumbh': 'सिंहस्थ कुंभमेळा हा दर १२ वर्षांनी नाशिक-त्र्यंबकेश्वर येथे गोदावरी नदीच्या पवित्र तीरावर भरतो.',
        'आणीबाणी': 'आणीबाणीच्या प्रसंगी किंवा मदतीसाठी कृपया १०८ (रुग्णवाहिका), ११२ / १०० (पोलीस) किंवा कुंभ हेल्पलाइन १९२४ वर संपर्क साधा.',
        'emergency': 'आणीबाणीच्या प्रसंगी कृपया १०८ (रुग्णवाहिका), ११२ / १०० (पोलीस) किंवा कुंभ हेल्पलाइन १९२४ वर संपर्क साधा.',
        'हेल्पलाइन': 'सिंहस्थ कुंभमेळा अधिकृत २४ तास नियंत्रण कक्ष हेल्पलाइन १९२४ आहे.',
        'helpline': 'सिंहस्थ कुंभमेळा अधिकृत २४ तास नियंत्रण कक्ष हेल्पलाइन १९२४ आहे.',
        '1924': 'सिंहस्थ कुंभमेळा अधिकृत २४ तास नियंत्रण कक्ष हेल्पलाइन १९२४ आहे.',
        'पार्किंग': 'वाहनांसाठी साधुग्राम आउटर पार्किंग P1 आणि तपोवन पार्किंग P2 ही मुख्य अधिकृत ठिकाणे आहेत जिथून मोफत शटल बस सेवा उपलब्ध आहे.',
        'parking': 'वाहनांसाठी साधुग्राम आउटर पार्किंग P1 आणि तपोवन पार्किंग P2 ही मुख्य अधिकृत ठिकाणे आहेत जिथून मोफत शटल बस सेवा उपलब्ध आहे.',
        'खोया पाया': 'कुटुंबातील व्यक्ती किंवा वस्तू हरवल्यास जवळच्या पोलीस साहाय्यता केंद्रात जा किंवा ॲपमधील Lost & Found विभागात नोंद करा.',
        'lost': 'कुटुंबातील व्यक्ती किंवा वस्तू हरवल्यास जवळच्या पोलीस साहाय्यता केंद्रात जा किंवा ॲपमधील Lost & Found विभागात नोंद करा.'
      },
      hindi: {
        'रामकुंड': 'रामकुंड नाशिक के पंचवटी क्षेत्र में गोदावरी नदी के तट पर स्थित पवित्र स्नान घाट है, जहाँ मुख्य शाही स्नान होता है।',
        'ramkund': 'रामकुंड नाशिक के पंचवटी क्षेत्र में गोदावरी नदी के तट पर स्थित पवित्र स्नान घाट है, जहाँ मुख्य शाही स्नान होता है।',
        'ram kund': 'रामकुंड नाशिक के पंचवटी क्षेत्र में गोदावरी नदी के तट पर स्थित पवित्र स्नान घाट है, जहाँ मुख्य शाही स्नान होता है।',
        'त्र्यंबकेश्वर': 'त्र्यंबकेश्वर भगवान शिव के १२ ज्योतिर्लिंगों में से एक है, जो नाशिक से २८ किमी दूर गोदावरी के उद्गम पर स्थित है।',
        'trimbakeshwar': 'त्र्यंबकेश्वर भगवान शिव के १२ ज्योतिर्लिंगों में से एक है, जो नाशिक से २८ किमी दूर गोदावरी के उद्गम पर स्थित है।',
        'शाही स्नान': 'शाही स्नान की मुख्य तिथियों पर अखाड़ों द्वारा रामकुंड और त्र्यंबकेश्वर में पवित्र डुबकी लगाई जाती है।',
        'snan': 'शाही स्नान की मुख्य तिथियों पर अखाड़ों द्वारा रामकुंड और त्र्यंबकेश्वर में पवित्र डुबकी लगाई जाती है।',
        'shahi snan': 'शाही स्नान की मुख्य तिथियों पर अखाड़ों द्वारा रामकुंड और त्र्यंबकेश्वर में पवित्र डुबकी लगाई जाती है।',
        'कुंभ': 'सिंहस्थ कुंभ मेला नासिक में गोदावरी नदी के पावन तट पर हर 12 वर्षों में आयोजित होता है।',
        'kumbh': 'सिंहस्थ कुंभ मेला नासिक में गोदावरी नदी के पावन तट पर हर 12 वर्षों में आयोजित होता है।',
        'आपातकाल': 'आपात स्थिति में कृपया १०० / ११२ (पुलिस), १०८ (एम्बुलेंस) या कुंभ हेल्पलाइन १९२४ पर कॉल करें।',
        'emergency': 'आपात स्थिति में कृपया १०० / ११२ (पुलिस), १०८ (एम्बुलेंस) या कुंभ हेल्पलाइन १९२४ पर कॉल करें।',
        'हेल्पलाइन': 'आधिकारिक २४x७ कुंभ मेला नियंत्रण कक्ष हेल्पलाइन १९२४ है।',
        'helpline': 'आधिकारिक २४x७ कुंभ मेला नियंत्रण कक्ष हेल्पलाइन १९२४ है।',
        '1924': 'आधिकारिक २४x७ कुंभ मेला नियंत्रण कक्ष हेल्पलाइन १९२४ है।',
        'पार्किंग': 'साधुग्राम आउटर पार्किंग P1 और तपोवन पार्किंग P2 मुख्य अधिकृत वाहन पार्किंग स्थल हैं।',
        'parking': 'साधुग्राम आउटर पार्किंग P1 और तपोवन पार्किंग P2 मुख्य अधिकृत वाहन पार्किंग स्थल हैं।',
        'खोया पाया': 'अपनों या सामान के खोने पर निकटतम पुलिस सहायता केंद्र जाएं या ऐप में खोया-पाया रिपोर्ट दर्ज करें।',
        'lost': 'अपनों या सामान के खोने पर निकटतम पुलिस सहायता केंद्र जाएं या ऐप में खोया-पाया रिपोर्ट दर्ज करें।'
      },
      english: {
        'ramkund': 'Ramkund is the holy bathing ghat in Panchavati, Nashik on the banks of River Godavari where sacred Snan takes place.',
        'trimbakeshwar': 'Trimbakeshwar is one of the 12 sacred Jyotirlingas, located 28 km from Nashik at the source of Godavari River.',
        'snan': 'The holy Shahi Snan (royal bath) dates are observed at Ramkund for Vaishnav akharas and Trimbakeshwar for Shaiv akharas.',
        'emergency': 'In case of emergency, dial 112 / 100 (Police), 108 (Ambulance), or Kumbh Helpline 1924.',
        'helpline': 'The official 24x7 Kumbh Mela Control Room Helpline is 1924.',
        'parking': 'Major authorized parking hubs include Sadhugram Outer Parking P1 and Tapovan Parking P2 with free shuttle buses.',
        'lost': 'For lost family members or items, visit the nearest Help Center or use the Lost & Found section in the app.'
      }
    };

    const targetKb = kb[lang] || kb['english'];
    for (const [key, val] of Object.entries(targetKb)) {
      if (q.includes(key.toLowerCase())) {
        return val;
      }
    }

    if (lang === 'marathi') {
      return 'सिंहस्थ कुंभमेळा नाशिक मार्गदर्शिकेत आपले स्वागत आहे. अधिकृत माहिती व सहकार्यासाठी २४x७ नियंत्रण कक्ष हेल्पलाइन १९२४ वर संपर्क साधा.';
    } else if (lang === 'hindi') {
      return 'सिंहस्थ कुंभ मेला नाशिक गाइड में आपका स्वागत है। आधिकारिक जानकारी एवं सहायता के लिए २४x७ नियंत्रण कक्ष हेल्पलाइन १९२४ पर संपर्क करें।';
    }
    return 'Welcome to the Simhastha Nashik Kumbh Guide. For verified official guidance, contact the 24x7 Kumbh Control Helpline at 1924.';
  }

  async ask(query, requestId = null) {
    const lang = this.detectLanguage(query);

    if (!this.openai) {
      const answer = this.getDeterministicMultilingualAnswer(query, lang);
      return {
        success: true,
        answer,
        language: lang,
        source: 'local_knowledge',
        isLocalKnowledge: true,
        sources: ["Verified Kumbh Database"],
        data: {}
      };
    }

    try {
      const context = await this.getContextData('GENERAL');
      const systemPrompt = `You are the official Nashik Kumbh Mela AI Assistant.
CRITICAL LANGUAGE REQUIREMENT: You MUST respond in the EXACT language used by the pilgrim:
- If user asks in Marathi, answer in authentic, polite Marathi (Devanagari script).
- If user asks in Hindi, answer in authentic, polite Hindi (Devanagari script).
- If user asks in English, answer in clear English.
Base your answers ONLY on the provided VERIFIED KUMBH MELA INFORMATION below.
If the requested information is not in the context, politely state that verified information for this specific request is unavailable and refer to Helpline 1924.
Do not invent or hallucinate data.

${context}`;

      const response = await this.openai.chat.completions.create({
        model: "gpt-3.5-turbo",
        messages: [
          { role: "system", content: systemPrompt },
          { role: "user", content: query }
        ],
        temperature: 0.2
      });

      return {
        success: true,
        answer: response.choices[0].message.content,
        language: lang,
        source: 'openai',
        isLocalKnowledge: false,
        sources: ["Verified Kumbh Database", "OpenAI"],
        data: {}
      };
    } catch (err) {
      console.error("OpenAI API Error:", err.message);
      const answer = this.getDeterministicMultilingualAnswer(query, lang);
      return {
        success: true,
        answer,
        language: lang,
        source: 'local_knowledge_fallback',
        isLocalKnowledge: true,
        fallbackReason: err.message,
        sources: ["Verified Kumbh Database"],
        data: {}
      };
    }
  }

  async planTrip(details) {
    // Try AI-powered generation first if OpenAI API key is present
    if (this.openai) {
      try {
        const context = await this.getContextData('TRIP');
        
        const systemPrompt = `You are the Senior Nashik Kumbh Mela 2027 Pilgrimage Architect and Travel Planner.
CRITICAL MANDATES FOR ITINERARY GENERATION:
1. UNDERSTAND BEFORE GENERATING:
   - Starting Location: User is departing from the specified origin to Nashik. Explain the journey (e.g. from Mumbai via Kasara/NH 160 or Central Railway to Nashik Road station NK; from Pune via NH 60/MSRTC buses to CBS; from other states via train/air to Ozar Airport ISK).
   - Exact Duration: The user has chosen an exact duration between 1 and 30 days. You MUST output EXACTLY the requested number of days (Day 1 through Day N) without truncating or repeating filler.
   - Total Group Budget: Treat the supplied budget as the TOTAL group budget for all travelers combined. Calculate estimated expenses for Intercity Travel, Local Transit, Accommodation, Food, and Sightseeing/Pooja. State the category-wise breakdown, estimated total cost, per-person cost, and whether the plan is within budget (surplus) or has a budget shortfall with practical alternatives (e.g. Dharamshala/Ashram stay, free Kumbh shuttles).
   - Group & Transport: Respect traveler count and transport mode (Train, Bus, Car, Flight).
   - Accessibility & Preferences: Note considerations for senior citizens, wheelchairs, and family pace where specified.

2. GEOGRAPHICAL CLUSTERING & ROUTING:
   - Group nearby sites into clusters to avoid exhausting backtracking:
     * Cluster A (Panchavati & Godavari): Ramkund holy bathing ghat, Kalaram Temple, Sita Gufa, Kapileshwar, Naroshankar, Sundar Narayan, local Nashik Misal & jalebi.
     * Cluster B (Trimbakeshwar & Jyotirlinga, ~28km west): Trimbakeshwar Jyotirlinga, Kushavart Tirtha (Godavari emergence reservoir), Sant Nivruttinath temple, Gangadwar.
     * Cluster C (Tapovan & Hermitage): Tapovan sacred groves, Laxman Rekha, Dadasaheb Phalke Smarak, Pandavleni ancient rock-cut caves.
     * Cluster D (Someshwar & Riverfront): Someshwar Mahadev Temple, Dudhsagar Waterfalls, Gangapur dam reservoir, Navsha Ganpati.
     * Cluster E (Congregation & Akhadas): Sadhugram tent city, Akhada camps (Juna, Niranjani, Mahanirvani), Shahi Snan routes, community Annachhatra.
     * Cluster F (Extended Excursions for longer stays): Anjaneri Hill (Hanuman Janmasthan), Brahmagiri mountain, Saptashrungi Devi Shaktipeeth (Vani, ~60km), Gondeshwar 11th-century temple (Sinnar), Ramshej Fort, Muktidham marble temple.
   - For trips > 3 days, balance visits with rest, evening aarti, satsang, and cultural exploration.

3. RELIABLE KNOWLEDGE & REAL EMERGENCY CONTACTS:
   - Distinguish verified official sacred places from estimated costs.
   - Official Emergency contacts: Police: 112, Ambulance: 108, Fire Brigade: 101, Women Helpline: 1091, Control Room: 112.

${context}`;

        const userPrompt = `Generate a realistic, comprehensive, and budget-evaluated pilgrimage itinerary with the following details:
${JSON.stringify(details, null, 2)}`;

        const response = await this.openai.chat.completions.create({
          model: "gpt-3.5-turbo",
          messages: [
            { role: "system", content: systemPrompt },
            { role: "user", content: userPrompt }
          ],
          temperature: 0.2
        });

        return {
          success: true,
          answer: response.choices[0].message.content,
          sources: ["Verified Kumbh Database", "OpenAI"],
          data: { planDetails: details }
        };
      } catch (err) {
        console.error("OpenAI API Error:", err.message);
        // Fall through to deterministic fallback
      }
    }

    // Deterministic fallback: generate a rich, structured, budget-reasoned itinerary
    return this._generateDeterministicItinerary(details);
  }

  async _generateDeterministicItinerary(details) {
    try {
      // Fetch verified places and announcements from database
      const places = await db.query("SELECT * FROM places WHERE is_verified = 1 ORDER BY category, name LIMIT 50").catch(() => []);
      const announcements = await db.query("SELECT * FROM announcements WHERE status = 'PUBLISHED' ORDER BY published_at DESC LIMIT 5").catch(() => []);

      const origin = details.origin || 'Your City';
      const destination = details.destination || 'Nashik';
      const numDays = Math.min(30, Math.max(1, parseInt(details.duration_days || details.days || this._calculateDays(details.startDate, details.endDate) || 3, 10)));
      const travelers = Math.max(1, parseInt(details.travelers || (details.traveller_type === 'Solo' ? 1 : details.traveller_type === 'Family' ? 4 : (details.traveller_type === 'Group' ? 8 : 1)), 10));
      const transport = details.transport || details.transportation || 'Train';
      let budgetTier = 'Medium';
      if (typeof details.budget === 'string') {
        budgetTier = details.budget;
      } else if (details.budget && details.budget.amount) {
        budgetTier = `₹${details.budget.amount}`;
      }
      const accessibility = details.accessibility || details.accessibilityNeeds || '';
      const interests = details.interests || ['Spiritual Sites', 'Temples', 'Ghats'];

      // Parse or infer numeric budget
      let totalBudget = 0;
      if (details.budget && typeof details.budget === 'object' && details.budget.amount) {
        totalBudget = parseInt(details.budget.amount, 10);
      } else if (details.budgetAmount && !isNaN(parseInt(details.budgetAmount, 10))) {
        totalBudget = parseInt(details.budgetAmount, 10);
      } else {
        const match = (details.budget || '').match(/\d[\d,.]*/);
        if (match) {
          totalBudget = parseInt(match[0].replace(/,/g, ''), 10);
        } else {
          // Infer standard benchmark based on tier & travelers & days
          const perPersonPerDay = budgetTier.toLowerCase().includes('low') || budgetTier.toLowerCase().includes('economy')
            ? 1200
            : budgetTier.toLowerCase().includes('high') || budgetTier.toLowerCase().includes('comfort')
              ? 4500
              : 2500;
          totalBudget = perPersonPerDay * travelers * numDays;
        }
      }

      // Calculate estimated cost breakdown
      // 1. Intercity Travel (Round trip per group)
      let intercityPerPerson = 600;
      let intercityRouteNote = `Central Railway to Nashik Road Station (NK). Local shuttle buses connect directly to Panchavati/CBS (~10 km).`;
      const originLower = origin.toLowerCase();
      if (originLower.includes('mumbai') || originLower.includes('thane')) {
        intercityPerPerson = transport === 'Car' ? 800 : (transport === 'Bus' ? 450 : 250);
        intercityRouteNote = `NH 160 via Kasara Ghat (~165 km, 3.5-4 hrs) or direct Central Railway trains from CSMT/Dadar/Thane to Nashik Road.`;
      } else if (originLower.includes('pune')) {
        intercityPerPerson = transport === 'Car' ? 950 : (transport === 'Bus' ? 500 : 350);
        intercityRouteNote = `NH 60 via Sangamner / Alephata (~210 km, 4.5-5 hrs) or frequent MSRTC Shivshahi/Ashtavinayak buses to Thakkar Bazaar / CBS.`;
      } else if (originLower.includes('delhi') || originLower.includes('north')) {
        intercityPerPerson = transport === 'Flight' ? 6500 : 1200;
        intercityRouteNote = `Superfast train via Central/Western railway corridor to Nashik Road or flight to Nashik Ozar Airport (ISK).`;
      } else if (transport === 'Flight') {
        intercityPerPerson = 5500;
        intercityRouteNote = `Flight into Nashik Ozar Airport (ISK, ~24 km northeast) or Chhatrapati Shivaji Maharaj International Airport (BOM) + connecting train/cab.`;
      } else if (transport === 'Car') {
        intercityPerPerson = Math.max(500, Math.round(3500 / travelers));
        intercityRouteNote = `Highway drive entering Nashik. Note: Outer parking P1 (Sadhugram) and P2 (Tapovan) are designated for private vehicles during peak festival days.`;
      }

      const estimatedIntercity = transport === 'Car' ? Math.max(3000, intercityPerPerson * travelers) : intercityPerPerson * travelers;

      // 2. Local Transit in Nashik
      const localTransitPerPersonPerDay = 150; // free/subsidized Kumbh shuttles + e-rickshaws
      const estimatedLocalTransit = localTransitPerPersonPerDay * travelers * numDays;

      // 3. Accommodation (rooms = ceil(travelers / 2))
      const roomsNeeded = Math.ceil(travelers / 2);
      let roomCostPerNight = 1600;
      let lodgingType = 'Standard Guest House / 2-Star Hotel';
      if (budgetTier.toLowerCase().includes('low') || totalBudget < 5000 * numDays) {
        roomCostPerNight = 500;
        lodgingType = 'Dharamshala / Pilgrim Ashram Dormitory';
      } else if (budgetTier.toLowerCase().includes('high') || budgetTier.toLowerCase().includes('comfort')) {
        roomCostPerNight = 3800;
        lodgingType = 'Premium AC Hotel / Cottage Resort';
      }
      const nights = Math.max(1, numDays - 1);
      const estimatedAccommodation = roomCostPerNight * roomsNeeded * nights;

      // 4. Food & Dining
      let foodPerPersonPerDay = 350;
      if (budgetTier.toLowerCase().includes('low')) foodPerPersonPerDay = 180;
      else if (budgetTier.toLowerCase().includes('high')) foodPerPersonPerDay = 750;
      const estimatedFood = foodPerPersonPerDay * travelers * numDays;

      // 5. Sightseeing, Pooja Samagri & Miscellaneous
      const miscPerPersonPerDay = 120;
      const estimatedMisc = miscPerPersonPerDay * travelers * numDays;

      const totalEstimatedCost = estimatedIntercity + estimatedLocalTransit + estimatedAccommodation + estimatedFood + estimatedMisc;
      const perPersonEstimated = Math.round(totalEstimatedCost / travelers);
      const budgetDifference = totalBudget - totalEstimatedCost;
      const isWithinBudget = budgetDifference >= 0;

      // Comprehensive 30-Day Cluster Master Plan
      const masterDays = [
        {
          theme: 'Arrival & Sacred Panchavati Core',
          morning: [
            `Arrive in Nashik via ${transport} at Nashik Road Station / Bus Terminal. Check into ${lodgingType}.`,
            `Ramkund Holy Bath: Take the sacred snan at Ramkund on the Godavari River, the spiritual heart of Kumbh Mela.`,
            `Kalaram Sansthan: Darshan of Lord Ram, Sita, and Lakshmana at the historic 1782 black-stone temple in Panchavati.`
          ],
          afternoon: [
            `Sita Gufa: Explore the sacred cave where Goddess Sita took shelter, and witness the revered Five Banyan Trees (Panch-vati).`,
            `Traditional Dining: Savor authentic Nashik delicacy — hot Sayantara Sabudana Vada and Budha Halwai fresh Jalebis in the old bazaar.`,
            `Rest & acclimatization at accommodation to avoid peak afternoon crowds.`
          ],
          evening: [
            `Kapileshwar & Naroshankar: Visit the ancient Kapileshwar Shiva temple and witness the historic Naroshankar bell tower.`,
            `Godavari Sunset Ganga Aarti: Experience the deeply moving evening lamp ceremony along Ramkund ghats with resonant Vedic chanting.`
          ]
        },
        {
          theme: 'Trimbakeshwar Jyotirlinga & Brahmagiri Foothills',
          morning: [
            `Early departure to Trimbakeshwar (~28 km west of Nashik via MSRTC Kumbh special shuttle or private car).`,
            `Trimbakeshwar Jyotirlinga Darshan: Sacred darshan of the three-faced Linga representing Brahma, Vishnu, and Maheshwar.`,
            `Kushavart Tirtha: Holy reservoir where the Dakshin Ganga (Godavari) re-emerges after disappearing into Brahmagiri hill.`
          ],
          afternoon: [
            `Sant Nivruttinath Samadhi Mandir: Visit the serene samadhi shrine of the elder brother and guru of Sant Dnyaneshwar.`,
            `Traditional Mahaprasad lunch at Trimbak Annachhatra or local pure vegetarian bhojnalaya.`,
            `Scenic return journey through the Sahyadri valley back toward Nashik.`
          ],
          evening: [
            `Gangadwar Lower Viewpoint & scenic foothills of Brahmagiri.`,
            `Evening peaceful stroll along Trimbak road bazaars for authentic copper utensils, rudraksha, and spiritual mementos.`
          ]
        },
        {
          theme: 'Tapovan Hermitage & Cultural Heritage',
          morning: [
            `Tapovan Sacred Grove: Walk through the tranquil riverfront hermitage where sage Gautama and Lakshmana practiced severe austerities.`,
            `Laxman Rekha & Kapil Teerth: Revere the sacred boundary marker and holy confluence of the Godavari and Kapila rivers.`
          ],
          afternoon: [
            `Pandavleni Caves: Explore the 2,100-year-old rock-cut Buddhist caves overlooking the city plateau (convenient stone stairs).`,
            `Dadasaheb Phalke Smarak: Stroll through the lush memorial gardens celebrating the father of Indian cinema.`,
            `Lunch featuring authentic Maharashtrian Thali (Bhakri, Pithla, and fresh Solkadhi).`
          ],
          evening: [
            `Muktidham Temple Complex: Visit the luminous white Makrana marble temple replicating the 12 Jyotirlingas with full Bhagavad Gita inscriptions.`,
            `Evening peaceful meditation in Muktidham gardens.`
          ]
        },
        {
          theme: 'Someshwar Riverfront, Dudhsagar & Peshwa Shrines',
          morning: [
            `Someshwar Mahadev Mandir: Visit the peaceful riverside Shiva temple along the upstream Godavari.`,
            `Dudhsagar (Someshwar) Waterfalls: Witness the picturesque cascade surrounded by lush greenery.`
          ],
          afternoon: [
            `Navsha Ganpati Temple: Pay homage to the historic 1774 Peshwa-era Anandvalli Ganpati temple revered for fulfilling devout wishes.`,
            `Balaji Temple (Prati Tirupati) on Gangapur Road for quiet reflection and scenic Godavari riverfront vistas.`,
            `Lunch break featuring fresh fruit juices at Samarth Juice Centre and local delicacies.`
          ],
          evening: [
            `Gangapur Dam backwaters promenade: Enjoy cool river breezes and panoramic sunset views.`,
            `Local handicraft and paithani silk shopping at Nashik old city bazaar.`
          ]
        },
        {
          theme: 'Anjaneri Sacred Hill (Hanuman Janmasthan) & Numismatics',
          morning: [
            `Morning excursion to Anjaneri (~20 km west), universally celebrated as the holy birthplace of Lord Hanuman.`,
            `Anjaneri foothills temple visit and peaceful trail amidst mist-clad Sahyadri peaks.`
          ],
          afternoon: [
            `Coin Museum (IIRNS Anjaneri): Marvel at ancient Indian punch-marked, Gupta, Mughal, and Maratha coins across 2,500 years of history.`,
            `Rural Maharashtrian lunch with fresh pitla-bhakri at an Anjaneri village bhojnalaya.`
          ],
          evening: [
            `Return to city; visit Sundar Narayan temple in Panchavati for twilight deepotsav.`,
            `Pilgrim rest and spiritual reading.`
          ]
        },
        {
          theme: 'Sadhugram Immersion, Akhada Satsang & Seva',
          morning: [
            `Sadhugram Congregation: Visit the expansive tent city of revered Akharas (Juna, Niranjani, Mahanirvani, and Bada Udasin).`,
            `Attend morning spiritual discourse, Vedic chanting, and holy havan ceremonies.`
          ],
          afternoon: [
            `Community Seva: Participate in voluntary distribution of Annachhatra / Langar Mahaprasad to fellow pilgrims.`,
            `Exhibition of sacred Hindu scriptures, vintage Kumbh photographs, and spiritual iconography.`
          ],
          evening: [
            `Shahi Marg Procession Corridor walk: Experience the spiritual fervour and devotional kirtans of visiting saints.`,
            `Night prayer and holy blessings from Akhada sadhus.`
          ]
        },
        {
          theme: 'Saptashrungi Devi Shaktipeeth Excursion (Vani)',
          morning: [
            `Early morning excursion to Saptashrungi Gad (~65 km north of Nashik), one of the sacred 51 Shaktipeeths perched upon seven mountain peaks.`,
            `Funicular ropeway or steps ascent to the 8-foot high self-manifested (Swayambhu) deity with 18 arms.`
          ],
          afternoon: [
            `Devi Darshan, aarti, and offering of sacred saree and coconut prasad.`,
            `Wholesome temple trust Mahaprasad meal in the scenic mountain valley.`
          ],
          evening: [
            `Scenic descent through the Kalwan ghats back to Nashik.`,
            `Rest and recuperation at accommodation.`
          ]
        },
        {
          theme: 'Ancient Hemadpanthi Architecture & Sinnar Excursion',
          morning: [
            `Excursion to Sinnar (~30 km southeast): Visit the magnificent 11th-century Gondeshwar Temple, a stone architectural marvel of the Seuna Yadava dynasty.`,
            `Panchayatana temple layout study with shrines for Shiva, Vishnu, Surya, Parvati, and Ganesha.`
          ],
          afternoon: [
            `Gargoti Mineral Museum: Explore Asia's premier museum of zeolites, rare quartz crystals, and prehistoric dinosaur fossils.`,
            `Sinnar countryside lunch at a verified clean roadside eatery.`
          ],
          evening: [
            `Return via Deolali cantonment; visit Temple Hill and the century-old military church grounds for peaceful evening walks.`
          ]
        },
        {
          theme: 'Brahmagiri Mountain Parikrama & Sacred Springs',
          morning: [
            `Brahmagiri Foothills Circuit: Spiritual circumambulation (Parikrama) path around the holy Brahmagiri hill.`,
            `Gangadwar Spring darshan where Maharishi Gautama prayed for Mother Godavari's descent.`
          ],
          afternoon: [
            `Silent meditation at Gorakhnath cave and hermitage.`,
            `Rest and light refreshments at Trimbak foothills.`
          ],
          evening: [
            `Evening Vedic chanting session at Sant Trimbak Vedic Pathashala.`,
            `Return to hotel / ashram in Nashik.`
          ]
        },
        {
          theme: 'Ramshej Fort Historic Bastion & Nature Trail',
          morning: [
            `Morning visit to Ramshej Fort (~15 km north), the legendary Maratha fort where Chhatrapati Sambhaji Maharaj's forces resisted the Mughal siege for over 5 years.`,
            `Gentle hike with breathtaking views of the Darna and Kadwa river valleys.`
          ],
          afternoon: [
            `Picnic lunch and rest in the cool shaded tree groves at Ramshej foothills.`,
            `Visit nearby rural farm orchards and organic fruit stalls.`
          ],
          evening: [
            `Ramkund riverfront return: Spend a quiet contemplative twilight watching earthen lamps float down the Godavari.`
          ]
        }
      ];

      // Build Output Text
      let itinerary = `🕉️ Your Nashik Kumbh Mela Itinerary\n`;
      itinerary += `━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n`;
      itinerary += `📍 From: ${origin} → ${destination}\n`;
      itinerary += `👥 Travelers: ${travelers} | 🚆 Transport: ${transport} | ⏳ Duration: ${numDays} Days\n`;
      itinerary += `💰 Group Budget: ₹${totalBudget.toLocaleString('en-IN')} (${budgetTier})\n`;
      if (details.startDate) itinerary += `📅 Travel Dates: ${details.startDate} ${details.endDate ? 'to ' + details.endDate : ''}\n`;
      if (accessibility) itinerary += `♿ Accessibility Notes: ${accessibility}\n`;
      itinerary += `\n`;

      // 1. JOURNEY & ROUTE REASONING
      itinerary += `🛣️ 1. Journey & Route Guidance\n`;
      itinerary += `─────────────────────────────\n`;
      itinerary += `• Inbound Travel (${origin} → ${destination}):\n`;
      itinerary += `  ${intercityRouteNote}\n`;
      itinerary += `• Onward Local Transit in Nashik:\n`;
      itinerary += `  Nashik Road Railway Station is located ~10 km southeast of Panchavati. Frequent MSRTC city buses, electric feeder shuttles, and pre-paid auto-rickshaws connect to Ramkund and CBS.\n`;
      itinerary += `• Festival Traffic & Parking Rule:\n`;
      itinerary += `  During peak Simhastha Snan days, private vehicles are held at outer satellite parking lots (P1 Sadhugram, P2 Tapovan) with dedicated free Ring Route shuttle buses into the sacred core.\n\n`;

      // 2. BUDGET EVALUATION & CATEGORY BREAKDOWN
      itinerary += `💵 2. Total Group Budget & Expense Breakdown\n`;
      itinerary += `─────────────────────────────\n`;
      itinerary += `• Selected Total Group Budget : ₹${totalBudget.toLocaleString('en-IN')}\n`;
      itinerary += `• Intercity Travel (${transport})   : ₹${estimatedIntercity.toLocaleString('en-IN')}\n`;
      itinerary += `• Local Transit (Shuttles/Autos): ₹${estimatedLocalTransit.toLocaleString('en-IN')}\n`;
      itinerary += `• Accommodation (${lodgingType}): ₹${estimatedAccommodation.toLocaleString('en-IN')} (${nights} nights, ${roomsNeeded} rooms)\n`;
      itinerary += `• Food & Refreshments (${travelers} pilgrims): ₹${estimatedFood.toLocaleString('en-IN')}\n`;
      itinerary += `• Sightseeing, Pooja & Misc      : ₹${estimatedMisc.toLocaleString('en-IN')}\n`;
      itinerary += `• ─────────────────────────────\n`;
      itinerary += `• Estimated Total Pilgrimage Cost : ₹${totalEstimatedCost.toLocaleString('en-IN')}\n`;
      itinerary += `• Estimated Cost Per Person       : ₹${perPersonEstimated.toLocaleString('en-IN')}\n`;
      if (isWithinBudget) {
        itinerary += `• Budget Verdict: ✅ Within Budget! Estimated surplus reserve of ₹${budgetDifference.toLocaleString('en-IN')} available for emergency / temple offerings.\n\n`;
      } else {
        itinerary += `• Budget Verdict: ⚠️ Estimated shortfall of ₹${Math.abs(budgetDifference).toLocaleString('en-IN')}.\n`;
        itinerary += `  💡 Practical Money-Saving Tips:\n`;
        itinerary += `     1. Opt for verified Dharamshala or Akhada Ashram dormitories (saves ~40-60% on stay).\n`;
        itinerary += `     2. Avail official free Kumbh electric shuttle services between Sadhugram, CBS, and Trimbak.\n`;
        itinerary += `     3. Partake in community Annachhatra / Mahaprasad provided at major temple trusts.\n\n`;
      }

      // 3. DAY-BY-DAY SACRED ITINERARY (EXACT N DAYS)
      itinerary += `🗓️ 3. Day-by-Day Sacred Itinerary\n`;
      itinerary += `─────────────────────────────\n`;

      for (let day = 1; day <= numDays; day++) {
        // Pick day template or construct extended days
        let dayPlan;
        if (day <= masterDays.length) {
          dayPlan = masterDays[day - 1];
        } else {
          // Extended days (11-30): spiritual routine, satsang, parikrama, rest
          const cycleDay = ((day - 1) % 5) + 1;
          const themes = [
            'Spiritual Discourse & Veda Pathashala Chanting',
            'Sacred Godavari Ghat Parikrama & Holy Snan',
            'Volunteer Seva at Pilgrim Annachhatra & Sadhugram',
            'Village Artisan & Traditional Handloom Trail (Yeola)',
            'Quiet Riverside Meditation & Scriptural Contemplation'
          ];
          dayPlan = {
            theme: themes[cycleDay - 1],
            morning: [
              `Brahma Muhurta (5:30 AM) holy snan at Ramkund / Tapovan ghat before pilgrim rush.`,
              `Surya Arghya and morning prayers along the sacred Godavari banks.`,
              `Breakfast of fresh poha / upma at local pilgrim canteen.`
            ],
            afternoon: [
              `Participation in community Satsang or scriptural reading at an Ashram.`,
              `Wholesome satvik lunch at an Annachhatra.`,
              `Rest during peak midday heat (1:30 PM - 3:30 PM).`
            ],
            evening: [
              `Evening peaceful walk through historic Panchavati alleyways.`,
              `Attendance at evening Maha Aarti followed by light dinner and rest.`
            ]
          };
        }

        itinerary += `DAY ${day}: ${dayPlan.theme}\n`;
        itinerary += `─────────────────────────────\n`;
        itinerary += `🌅 Morning:\n`;
        dayPlan.morning.forEach(item => {
          itinerary += `  • ${item}\n`;
        });
        itinerary += `\n🌞 Afternoon:\n`;
        dayPlan.afternoon.forEach(item => {
          itinerary += `  • ${item}\n`;
        });
        itinerary += `\n🌙 Evening:\n`;
        if (day === numDays) {
          itinerary += `  • Concluding darshan at Ramkund, collecting sacred Godavari Jal in sealed containers.\n`;
          itinerary += `  • Pack luggage, check out of accommodation, and transfer to Nashik Road Station / Bus Stand.\n`;
          itinerary += `  • Return journey departure to ${origin} via ${transport} carrying holy Kumbh blessings.\n`;
        } else {
          dayPlan.evening.forEach(item => {
            itinerary += `  • ${item}\n`;
          });
        }
        itinerary += `\n`;
      }

      // 4. ACCESSIBILITY & PRACTICAL PILGRIM TIPS
      itinerary += `📋 Important Tips & Accessibility:\n`;
      itinerary += `━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n`;
      itinerary += `• Senior & Wheelchair Accessibility: Wheelchair ramps and battery-operated carts are positioned at Ramkund south entrance and Sadhugram main gate.\n`;
      itinerary += `• Best Darshan Hours: Plan temple darshan at Kalaram and Trimbakeshwar between 6:00 AM - 8:30 AM to bypass peak queue delays.\n`;
      itinerary += `• Dress Code: Modest traditional attire (dhoti/kurta, saree/salwar) is respected in sacred inner sanctums.\n`;
      itinerary += `• Safety & Valuables: Carry official photo ID, keep mobile phones secured in waterproof pouches during river snan.\n\n`;

      // 5. OFFICIAL EMERGENCY NUMBERS
      itinerary += `🚨 Official 24/7 Emergency Helpline Numbers:\n`;
      itinerary += `━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n`;
      itinerary += `• Police Control Room  : 112 / 100\n`;
      itinerary += `• Ambulance Service     : 108\n`;
      itinerary += `• Fire Brigade Control : 101\n`;
      itinerary += `• Women Helpline       : 1091\n`;
      itinerary += `• Kumbh Mela Helpline   : 112\n`;
      itinerary += `\n⚠️ Generated using verified official Nashik Kumbh guide intelligence.\n`;

      return {
        success: true,
        answer: itinerary,
        sources: ["Verified Kumbh Database (Offline)"],
        data: {
          planDetails: details,
          budgetSummary: {
            totalBudget,
            totalEstimatedCost,
            perPersonEstimated,
            isWithinBudget,
            budgetDifference,
            breakdown: {
              intercity: estimatedIntercity,
              localTransit: estimatedLocalTransit,
              accommodation: estimatedAccommodation,
              food: estimatedFood,
              misc: estimatedMisc
            }
          }
        }
      };
    } catch (dbErr) {
      console.error("Deterministic itinerary DB error:", dbErr.message);
      return {
        success: true,
        answer: this._minimalItinerary(details),
        sources: ["Kumbh Guide"],
        data: { planDetails: details }
      };
    }
  }

  _calculateDays(startDate, endDate) {
    if (!startDate || !endDate) return null;
    try {
      const start = new Date(startDate);
      const end = new Date(endDate);
      const diff = Math.ceil((end - start) / (1000 * 60 * 60 * 24));
      return diff > 0 ? diff : null;
    } catch (e) {
      return null;
    }
  }

  _minimalItinerary(details) {
    const origin = details.origin || 'Your City';
    const destination = details.destination || 'Nashik';
    const days = details.days || 2;
    const transport = details.transportation || 'Train';

    let text = `🕉️ Your Nashik Kumbh Mela Itinerary\n`;
    text += `━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n`;
    text += `📍 From: ${origin} → ${destination} | 🚆 Transport: ${transport}\n\n`;

    for (let d = 1; d <= days; d++) {
      text += `DAY ${d}: Sacred Pilgrimage Circuit\n`;
      text += `─────────────────────────────\n`;
      text += `🌅 Morning: Early sacred snan at Ramkund ghat & darshan at Kalaram Temple\n`;
      text += `🌞 Afternoon: Visit Trimbakeshwar Jyotirlinga & Kushavart Tirtha (~28 km)\n`;
      text += `🌙 Evening: Attend divine Godavari Ganga Aarti at Ramkund riverbank\n\n`;
    }

    text += `📋 Important Tips:\n`;
    text += `• Carry valid ID | • Comfortable footwear | • Emergency: 112\n`;
    return text;
  }

  async answerEmergencyQuestion(query) {
    if (!this.openai) {
      return this._fallbackResponse("Emergency AI assistance is temporarily unavailable. For immediate help, dial 112, 100 (Police), 108 (Ambulance), or 1924 (Kumbh Helpline).");
    }
    try {
      const context = await this.getContextData('EMERGENCY');
      
      const systemPrompt = `You are the Kumbh Mela Emergency SOS Assistant.
Your priorities are:
1. Immediate safety
2. Verified emergency information
3. Simple instructions
4. Minimal conversational overhead

Do not invent emergency phone numbers, police locations, medical camps, or hospitals.
Use the verified database information below.
Guide the user to the app's Family Safety or Lost & Found features if applicable.

${context}`;

      const response = await this.openai.chat.completions.create({
        model: "gpt-3.5-turbo",
        messages: [
          { role: "system", content: systemPrompt },
          { role: "user", content: query }
        ],
        temperature: 0.1
      });

      return {
        success: true,
        answer: response.choices[0].message.content,
        sources: ["Verified Kumbh Emergency Database"],
        data: {}
      };
    } catch (err) {
      console.error("OpenAI API Error:", err.message);
      return this._fallbackResponse("Emergency AI assistance is temporarily unavailable. For immediate help, dial 112, 100 (Police), 108 (Ambulance), or 1924 (Kumbh Helpline).");
    }
  }

  _fallbackResponse(msg) {
    return {
      success: false,
      answer: msg || "AI assistance is temporarily unavailable. Please try again.",
      sources: [],
      data: {}
    };
  }
}

module.exports = new AIService();
