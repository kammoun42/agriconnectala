import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:jwt_decode/jwt_decode.dart';

import '../../global/constants.dart'; // n'oublie pas d'ajouter cette dépendance dans pubspec.yaml

class AuthService {
  final _storage = const FlutterSecureStorage();

  // Change l'URL si tu testes sur un vrai téléphone

  // 🔐 Inscription avec username
  Future<bool> signUp(String email, String password, String username) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'email': email,
          'password': password,
        }),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final token = data['token'];

        // Stocker token
        await _storage.write(key: 'token', value: token);

        // Décoder token pour récupérer email et username
        Map<String, dynamic> payload = Jwt.parseJwt(token);
        final storedUsername = payload['username'] ?? '';
        final storedEmail = payload['email'] ?? '';

        // Stocker email et username localement
        await _storage.write(key: 'username', value: storedUsername);
        await _storage.write(key: 'email', value: storedEmail);

        return true;
      } else {
        print('Erreur d’inscription: ${response.body}');
        return false;
      }
    } catch (e) {
      print('Erreur d’inscription : $e');
      return false;
    }
  }

  // 🔐 Connexion
  Future<bool> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final token = data['token'];

        // Stocker token
        await _storage.write(key: 'token', value: token);

        // Décoder token pour récupérer email et username
        Map<String, dynamic> payload = Jwt.parseJwt(token);
        final storedUsername = payload['username'] ?? '';
        final storedEmail = payload['email'] ?? '';

        // Stocker email et username localement
        await _storage.write(key: 'username', value: storedUsername);
        await _storage.write(key: 'email', value: storedEmail);

        return true;
      } else {
        print('Connection error : ${response.body}');
        return false;
      }
    } catch (e) {
      print('Connection error : $e');
      return false;
    }
  }

  // 🔓 Déconnexion
  Future<void> logout() async {
    await _storage.delete(key: 'token');
    await _storage.delete(key: 'username');
    await _storage.delete(key: 'email');
  }

  // 🔍 Vérifier si connecté
  Future<bool> isLoggedIn() async {
    final token = await _storage.read(key: 'token');
    return token != null;
  }

  // 📦 Lire le token
  Future<String?> getToken() async {
    return await _storage.read(key: 'token');
  }

  // 📤 Lire le username stocké
  Future<String?> getUsername() async {
    return await _storage.read(key: 'username');
  }

  // 📤 Lire l'email stocké
  Future<String?> getEmail() async {
    return await _storage.read(key: 'email');
  }
}
