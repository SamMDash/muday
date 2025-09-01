import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/localization_service.dart';

// Language state provider
final languageProvider = StateNotifierProvider<LanguageNotifier, String>((ref) {
  return LanguageNotifier();
});

class LanguageNotifier extends StateNotifier<String> {
  LanguageNotifier() : super('en') {
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLanguage = prefs.getString('app_language') ?? 'en';
    state = savedLanguage;
  }

  Future<void> changeLanguage(String languageCode) async {
    state = languageCode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', languageCode);
  }
}

class LanguageSelectionScreen extends ConsumerWidget {
  const LanguageSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLanguage = ref.watch(languageProvider);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(LocalizationService.translate('language', currentLanguage)),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: LocalizationService.supportedLanguageCodes.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final languageCode = LocalizationService.supportedLanguageCodes[index];
          final languageName = LocalizationService.languageNames[languageCode]!;
          final isSelected = currentLanguage == languageCode;
          
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _getLanguageColor(languageCode),
              ),
              child: Center(
                child: Text(
                  _getLanguageFlag(languageCode),
                  style: const TextStyle(fontSize: 20),
                ),
              ),
            ),
            title: Text(
              languageName,
              style: TextStyle(
                fontSize: 16,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            subtitle: Text(
              _getLanguageSubtitle(languageCode),
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            trailing: isSelected
                ? Icon(
                    Icons.check_circle,
                    color: Theme.of(context).primaryColor,
                  )
                : const Icon(
                    Icons.radio_button_unchecked,
                    color: Colors.grey,
                  ),
            onTap: () async {
              await ref.read(languageProvider.notifier).changeLanguage(languageCode);
              
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      LocalizationService.translate('success', languageCode),
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
          );
        },
      ),
    );
  }

  String _getLanguageFlag(String languageCode) {
    switch (languageCode) {
      case 'en':
        return '🇺🇸';
      case 'es':
        return '🇪🇸';
      case 'fr':
        return '🇫🇷';
      default:
        return '🌐';
    }
  }

  Color _getLanguageColor(String languageCode) {
    switch (languageCode) {
      case 'en':
        return Colors.blue[50]!;
      case 'es':
        return Colors.red[50]!;
      case 'fr':
        return Colors.blue[50]!;
      default:
        return Colors.grey[50]!;
    }
  }

  String _getLanguageSubtitle(String languageCode) {
    switch (languageCode) {
      case 'en':
        return 'United States';
      case 'es':
        return 'España';
      case 'fr':
        return 'France';
      default:
        return '';
    }
  }
}