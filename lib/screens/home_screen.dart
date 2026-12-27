import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/cargo_status.dart';
import '../providers/auth_provider.dart';
import '../providers/cargo_provider.dart';
import 'cargo_list.dart';
import 'cargo_ui.dart';
import 'home_shell.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<CargoProvider>();
    final theme = Theme.of(context);
    final count = provider.allCargos
        .where((cargo) => cargo.status != CargoStatus.delivered)
        .length;
    final ready = !provider.isLoading && provider.error == null;

    return HomeShell(
      title: 'Миний ачаа',
      floatingActionButton: provider.canWrite
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/customer/new'),
              icon: const Icon(Icons.add),
              label: const Text('Ачаа нэмэх'),
            )
          : null,
      child: CargoList(
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (auth.user != null) ...[
              Text(
                auth.user!.username,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
            ],
            SurfacePanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Олгогдоогүй ачааны нийт төлбөр',
                      style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 6),
                  Text(
                    ready ? money(provider.totalUnpaidPrice) : '—',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(ready ? 'Олгогдоогүй: $count ачаа' : 'Мэдээлэл байхгүй',
                      style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Ачааны жагсаалт',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        onRetry: provider.retry,
        onCargoTap: (cargo) =>
            context.push('/customer/cargo/${cargo.trckCode}'),
      ),
    );
  }
}
