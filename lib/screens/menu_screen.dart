// lib/screens/menu_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/menu_provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});
  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<MenuProvider>().loadTodayMenu();
      await context.read<MenuProvider>().checkReservation();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Menu du jour'), automaticallyImplyLeading: false),
      body: Consumer2<MenuProvider, AuthProvider>(
        builder: (_, mp, auth, __) {
          if (mp.isLoading) return const Center(child: CircularProgressIndicator());

          if (!mp.isMenuAvailable) {
            return Center(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.schedule, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                const Text('Menu disponible à partir de 10h',
                    style: TextStyle(fontSize: 16, color: Colors.grey)),
                const SizedBox(height: 8),
                Text('Revenez dans quelques instants',
                    style: TextStyle(color: Colors.grey.shade400)),
              ]),
            );
          }

          final menu = mp.todayMenu!;
          final student = auth.student;
          final hasSufficientBalance = student != null && student.balance >= menu.price;

          if (mp.hasReservation) return _buildReservationConfirmed(mp);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_formatDate(DateTime.now()),
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                const SizedBox(height: 4),
                const Text('Menu du jour 🍽',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),

                _menuItem(Icons.restaurant, 'Plat principal', menu.mainDish,
                    AppTheme.primaryGreen, AppTheme.lightGreen),
                const SizedBox(height: 10),
                _menuItem(Icons.egg_alt, 'Accompagnement', menu.side,
                    AppTheme.primaryBlue, AppTheme.lightBlue),
                const SizedBox(height: 10),
                _menuItem(Icons.cake, 'Dessert', menu.dessert,
                    AppTheme.primaryAmber, AppTheme.lightAmber),

                const SizedBox(height: 20),
                const Text('Mode de restauration',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(child: _eatOption(
                      icon: Icons.chair_outlined, label: 'Sur place',
                      isSelected: mp.selectedType == ReservationType.surPlace,
                      onTap: () => mp.setType(ReservationType.surPlace),
                    )),
                    const SizedBox(width: 10),
                    Expanded(child: _eatOption(
                      icon: Icons.shopping_bag_outlined, label: 'À emporter',
                      isSelected: mp.selectedType == ReservationType.emporter,
                      onTap: () => mp.setType(ReservationType.emporter),
                    )),
                  ],
                ),

                const SizedBox(height: 16),
                _costRow('Coût du repas', '${menu.price.toStringAsFixed(2)} DT',
                    AppTheme.lightGreen, AppTheme.darkGreen),
                const SizedBox(height: 8),
                if (student != null)
                  _costRow(
                    'Solde après paiement',
                    hasSufficientBalance
                        ? '${(student.balance - menu.price).toStringAsFixed(2)} DT'
                        : 'Solde insuffisant',
                    hasSufficientBalance ? AppTheme.lightBlue : AppTheme.lightRed,
                    hasSufficientBalance ? AppTheme.primaryBlue : AppTheme.primaryRed,
                  ),

                const SizedBox(height: 20),

                if (mp.error != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.lightRed,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(mp.error!,
                        style: const TextStyle(color: AppTheme.primaryRed, fontSize: 13)),
                  ),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: (hasSufficientBalance && !mp.isLoading)
                        ? () => _confirmReservation(context, mp, auth)
                        : null,
                    icon: mp.isLoading
                        ? const SizedBox(width: 18, height: 18,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.check_circle_outline),
                    label: const Text('Confirmer la réservation'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade200,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),

                if (!hasSufficientBalance && student != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.lightRed,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.red.shade200, width: 0.5),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: AppTheme.primaryRed, size: 18),
                          const SizedBox(width: 8),
                          const Expanded(child: Text('Solde insuffisant. Rechargez votre compte.',
                              style: TextStyle(color: AppTheme.primaryRed, fontSize: 12))),
                        ],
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

  Widget _buildReservationConfirmed(MenuProvider mp) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 80, height: 80,
            decoration: const BoxDecoration(color: AppTheme.lightGreen, shape: BoxShape.circle),
            child: const Icon(Icons.check_circle, color: AppTheme.primaryGreen, size: 48),
          ).animate().scale(duration: 400.ms, curve: Curves.elasticOut),
          const SizedBox(height: 20),
          const Text('Repas réservé !', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(
            mp.selectedType == ReservationType.surPlace
                ? 'Bon appétit sur place ! 🪑' : 'Votre repas sera prêt à emporter. 🥡',
            style: const TextStyle(color: Colors.grey, fontSize: 14), textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  Widget _menuItem(IconData icon, String cat, String name, Color color, Color bg) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.07), width: 0.5),
      ),
      child: Row(
        children: [
          Container(width: 8, height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(cat, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
        ],
      ),
    );
  }

  Widget _eatOption({required IconData icon, required String label,
      required bool isSelected, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.lightGreen : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryGreen : Colors.black.withOpacity(0.1),
            width: isSelected ? 1.5 : 0.5),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? AppTheme.primaryGreen : Colors.grey.shade400, size: 24),
            const SizedBox(height: 6),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                color: isSelected ? AppTheme.darkGreen : Colors.black87)),
          ],
        ),
      ),
    );
  }

  Widget _costRow(String label, String value, Color bg, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textColor)),
          Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textColor)),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const days = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'];
    const months = ['Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
      'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'];
    return '${days[dt.weekday - 1]} ${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  Future<void> _confirmReservation(BuildContext ctx, MenuProvider mp, AuthProvider auth) async {
    final ok = await mp.confirmReservation(auth);
    if (!ctx.mounted) return;
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
      content: Text(ok ? '✅ Réservation confirmée !' : mp.error ?? '❌ Erreur lors de la réservation'),
      backgroundColor: ok ? AppTheme.primaryGreen : AppTheme.primaryRed,
    ));
  }
}
