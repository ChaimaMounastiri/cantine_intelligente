// lib/services/api_service.dart
// Service HTTP qui communique avec le backend Node.js
// Remplace les appels Firebase directs du côté Flutter

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/student.dart';
import '../models/menu.dart';

import 'package:flutter/foundation.dart' show kIsWeb;

class ApiService {
  // ─── Configuration ────────────────────────────────────────────────────────
  static const String _baseUrl = kIsWeb 
      ? 'http://localhost:3000/api' 
      : 'http://192.168.252.5:3000/api';
  static const Duration _timeout = Duration(seconds: 15);

  // ─── Token JWT ────────────────────────────────────────────────────────────
  static String? _token;

  static Future<String?> getToken() async {
    if (_token != null) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('jwt_token');
    return _token;
  }

  static Future<void> saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('jwt_token', token);
  }

  static Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
  }

  // ─── Headers ──────────────────────────────────────────────────────────────
  static Future<Map<String, String>> _authHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ─── Méthodes HTTP de base ───────────────────────────────────────────────
  static Future<Map<String, dynamic>> _get(String path) async {
    final headers = await _authHeaders();
    final uri = Uri.parse('$_baseUrl$path');
    try {
      final response = await http.get(uri, headers: headers).timeout(_timeout);
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Serveur inaccessible. Vérifiez votre connexion.');
    } on HttpException {
      throw ApiException('Erreur réseau.');
    }
  }

  static Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    final headers = await _authHeaders();
    final uri = Uri.parse('$_baseUrl$path');
    try {
      final response = await http
          .post(uri, headers: headers, body: jsonEncode(body))
          .timeout(_timeout);
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Serveur inaccessible. Vérifiez votre connexion.');
    }
  }

  static Map<String, dynamic> _handleResponse(http.Response response) {
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }
    throw ApiException(body['message'] ?? 'Erreur ${response.statusCode}', statusCode: response.statusCode);
  }

  // ─── AUTH ─────────────────────────────────────────────────────────────────

  /// Connexion étudiant — retourne Student + sauvegarde JWT
  static Future<Student> login(String studentCode, String pin) async {
    final data = await _post('/auth/login', {'studentCode': studentCode, 'pin': pin});
    await saveToken(data['token'] as String);
    return Student.fromJson(data['student'] as Map<String, dynamic>);
  }

  /// Déconnexion — supprime le JWT local
  static Future<void> logout() async {
    await clearToken();
  }

  /// Récupère le profil actualisé de l'étudiant connecté
  static Future<Student> getMyProfile() async {
    final data = await _get('/auth/me');
    return Student.fromJson(data['student'] as Map<String, dynamic>);
  }

  /// Enregistre le token FCM pour les notifications push
  static Future<void> updateFcmToken(String fcmToken) async {
    await _post('/auth/fcm-token', {'fcmToken': fcmToken});
  }

  // ─── MENU ─────────────────────────────────────────────────────────────────

  /// Menu du jour
  static Future<DailyMenu> getTodayMenu() async {
    final data = await _get('/menu/today');
    return DailyMenu.fromJson(data['menu'] as Map<String, dynamic>);
  }

  // ─── RÉSERVATION ──────────────────────────────────────────────────────────

  /// Crée une réservation (débite le solde côté serveur)
  static Future<ReservationResult> createReservation(String type) async {
    final data = await _post('/reservation', {'type': type});
    return ReservationResult(
      reservationId: data['reservationId'] as String,
      newBalance: (data['newBalance'] as num).toDouble(),
      menuName: data['menuName'] as String,
      type: data['type'] as String,
      date: data['date'] as String,
    );
  }

  /// Vérifie si l'étudiant a déjà réservé aujourd'hui
  static Future<bool> hasReservationToday() async {
    final data = await _get('/reservation/today/status');
    return data['hasReservation'] as bool;
  }

  // ─── HISTORIQUE ───────────────────────────────────────────────────────────

  /// Historique des repas
  static Future<List<MealHistory>> getMealHistory(String studentId, {int limit = 30}) async {
    final data = await _get('/history/$studentId?limit=$limit');
    final list = data['meals'] as List<dynamic>;
    return list.map((e) => MealHistory.fromJson(e as Map<String, dynamic>)).toList();
  }

  // ─── RECHARGE ─────────────────────────────────────────────────────────────

  /// Recharge le solde
  static Future<RechargeResult> recharge(double amount, String paymentMethod) async {
    final data = await _post('/recharge', {
      'amount': amount,
      'paymentMethod': paymentMethod,
    });
    return RechargeResult(
      rechargeId: data['rechargeId'] as String,
      newBalance: (data['newBalance'] as num).toDouble(),
      amount: (data['amount'] as num).toDouble(),
    );
  }
}

// ─── Exceptions API ───────────────────────────────────────────────────────
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;
}

// ─── Résultats ────────────────────────────────────────────────────────────
class ReservationResult {
  final String reservationId;
  final double newBalance;
  final String menuName;
  final String type;
  final String date;
  ReservationResult({
    required this.reservationId,
    required this.newBalance,
    required this.menuName,
    required this.type,
    required this.date,
  });
}

class RechargeResult {
  final String rechargeId;
  final double newBalance;
  final double amount;
  RechargeResult({required this.rechargeId, required this.newBalance, required this.amount});
}
