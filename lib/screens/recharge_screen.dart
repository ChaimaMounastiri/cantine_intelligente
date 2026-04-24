// lib/screens/recharge_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/student_provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';

class RechargeScreen extends StatefulWidget {
  const RechargeScreen({super.key});
  @override
  State<RechargeScreen> createState() => _RechargeScreenState();
}

class _RechargeScreenState extends State<RechargeScreen> {
  double _selectedAmount = 10.0;
  String _selectedMethod = 'Carte bancaire';
  bool _isLoading = false;
  final _amounts = [5.0, 10.0, 20.0, 50.0];
  final _methods = ['Carte bancaire', 'Mobile money', 'Virement'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recharger mon compte')),
      body: Consumer<AuthProvider>(
        builder: (_, auth, __) {
          final student = auth.student;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Solde actuel
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0F6E56), AppTheme.primaryGreen],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Solde actuel',
                          style: TextStyle(color: Colors.white70, fontSize: 13)),
                      Text(
                        student != null ? '${student.balance.toStringAsFixed(2)} DT' : '...',
                        style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                const Text('Montant à recharger',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),

                GridView.count(
                  crossAxisCount: 4, crossAxisSpacing: 8, mainAxisSpacing: 8,
                  childAspectRatio: 1.6, shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: _amounts.map((amount) {
                    final selected = _selectedAmount == amount;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedAmount = amount),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: selected ? AppTheme.primaryGreen : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected ? AppTheme.primaryGreen : Colors.black.withOpacity(0.1),
                            width: selected ? 1.5 : 0.5),
                        ),
                        child: Center(
                          child: Text('${amount.toStringAsFixed(0)} DT',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                                  color: selected ? Colors.white : Colors.black87)),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 24),
                const Text('Méthode de paiement',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),

                ..._methods.map((method) {
                  final selected = _selectedMethod == method;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedMethod = method),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? AppTheme.primaryGreen : Colors.black.withOpacity(0.08),
                          width: selected ? 1.5 : 0.5),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            method == 'Carte bancaire' ? Icons.credit_card :
                            method == 'Mobile money' ? Icons.smartphone : Icons.account_balance,
                            color: selected ? AppTheme.primaryGreen : Colors.grey, size: 20),
                          const SizedBox(width: 12),
                          Text(method, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                              color: selected ? AppTheme.darkGreen : Colors.black87)),
                          const Spacer(),
                          if (selected) const Icon(Icons.check_circle, color: AppTheme.primaryGreen, size: 20),
                        ],
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: AppTheme.lightGreen, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Nouveau solde estimé',
                          style: TextStyle(color: AppTheme.darkGreen, fontWeight: FontWeight.w600)),
                      Text(
                        student != null
                            ? '${(student.balance + _selectedAmount).toStringAsFixed(2)} DT' : '...',
                        style: const TextStyle(color: AppTheme.darkGreen, fontWeight: FontWeight.w800, fontSize: 18)),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : () => _processRecharge(context),
                    icon: _isLoading
                        ? const SizedBox(width: 18, height: 18,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.add_card),
                    label: Text('Recharger ${_selectedAmount.toStringAsFixed(0)} DT'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _processRecharge(BuildContext ctx) async {
    setState(() => _isLoading = true);
    final sp = ctx.read<StudentProvider>();
    final ok = await sp.recharge(_selectedAmount, _selectedMethod);
    setState(() => _isLoading = false);
    if (!ctx.mounted) return;

    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
      content: Text(ok
          ? '✅ Compte rechargé de ${_selectedAmount.toStringAsFixed(2)} DT !'
          : sp.error ?? '❌ Erreur lors de la recharge'),
      backgroundColor: ok ? AppTheme.primaryGreen : AppTheme.primaryRed,
    ));

    if (ok) Navigator.pop(ctx);
  }
}
