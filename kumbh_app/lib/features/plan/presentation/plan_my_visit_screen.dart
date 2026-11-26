import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kumbh_app/app/providers.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';
import 'travel_plan_screen.dart';

class PlanMyVisitScreen extends ConsumerStatefulWidget {
  const PlanMyVisitScreen({super.key});

  @override
  ConsumerState<PlanMyVisitScreen> createState() => _PlanMyVisitScreenState();
}

class _PlanMyVisitScreenState extends ConsumerState<PlanMyVisitScreen> {
  final _originController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  int _durationDays = 3;
  int _budgetAmount = 10000;
  late final TextEditingController _durationInputController;
  late final TextEditingController _budgetInputController;

  String _travelers = 'Family';
  String _transport = 'Train';
  bool _isLoading = false;

  final List<String> _stayOptions = ['1 day', '2 days', '3 days', '5 days', '7 days'];
  final List<String> _travelerOptions = ['Solo', 'Family', 'Group'];
  final List<String> _transportOptions = ['Train', 'Bus', 'Car', 'Flight'];
  final List<String> _budgetOptions = ['Low', 'Medium', 'Flexible'];

  @override
  void initState() {
    super.initState();
    _durationInputController = TextEditingController(text: '3');
    _budgetInputController = TextEditingController(text: '10,000');
  }

  @override
  void dispose() {
    _originController.dispose();
    _durationInputController.dispose();
    _budgetInputController.dispose();
    super.dispose();
  }

  void _setDuration(int days) {
    final clamped = days.clamp(1, 30);
    setState(() {
      _durationDays = clamped;
      _durationInputController.text = clamped.toString();
    });
  }

  void _setBudget(int amount) {
    final clamped = amount.clamp(1000, 100000);
    setState(() {
      _budgetAmount = clamped;
      _budgetInputController.text = _formatIndianNumber(clamped);
    });
  }

  String _formatIndianCurrency(int amount) {
    return '₹${_formatIndianNumber(amount)}';
  }

  String _formatIndianNumber(int amount) {
    final s = amount.toString();
    if (s.length <= 3) return s;
    final lastThree = s.substring(s.length - 3);
    final remaining = s.substring(0, s.length - 3);
    final formattedRemaining = remaining.replaceAllMapped(
      RegExp(r'\B(?=(\d{2})+(?!\d))'),
      (match) => ',',
    );
    return '$formattedRemaining,$lastThree';
  }

  Future<void> _handleCreatePlan() async {
    final l10n = AppLocalizations.of(context)!;
    final origin = _originController.text.trim();
    if (origin.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.enterOrigin),
          backgroundColor: const Color(0xFFEA580C),
        ),
      );
      return;
    }

    // Validate duration (1 to 30)
    final daysNum = _durationDays.clamp(1, 30);

    // Validate budget amount (1,000 to 1,00,000)
    final budgetAmount = _budgetAmount.clamp(1000, 100000);

    setState(() {
      _isLoading = true;
    });

    final dioClient = ref.read(dioClientProvider);
    final stayLabel = '$daysNum ${daysNum == 1 ? "day" : "days"}';

    final requestPayload = {
      'origin': origin,
      'destination': 'Nashik',
      'duration_days': daysNum,
      'days': daysNum,
      'traveller_type': _travelers,
      'travelers': _travelers == 'Solo' ? 1 : (_travelers == 'Family' ? 4 : 8),
      'transport': _transport,
      'transportation': _transport,
      'budget': {
        'amount': budgetAmount,
        'currency': 'INR',
        'scope': 'total_group',
      },
      'budgetAmount': budgetAmount,
      'accommodation': 'No Preference',
      'accessibilityNeeds': '',
      'includeReturn': false,
      'interests': ['Temples', 'Ghats', 'Spiritual Sites'],
    };

    Map<String, dynamic> planResult = {};

    try {
      final response = await dioClient.postAIPlan(requestPayload);
      if (response.data != null && response.data['success'] == true) {
        planResult = Map<String, dynamic>.from(response.data);
      } else {
        planResult = {
          'success': true,
          'answer': 'Generated plan for $origin to Nashik ($daysNum days)',
          'isOffline': true,
          'data': {'planDetails': requestPayload},
        };
      }
    } catch (_) {
      // Offline fallback
      planResult = {
        'success': true,
        'answer': 'Offline itinerary for $origin to Nashik ($daysNum days)',
        'isOffline': true,
        'data': {'planDetails': requestPayload},
      };
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
    });

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TravelPlanScreen(
          planData: planResult,
          origin: origin,
          durationDays: daysNum,
          stayLabel: stayLabel,
          travelers: _travelers,
          transport: _transport,
          budget: _formatIndianCurrency(budgetAmount),
          budgetAmount: budgetAmount,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const bgWarm = Color(0xFFFDFBF7);
    const brandOrange = Color(0xFFEA580C);
    const charcoal = Color(0xFF1E1B18);
    const subtextColor = Color(0xFF757069);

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
        title: Text(
          l10n.planMyVisitTitle,
          style: const TextStyle(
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
            child: Text(
              l10n.tellUsBasics,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: subtextColor,
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // STEP 1 OF 2 Header
                Text(
                  l10n.stepOneOfTwo,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: brandOrange,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),

                // Progress Bar: 50% orange, 50% beige
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: SizedBox(
                    height: 5,
                    width: double.infinity,
                    child: Row(
                      children: [
                        Expanded(
                          flex: 1,
                          child: Container(color: brandOrange),
                        ),
                        Expanded(
                          flex: 1,
                          child: Container(color: const Color(0xFFE8E2D6)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Section 1: Where are you travelling from?
                Text(
                  l10n.whereAreYouFrom,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: charcoal,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE4DFD5), width: 1.2),
                  ),
                  child: TextFormField(
                    controller: _originController,
                    textInputAction: TextInputAction.next,
                    style: const TextStyle(
                      fontSize: 15,
                      color: charcoal,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      hintText: l10n.enterCity,
                      hintStyle: const TextStyle(
                        fontSize: 14.5,
                        color: Color(0xFF9E988F),
                        fontWeight: FontWeight.w400,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: 22),

                // Section 2: How long will you stay?
                Text(
                  l10n.howLongStay,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: charcoal,
                  ),
                ),
                const SizedBox(height: 12),

                // Interactive Duration Box
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5DFC9), width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Stepper: [ - ]   5 Days   [ + ]
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildStepperButton(
                            icon: Icons.remove,
                            isEnabled: _durationDays > 1,
                            onTap: () => _setDuration(_durationDays - 1),
                          ),
                          Text(
                            '$_durationDays ${_durationDays == 1 ? l10n.day : l10n.days}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: brandOrange,
                              letterSpacing: -0.3,
                            ),
                          ),
                          _buildStepperButton(
                            icon: Icons.add,
                            isEnabled: _durationDays < 30,
                            onTap: () => _setDuration(_durationDays + 1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Slider: 1 to 30
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: brandOrange,
                          inactiveTrackColor: const Color(0xFFFFE0B2),
                          thumbColor: brandOrange,
                          overlayColor: brandOrange.withValues(alpha: 0.15),
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                        ),
                        child: Slider(
                          value: _durationDays.toDouble().clamp(1.0, 30.0),
                          min: 1.0,
                          max: 30.0,
                          divisions: 29,
                          onChanged: (val) => _setDuration(val.round()),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(l10n.minOneDay, style: const TextStyle(fontSize: 11, color: subtextColor, fontWeight: FontWeight.w500)),
                            Text(l10n.maxThirtyDays, style: const TextStyle(fontSize: 11, color: subtextColor, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Manual Input Field
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.customDays,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: charcoal,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 75,
                            child: TextField(
                              key: const Key('duration_manual_input'),
                              controller: _durationInputController,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: brandOrange,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                suffixText: l10n.days,
                                suffixStyle: const TextStyle(fontSize: 11, color: subtextColor),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(color: brandOrange),
                                ),
                              ),
                              onChanged: (val) {
                                final parsed = int.tryParse(val.trim());
                                if (parsed != null && parsed >= 1 && parsed <= 30) {
                                  setState(() {
                                    _durationDays = parsed;
                                  });
                                }
                              },
                              onEditingComplete: () {
                                final parsed = int.tryParse(_durationInputController.text.trim()) ?? _durationDays;
                                _setDuration(parsed);
                                FocusScope.of(context).unfocus();
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Quick choice chips
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: _stayOptions.map((opt) {
                    final d = int.tryParse(opt.split(' ').first) ?? 2;
                    final isSel = _durationDays == d;
                    return _ChoicePill(
                      label: '$d ${d == 1 ? l10n.day : l10n.days}',
                      isSelected: isSel,
                      onTap: () => _setDuration(d),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 22),

                // Section 3: Who is travelling?
                Text(
                  l10n.whoIsTravelling,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: charcoal,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: _travelerOptions.map((opt) {
                    final isSel = _travelers == opt;
                    final label = opt == 'Solo'
                        ? l10n.solo
                        : (opt == 'Family' ? l10n.family : l10n.group);
                    return _ChoicePill(
                      label: label,
                      isSelected: isSel,
                      onTap: () => setState(() => _travelers = opt),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 22),

                // Section 4: Preferred transport (optional)
                Text(
                  l10n.preferredTransport,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: charcoal,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: _transportOptions.map((opt) {
                    final isSel = _transport == opt;
                    final label = opt == 'Train'
                        ? l10n.train
                        : (opt == 'Bus'
                            ? l10n.bus
                            : (opt == 'Car' ? l10n.car : l10n.flight));
                    return _ChoicePill(
                      label: label,
                      isSelected: isSel,
                      onTap: () => setState(() => _transport = opt),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 22),

                // Section 5: Budget
                Text(
                  l10n.budgetLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: charcoal,
                  ),
                ),
                const SizedBox(height: 12),

                // Interactive Budget Box
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5DFC9), width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        l10n.estimatedBudget,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: subtextColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Prominent Budget Amount Display
                      Text(
                        _formatIndianCurrency(_budgetAmount),
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: brandOrange,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Stepper & Slider: [ - ]   Slider   [ + ]
                      Row(
                        children: [
                          _buildStepperButton(
                            icon: Icons.remove,
                            isEnabled: _budgetAmount > 1000,
                            onTap: () => _setBudget(_budgetAmount - 1000),
                          ),
                          Expanded(
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                activeTrackColor: brandOrange,
                                inactiveTrackColor: const Color(0xFFFFE0B2),
                                thumbColor: brandOrange,
                                overlayColor: brandOrange.withValues(alpha: 0.15),
                                trackHeight: 4,
                                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                              ),
                              child: Slider(
                                value: _budgetAmount.toDouble().clamp(1000.0, 100000.0),
                                min: 1000.0,
                                max: 100000.0,
                                divisions: 99,
                                onChanged: (val) => _setBudget((val / 1000).round() * 1000),
                              ),
                            ),
                          ),
                          _buildStepperButton(
                            icon: Icons.add,
                            isEnabled: _budgetAmount < 100000,
                            onTap: () => _setBudget(_budgetAmount + 1000),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(l10n.minBudget, style: const TextStyle(fontSize: 11, color: subtextColor, fontWeight: FontWeight.w500)),
                            Text(l10n.maxBudget, style: const TextStyle(fontSize: 11, color: subtextColor, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Manual Amount Entry
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.enterCustomAmount,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: charcoal,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 110,
                            child: TextField(
                              key: const Key('budget_manual_input'),
                              controller: _budgetInputController,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: brandOrange,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                prefixText: '₹ ',
                                prefixStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: brandOrange),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(color: brandOrange),
                                ),
                              ),
                              onChanged: (val) {
                                final clean = val.replaceAll(RegExp(r'[^\d]'), '');
                                final parsed = int.tryParse(clean);
                                if (parsed != null && parsed >= 1000 && parsed <= 100000) {
                                  setState(() {
                                    _budgetAmount = parsed;
                                  });
                                }
                              },
                              onEditingComplete: () {
                                final clean = _budgetInputController.text.replaceAll(RegExp(r'[^\d]'), '');
                                final parsed = int.tryParse(clean) ?? _budgetAmount;
                                _setBudget(parsed);
                                FocusScope.of(context).unfocus();
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Quick choice chips for presets (Low, Medium, Flexible)
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: _budgetOptions.map((opt) {
                    final isSel = (opt == 'Low' && _budgetAmount == 5000) ||
                        (opt == 'Medium' && _budgetAmount == 10000) ||
                        (opt == 'Flexible' && _budgetAmount == 25000);
                    final label = opt == 'Low'
                        ? l10n.budgetLow
                        : (opt == 'Medium' ? l10n.budgetMedium : l10n.budgetFlexible);
                    return _ChoicePill(
                      label: label,
                      isSelected: isSel,
                      onTap: () {
                        if (opt == 'Low') {
                          _setBudget(5000);
                        } else if (opt == 'Medium') {
                          _setBudget(10000);
                        } else if (opt == 'Flexible') {
                          _setBudget(25000);
                        }
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),

                // Info Callout Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3ECE1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    l10n.personalizeNote,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF6E6860),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // Primary CTA Button: Create my plan →
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleCreatePlan,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: brandOrange,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: brandOrange.withValues(alpha: 0.6),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            l10n.createMyPlan,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 14),

                // Footer Text
                Center(
                  child: Text(
                    l10n.suggestedNotBookings,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF8C867D),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepperButton({
    required IconData icon,
    required bool isEnabled,
    required VoidCallback onTap,
  }) {
    const brandOrange = Color(0xFFEA580C);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isEnabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: isEnabled ? const Color(0xFFFFF3E0) : const Color(0xFFF7F4EE),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isEnabled ? brandOrange.withValues(alpha: 0.3) : const Color(0xFFE5DFC9),
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 18,
            color: isEnabled ? brandOrange : const Color(0xFFB0A99F),
          ),
        ),
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ChoicePill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const brandOrange = Color(0xFFEA580C);
    const unselectedBg = Color(0xFFF2ECE1);
    const charcoal = Color(0xFF2C2724);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? brandOrange : unselectedBg,
            borderRadius: BorderRadius.circular(24),
            boxShadow: isSelected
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
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : charcoal,
            ),
          ),
        ),
      ),
    );
  }
}
