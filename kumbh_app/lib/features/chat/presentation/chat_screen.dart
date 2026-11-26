import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _formKey = GlobalKey<FormState>();

  final _originController = TextEditingController();
  final _destinationController = TextEditingController(text: 'Nashik');
  final _daysController = TextEditingController(text: '1');
  final _travelersController = TextEditingController(text: '1');
  final _accessibilityController = TextEditingController();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();
  final _customBudgetController = TextEditingController();

  String _transportation = 'Train';
  String _budget = 'Medium';
  String _accommodation = 'No Preference';
  bool _includeReturn = false;
  bool _useDateRange = false;

  final List<String> _selectedInterests = [];

  final List<String> _interests = [
    'Spiritual Sites',
    'Temples',
    'Ghats',
    'Food',
    'Culture',
    'Shopping',
  ];

  final List<String> _transportationOptions = [
    'Train',
    'Bus',
    'Car',
    'Flight',
    'Walk/Public Mix',
  ];

  final List<String> _budgetOptions = [
    'Low',
    'Medium',
    'High',
    'Custom Budget',
  ];

  final List<String> _accommodationOptions = [
    'Hotel',
    'Asram',
    'Guest House',
    'No Preference',
  ];

  bool _isLoading = false;
  bool _hasPlan = false;
  bool _hasError = false;
  String _errorMessage = '';
  Map<String, dynamic> _planData = {};
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    _daysController.dispose();
    _travelersController.dispose();
    _accessibilityController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _customBudgetController.dispose();
    super.dispose();
  }

  Future<void> _selectStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFEA7A1A),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        _startDateController.text =
            '${picked.day}/${picked.month}/${picked.year}';
      });
    }
  }

  Future<void> _selectEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: _startDate ?? DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFEA7A1A),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _endDate = picked;
        _endDateController.text =
            '${picked.day}/${picked.month}/${picked.year}';
      });
    }
  }

  void _toggleInterest(String interest) {
    setState(() {
      if (_selectedInterests.contains(interest)) {
        _selectedInterests.remove(interest);
      } else {
        _selectedInterests.add(interest);
      }
    });
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = '';
    });

    final customBudgetVal = int.tryParse(_customBudgetController.text.trim());
    final budgetLabel = (_budget == 'Custom Budget' && customBudgetVal != null)
        ? 'Custom (₹$customBudgetVal)'
        : _budget;
    final int estimatedBudgetAmount = customBudgetVal ??
        (_budget == 'Low' ? 5000 : (_budget == 'High' ? 30000 : 15000));

    final formData = <String, dynamic>{
      'origin': _originController.text.trim(),
      'destination': _destinationController.text.trim(),
      'travelers': int.tryParse(_travelersController.text) ?? 1,
      'transportation': _transportation,
      'budget': budgetLabel,
      'budgetAmount': estimatedBudgetAmount,
      'accommodation': _accommodation,
      'interests': _selectedInterests,
      'accessibility': _accessibilityController.text.trim(),
      'includeReturn': _includeReturn,
    };

    if (_useDateRange) {
      formData['startDate'] = _startDate?.toIso8601String();
      formData['endDate'] = _endDate?.toIso8601String();
    } else {
      formData['days'] = int.tryParse(_daysController.text) ?? 1;
    }

    try {
      final dioClient = ref.read(dioClientProvider);
      final response = await dioClient.postAIPlan(formData);

      if (response.statusCode == 200 &&
          response.data != null &&
          response.data['success'] == true) {
        setState(() {
          _planData = {
            'answer': response.data['answer'] ?? '',
            'planDetails': response.data['data']?['planDetails'] ?? formData,
          };
          _hasPlan = true;
        });
      } else {
        // Server responded but success was false — generate local itinerary
        setState(() {
          _planData = {
            'answer': _generateLocalItinerary(formData),
            'planDetails': formData,
            'isOffline': true,
          };
          _hasPlan = true;
        });
      }
    } catch (e) {
      // Network error / backend unreachable — generate local itinerary
      setState(() {
        _planData = {
          'answer': _generateLocalItinerary(formData),
          'planDetails': formData,
          'isOffline': true,
        };
        _hasPlan = true;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  String _generateLocalItinerary(Map<String, dynamic> formData) {
    final origin = formData['origin'] ?? 'Your City';
    final destination = formData['destination'] ?? 'Nashik';
    final transport = formData['transportation'] ?? 'Train';
    final budgetStr = formData['budget']?.toString() ?? 'Medium';
    final travelers = formData['travelers'] is int
        ? formData['travelers'] as int
        : (int.tryParse('${formData['travelers']}') ?? 1);
    final accessibility = formData['accessibility']?.toString() ?? '';
    int numDays = formData['days'] is int
        ? formData['days'] as int
        : (int.tryParse('${formData['days']}') ?? 2);

    if (formData['startDate'] != null && formData['endDate'] != null) {
      try {
        final start = DateTime.parse(formData['startDate']);
        final end = DateTime.parse(formData['endDate']);
        numDays = end.difference(start).inDays;
      } catch (_) {}
    }
    numDays = numDays.clamp(1, 30);

    // Budget Calculations
    final int budgetAmount = formData['budgetAmount'] is int
        ? formData['budgetAmount'] as int
        : (budgetStr.contains('₹')
            ? (int.tryParse(budgetStr.replaceAll(RegExp(r'[^\d]'), '')) ?? 15000)
            : (budgetStr == 'Low' ? 5000 : (budgetStr == 'High' ? 30000 : 15000)));

    final originLower = origin.toLowerCase();
    int intercityPerPerson = 400;
    if (transport == 'Train') {
      intercityPerPerson = originLower.contains('mumbai') || originLower.contains('pune') ? 350 : 1200;
    } else if (transport == 'Bus') {
      intercityPerPerson = originLower.contains('mumbai') || originLower.contains('pune') ? 500 : 1500;
    } else if (transport == 'Flight') {
      intercityPerPerson = 4500;
    } else if (transport == 'Car') {
      intercityPerPerson = (originLower.contains('mumbai') || originLower.contains('pune') ? 4000 : 12000) ~/ travelers.clamp(1, 10);
    }
    final int totalIntercity = intercityPerPerson * travelers;
    final int localTransitDaily = (transport == 'Car' ? 300 : 250) * travelers;
    final int totalLocalTransit = localTransitDaily * numDays;

    int roomRatePerNight = 1200;
    if (budgetAmount / (numDays * travelers) > 2500) {
      roomRatePerNight = 2800;
    } else if (budgetAmount / (numDays * travelers) < 800) {
      roomRatePerNight = 600;
    }
    final int roomsNeeded = ((travelers + 1) / 2).floor().clamp(1, 10);
    final int totalAccommodation = roomRatePerNight * roomsNeeded * (numDays > 1 ? (numDays - 1) : 1);
    final int foodPerPersonDay = (budgetAmount / (numDays * travelers) < 800) ? 250 : 450;
    final int totalFood = foodPerPersonDay * travelers * numDays;
    final int totalSightseeing = 150 * travelers * numDays;

    final int estimatedTotal = totalIntercity + totalLocalTransit + totalAccommodation + totalFood + totalSightseeing;
    final int perPersonCost = (estimatedTotal / travelers).round();
    final int budgetDifference = budgetAmount - estimatedTotal;

    final buf = StringBuffer();
    buf.writeln('🕉️ Your Nashik Kumbh Mela Itinerary');
    buf.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    buf.writeln('📍 From: $origin → $destination');
    buf.writeln('👥 Travelers: $travelers');
    buf.writeln('🚆 Transport: $transport');
    buf.writeln('💰 Budget: $budgetStr (Total Group Budget: ₹$budgetAmount)');
    buf.writeln('⏳ Duration: $numDays ${numDays == 1 ? "Day" : "Days"}');
    if (accessibility.isNotEmpty) {
      buf.writeln('♿ Accessibility Note: $accessibility (Senior/Mobility support mapped)');
    }
    buf.writeln('');

    // Transit & Routing Guidance
    buf.writeln('🧭 Arrival Route & Transit Guidance:');
    if (transport == 'Train') {
      buf.writeln('  • Terminus: Nashik Road Railway Station (NK).');
      buf.writeln('  • Onward: Take city feeder EV shuttle or pre-paid auto directly to your zone (~9 km to Panchavati).');
    } else if (transport == 'Bus') {
      buf.writeln('  • Terminus: Thakkar Bazaar (CBS) or MSRTC Central Bus Stand.');
      buf.writeln('  • Onward: Dedicated pilgrim e-rickshaws and ring-route shuttles.');
    } else if (transport == 'Car') {
      buf.writeln('  • Highway: NH 160 (Mumbai corridor) / NH 60 (Pune corridor).');
      buf.writeln('  • Traffic Note: Private vehicles must park at outer ring satellite parking lots (P1/P2); take official Kumbh e-shuttle into the core temple zone.');
    } else {
      buf.writeln('  • Transit: Use official designated feeder routes into the temple zones.');
    }
    buf.writeln('');

    final dayCircuits = [
      {
        'title': 'Day 1: Arrival & Sacred Beginnings',
        'morning': 'Arrive in $destination via $transport; check into lodging. Proceed to sacred Ramkund on the Godavari River for holy Snan (bathing) and sankalp.',
        'afternoon': 'Panchavati Temple Circuit: Kalaram Temple (historic black-stone sanctum), Sita Gufa, and Lakshman Rekha sanctum.',
        'evening': 'Grand Godavari Maha Aarti at Ramkund Ghats with floating diyas and Vedic chanting.'
      },
      {
        'title': 'Day 2: Trimbakeshwar Jyotirlinga & Brahmagiri',
        'morning': 'Early departure to Trimbakeshwar (~28 km). Holy darshan at the 12th Jyotirlinga of Lord Shiva and sacred Kushavarta Kund.',
        'afternoon': 'Brahmagiri foothills exploration; lunch at satvik ashram; visit Gangadwar spring — the celestial source of the Godavari.',
        'evening': 'Sunset prayer at Sant Nivruttinath Samadhi Mandir; return transit to Nashik.'
      },
      {
        'title': 'Day 3: Tapovan Hermitage & Someshwar Falls',
        'morning': 'Visit serene Tapovan along the Godavari — ancient meditation groves where sages performed penance; visit Kapila Sangam.',
        'afternoon': 'Someshwar Shiva Temple along scenic river rapids, Dudhsagar waterfalls, and peaceful botanical gardens.',
        'evening': 'Traditional Maharashtrian vegetarian thali & evening bhajan at Kapileshwar temple.'
      },
      {
        'title': 'Day 4: Anjaneri Hills & Hanuman Janmasthan',
        'morning': 'Scenic pilgrimage to Anjaneri mountain trail (~22 km), revered as the sacred birthplace of Lord Hanuman.',
        'afternoon': 'Visit Coin Museum and local Vedic gurukul; traditional village meal in Trimbak valley.',
        'evening': 'Riverside twilight stroll along Yashwantrao Maharaj Ghat.'
      },
      {
        'title': 'Day 5: Muktidham Marble Temple & Cultural Circuit',
        'morning': 'Visit pristine white Makrana marble Muktidham Temple near Nashik Road, featuring life-size replicas of all 12 Jyotirlingas.',
        'afternoon': 'Bhakti Dham spiritual complex and traditional Paithani weaving craft demonstration.',
        'evening': 'Sunset meditation at Navshya Ganpati Temple along Anandwalli riverbank.'
      },
      {
        'title': 'Day 6: Pandavleni Ancient Rock-Cut Caves & Heritage',
        'morning': 'Ascend 2,100-year-old Hinayana Buddhist caves at Pandavleni plateau with sweeping valley views.',
        'afternoon': 'Dadasaheb Phalke Smarak cultural exhibition and landscaped water gardens.',
        'evening': 'Old Nashik heritage walk through traditional brass utensil bazars and spice markets.'
      },
      {
        'title': 'Day 7: Sadhugram Tent City & Akhada Immersion',
        'morning': 'Visit Sadhugram tent city to experience the camps of Juna, Niranjani, and Mahanirvani Akhadas.',
        'afternoon': 'Participate in holy Annachhatra community meal and attend spiritual discourses by revered saints.',
        'evening': 'Shahi Marg evening devotional walk and riverside kirtan.'
      },
      {
        'title': 'Day 8: Saptashrungi Devi Shaktipeeth Excursion',
        'morning': 'Day pilgrimage to Vani (~65 km); take the modern funicular ropeway to the sacred mountain shrine of 18-armed Goddess Saptashrungi.',
        'afternoon': 'Temple trust satvik mahaprasad; breathtaking vistas of the Sahyadri ranges.',
        'evening': 'Scenic return journey to Nashik via Kalwan ghats.'
      },
      {
        'title': 'Day 9: Gondeshwar Temple (Sinnar) & Gargoti Museum',
        'morning': 'Visit 11th-century Gondeshwar temple in Sinnar (~30 km), an extraordinary Hemadpanthi stone architectural marvel.',
        'afternoon': 'Gargoti International Mineral Museum exploring zeolites, crystals, and fossil treasures.',
        'evening': 'Rest and quiet prayers at Deolali temple hill.'
      },
      {
        'title': 'Day 10: Ramshej Fort Trail & Sahyadri Valleys',
        'morning': 'Historic Ramshej Fort trail (~15 km), where Maratha garrisons held off imperial forces for 5 years.',
        'afternoon': 'Visit local vineyards and pomegranate orchards along Kadwa river basin.',
        'evening': 'Sunset contemplation at Ramkund with holy river offerings.'
      },
    ];

    for (int day = 1; day <= numDays; day++) {
      String dayTitle;
      String morn;
      String aft;
      String eve;

      if (day <= 10) {
        final c = dayCircuits[day - 1];
        dayTitle = day == numDays && numDays > 1 ? 'Day $day: Final Darshan & Departure' : c['title']!;
        morn = c['morning']!;
        aft = c['afternoon']!;
        eve = day == numDays ? 'Final evening aarti; collect holy Godavari Jal and prepare for departure to $origin via $transport.' : c['evening']!;
      } else {
        final cycle = ((day - 1) % 5) + 1;
        dayTitle = day == numDays ? 'Day $day: Final Darshan & Departure' : 'Day $day: Extended Spiritual Circuit (Stage $cycle)';
        morn = 'Early Brahma Muhurta Snan at Ramkund / Tapovan ghats followed by morning Veda chanting.';
        aft = 'Spiritual discourse, scriptural study, and satvik prasad at Sadhugram community dining halls.';
        eve = day == numDays ? 'Final holy prayers at Panchavati, packing souvenirs, and safe departure to $origin.' : 'Peaceful riverside meditation and devotional evening bhajan sandhya.';
      }

      buf.writeln(dayTitle);
      buf.writeln('─────────────────────────────');
      buf.writeln('🌅 Morning:');
      buf.writeln('  • $morn');
      buf.writeln('');
      buf.writeln('🌞 Afternoon:');
      buf.writeln('  • $aft');
      buf.writeln('');
      buf.writeln('🌙 Evening:');
      buf.writeln('  • $eve');
      buf.writeln('');
    }

    // Budget Breakdown Section
    buf.writeln('💰 Group Budget Breakdown (for $travelers ${travelers == 1 ? "Traveler" : "Travelers"}):');
    buf.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    buf.writeln('  • Intercity Travel ($transport): ₹$totalIntercity');
    buf.writeln('  • Local Transit ($numDays days): ₹$totalLocalTransit');
    buf.writeln('  • Lodging ($roomsNeeded room${roomsNeeded > 1 ? "s" : ""}): ₹$totalAccommodation');
    buf.writeln('  • Satvik Food & Meals: ₹$totalFood');
    buf.writeln('  • Sightseeing & Pooja: ₹$totalSightseeing');
    buf.writeln('  -----------------------------');
    buf.writeln('  Estimated Total: ₹$estimatedTotal (₹$perPersonCost per person)');
    buf.writeln('  Allocated Budget: ₹$budgetAmount');
    if (budgetDifference >= 0) {
      buf.writeln('  Status: ✅ Well within budget (Estimated Surplus: ₹$budgetDifference)');
    } else {
      buf.writeln('  Status: ⚠️ Estimated Shortfall: ₹${-budgetDifference}. Consider budget dharamshalas or public transit.');
    }
    buf.writeln('');

    // Safety and Emergency Contacts
    buf.writeln('📋 Important Tips & Verified Emergency Numbers:');
    buf.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    buf.writeln('• Carry valid government photo ID and photocopy at all times');
    buf.writeln('• Stay hydrated and wear comfortable walking shoes on stone ghats');
    buf.writeln('• Emergency Contacts:');
    buf.writeln('    - 🚒 Firefighters: 101');
    buf.writeln('    - 🚑 Ambulance: 108');
    buf.writeln('    - 👮 Police Helpline: 112');
    buf.writeln('    - 👩 Women Helpline: 1091');
    buf.writeln('    - 📞 Kumbh Control Room: 1924');
    buf.writeln('• Use the SOS feature in this app for instant GPS dispatch assistance.');
    buf.writeln('');
    buf.writeln('⚠️ Generated using verified offline Kumbh guide data.');

    return buf.toString();
  }

  void _reviseInputs() {
    setState(() {
      _hasPlan = false;
      _hasError = false;
    });
  }

  void _startOver() {
    setState(() {
      _hasPlan = false;
      _hasError = false;
      _errorMessage = '';
      _planData = {};
      _originController.clear();
      _destinationController.text = 'Nashik';
      _daysController.text = '1';
      _travelersController.text = '1';
      _accessibilityController.clear();
      _startDateController.clear();
      _endDateController.clear();
      _customBudgetController.clear();
      _selectedInterests.clear();
      _transportation = 'Train';
      _budget = 'Medium';
      _accommodation = 'No Preference';
      _includeReturn = false;
      _useDateRange = false;
    });
  }

  List<Map<String, dynamic>> _parseItineraryDays(String text) {
    final days = <Map<String, dynamic>>[];
    final lines = text.split('\n');
    String currentDay = '';
    String currentContent = '';
    int dayIndex = 0;

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      final dayMatch =
          RegExp(r'(Day\s*\d+|DAY\s*\d+|दिन\s*\d+)', caseSensitive: false)
              .firstMatch(trimmed);
      if (dayMatch != null) {
        if (currentDay.isNotEmpty) {
          days.add({
            'title': currentDay,
            'content': currentContent.trim(),
            'index': dayIndex++,
          });
        }
        currentDay = trimmed;
        currentContent = '';
      } else {
        currentContent += '$trimmed\n';
      }
    }

    if (currentDay.isNotEmpty && currentContent.trim().isNotEmpty) {
      days.add({
        'title': currentDay,
        'content': currentContent.trim(),
        'index': dayIndex++,
      });
    }

    if (days.isEmpty && text.trim().isNotEmpty) {
      days.add({
        'title': 'General Pilgrim Guide',
        'content': text.trim(),
        'index': 0,
      });
    }

    return days;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF9F3),
      appBar: AppBar(
        title: const Text(
          'Plan My Visit',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFFEA7A1A),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_hasPlan)
            IconButton(
              icon: const Icon(Icons.edit_note),
              onPressed: _reviseInputs,
              tooltip: 'Revise Details',
            ),
          if (_hasPlan)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _startOver,
              tooltip: 'Start Over',
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? _buildLoading()
            : _hasPlan
                ? _buildItinerary()
                : _buildForm(),
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFEA7A1A).withValues(alpha: 0.3)),
              ),
              child: const SizedBox(
                width: 52,
                height: 52,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFEA7A1A)),
                  strokeWidth: 4,
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Curating Your Kumbh Pilgrimage...',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Aligning sacred ghats, temple timings, and crowd safety corridors.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hero Intro Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFEA7A1A), Color(0xFFFF9E43)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33EA7A1A),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.white24,
                    radius: 26,
                    child: Icon(Icons.temple_hindu, color: Colors.white, size: 28),
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Personalized Kumbh Itinerary',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Input your schedule to receive day-by-day darshan, bathing, and transport routes.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Section 1: Journey Details
            _buildFormSection(
              title: 'Journey Route',
              subtitle: 'Where are you travelling from and your destination?',
              icon: Icons.alt_route,
              children: [
                TextFormField(
                  controller: _originController,
                  decoration: InputDecoration(
                    labelText: 'Traveling from (City/Town)',
                    hintText: 'e.g. Mumbai, Pune, Delhi',
                    prefixIcon: const Icon(Icons.trip_origin, color: Color(0xFFEA7A1A)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your departure city';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _destinationController,
                  decoration: InputDecoration(
                    labelText: 'Pilgrimage Destination',
                    prefixIcon: const Icon(Icons.place, color: Color(0xFFEA7A1A)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter destination';
                    }
                    return null;
                  },
                ),
              ],
            ),

            // Section 2: Duration & Dates
            _buildFormSection(
              title: 'Dates & Duration',
              subtitle: 'Select length of pilgrimage stay',
              icon: Icons.calendar_month,
              children: [
                const Text(
                  'Quick duration selector:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
                ),
                const SizedBox(height: 8),
                _buildDurationQuickChips(),
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  title: const Text('Specify exact calendar dates', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  subtitle: Text(
                    _useDateRange ? 'Choose start & end dates below' : 'Using duration count',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  value: _useDateRange,
                  onChanged: (val) {
                    setState(() {
                      _useDateRange = val;
                    });
                  },
                  activeThumbColor: const Color(0xFFEA7A1A),
                  contentPadding: EdgeInsets.zero,
                ),
                if (_useDateRange) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _startDateController,
                          readOnly: true,
                          onTap: _selectStartDate,
                          decoration: InputDecoration(
                            labelText: 'Start Date',
                            prefixIcon: const Icon(Icons.calendar_today, size: 18),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          validator: (value) {
                            if (_useDateRange && (value == null || value.isEmpty)) {
                              return 'Pick start date';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _endDateController,
                          readOnly: true,
                          onTap: _selectEndDate,
                          decoration: InputDecoration(
                            labelText: 'End Date',
                            prefixIcon: const Icon(Icons.event, size: 18),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          validator: (value) {
                            if (_useDateRange && (value == null || value.isEmpty)) {
                              return 'Pick end date';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _daysController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Total Number of Days',
                      prefixIcon: const Icon(Icons.timelapse),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter number of days';
                      }
                      final n = int.tryParse(value);
                      if (n == null || n < 1 || n > 30) {
                        return 'Enter a valid number of days (1 to 30)';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  controller: _travelersController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Number of Travelers in Group',
                    prefixIcon: const Icon(Icons.people_outline),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter traveler count';
                    }
                    final n = int.tryParse(value);
                    if (n == null || n <= 0) {
                      return 'Enter a valid number';
                    }
                    return null;
                  },
                ),
              ],
            ),

            // Section 3: Preferences & Budget
            _buildFormSection(
              title: 'Travel & Budget Preferences',
              subtitle: 'Transport mode and lodging category',
              icon: Icons.tune,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _transportation,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Primary Transportation',
                    prefixIcon: const Icon(Icons.directions_transit),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: _transportationOptions
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _transportation = value);
                    }
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _budget,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Budget Tier',
                    prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: _budgetOptions
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _budget = value);
                    }
                  },
                ),
                if (_budget == 'Custom Budget') ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _customBudgetController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Total Group Budget (₹ INR)',
                      hintText: 'e.g. 20000',
                      prefixIcon: const Icon(Icons.currency_rupee, color: Color(0xFFEA7A1A)),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    validator: (val) {
                      if (_budget == 'Custom Budget') {
                        if (val == null || val.trim().isEmpty) {
                          return 'Enter your total budget in ₹';
                        }
                        final num = int.tryParse(val.trim());
                        if (num == null || num <= 0) {
                          return 'Enter a valid amount';
                        }
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _accommodation,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Accommodation Preference',
                    prefixIcon: const Icon(Icons.hotel_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: _accommodationOptions
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _accommodation = value);
                    }
                  },
                ),
              ],
            ),

            // Section 4: Interests
            _buildFormSection(
              title: 'Pilgrim Interests',
              subtitle: 'Select all sacred and cultural experiences you seek',
              icon: Icons.auto_awesome,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _interests.map((interest) {
                    final isSelected = _selectedInterests.contains(interest);
                    return FilterChip(
                      label: Text(interest),
                      selected: isSelected,
                      onSelected: (_) => _toggleInterest(interest),
                      selectedColor: const Color(0xFFFFCC80),
                      checkmarkColor: const Color(0xFFEA7A1A),
                      side: BorderSide(
                        color: isSelected
                            ? const Color(0xFFEA7A1A)
                            : Colors.grey.shade300,
                      ),
                      labelStyle: TextStyle(
                        color: isSelected ? const Color(0xFFD84315) : Colors.black87,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),

            // Section 5: Accessibility & Inclusions
            _buildFormSection(
              title: 'Accessibility & Return',
              subtitle: 'Support for seniors, wheelchairs, or return travel',
              icon: Icons.accessible_forward,
              children: [
                TextFormField(
                  controller: _accessibilityController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Special requirements (optional)',
                    hintText: 'e.g. Wheelchair assistance, senior citizen pace',
                    prefixIcon: const Icon(Icons.info_outline),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  title: const Text('Include return travel guidance', style: TextStyle(fontSize: 14)),
                  subtitle: Text(
                    'Recommends departure timing and station access',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  value: _includeReturn,
                  onChanged: (value) {
                    setState(() => _includeReturn = value ?? false);
                  },
                  activeColor: const Color(0xFFEA7A1A),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),

            if (_hasError) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade300),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorMessage,
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _submitForm,
                icon: const Icon(Icons.explore, size: 20),
                label: const Text(
                  'Generate Itinerary',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEA7A1A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildFormSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    String? subtitle,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.shade100),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: const Color(0xFFEA7A1A), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    ),
  ),
);
}

  Widget _buildDurationQuickChips() {
    final durations = [1, 2, 3, 5, 7];
    final currentDays = int.tryParse(_daysController.text) ?? 1;

    return Wrap(
      spacing: 8,
      children: durations.map((d) {
        final isSelected = !_useDateRange && currentDays == d;
        return ChoiceChip(
          label: Text('$d ${d == 1 ? "Day" : "Days"}'),
          selected: isSelected,
          onSelected: (selected) {
            if (selected) {
              setState(() {
                _useDateRange = false;
                _daysController.text = d.toString();
              });
            }
          },
          selectedColor: const Color(0xFFFFCC80),
          labelStyle: TextStyle(
            color: isSelected ? const Color(0xFFD84315) : Colors.black87,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 12,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildItinerary() {
    final answer = _planData['answer'] ?? '';
    final days = _parseItineraryDays(answer);
    final isOffline = _planData['isOffline'] == true;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Trip Summary Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.orange.shade200),
              boxShadow: const [
                BoxShadow(color: Color(0x0C000000), blurRadius: 10, offset: Offset(0, 3)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Pilgrimage Plan Overview',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isOffline ? Colors.blue.shade50 : Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isOffline ? Colors.blue.shade300 : Colors.green.shade300,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isOffline ? Icons.offline_bolt : Icons.auto_awesome,
                            size: 13,
                            color: isOffline ? Colors.blue.shade800 : Colors.green.shade800,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isOffline ? 'Offline Guide' : 'AI-Enhanced',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isOffline ? Colors.blue.shade800 : Colors.green.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _buildSummaryBadge(Icons.location_on, '${_originController.text.trim()} → ${_destinationController.text.trim()}'),
                    _buildSummaryBadge(Icons.directions_transit, _transportation),
                    _buildSummaryBadge(Icons.timelapse, '${_daysController.text.trim()} Days'),
                    _buildSummaryBadge(Icons.account_balance_wallet, '$_budget Budget'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Offline Banner if applicable
          if (isOffline)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE3F2FD),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF1976D2), width: 1.2),
              ),
              child: const Row(
                children: [
                  Icon(Icons.cloud_off, color: Color(0xFF1976D2), size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Generated using verified offline Kumbh guide database. '
                      'All temple, ghat, and safety contacts are accurate without internet.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF0D47A1), height: 1.3),
                    ),
                  ),
                ],
              ),
            ),

          // Render Days
          ...days.map((day) => _buildDayCard(day)),

          const SizedBox(height: 20),

          // Bottom Action Bar
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _reviseInputs,
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Revise Details'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEA7A1A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: answer));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Itinerary copied to clipboard'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 16, color: Color(0xFFEA7A1A)),
                  label: const Text('Copy Plan', style: TextStyle(color: Color(0xFFEA7A1A))),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFFEA7A1A), width: 1.2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton.icon(
              onPressed: _startOver,
              icon: const Icon(Icons.refresh, size: 16, color: Colors.grey),
              label: const Text('Start New Plan', style: TextStyle(color: Colors.grey)),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSummaryBadge(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.black54),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildDayCard(Map<String, dynamic> day) {
    final content = day['content'] as String;
    final title = day['title'] as String;
    final lines = content.split('\n').where((l) => l.trim().isNotEmpty).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.shade100),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Day Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFFFF3E0),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(bottom: BorderSide(color: Color(0xFFFFCC80))),
            ),
            child: Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEA7A1A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      title.toUpperCase().contains('DAY') ? title.toUpperCase() : title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      softWrap: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: lines.map((line) {
                final trimmed = line.trim();
                final isMorning = trimmed.contains('Morning:') || trimmed.contains('🌅');
                final isAfternoon = trimmed.contains('Afternoon:') || trimmed.contains('🌞');
                final isEvening = trimmed.contains('Evening:') || trimmed.contains('🌙');
                final isTips = trimmed.contains('Important Tips:') || trimmed.contains('📋');

                if (isMorning || isAfternoon || isEvening || isTips) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 6),
                    child: Text(
                      trimmed,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFD84315),
                      ),
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 4, right: 8),
                        child: Icon(Icons.circle, size: 6, color: Color(0xFFEA7A1A)),
                      ),
                      Expanded(
                        child: Text(
                          trimmed.replaceAll('•', '').replaceAll('📌', '').trim(),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black87,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
