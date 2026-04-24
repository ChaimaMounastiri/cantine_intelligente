// lib/providers/auth_provider.dart
// Gestion de l'état d'authentification — remplace Firebase Auth

import 'package:flutter/material.dart';
import '../models/student.dart';
import '../services/api_service.dart';
import '../services/websocket_service.dart';

enum AuthState { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  Student? _student;
  AuthState _state = AuthState.unknown;
  String? _error;
  bool _isLoading = false;

  Student? get student => _student;
  AuthState get authState => _state;
  String? get error => _error;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _state == AuthState.authenticated;

  /// Appelé au démarrage pour vérifier si l'utilisateur est déjà connecté
  Future<void> checkAuthState() async {
    final token = await ApiService.getToken();
    if (token == null) {
      _state = AuthState.unauthenticated;
      notifyListeners();
      return;
    }

    try {
      _student = await ApiService.getMyProfile();
      _state = AuthState.authenticated;
      await wsService.connect();
    } catch (e) {
      // Token expiré ou invalide
      await ApiService.clearToken();
      _state = AuthState.unauthenticated;
    }
    notifyListeners();
  }

  /// Connexion avec code étudiant + PIN
  Future<bool> login(String studentCode, String pin) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _student = await ApiService.login(studentCode, pin);
      _state = AuthState.authenticated;
      await wsService.connect();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _state = AuthState.unauthenticated;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Déconnexion
  Future<void> logout() async {
    await ApiService.logout();
    wsService.disconnect();
    _student = null;
    _state = AuthState.unauthenticated;
    _error = null;
    notifyListeners();
  }

  /// Met à jour le solde localement (après réservation ou recharge)
  void updateBalance(double newBalance) {
    if (_student == null) return;
    _student = _student!.copyWith(balance: newBalance);
    notifyListeners();
  }

  /// Rafraîchit le profil depuis l'API
  Future<void> refreshProfile() async {
    try {
      _student = await ApiService.getMyProfile();
      notifyListeners();
    } catch (_) {}
  }
}
