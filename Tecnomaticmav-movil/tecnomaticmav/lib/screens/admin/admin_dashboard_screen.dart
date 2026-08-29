import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'tabla_productos_screen.dart';
import 'gestion_stock_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Panel de Administración'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: AppTheme.accentColor,
            tabs: [
              Tab(icon: Icon(Icons.inventory_2_outlined), text: 'CRUD Inventario'),
              Tab(icon: Icon(Icons.query_stats), text: 'Gestión de Stock'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            TablaProductosScreen(),
            GestionStockScreen(),
          ],
        ),
      ),
    );
  }
}
