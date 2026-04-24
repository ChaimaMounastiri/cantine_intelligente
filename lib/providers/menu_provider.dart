// lib/providers/menu_provider.dart

import 'package:flutter/material.dart';
import '../models/menu.dart';
import '../services/api_service.dart';
import 'auth_provider.dart';

enum ReservationType { surPlace, emporter }

class MenuProvider extends ChangeNotifier {
  DailyMenu? _todayMenu;
  ReservationType _selectedType = ReservationType.surPlace;
  bool _isLoading = false;
  bool _hasReservation = false;
  String? _error;

  DailyMenu? get todayMenu => _todayMenu;
  ReservationType get selectedType => _selectedType;
  bool get isLoading => _isLoading;
  bool get hasReservation => _hasReservation;
  String? get error => _error;

  bool get isMenuAvailable {
    final now = TimeOfDay.now();
    return now.hour >= 10 && now.hour < 14 && _todayMenu != null && _todayMenu!.isAvailable;
  }

  void setType(ReservationType type) {
    _selectedType = type;
    notifyListeners();
  }

  Future<void> loadTodayMenu() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _todayMenu = await ApiService.getTodayMenu();
    } on ApiException catch (e) {
      _error = e.message;
      _todayMenu = DailyMenu.sample; // fallback de démo
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> checkReservation() async {
    try {
      _hasReservation = await ApiService.hasReservationToday();
      notifyListeners();
    } on ApiException {
      // Silencieux
    }
  }

  /// Confirme la réservation via l'API
  Future<bool> confirmReservation(AuthProvider authProvider) async {
    if (_todayMenu == null) return false;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final typeStr = _selectedType == ReservationType.surPlace ? 'sur_place' : 'emporter';
      final result = await ApiService.createReservation(typeStr);

      _hasReservation = true;
      // Mettre à jour le solde dans AuthProvider
      authProvider.updateBalance(result.newBalance);

      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
