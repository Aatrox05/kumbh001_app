import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';
import '../../../core/network/connectivity_service.dart';
import '../services/voice_assistant_service.dart';

/// Explicit 12-state state machine as required for production voice assistant
enum AssistantState {
  idle,                 // 1. Idle
  initializingMic,      // 2. Initializing microphone
  listening,            // 3. Listening
  recognizingSpeech,    // 4. Recognizing speech
  processingQuestion,   // 5. Processing question
  fetchingOnlineAnswer, // 6. Fetching online answer
  usingLocalKnowledge,  // 7. Using local knowledge
  speakingResponse,     // 8. Speaking response
  completed,            // 9. Completed
  permissionDenied,     // 10. Permission denied
  recognitionFailure,   // 11. Recognition failure
  aiServiceUnavailable,// 12. AI service unavailable
}

class VoiceAssistantModal extends ConsumerStatefulWidget {
  const VoiceAssistantModal({super.key});

  @override
  ConsumerState<VoiceAssistantModal> createState() =>
      _VoiceAssistantModalState();
}

class _VoiceAssistantModalState extends ConsumerState<VoiceAssistantModal>
    with SingleTickerProviderStateMixin {
  late VoiceAssistantService _voiceService;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  AssistantState _state = AssistantState.idle;
  String _currentText = '';
  String _responseText = '';
  String _detectedLanguage = 'English';
  String _selectedLanguageMode = 'Auto'; // Auto, Marathi, Hindi, English
  String _errorMessage = '';
  String _answerProvenance = ''; // 'online_ai' or 'local_knowledge'
  bool _isOnline = true;
  bool _isTtsActive = false;
  Timer? _idleResetTimer;
  int _queryGeneration = 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.25).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _initializeAssistant();
  }

  Future<void> _initializeAssistant() async {
    _voiceService = VoiceAssistantService(ref.read(dioClientProvider));

    // Determine initial language based on the user's active app locale
    final appLocale = ref.read(localeProvider);
    if (appLocale.languageCode == 'mr') {
      _selectedLanguageMode = 'Marathi';
      _detectedLanguage = 'Marathi';
    } else if (appLocale.languageCode == 'hi') {
      _selectedLanguageMode = 'Hindi';
      _detectedLanguage = 'Hindi';
    } else {
      _selectedLanguageMode = 'Auto';
      _detectedLanguage = 'English';
    }

    try {
      final connectivity = ConnectivityService();
      _isOnline = await connectivity.hasConnection();
    } catch (_) {
      _isOnline = true;
    }

    if (mounted) {
      setState(() {
        _state = AssistantState.idle;
      });
    }
  }

  @override
  void dispose() {
    _queryGeneration++;
    _idleResetTimer?.cancel();
    _pulseController.dispose();
    _voiceService.dispose();
    super.dispose();
  }

  void _scheduleIdleReset({int seconds = 6}) {
    _idleResetTimer?.cancel();
    _idleResetTimer = Timer(Duration(seconds: seconds), () {
      if (mounted) {
        setState(() {
          if (_state == AssistantState.completed ||
              _state == AssistantState.recognitionFailure ||
              _state == AssistantState.aiServiceUnavailable) {
            _state = AssistantState.idle;
          }
        });
      }
    });
  }

  /// Resolves the speech recognition locale ID
  Future<String> _getSpeechLocaleId() async {
    if (_selectedLanguageMode == 'Marathi') {
      return await _voiceService.resolveLocale('Marathi');
    } else if (_selectedLanguageMode == 'Hindi') {
      return await _voiceService.resolveLocale('Hindi');
    } else if (_selectedLanguageMode == 'English') {
      return await _voiceService.resolveLocale('English');
    }
    // Auto mode: use detected or default to Hindi/Marathi if available, else English
    return await _voiceService.resolveLocale(_detectedLanguage);
  }

  /// Primary button click handler: handles start, stop, cancel, and speaking interruption
  Future<void> _handleMicButtonTap() async {
    _idleResetTimer?.cancel();

    // 1. If currently speaking response: interrupt and stop speaking
    if (_state == AssistantState.speakingResponse) {
      _queryGeneration++;
      await _voiceService.stopSpeaking();
      if (mounted) {
        setState(() {
          _isTtsActive = false;
          _state = AssistantState.completed;
        });
        _scheduleIdleReset(seconds: 4);
      }
      return;
    }

    // 2. If currently listening or recognizing: finish and process immediately
    if (_state == AssistantState.listening || _state == AssistantState.recognizingSpeech) {
      await _voiceService.stopListening();
      return;
    }

    // 3. If currently processing or fetching: do not interrupt ongoing computation
    if (_state == AssistantState.processingQuestion ||
        _state == AssistantState.fetchingOnlineAnswer ||
        _state == AssistantState.usingLocalKnowledge ||
        _state == AssistantState.initializingMic) {
      return;
    }

    // 4. Otherwise: start new listening session
    await _startListening();
  }

  Future<void> _startListening() async {
    _queryGeneration++;
    _idleResetTimer?.cancel();
    await _voiceService.stopSpeaking();

    setState(() {
      _state = AssistantState.initializingMic;
      _currentText = '';
      _responseText = '';
      _errorMessage = '';
      _answerProvenance = '';
    });

    // Check hardware & permission
    final initialized = await _voiceService.initialize();
    if (!initialized) {
      final hasPerm = await _voiceService.hasPermission;
      if (!hasPerm) {
        if (mounted) {
          setState(() {
            _state = AssistantState.permissionDenied;
            _errorMessage = 'Microphone permission is required for voice guidance. Please allow access.';
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _state = AssistantState.recognitionFailure;
            _errorMessage = 'Speech recognition hardware is unavailable on this device.';
          });
          _scheduleIdleReset(seconds: 5);
        }
      }
      return;
    }

    // Transition to listening
    if (!mounted) return;
    setState(() {
      _state = AssistantState.listening;
    });
    _pulseController.repeat(reverse: true);

    try {
      final connectivity = ConnectivityService();
      _isOnline = await connectivity.hasConnection();

      final targetLocale = await _getSpeechLocaleId();

      final result = await _voiceService.startListening(
        localeId: targetLocale,
        onInterimResult: (words, confidence) {
          if (mounted && words.trim().isNotEmpty) {
            setState(() {
              _state = AssistantState.recognizingSpeech;
              _currentText = words;
              if (_selectedLanguageMode == 'Auto') {
                _detectedLanguage = LanguageDetector.detectLanguage(words);
              }
            });
          }
        },
      );

      _pulseController.stop();
      _pulseController.value = 1.0;

      final recognizedText = (result['text'] as String? ?? '').trim();
      final language = result['language'] as String? ?? _detectedLanguage;

      if (!mounted) return;

      setState(() {
        _currentText = recognizedText;
        if (_selectedLanguageMode == 'Auto') {
          _detectedLanguage = language;
        }
      });

      if (recognizedText.isEmpty) {
        setState(() {
          _state = AssistantState.recognitionFailure;
          _errorMessage = "No speech detected. Please tap the microphone and speak again.";
        });
        _scheduleIdleReset(seconds: 5);
        return;
      }

      await _processQuery(recognizedText);
    } catch (e) {
      _pulseController.stop();
      _pulseController.value = 1.0;
      final msg = e.toString().toLowerCase();

      if (!mounted) return;

      if (msg.contains('permission') || msg.contains('denied')) {
        setState(() {
          _state = AssistantState.permissionDenied;
          _errorMessage = 'Microphone permission was denied. Please enable it in device settings.';
        });
      } else {
        setState(() {
          _state = AssistantState.recognitionFailure;
          _errorMessage = "Could not recognize speech. Please tap the microphone to try again.";
        });
        _scheduleIdleReset(seconds: 5);
      }
    }
  }

  Future<void> _processQuery(String query) async {
    final int gen = _queryGeneration;
    setState(() {
      _state = AssistantState.processingQuestion;
    });

    bool queryOnline = true;
    try {
      final connectivity = ConnectivityService();
      queryOnline = await connectivity.hasConnection();
      _isOnline = queryOnline;
    } catch (_) {}

    if (!mounted || gen != _queryGeneration) return;

    // Indicate fetching online vs local knowledge
    if (queryOnline) {
      setState(() {
        _state = AssistantState.fetchingOnlineAnswer;
      });
    } else {
      setState(() {
        _state = AssistantState.usingLocalKnowledge;
      });
    }

    try {
      final effectiveLang = (_selectedLanguageMode == 'Auto')
          ? _detectedLanguage
          : _selectedLanguageMode;

      final response = await _voiceService.processQuery(query, effectiveLang);
      final text = response['text'] as String? ?? '';
      final lang = response['language'] as String? ?? effectiveLang;
      final source = response['source'] as String? ?? 'local_knowledge';
      final confidence = response['confidence'] as double? ?? 0.8;

      if (!mounted || gen != _queryGeneration) return;

      // Handle service totally unavailable
      if (text.isEmpty || confidence <= 0.0) {
        setState(() {
          _state = AssistantState.aiServiceUnavailable;
          _errorMessage = text.isNotEmpty
              ? text
              : 'Verified Kumbh information for this specific query is unavailable. Please call Helpline 1924.';
          _responseText = _errorMessage;
          _detectedLanguage = lang;
          _answerProvenance = 'helpline_referral';
        });
        _scheduleIdleReset(seconds: 8);
        return;
      }

      if (!mounted || gen != _queryGeneration) return;

      setState(() {
        _responseText = text;
        _detectedLanguage = lang;
        _answerProvenance = (source == 'online_ai') ? 'online_ai' : 'local_knowledge';
        _state = AssistantState.speakingResponse;
        _isTtsActive = true;
      });

      // Play audio response via TTS
      final spoken = await _voiceService.speak(text, lang);

      if (!mounted || gen != _queryGeneration) return;

      setState(() {
        _isTtsActive = false;
        _state = AssistantState.completed;
        if (!spoken) {
          // Speech output unavailable on this device voice engine, text is clearly displayed
          debugPrint('[VoiceAssistantModal] TTS voice was unavailable; text response displayed.');
        }
      });
      _scheduleIdleReset(seconds: 6);
    } catch (e) {
      if (mounted && gen == _queryGeneration) {
        setState(() {
          _state = AssistantState.aiServiceUnavailable;
          _errorMessage = 'Could not generate answer. Please contact 24x7 Helpline 1924.';
          _responseText = _errorMessage;
        });
        _scheduleIdleReset(seconds: 6);
      }
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // UI Display Strings & Colors for all 12 States
  // ───────────────────────────────────────────────────────────────────────────

  String _getStateStatusLabel() {
    switch (_state) {
      case AssistantState.idle:
        return 'Ready • Tap microphone to speak';
      case AssistantState.initializingMic:
        return 'Initializing microphone...';
      case AssistantState.listening:
        return 'Listening... Tap to finish';
      case AssistantState.recognizingSpeech:
        return 'Hearing you clearly...';
      case AssistantState.processingQuestion:
        return 'Processing your question...';
      case AssistantState.fetchingOnlineAnswer:
        return 'Connecting to Online AI...';
      case AssistantState.usingLocalKnowledge:
        return 'Using Verified Local Knowledge...';
      case AssistantState.speakingResponse:
        return 'Speaking response aloud • Tap to stop';
      case AssistantState.completed:
        return 'Answer complete • Tap to ask again';
      case AssistantState.permissionDenied:
        return 'Microphone permission required';
      case AssistantState.recognitionFailure:
        return 'Recognition failed • Tap to retry';
      case AssistantState.aiServiceUnavailable:
        return 'Helpline assistance available';
    }
  }

  Color _getButtonColor() {
    switch (_state) {
      case AssistantState.listening:
      case AssistantState.recognizingSpeech:
        return Colors.red.shade600;
      case AssistantState.initializingMic:
      case AssistantState.processingQuestion:
      case AssistantState.fetchingOnlineAnswer:
      case AssistantState.usingLocalKnowledge:
        return Colors.amber.shade800;
      case AssistantState.speakingResponse:
        return Colors.green.shade600;
      case AssistantState.completed:
      case AssistantState.idle:
        return const Color(0xFFEA7A1A);
      case AssistantState.permissionDenied:
      case AssistantState.recognitionFailure:
      case AssistantState.aiServiceUnavailable:
        return Colors.grey.shade700;
    }
  }

  Color _getHeaderColor() {
    switch (_state) {
      case AssistantState.listening:
      case AssistantState.recognizingSpeech:
        return Colors.red.shade700;
      case AssistantState.fetchingOnlineAnswer:
      case AssistantState.usingLocalKnowledge:
      case AssistantState.processingQuestion:
        return Colors.orange.shade800;
      case AssistantState.speakingResponse:
        return Colors.green.shade700;
      default:
        return const Color(0xFFEA7A1A);
    }
  }

  IconData _getButtonIcon() {
    switch (_state) {
      case AssistantState.listening:
      case AssistantState.recognizingSpeech:
        return Icons.stop;
      case AssistantState.initializingMic:
        return Icons.mic;
      case AssistantState.processingQuestion:
      case AssistantState.fetchingOnlineAnswer:
      case AssistantState.usingLocalKnowledge:
        return Icons.hourglass_top;
      case AssistantState.speakingResponse:
        return Icons.stop; // Allows user to interrupt TTS
      case AssistantState.permissionDenied:
        return Icons.mic_off;
      case AssistantState.recognitionFailure:
      case AssistantState.aiServiceUnavailable:
        return Icons.refresh;
      case AssistantState.completed:
      case AssistantState.idle:
        return Icons.mic;
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Build Method
  // ───────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      height: MediaQuery.of(context).size.height * 0.84,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // 1. Header Bar
          _buildHeaderBar(),

          // 2. Language Selection Pills Bar
          _buildLanguageSelectionBar(),

          // 3. Scrollable Content Area
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_state == AssistantState.permissionDenied ||
                      _state == AssistantState.recognitionFailure ||
                      _state == AssistantState.aiServiceUnavailable)
                    _buildErrorCard(),

                  if (_currentText.isNotEmpty) _buildUserQueryCard(),

                  if (_responseText.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _buildResponseCard(),
                  ],

                  if (_currentText.isEmpty &&
                      _responseText.isEmpty &&
                      _state != AssistantState.permissionDenied &&
                      _state != AssistantState.recognitionFailure)
                    _buildIdleSuggestions(),
                ],
              ),
            ),
          ),

          // 4. Anchored Bottom Control Bar (mobile safe)
          _buildBottomControlBar(),
        ],
      ),
    );
  }

  Widget _buildHeaderBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _getHeaderColor(),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Row(
        children: [
          ScaleTransition(
            scale: (_state == AssistantState.listening || _state == AssistantState.recognizingSpeech)
                ? _pulseAnimation
                : const AlwaysStoppedAnimation(1.0),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.temple_hindu, size: 24, color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kumbh Voice Assistant',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _isOnline ? 'Online • Marathi, Hindi & English' : 'Offline Mode • Local Verified Knowledge',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white, size: 24),
            onPressed: () => Navigator.pop(context),
            tooltip: 'Close',
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageSelectionBar() {
    final modes = ['Auto', 'मराठी', 'हिंदी', 'English'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: const Color(0xFFFFF6ED),
      child: Row(
        children: [
          const Icon(Icons.translate, size: 16, color: Color(0xFFEA7A1A)),
          const SizedBox(width: 8),
          const Text(
            'Language:',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: modes.map((mode) {
                  final isSelected = (_selectedLanguageMode == mode);
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(mode),
                      selected: isSelected,
                      selectedColor: const Color(0xFFEA7A1A),
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : const Color(0xFFEA7A1A),
                      ),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isSelected ? const Color(0xFFEA7A1A) : const Color(0xFFFFCC80),
                        ),
                      ),
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _selectedLanguageMode = mode;
                            if (mode == 'मराठी') _detectedLanguage = 'Marathi';
                            if (mode == 'हिंदी') _detectedLanguage = 'Hindi';
                            if (mode == 'English') _detectedLanguage = 'English';
                          });
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserQueryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.person, size: 16, color: Colors.grey),
                  SizedBox(width: 6),
                  Text('You asked:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEA7A1A).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _detectedLanguage,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFEA7A1A)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _currentText,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _buildResponseCard() {
    final isOnlineAnswer = (_answerProvenance == 'online_ai');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFCC80), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    _isTtsActive ? Icons.volume_up : Icons.verified,
                    size: 16,
                    color: const Color(0xFFEA7A1A),
                  ),
                  const SizedBox(width: 6),
                  const Text('Assistant:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFEA7A1A))),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isOnlineAnswer ? Colors.green.shade50 : Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: isOnlineAnswer ? Colors.green.shade300 : Colors.orange.shade300),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(isOnlineAnswer ? Icons.cloud_done : Icons.storage, size: 12, color: isOnlineAnswer ? Colors.green.shade700 : Colors.orange.shade800),
                    const SizedBox(width: 4),
                    Text(
                      isOnlineAnswer ? 'Online AI' : 'Verified Local DB',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isOnlineAnswer ? Colors.green.shade800 : Colors.orange.shade900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _responseText,
            style: const TextStyle(fontSize: 14.5, height: 1.45, color: Colors.black87),
          ),
          if (_isTtsActive) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.green.shade700),
                ),
                const SizedBox(width: 6),
                Text(
                  'Speaking aloud in $_detectedLanguage...',
                  style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.green.shade800),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    IconData icon = Icons.info_outline;
    Color bg = Colors.red.shade50;
    Color border = Colors.red.shade200;
    Color textCol = Colors.red.shade800;

    if (_state == AssistantState.permissionDenied) {
      icon = Icons.mic_off;
    } else if (_state == AssistantState.aiServiceUnavailable) {
      bg = Colors.orange.shade50;
      border = Colors.orange.shade200;
      textCol = Colors.orange.shade900;
      icon = Icons.phone_in_talk;
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: textCol, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage.isNotEmpty ? _errorMessage : 'Unable to complete voice request.',
              style: TextStyle(color: textCol, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdleSuggestions() {
    return Column(
      children: [
        const SizedBox(height: 16),
        Icon(Icons.record_voice_over_outlined, size: 48, color: Colors.orange.shade200),
        const SizedBox(height: 12),
        const Text(
          'Frequently Asked Pilgrimage Questions:',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey),
        ),
        const SizedBox(height: 10),
        _buildSuggestionChip('रामकुंड बद्दल माहिती द्या (मराठी)', query: 'रामकुंड बद्दल माहिती द्या', lang: 'Marathi'),
        _buildSuggestionChip('रामकुंड के बारे में बताओ (हिंदी)', query: 'रामकुंड के बारे में बताओ', lang: 'Hindi'),
        _buildSuggestionChip('Tell me about Ramkund (English)', query: 'Tell me about Ramkund.', lang: 'English'),
        _buildSuggestionChip('Kumbh 24x7 Helpline: 1924', query: 'Emergency Helpline 1924', lang: 'English'),
      ],
    );
  }

  Widget _buildSuggestionChip(String label, {required String query, required String lang}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        onTap: () {
          setState(() {
            _currentText = query;
            _detectedLanguage = lang;
          });
          _processQuery(query);
        },
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF6ED),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFFFCC80)),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFFEA7A1A)),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomControlBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 10, bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 4,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _getStateStatusLabel(),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: _getButtonColor(),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Center(
              child: GestureDetector(
                onTap: _handleMicButtonTap,
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: _getButtonColor(),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(_getButtonIcon(), size: 30, color: Colors.white),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              (_state == AssistantState.speakingResponse)
                  ? 'Tap button to stop speaking'
                  : (_state == AssistantState.listening || _state == AssistantState.recognizingSpeech)
                      ? 'Tap button to finish speaking'
                      : 'Tap button to ask a question',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
