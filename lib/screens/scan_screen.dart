// lib/screens/scan_screen.dart
// Scan RFID — reçoit les événements via WebSocket (plus Firebase RTDB direct)

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../services/websocket_service.dart';
import '../services/api_service.dart';
import '../models/student.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';

enum ScanState { waiting, scanning, success, error }

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with TickerProviderStateMixin {
  ScanState _state = ScanState.waiting;
  Map<String, dynamic>? _scannedStudentData;
  StreamSubscription? _wsSub;
  late AnimationController _pulseController;
  Timer? _resetTimer;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _listenWebSocket();
  }

  void _listenWebSocket() {
    // Écoute les événements RFID_SCAN depuis le backend via WebSocket
    _wsSub = wsService.events.listen((event) {
      if (event['type'] != 'RFID_SCAN') return;
      final data = event['data'] as Map<String, dynamic>;

      if (!mounted) return;
      setState(() => _state = ScanState.scanning);

      Future.delayed(const Duration(milliseconds: 600), () {
        if (!mounted) return;
        if (data['authorized'] == true) {
          setState(() {
            _state = ScanState.success;
            _scannedStudentData = data['student'] as Map<String, dynamic>?;
          });
          HapticFeedback.heavyImpact();
        } else {
          setState(() {
            _state = ScanState.error;
            _scannedStudentData = null;
          });
          HapticFeedback.vibrate();
        }
        _scheduleReset();
      });
    });
  }

  void _scheduleReset() {
    _resetTimer?.cancel();
    _resetTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _state = ScanState.waiting);
    });
  }

  // ─── Simulation locale (sans ESP32) ─────────────────────────────────────
  void _simulateScan(bool success) async {
    setState(() => _state = ScanState.scanning);
    HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 800));

    if (!mounted) return;
    if (success) {
      final auth = context.read<AuthProvider>();
      setState(() {
        _state = ScanState.success;
        _scannedStudentData = {
          'fullName': auth.student?.fullName ?? 'Ahmed Ben Salem',
          'studentId': auth.student?.studentId ?? '2024001',
          'class': auth.student?.studentClass ?? 'L3 Informatique',
          'balance': auth.student?.balance ?? 18.50,
        };
      });
      HapticFeedback.heavyImpact();
    } else {
      setState(() { _state = ScanState.error; _scannedStudentData = null; });
      HapticFeedback.vibrate();
    }
    _scheduleReset();
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    _pulseController.dispose();
    _resetTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Scanner ma carte', style: TextStyle(color: Colors.white)),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _buildScanZone()),
            _buildResultPanel(),
            _buildSimulateButtons(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildScanZone() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (_, __) {
              final scale = _state == ScanState.scanning
                  ? 1.0
                  : 1.0 + (_pulseController.value * 0.06);
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _borderColor.withOpacity(0.4), width: 2),
                  ),
                  child: Center(
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _borderColor.withOpacity(0.12),
                        border: Border.all(color: _borderColor.withOpacity(0.6), width: 1.5),
                      ),
                      child: _buildScanIcon(),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 28),
          _buildStatusText(),
        ],
      ),
    );
  }

  Widget _buildScanIcon() {
    switch (_state) {
      case ScanState.success:
        return const Icon(Icons.check_circle, color: AppTheme.primaryGreen, size: 48)
            .animate().scale(begin: const Offset(0, 0), duration: 300.ms, curve: Curves.elasticOut);
      case ScanState.error:
        return const Icon(Icons.cancel, color: AppTheme.primaryRed, size: 48)
            .animate().shake(duration: 400.ms);
      case ScanState.scanning:
        return const CircularProgressIndicator(color: Colors.white, strokeWidth: 2);
      default:
        return const Icon(Icons.contactless, color: AppTheme.primaryGreen, size: 42);
    }
  }

  Widget _buildStatusText() {
    String title, subtitle;
    Color color;
    switch (_state) {
      case ScanState.success:
        title = 'Accès autorisé !';
        subtitle = 'Bienvenue ${_scannedStudentData?['fullName'] ?? ''}';
        color = AppTheme.primaryGreen;
        break;
      case ScanState.error:
        title = 'Carte inconnue';
        subtitle = 'Contactez l\'administrateur';
        color = AppTheme.primaryRed;
        break;
      case ScanState.scanning:
        title = 'Lecture en cours...';
        subtitle = 'Maintenez la carte';
        color = Colors.white;
        break;
      default:
        title = 'Approchez votre carte';
        subtitle = 'Placez la carte RFID près du lecteur';
        color = Colors.white70;
    }
    return Column(
      children: [
        Text(title, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(subtitle,
            style: const TextStyle(color: Colors.white54, fontSize: 13),
            textAlign: TextAlign.center),
      ],
    ).animate(key: ValueKey(_state)).fadeIn(duration: 300.ms);
  }

  Widget _buildResultPanel() {
    if (_state == ScanState.waiting || _state == ScanState.scanning) {
      return const SizedBox.shrink();
    }
    if (_state == ScanState.success && _scannedStudentData != null) {
      final s = _scannedStudentData!;
      final initials = (s['fullName'] as String? ?? '?')
          .split(' ')
          .take(2)
          .map((p) => p.isNotEmpty ? p[0] : '')
          .join()
          .toUpperCase();
      return Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.primaryGreen.withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryGreen.withOpacity(0.4)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppTheme.primaryGreen.withOpacity(0.25),
              child: Text(initials, style: const TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s['fullName'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                Text(s['class'] ?? '', style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${((s['balance'] as num?)?.toDouble() ?? 0.0).toStringAsFixed(2)} DT',
                  style: const TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.w700, fontSize: 18)),
              const Text('Solde', style: TextStyle(color: Colors.white54, fontSize: 11)),
            ]),
          ],
        ),
      ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.3);
    }
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryRed.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryRed.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Container(width: 48, height: 48,
            decoration: BoxDecoration(color: AppTheme.primaryRed.withOpacity(0.2), shape: BoxShape.circle),
            child: const Icon(Icons.block, color: AppTheme.primaryRed, size: 24)),
          const SizedBox(width: 12),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Carte inconnue !', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
            Text('Contactez l\'administrateur pour enregistrer votre carte.',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
          ])),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.3);
  }

  Widget _buildSimulateButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _state == ScanState.scanning ? null : () => _simulateScan(true),
              icon: const Icon(Icons.check, size: 16),
              label: const Text('Simuler : Valide'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10), textStyle: const TextStyle(fontSize: 12)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _state == ScanState.scanning ? null : () => _simulateScan(false),
              icon: const Icon(Icons.close, size: 16),
              label: const Text('Simuler : Invalide'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryRed, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10), textStyle: const TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }

  Color get _borderColor {
    switch (_state) {
      case ScanState.success: return AppTheme.primaryGreen;
      case ScanState.error: return AppTheme.primaryRed;
      default: return AppTheme.primaryGreen;
    }
  }
}
