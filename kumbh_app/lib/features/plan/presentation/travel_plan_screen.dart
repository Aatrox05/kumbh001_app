import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kumbh_app/bootstrap/app_startup.dart';

class TravelPlanScreen extends StatefulWidget {
  final Map<String, dynamic> planData;
  final String origin;
  final int durationDays;
  final String stayLabel;
  final String travelers;
  final String transport;
  final String budget;
  final int? budgetAmount;

  const TravelPlanScreen({
    super.key,
    required this.planData,
    this.origin = 'Nashik',
    this.durationDays = 2,
    this.stayLabel = '2 days',
    this.travelers = 'Family',
    this.transport = 'Train',
    this.budget = 'Medium',
    this.budgetAmount,
  });

  @override
  State<TravelPlanScreen> createState() => _TravelPlanScreenState();
}

class _TravelPlanScreenState extends State<TravelPlanScreen> {
  int _selectedDay = 1;
  bool _isSaved = false;
  bool _showFullAiItinerary = false;

  // Master itinerary repository for 1 to 30 days
  List<_ScheduleItem> _getDaySchedule(int day, int totalDays) {
    // 10 distinct regional clusters mapped for Nashik Kumbh
    if (widget.planData.isEmpty) {
      return const [
        _ScheduleItem(
          period: 'Morning',
          title: 'Visit selected temple',
          subtitle: 'Check access details',
        ),
        _ScheduleItem(
          period: 'Late morning',
          title: 'Explore nearby ghat',
          subtitle: 'Allow walking time',
        ),
        _ScheduleItem(
          period: 'Afternoon',
          title: 'Lunch break',
          subtitle: 'Choose verified local options',
        ),
        _ScheduleItem(
          period: 'Evening',
          title: 'Continue or return',
          subtitle: 'Check transport options',
        ),
      ];
    }

    final masterSchedules = <int, List<_ScheduleItem>>{
      1: [
        const _ScheduleItem(
          period: 'Morning',
          title: 'Ramkund Sacred Snan & Panchavati Core',
          subtitle: 'Holy bathing ghat on Godavari River; early darshan at Kalaram Mandir',
        ),
        const _ScheduleItem(
          period: 'Late morning',
          title: 'Sita Gufa & Five Sacred Banyan Trees',
          subtitle: 'Ancient exile cave of Goddess Sita and sacred Panch-vati',
        ),
        const _ScheduleItem(
          period: 'Afternoon',
          title: 'Local Delicacies & Afternoon Rest',
          subtitle: 'Authentic Sayantara Sabudana Vada, Budha Halwai jalebi & quiet rest',
        ),
        const _ScheduleItem(
          period: 'Evening',
          title: 'Maha Ganga Aarti at Ramkund',
          subtitle: 'Devotional evening lamp ceremony with resonant Vedic chanting',
        ),
      ],
      2: [
        const _ScheduleItem(
          period: 'Morning',
          title: 'Trimbakeshwar Jyotirlinga Darshan',
          subtitle: 'Early entry recommended before peak crowds at the sacred 12-Jyotirlinga shrine',
        ),
        const _ScheduleItem(
          period: 'Late morning',
          title: 'Kushavart Tirtha Sacred Walk',
          subtitle: 'Holy reservoir where Mother Godavari re-emerges from Brahmagiri',
        ),
        const _ScheduleItem(
          period: 'Afternoon',
          title: 'Sant Nivruttinath Samadhi & Mahaprasad',
          subtitle: 'Serene shrine of Sant Dnyaneshwar\'s guru followed by satvik lunch',
        ),
        const _ScheduleItem(
          period: 'Evening',
          title: 'Brahmagiri Foothills & Trimbak Bazaar',
          subtitle: 'Explore traditional copper craft shops and spiritual mementos',
        ),
      ],
      3: [
        const _ScheduleItem(
          period: 'Morning',
          title: 'Tapovan Sacred Penance Grove',
          subtitle: 'Tranquil meditation grove of Sage Gautama and Lakshmana',
        ),
        const _ScheduleItem(
          period: 'Late morning',
          title: 'Laxman Rekha & Kapil Sangam',
          subtitle: 'Confluence of Godavari and Kapila rivers with historic shrines',
        ),
        const _ScheduleItem(
          period: 'Afternoon',
          title: 'Muktidham Pure Marble Temple',
          subtitle: 'Replicas of all 12 Jyotirlingas carved with the complete Bhagavad Gita',
        ),
        const _ScheduleItem(
          period: 'Evening',
          title: 'Godavari Sunset Boat Ride & Ghat Walk',
          subtitle: 'Panoramic evening vista of sacred temple spires and lamps',
        ),
      ],
      4: [
        const _ScheduleItem(
          period: 'Morning',
          title: 'Someshwar Mahadev & Dudhsagar Falls',
          subtitle: 'Ancient Shiva temple along upstream Godavari and scenic waterfall',
        ),
        const _ScheduleItem(
          period: 'Late morning',
          title: 'Navsha Ganpati Temple (Anandvalli)',
          subtitle: 'Historic 1774 Peshwa-era wishing Ganesha shrine on the riverfront',
        ),
        const _ScheduleItem(
          period: 'Afternoon',
          title: 'Balaji Temple & Local Misal Lunch',
          subtitle: 'Prati Tirupati shrine on Gangapur Road; fresh local dining',
        ),
        const _ScheduleItem(
          period: 'Evening',
          title: 'Gangapur Dam Backwaters Promenade',
          subtitle: 'Gentle lake breeze and scenic sunset reflection on the Sahyadri waters',
        ),
      ],
      5: [
        const _ScheduleItem(
          period: 'Morning',
          title: 'Anjaneri Hill (Hanuman Janmasthan)',
          subtitle: 'Sacred mountain revered as birthplace of Lord Hanuman (~20 km west)',
        ),
        const _ScheduleItem(
          period: 'Late morning',
          title: 'Coin Museum (IIRNS Anjaneri)',
          subtitle: 'Explore 2,500 years of ancient Indian coinage, seals, and artifacts',
        ),
        const _ScheduleItem(
          period: 'Afternoon',
          title: 'Rural Maharashtrian Bhojnalaya Lunch',
          subtitle: 'Fresh hot pitla-bhakri and organic village produce',
        ),
        const _ScheduleItem(
          period: 'Evening',
          title: 'Sundar Narayan Temple Twilight Darshan',
          subtitle: 'Intricately carved Vishnu temple during evening deepotsav',
        ),
      ],
      6: [
        const _ScheduleItem(
          period: 'Morning',
          title: 'Pandavleni Ancient Rock-Cut Caves',
          subtitle: '2,100-year-old Hinayana Buddhist caves carved into the mountain plateau',
        ),
        const _ScheduleItem(
          period: 'Late morning',
          title: 'Dadasaheb Phalke Smarak Gardens',
          subtitle: 'Memorial exhibition and tranquil landscaped water fountains',
        ),
        const _ScheduleItem(
          period: 'Afternoon',
          title: 'Traditional Thali & Bazaar Walk',
          subtitle: 'Maharashtrian thali with fresh solkadhi; Paithani silk exploration',
        ),
        const _ScheduleItem(
          period: 'Evening',
          title: 'Kapileshwar Deepotsav & Meditation',
          subtitle: 'Quiet prayers at the sacred Shiva shrine without a Nandi',
        ),
      ],
      7: [
        const _ScheduleItem(
          period: 'Morning',
          title: 'Sadhugram Tent City & Akhada Immersion',
          subtitle: 'Visit Juna, Niranjani, and Mahanirvani Akhada camps in Sadhugram',
        ),
        const _ScheduleItem(
          period: 'Late morning',
          title: 'Vedic Havan & Spiritual Discourse',
          subtitle: 'Holy fire ritual and blessing from visiting saints and sadhus',
        ),
        const _ScheduleItem(
          period: 'Afternoon',
          title: 'Annachhatra Voluntary Seva',
          subtitle: 'Distribute mahaprasad and participate in holy community dining',
        ),
        const _ScheduleItem(
          period: 'Evening',
          title: 'Shahi Marg Procession Corridor Walk',
          subtitle: 'Devotional bhajan sandhya and holy spiritual immersion',
        ),
      ],
      8: [
        const _ScheduleItem(
          period: 'Morning',
          title: 'Saptashrungi Devi Shaktipeeth Excursion',
          subtitle: 'Scenic trip to Vani (~65 km); sacred 18-armed Swayambhu goddess on cliffs',
        ),
        const _ScheduleItem(
          period: 'Late morning',
          title: 'Funicular Ascent & Temple Darshan',
          subtitle: 'Ropeway ride to the mountain shrine with panoramic Sahyadri views',
        ),
        const _ScheduleItem(
          period: 'Afternoon',
          title: 'Temple Trust Mahaprasad Lunch',
          subtitle: 'Wholesome satvik meal in the sacred mountain valley',
        ),
        const _ScheduleItem(
          period: 'Evening',
          title: 'Descent via Kalwan Ghats to Nashik',
          subtitle: 'Scenic evening road return and restful recuperation',
        ),
      ],
      9: [
        const _ScheduleItem(
          period: 'Morning',
          title: 'Gondeshwar 11th-Century Temple (Sinnar)',
          subtitle: 'Magnificent Hemadpanthi stone architectural marvel (~30 km southeast)',
        ),
        const _ScheduleItem(
          period: 'Late morning',
          title: 'Gargoti International Mineral Museum',
          subtitle: 'Marvel at rare zeolites, sparkling crystals, and historic dinosaur fossils',
        ),
        const _ScheduleItem(
          period: 'Afternoon',
          title: 'Sinnar Countryside Lunch',
          subtitle: 'Clean local cuisine and fresh sugarcane juice break',
        ),
        const _ScheduleItem(
          period: 'Evening',
          title: 'Deolali Cantonment & Temple Hill',
          subtitle: 'Quiet pine-shaded walking paths and centenary church grounds',
        ),
      ],
      10: [
        const _ScheduleItem(
          period: 'Morning',
          title: 'Ramshej Fort Historic Trail',
          subtitle: 'Historic Maratha bastion where forces resisted siege for 5 years (~15 km)',
        ),
        const _ScheduleItem(
          period: 'Late morning',
          title: 'Panoramic River Valley Views',
          subtitle: 'Breathtaking lookout points over Darna and Kadwa river channels',
        ),
        const _ScheduleItem(
          period: 'Afternoon',
          title: 'Farm Orchards & Local Fruit Tasting',
          subtitle: 'Fresh table grapes, pomegranates, and village hospitality',
        ),
        const _ScheduleItem(
          period: 'Evening',
          title: 'Quiet Ramkund River Twilight',
          subtitle: 'Contemplate sacred Godavari currents with floating earthen diyas',
        ),
      ],
    };

    if (masterSchedules.containsKey(day)) {
      return masterSchedules[day]!;
    }

    // Extended spiritual days (11-30)
    final cycle = ((day - 1) % 5) + 1;
    final extendedThemes = [
      'Brahma Muhurta Snan & Veda Pathashala Chanting',
      'Godavari River Parikrama & Sacred Meditation',
      'Akhada Spiritual Discourse & Pilgrim Seva',
      'Artisan Heritage Trail & Paithani Weaving (Yeola)',
      'Quiet Hermitage Contemplation & Evening Bhajan'
    ];

    return [
      _ScheduleItem(
        period: 'Morning',
        title: extendedThemes[cycle - 1],
        subtitle: 'Early sacred riverbath at Ramkund/Tapovan before crowd build-up',
      ),
      const _ScheduleItem(
        period: 'Late morning',
        title: 'Scriptural Study & Holy Satsang',
        subtitle: 'Attend religious lectures and discourses by visiting sages',
      ),
      const _ScheduleItem(
        period: 'Afternoon',
        title: 'Community Prasad & Midday Rest',
        subtitle: 'Satvik lunch at an Annachhatra and quiet rest during midday warmth',
      ),
      _ScheduleItem(
        period: 'Evening',
        title: day == totalDays ? 'Final Darshan & Journey Return' : 'Evening Maha Aarti & Bhajan Sandhya',
        subtitle: day == totalDays
            ? 'Collect holy Godavari Jal and prepare for departure'
            : 'Devotional riverside kirtan and gentle temple stroll',
      ),
    ];
  }

  @override
  void initState() {
    super.initState();
    try {
      final savedList = globalPrefs.getStringList('saved_itineraries') ?? [];
      final planId = '${widget.origin}_${widget.durationDays}_days';
      _isSaved = savedList.contains(planId);
    } catch (_) {}
  }

  Future<void> _handleSave() async {
    try {
      final savedList = (globalPrefs.getStringList('saved_itineraries') ?? []).toList();
      final planId = '${widget.origin}_${widget.durationDays}_days';

      final newSaved = !_isSaved;
      if (newSaved) {
        if (!savedList.contains(planId)) {
          savedList.add(planId);
        }
      } else {
        savedList.remove(planId);
      }
      await globalPrefs.setStringList('saved_itineraries', savedList);

      if (!mounted) return;
      setState(() {
        _isSaved = newSaved;
      });

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(_isSaved ? Icons.check_circle_rounded : Icons.bookmark_border_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(_isSaved ? 'Itinerary saved to your saved plans!' : 'Itinerary removed from saved plans'),
              ),
            ],
          ),
          backgroundColor: const Color(0xFFEA580C),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Could not save itinerary: $e'),
              ),
            ],
          ),
          backgroundColor: Colors.red.shade800,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _handleShare() {
    final totalDays = widget.durationDays.clamp(1, 30);
    final buffer = StringBuffer();
    buffer.writeln('Simhastha Nashik Pilgrimage Travel Plan');
    buffer.writeln('📍 ${widget.origin} → Nashik • ${widget.stayLabel} (${widget.durationDays} Days)');
    buffer.writeln('👥 Group: ${widget.travelers} | 🚆 Transport: ${widget.transport}');
    buffer.writeln('💰 Budget: ${widget.budget}');
    buffer.writeln('');
    buffer.writeln('Schedule for Day $_selectedDay:');
    final items = _getDaySchedule(_selectedDay, totalDays);
    for (final it in items) {
      buffer.writeln('${it.period}: ${it.title} (${it.subtitle})');
    }
    buffer.writeln('');
    buffer.writeln('Generated via Simhastha Nashik Guide App');

    Clipboard.setData(ClipboardData(text: buffer.toString()));

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.share_rounded, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text('Itinerary details copied to clipboard!'),
            ),
          ],
        ),
        backgroundColor: Color(0xFFEA580C),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Widget _buildInfoPill(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F4EE),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5DFC9), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF757069)),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color(0xFF1E1B18),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const bgWarm = Color(0xFFFDFBF7);
    const brandOrange = Color(0xFFEA580C);
    const charcoal = Color(0xFF1E1B18);
    const subtextColor = Color(0xFF757069);

    final totalDays = widget.durationDays.clamp(1, 30);
    final currentSchedule = _getDaySchedule(_selectedDay.clamp(1, totalDays), totalDays);
    final aiText = widget.planData['answer'] as String? ?? '';

    return Scaffold(
      backgroundColor: bgWarm,
      appBar: AppBar(
        backgroundColor: bgWarm,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: charcoal, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Your travel plan',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: charcoal,
            letterSpacing: -0.3,
          ),
        ),
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(24),
          child: Container(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 20, bottom: 8),
            child: const Text(
              'A suggested itinerary you can edit or save.',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: subtextColor,
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Overview Summary Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE8E2D6), width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  widget.origin.toLowerCase() == 'nashik'
                                      ? 'Nashik visit • ${widget.stayLabel}'
                                      : '${widget.origin} → Nashik • ${widget.stayLabel}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: charcoal,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF3E0),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: brandOrange.withValues(alpha: 0.4)),
                                ),
                                child: Text(
                                  '$totalDays ${totalDays == 1 ? "Day" : "Days"} Stay',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: brandOrange,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Review access and transport before leaving.',
                            style: TextStyle(
                              fontSize: 13,
                              color: subtextColor,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _buildInfoPill(Icons.people_alt_outlined, '${widget.travelers} Travelers'),
                              _buildInfoPill(Icons.directions_subway_rounded, widget.transport),
                              _buildInfoPill(Icons.account_balance_wallet_rounded, 'Budget: ${widget.budget}'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // AI Insights & Full Itinerary Toggle Card
                    if (aiText.isNotEmpty) ...[
                      GestureDetector(
                        onTap: () => setState(() => _showFullAiItinerary = !_showFullAiItinerary),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3ECE1),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE2D8C7)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.auto_awesome_rounded, color: brandOrange, size: 20),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Detailed Journey & Budget Breakdown',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: charcoal,
                                  ),
                                ),
                              ),
                              Icon(
                                _showFullAiItinerary ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                color: charcoal,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_showFullAiItinerary) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE8E2D6)),
                          ),
                          child: Text(
                            aiText,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: Color(0xFF2C2724),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                    ],

                    // Day Selector Pills (Day 1 ... Day N, supports 1 to 30 days)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: List.generate(totalDays, (index) {
                          final dayNum = index + 1;
                          final isSel = _selectedDay == dayNum;
                          return Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => setState(() => _selectedDay = dayNum),
                                borderRadius: BorderRadius.circular(24),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: isSel ? brandOrange : const Color(0xFFF2ECE1),
                                    borderRadius: BorderRadius.circular(24),
                                    boxShadow: isSel
                                        ? [
                                            BoxShadow(
                                              color: brandOrange.withValues(alpha: 0.25),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Text(
                                    'Day $dayNum',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: isSel ? Colors.white : const Color(0xFF2C2724),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Suggested schedule Header
                    const Text(
                      'Suggested schedule',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: charcoal,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Vertical Timeline
                    _TimelineList(items: currentSchedule),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Bottom Buttons & Footer
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(
                color: bgWarm,
                border: Border(top: BorderSide(color: Color(0xFFECE7DE), width: 1.0)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      // Save Itinerary Button (Outline)
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: OutlinedButton(
                            onPressed: _handleSave,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              side: BorderSide(
                                color: _isSaved ? brandOrange : const Color(0xFFE4DFD5),
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              _isSaved ? 'Saved ✓' : 'Save itinerary',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: _isSaved ? brandOrange : charcoal,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Share Button (Solid Orange)
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _handleShare,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: brandOrange,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Share',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Icon(Icons.share_rounded, size: 18),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Footer Note
                  const Text(
                    'Suggested content only • confirm locally',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF8C867D),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleItem {
  final String period;
  final String title;
  final String subtitle;

  const _ScheduleItem({
    required this.period,
    required this.title,
    required this.subtitle,
  });
}

class _TimelineList extends StatelessWidget {
  final List<_ScheduleItem> items;

  const _TimelineList({required this.items});

  @override
  Widget build(BuildContext context) {
    const brandOrange = Color(0xFFEA580C);
    const lineBeige = Color(0xFFE2DDD3);
    const charcoal = Color(0xFF1E1B18);
    const subtextColor = Color(0xFF757069);

    return Column(
      children: List.generate(items.length, (index) {
        final item = items[index];
        final isLast = index == items.length - 1;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Timeline Column (Dot + Connecting Line)
              SizedBox(
                width: 24,
                child: Column(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: brandOrange,
                        shape: BoxShape.circle,
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: lineBeige,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Content Details
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 8 : 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.period,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: brandOrange,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: charcoal,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.subtitle,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          color: subtextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
