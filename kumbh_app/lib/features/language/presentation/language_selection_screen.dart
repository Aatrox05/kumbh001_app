import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kumbh_app/bootstrap/app_startup.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';
import 'package:kumbh_app/app/providers.dart';
import 'package:kumbh_app/features/common/kumbh_vector_graphics.dart';

class LanguageSelectionScreen extends ConsumerStatefulWidget {
  const LanguageSelectionScreen({super.key});

  @override
  ConsumerState<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends ConsumerState<LanguageSelectionScreen> {
  static const Color brandOrange = Color(0xFFEA580C);

  static const List<List<String>> languageRows = [
    ['English', 'हिंदी', 'मराठी'],
    ['ગુજરાતી', 'ಕನ್ನಡ', 'বাংলা'],
    ['മലയാളം', 'తెలుగు'],
  ];

  static const Map<String, String> languageMap = {
    'English': 'en',
    'हिंदी': 'hi',
    'मराठी': 'mr',
    'ગુજરાતી': 'gu',
    'ಕನ್ನಡ': 'kn',
    'বাংলা': 'bn',
    'മലയാളം': 'ml',
    'తెలుగు': 'te',
  };

  String? _selected;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final currentLocale = ref.read(localeProvider);
      final currentCode = currentLocale.languageCode;

      final entry = languageMap.entries.firstWhere(
        (e) => e.value == currentCode,
        orElse: () => languageMap.entries.first,
      );
      setState(() {
        _selected = entry.key;
      });
    });
  }

  Future<void> _handleLanguageSelect(String lang) async {
    setState(() {
      _selected = lang;
    });

    final nav = Navigator.of(context);
    final code = languageMap[lang] ?? 'en';
    await ref.read(localeProvider.notifier).setLocale(code);
    try {
      await globalPrefs.setBool('onboarding_completed', true);
      await globalPrefs.setBool('has_selected_language', true);
    } catch (_) {}

    if (mounted) {
      nav.pushReplacementNamed(
        '/language_selected',
        arguments: lang,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: brandOrange,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // White circular emblem with Trishul & Kalash
                        Container(
                          width: 130,
                          height: 130,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const ClipOval(
                            child: KumbhEmblem(
                              size: 114,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 36),

                        // Title: Choose your Language
                        Text(
                          l10n?.chooseYourLanguage ?? 'Choose your Language',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.3,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 32),

                        // Language Pill Rows (Matches Screenshot 1 exactly)
                        for (final row in languageRows) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: row.map((lang) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
                                child: _LanguagePill(
                                  label: lang,
                                  selected: _selected == lang,
                                  onTap: () => _handleLanguageSelect(lang),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // Footer
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Center(
                  child: Text(
                    'Power by IronPixel',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LanguageSelectedScreen extends StatefulWidget {
  final String selectedLanguage;
  const LanguageSelectedScreen({super.key, required this.selectedLanguage});

  @override
  State<LanguageSelectedScreen> createState() => _LanguageSelectedScreenState();
}

class _LanguageSelectedScreenState extends State<LanguageSelectedScreen> {
  static const Color brandOrange = Color(0xFFEA580C);

  static const List<List<String>> languageRows = [
    ['English', 'हिंदी', 'मराठी'],
    ['ગુજરાતી', 'ಕನ್ನಡ', 'বাংলা'],
    ['മലയാളം', 'తెలుగు'],
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 60), () {
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/home', arguments: widget.selectedLanguage);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: brandOrange,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 130,
                          height: 130,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                          ),
                          child: const ClipOval(
                            child: KumbhEmblem(size: 114, color: Colors.white),
                          ),
                        ),
                        const SizedBox(height: 36),
                        Text(
                          l10n?.chooseYourLanguage ?? 'Choose your Language',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 32),
                        for (final row in languageRows) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: row.map((lang) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
                                child: _LanguagePill(
                                  label: lang,
                                  selected: widget.selectedLanguage == lang,
                                  onTap: () {},
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Center(
                  child: Text(
                    'Power by IronPixel',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguagePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LanguagePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const Color brandOrange = Color(0xFFEA580C);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minWidth: 92, minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: selected ? Colors.white : Colors.transparent,
            border: Border.all(
              color: Colors.white,
              width: 1.8,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    )
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: selected ? brandOrange : Colors.white,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ),
    );
  }
}
