// lib/providers/student_provider.dart
// Gère l'historique et les données étudiant via l'API REST

import 'package:flutter/material.dart';
import '../models/student.dart';
import '../services/api_service.dart';
import 'auth_provider.dart';

class StudentProvider extends ChangeNotifier {
  List<MealHistory> _history = [];
  bool _isLoading = false;
  String? _error;

  List<MealHistory> get history => _history;
  bool get isLoading => _isLoading;
  String? get error => _error;

  AuthProvider? _authProvider;

  void setAuthProvider(AuthProvider auth) {
    _authProvider = auth;
  }

  Student? get student => _authProvider?.student;

  /// Charge l'historique des repas depuis l'API
  Future<void> loadHistory() async {
    final s = student;
    if (s == null) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _history = await ApiService.getMealHistory(s.id);
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Recharge le solde via l'API
  Future<bool> recharge(double amount, String paymentMethod) async {
    try {
      final result = await ApiService.recharge(amount, paymentMethod);
      _authProvider?.updateBalance(result.newBalance);
      await loadHistory();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
