import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../global/config.dart';

class DeviceService {
  final String deviceId = "ESP32-01";

  // Envoie la commande ON/OFF au backend
  Future<bool> sendCommand(String command) async {
    final url = Uri.parse("${AppConfig.baseUrl}/devices/control"); // ✅ endpoint corrigé
    final body = jsonEncode({
      "deviceId": deviceId,
      "command": command,
    });

    final headers = {"Content-Type": "application/json"};

    try {
      final response = await http.post(url, headers: headers, body: body);
      if (response.statusCode == 201 || response.statusCode == 200) {
        print("Commande envoyée: $command");
        return true;
      } else {
        print("Erreur HTTP ${response.statusCode}");
      }
    } catch (e) {
      print("Erreur envoi commande: $e");
    }
    return false;
  }

  // Récupère les commandes en attente pour l'ESP32
  Future<List<Map<String, dynamic>>> getPendingCommands() async {
    final url = Uri.parse("${AppConfig.baseUrl}/devices/commands?deviceId=$deviceId");
    final headers = {"Content-Type": "application/json"};

    try {
      final response = await http.get(url, headers: headers);
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        print("Erreur HTTP ${response.statusCode} lors de la récupération");
      }
    } catch (e) {
      print("Erreur récupération commandes: $e");
    }
    return [];
  }
}
