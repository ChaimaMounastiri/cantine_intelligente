// lib/screens/dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/auth_provider.dart';
import '../providers/student_provider.dart';
import '../providers/menu_provider.dart';
import '../theme/app_theme.dart';
import 'scan_screen.dart';
import 'menu_screen.dart';
import 'history_screen.dart';
import 'recharge_screen.dart';
import '../widgets/balance_hero_card.dart';
import '../widgets/quick_action_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StudentProvider>().loadHistory();
      context.read<MenuProvider>().loadTodayMenu();
      context.read<MenuProvider>().checkReservation();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildBody(),
      bottomNavigationBar: _buildNavBar(),
    );
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 1: return const ScanScreen();
      case 2: return const MenuScreen();
      case 3: return const HistoryScreen();
      default: return _buildDashboard();
    }
  }

  Widget _buildDashboard() {
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            floating: false,
            title: Row(
              children: [
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                      color: AppTheme.primaryGreen, borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.restaurant, color: Colors.white, size: 16),
                ),
                const SizedBox(width: 8),
                const Text('CantineRFID',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
            actions: [
              Consumer<AuthProvider>(
                builder: (_, auth, __) => Stack(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.notifications_outlined),
                      onPressed: () {},
                    ),
                    if (auth.student != null && auth.student!.balance < 5)
                      Positioned(
                        right: 10, top: 10,
                        child: Container(
                          width: 8, height: 8,
                          decoration: const BoxDecoration(
                              color: AppTheme.primaryRed, shape: BoxShape.circle),
                        ),
                      ),
                  ],
                ),
              ),
              // Bouton déconnexion
              IconButton(
                icon: const Icon(Icons.logout_outlined),
                onPressed: () => _confirmLogout(context),
                tooltip: 'Déconnexion',
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const BalanceHeroCard(),
                const SizedBox(height: 16),
                _buildAlertBanner(),
                const SizedBox(height: 16),
                Text('Actions rapides',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700, color: Colors.black87)),
                const SizedBox(height: 10),
                _buildQuickActions(),
                const SizedBox(height: 16),
                Text('Dernier repas',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700, color: Colors.black87)),
                const SizedBox(height: 10),
                _buildLastMeal(),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext ctx) async {
    final ok = await showDialog<bool>(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Déconnexion', style: TextStyle(color: AppTheme.primaryRed)),
          ),
        ],
      ),
    );
    if (ok == true && ctx.mounted) {
      await ctx.read<AuthProvider>().logout();
    }
  }

  Widget _buildAlertBanner() {
    final now = TimeOfDay.now();
    final isMenuTime = now.hour >= 10 && now.hour < 12;
    if (!isMenuTime) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.lightAmber,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFAC775), width: 0.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.access_time_filled, color: AppTheme.primaryAmber, size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('Le menu du jour est disponible ! Réservez avant 12h.',
                style: TextStyle(fontSize: 12, color: Color(0xFF633806), fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.2);
  }

  Widget _buildQuickActions() {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 10, mainAxisSpacing: 10,
      childAspectRatio: 1.5,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        QuickActionCard(icon: Icons.contactless, label: 'Scanner', sublabel: 'Ma carte RFID',
            color: AppTheme.primaryGreen, bgColor: AppTheme.lightGreen,
            onTap: () => setState(() => _selectedIndex = 1)),
        QuickActionCard(icon: Icons.lunch_dining, label: 'Menu du jour', sublabel: 'Réserver repas',
            color: AppTheme.primaryBlue, bgColor: AppTheme.lightBlue,
            onTap: () => setState(() => _selectedIndex = 2)),
        QuickActionCard(icon: Icons.receipt_long, label: 'Historique', sublabel: 'Mes repas',
            color: AppTheme.primaryAmber, bgColor: AppTheme.lightAmber,
            onTap: () => setState(() => _selectedIndex = 3)),
        QuickActionCard(icon: Icons.account_balance_wallet, label: 'Recharger', sublabel: 'Mon compte',
            color: AppTheme.primaryRed, bgColor: AppTheme.lightRed,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RechargeScreen()))),
      ],
    );
  }

  Widget _buildLastMeal() {
    return Consumer<StudentProvider>(
      builder: (_, sp, __) {
        if (sp.history.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.black.withOpacity(0.07), width: 0.5),
            ),
            child: const Center(
              child: Text('Aucun repas enregistré',
                  style: TextStyle(color: Colors.grey, fontSize: 13)),
            ),
          );
        }
        final last = sp.history.first;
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
                  color: last.isSurPlace ? AppTheme.lightBlue : AppTheme.lightGreen,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(last.isSurPlace ? Icons.chair : Icons.shopping_bag,
                    color: last.isSurPlace ? AppTheme.primaryBlue : AppTheme.primaryGreen, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(last.menuName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  Text(_formatDate(last.dateTime), style: const TextStyle(fontSize: 11, color: Colors.grey)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('-${last.amount.toStringAsFixed(2)} DT',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.primaryRed)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: last.isSurPlace ? AppTheme.lightBlue : AppTheme.lightGreen,
                    borderRadius: BorderRadius.circular(20)),
                  child: Text(last.isSurPlace ? 'Sur place' : 'À emporter',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
                          color: last.isSurPlace ? AppTheme.primaryBlue : AppTheme.darkGreen)),
                ),
              ]),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) return 'Aujourd\'hui · ${dt.hour}h${dt.minute.toString().padLeft(2, '0')}';
    if (diff.inDays == 1) return 'Hier · ${dt.hour}h${dt.minute.toString().padLeft(2, '0')}';
    return '${dt.day}/${dt.month} · ${dt.hour}h${dt.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildNavBar() {
    return NavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: (i) => setState(() => _selectedIndex = i),
      backgroundColor: Colors.white,
      indicatorColor: AppTheme.lightGreen,
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: AppTheme.primaryGreen), label: 'Accueil'),
        NavigationDestination(icon: Icon(Icons.contactless_outlined),
            selectedIcon: Icon(Icons.contactless, color: AppTheme.primaryGreen), label: 'Scan'),
        NavigationDestination(icon: Icon(Icons.lunch_dining_outlined),
            selectedIcon: Icon(Icons.lunch_dining, color: AppTheme.primaryGreen), label: 'Menu'),
        NavigationDestination(icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long, color: AppTheme.primaryGreen), label: 'Historique'),
      ],
    );
  }
}
