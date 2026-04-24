// lib/screens/history_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/student_provider.dart';
import '../theme/app_theme.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StudentProvider>().loadHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des repas'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<StudentProvider>().loadHistory(),
          ),
        ],
      ),
      body: Consumer<StudentProvider>(
        builder: (_, sp, __) {
          if (sp.isLoading) return const Center(child: CircularProgressIndicator());

          if (sp.error != null) {
            return Center(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.wifi_off, size: 48, color: Colors.grey),
                const SizedBox(height: 12),
                Text(sp.error!, style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => sp.loadHistory(),
                  child: const Text('Réessayer'),
                ),
              ]),
            );
          }

          final history = sp.history;
          if (history.isEmpty) {
            return const Center(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('Aucun repas enregistré',
                    style: TextStyle(fontSize: 16, color: Colors.grey)),
              ]),
            );
          }

          final total = history.fold(0.0, (s, h) => s + h.amount);

          return Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: AppTheme.lightGreen, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total dépensé',
                        style: TextStyle(fontSize: 13, color: AppTheme.darkGreen, fontWeight: FontWeight.w600)),
                    Text('-${total.toStringAsFixed(2)} DT',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.darkGreen)),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: history.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final meal = history[i];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.black.withOpacity(0.07), width: 0.5),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(
                              color: meal.isSurPlace ? AppTheme.lightBlue : AppTheme.lightGreen,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(meal.isSurPlace ? Icons.chair : Icons.shopping_bag,
                                color: meal.isSurPlace ? AppTheme.primaryBlue : AppTheme.primaryGreen, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(meal.menuName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                              Text(_fmt(meal.dateTime), style: const TextStyle(fontSize: 11, color: Colors.grey)),
                              Text(
                                '${meal.balanceBefore.toStringAsFixed(2)} → ${meal.balanceAfter.toStringAsFixed(2)} DT',
                                style: const TextStyle(fontSize: 10, color: Colors.grey)),
                            ]),
                          ),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text('-${meal.amount.toStringAsFixed(2)} DT',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.primaryRed)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: meal.isSurPlace ? AppTheme.lightBlue : AppTheme.lightGreen,
                                borderRadius: BorderRadius.circular(20)),
                              child: Text(meal.isSurPlace ? 'Sur place' : 'À emporter',
                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
                                      color: meal.isSurPlace ? AppTheme.primaryBlue : AppTheme.darkGreen)),
                            ),
                          ]),
                        ],
                      ),
                    ).animate(delay: (i * 60).ms).fadeIn().slideX(begin: 0.1);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _fmt(DateTime dt) =>
      '${dt.day.toString().padLeft(2,'0')}/${dt.month.toString().padLeft(2,'0')} · ${dt.hour}h${dt.minute.toString().padLeft(2,'0')}';
}
