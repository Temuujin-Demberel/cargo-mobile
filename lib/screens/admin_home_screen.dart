import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/cargo_status.dart';
import '../providers/cargo_provider.dart';
import 'cargo_list.dart';
import 'cargo_ui.dart';
import 'home_shell.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  final _search = TextEditingController();
  CargoStatus? _status;

  void _retry(CargoProvider provider) {
    _search.clear();
    setState(() => _status = null);
    provider.retry();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CargoProvider>();
    final theme = Theme.of(context);
    final counts = provider.statusCounts;
    final filtering = _status != null || _search.text.trim().isNotEmpty;

    return HomeShell(
      title: 'Ачааны удирдлага',
      child: CargoList(
        showOwner: true,
        emptyMessage: filtering
            ? 'Хайлтад тохирох ачаа олдсонгүй'
            : 'Ачаа бүртгэгдээгүй байна',
        onRetry: () => _retry(provider),
        onCargoTap: (cargo) => context.push('/admin/cargo/${cargo.trckCode}'),
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Нийт ачаа: ${provider.allCargos.length}',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: 'Трак код эсвэл утас',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Хайлт арилгах',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          setState(() {});
                          provider.setSearch('');
                        },
                      ),
              ),
              textInputAction: TextInputAction.search,
              onChanged: (value) {
                setState(() {});
                provider.setSearch(value);
              },
            ),
            const SizedBox(height: 14),
            Text('Төлвөөр шүүх', style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 7,
              runSpacing: 2,
              children: [
                ChoiceChip(
                  label: Text('Бүгд (${provider.allCargos.length})'),
                  selected: _status == null,
                  onSelected: (_) {
                    setState(() => _status = null);
                    provider.setStatusFilter(null);
                  },
                ),
                for (final status in CargoStatus.values)
                  ChoiceChip(
                    label: Text('${status.label} (${counts[status] ?? 0})'),
                    selected: _status == status,
                    onSelected: (selected) {
                      setState(() => _status = selected ? status : null);
                      provider.setStatusFilter(_status);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Илэрц: ${provider.cargos.length}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }
}
