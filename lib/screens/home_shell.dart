import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/cargo_provider.dart';
import 'cargo_ui.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({
    super.key,
    required this.title,
    required this.child,
    this.floatingActionButton,
  });

  final String title;
  final Widget child;
  final Widget? floatingActionButton;

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final confirmed = await confirmAction(
      context,
      title: 'Гарах уу?',
      message: 'Дахин нэвтрэхэд интернэт шаардлагатай.',
      confirmLabel: 'Гарах',
    );
    if (!context.mounted || !confirmed) return;

    final ok = await auth.logout();
    if (context.mounted && !ok) {
      showCargoMessage(context, auth.error ?? 'Гарч чадсангүй');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cargo = context.watch<CargoProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: 'Гарах',
            onPressed: auth.isLoading ? null : () => _logout(context),
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        child: Column(
          children: [
            if (cargo.isOffline)
              Container(
                width: double.infinity,
                color: const Color(0xFFFBEBDD),
                padding: const EdgeInsets.all(12),
                child: const Row(
                  children: [
                    Icon(Icons.cloud_off_outlined, size: 20),
                    SizedBox(width: 8),
                    Expanded(child: Text('Офлайн · Хадгалсан мэдээлэл')),
                  ],
                ),
              ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
