import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalizationProvider extends ChangeNotifier {
  Map<String, String> _localizedStrings = {};
  Locale _locale = const Locale('en');

  Locale get locale => _locale;

  Future<void> load(Locale locale) async {
    _locale = locale;
    try {
      // Charger le fichier JSON de langue
      String jsonString = await rootBundle.loadString('assets/lang/${locale.languageCode}.json');
      Map<String, dynamic> jsonMap = json.decode(jsonString);
      _localizedStrings = jsonMap.map((key, value) => MapEntry(key, value.toString()));
    } catch (e) {
      print('Erreur lors du chargement de la langue: $e');
      _localizedStrings = {};
    }

    // Sauvegarder la langue choisie
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', locale.languageCode);

    notifyListeners();
  }

  String translate(String key) {
    return _localizedStrings[key] ?? '** $key not found';
  }
}
