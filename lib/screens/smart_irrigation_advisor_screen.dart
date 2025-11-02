import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class SmartIrrigationAdvisorScreen extends StatefulWidget {
  const SmartIrrigationAdvisorScreen({super.key});

  @override
  State<SmartIrrigationAdvisorScreen> createState() =>
      _SmartIrrigationAdvisorScreenState();
}

class _SmartIrrigationAdvisorScreenState
    extends State<SmartIrrigationAdvisorScreen> {
  String? selectedCity;
  String weatherInfo = "";
  String irrigationAdvice = "";

  final Map<String, Map<String, double>> cities = {
    "Tunis": {"lat": 36.8065, "lon": 10.1815},
    "Ariana": {"lat": 36.8665, "lon": 10.1647},
    "Béja": {"lat": 36.7333, "lon": 9.1833},
    "Ben Arous": {"lat": 36.7531, "lon": 10.2189},
    "Bizerte": {"lat": 37.2744, "lon": 9.8739},
    "Gabès": {"lat": 33.8815, "lon": 10.0982},
    "Gafsa": {"lat": 34.425, "lon": 8.7842},
    "Jendouba": {"lat": 36.5, "lon": 8.7833},
    "Kairouan": {"lat": 35.6781, "lon": 10.0963},
    "Kasserine": {"lat": 35.167, "lon": 8.833},
    "Kebili": {"lat": 33.707, "lon": 8.971},
    "La Manouba": {"lat": 36.8065, "lon": 10.0992},
    "Le Kef": {"lat": 36.1822, "lon": 8.7147},
    "Mahdia": {"lat": 35.5047, "lon": 11.0622},
    "Médenine": {"lat": 33.3548, "lon": 10.5055},
    "Monastir": {"lat": 35.7833, "lon": 10.8333},
    "Nabeul": {"lat": 36.45, "lon": 10.7333},
    "Sfax": {"lat": 34.7406, "lon": 10.7603},
    "Sidi Bouzid": {"lat": 35.0333, "lon": 9.5},
    "Siliana": {"lat": 36.0833, "lon": 9.3667},
    "Sousse": {"lat": 35.8256, "lon": 10.6369},
    "Tataouine": {"lat": 32.9333, "lon": 10.45},
    "Tozeur": {"lat": 33.9197, "lon": 8.1335},
    "Zaghouan": {"lat": 36.4, "lon": 10.1428},
  };

  Future<void> getWeather() async {
    if (selectedCity == null) return;

    setState(() {
      weatherInfo = "Chargement...";
      irrigationAdvice = "";
    });

    try {
      double lat = cities[selectedCity]!["lat"]!;
      double lon = cities[selectedCity]!["lon"]!;

      final url =
          "https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current_weather=true";
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final current = data["current_weather"];
        final temp = current["temperature"];
        final wind = current["windspeed"];

        setState(() {
          weatherInfo = "Température : $temp°C\nVent : $wind km/h";
          irrigationAdvice = _generateAdvice(temp, wind);
        });
      } else {
        setState(() {
          weatherInfo = "Erreur lors de la récupération de la météo.";
        });
      }
    } catch (e) {
      setState(() {
        weatherInfo = "Erreur : $e";
      });
    }
  }

  String _generateAdvice(double temp, double wind) {
    if (temp > 35 && wind < 15) {
      return "💧 Conseil : Arrosez tôt le matin pour éviter l’évaporation.";
    } else if (temp < 20) {
      return "🌦️ Conseil : Arrosage léger recommandé.";
    } else if (wind > 25) {
      return "🌬️ Conseil : Évitez d’arroser maintenant, trop de vent.";
    } else {
      return "✅ Conseil : Conditions normales, arrosage standard possible.";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          "Smart Irrigation Advisor",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          // ✅ Image de fond
          SizedBox.expand(
            child: Image.asset(
              'assets/images/login.png',
              fit: BoxFit.cover,
            ),
          ),

          // ✅ Contenu principal
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 60),

                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      "Choisis une ville pour obtenir les conseils d’irrigation 🌿",
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ✅ Dropdown blanc
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: "Ville",
                      labelStyle: const TextStyle(color: Colors.black),
                      filled: true,
                      fillColor: Colors.white, // Fond blanc
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    value: selectedCity,
                    hint: const Text(
                      "Sélectionne une ville",
                      style: TextStyle(color: Colors.black54),
                    ),
                    dropdownColor: Colors.white,
                    items: cities.keys.map((city) {
                      return DropdownMenuItem<String>(
                        value: city,
                        child: Text(
                          city,
                          style: const TextStyle(color: Colors.black),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedCity = value;
                      });
                    },
                  ),

                  const SizedBox(height: 16),

                  // ✅ Bouton vert
                  ElevatedButton.icon(
                    onPressed: getWeather,
                    icon: const Icon(Icons.search),
                    label: const Text("Obtenir les conseils"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ✅ Affichage météo
                  if (weatherInfo.isNotEmpty)
                    Card(
                      color: Colors.green.shade50.withOpacity(0.8),
                      margin: const EdgeInsets.symmetric(vertical: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          weatherInfo,
                          style: const TextStyle(fontSize: 18),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),

                  // ✅ Affichage conseil
                  if (irrigationAdvice.isNotEmpty)
                    Card(
                      color: Colors.blue.shade50.withOpacity(0.8),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          irrigationAdvice,
                          style: const TextStyle(fontSize: 18),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
