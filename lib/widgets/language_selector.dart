import 'package:flutter/material.dart';

import '../../controllers/locale_controller.dart';

class LanguageSelector extends StatelessWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: localeController,
      builder: (context, currentLocale, child) {
        return DropdownButton<String>(
          value: currentLocale.languageCode,
          underline: const SizedBox(),
          icon: const Icon(Icons.language, color: Colors.amber),
          items: const [
            DropdownMenuItem(value: 'pt', child: Text('PT')),
            DropdownMenuItem(value: 'en', child: Text('EN')),
          ],
          onChanged: (String? newLanguage) {
            if (newLanguage != null) {
              localeController.setLocale(Locale(newLanguage));
            }
          },
        );
      },
    );
  }
}