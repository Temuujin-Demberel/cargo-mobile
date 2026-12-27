import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/permissions.dart';
import '../core/pricing.dart';
import '../models/cargo.dart';
import '../models/cargo_history.dart';
import '../models/cargo_status.dart';
import '../models/user.dart';
import '../providers/cargo_provider.dart';
import 'cargo_ui.dart';
import 'weight_dialog.dart';

class CargoDetailScreen extends StatelessWidget {
  const CargoDetailScreen({super.key, required this.trckCode});

  final String trckCode;

  Cargo? _findCargo(CargoProvider provider) {
    for (final cargo in provider.allCargos) {
      if (cargo.trckCode == trckCode) return cargo;
    }
    return null;
  }

  Future<void> _delete(BuildContext context, Cargo cargo) async {
    final provider = context.read<CargoProvider>();
    final confirmed = await confirmAction(
      context,
      title: 'Ачаа устгах уу?',
      message: '${cargo.trckCode} дугаартай ачааг устгана.',
      confirmLabel: 'Устгах',
      destructive: true,
    );
    if (!context.mounted || !confirmed) return;
    final ok = await provider.delete(cargo);
    if (!context.mounted) return;

    showCargoMessage(context,
        ok ? 'Ачааг устгалаа' : provider.actionError ?? 'Устгаж чадсангүй');
    if (ok) context.go('/customer');
  }

  Future<void> _setWeight(BuildContext context, Cargo cargo) async {
    final provider = context.read<CargoProvider>();
    final pricing = context.read<Pricing>();
    final weight = await showDialog<double>(
      context: context,
      builder: (context) => WeightDialog(
        pricing: pricing,
        initialWeight: cargo.weight,
      ),
    );
    if (!context.mounted || weight == null) return;

    final ok = await provider.setWeight(cargo, weight);
    if (!context.mounted) return;
    showCargoMessage(
        context,
        ok
            ? 'Жин, үнэ хадгалагдлаа'
            : provider.actionError ?? 'Жин бүртгэж чадсангүй');
  }

  Future<void> _advance(
    BuildContext context,
    Cargo cargo,
    CargoStatus next,
  ) async {
    final provider = context.read<CargoProvider>();
    final confirmed = await confirmAction(
      context,
      title: 'Төлөв шинэчлэх',
      message: '${cargo.status.label} → ${next.label}',
      confirmLabel: 'Батлах',
    );
    if (!context.mounted || !confirmed) return;

    final ok = await provider.advanceStatus(cargo);
    if (!context.mounted) return;
    showCargoMessage(
        context,
        ok
            ? 'Төлөв шинэчлэгдлээ'
            : provider.actionError ?? 'Төлөв шинэчилж чадсангүй');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CargoProvider>();
    final cargo = _findCargo(provider);
    final user = provider.user;

    Widget body;
    if (provider.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (provider.error != null) {
      body = Center(
          child: PageNotice(
        icon: Icons.error_outline,
        message: provider.error!,
        onRetry: provider.retry,
      ));
    } else if (cargo == null ||
        user == null ||
        !Permissions.canView(user, cargo)) {
      body = const Center(
          child: PageNotice(
        icon: Icons.inventory_2_outlined,
        message: 'Ачаа олдсонгүй эсвэл хандах эрхгүй байна',
      ));
    } else {
      body = _details(context, provider, cargo, user);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Ачааны дэлгэрэнгүй')),
      body: SafeArea(child: body),
    );
  }

  Widget _details(
    BuildContext context,
    CargoProvider provider,
    Cargo cargo,
    User user,
  ) {
    final theme = Theme.of(context);
    final owner = provider.ownerOf(cargo);
    final next = CargoStatusRules.next(cargo.status);
    final canEdit = Permissions.canEdit(user, cargo);
    final canDelete = Permissions.canDelete(user, cargo);
    final canSetWeight = Permissions.canSetWeight(user, cargo);
    final canAdvance = Permissions.canAdvanceStatus(user, cargo);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SurfacePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Трак код', style: theme.textTheme.bodySmall),
              const SizedBox(height: 4),
              SelectableText(
                cargo.trckCode,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              StatusBadge(cargo.status),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 14),
              Text('Барааны тайлбар', style: theme.textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(cargo.description.isEmpty
                  ? 'Тайлбар байхгүй'
                  : cargo.description),
              if (user.isAdmin) ...[
                const SizedBox(height: 16),
                Text('Эзэмшигч', style: theme.textTheme.bodySmall),
                const SizedBox(height: 4),
                Text(owner == null
                    ? 'Мэдээлэл байхгүй'
                    : '${owner.username} · ${owner.phone}'),
              ],
              const SizedBox(height: 16),
              Text('Бүртгэсэн: ${formatDate(cargo.createdAt)}',
                  style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SurfacePanel(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Metric(label: 'Жин', value: weightText(cargo.weight)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Metric(label: 'Үнэ', value: money(cargo.price)),
              ),
            ],
          ),
        ),
        if (provider.isOffline)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('Офлайн горим · Зөвхөн харах боломжтой'),
          ),
        if (canEdit ||
            canDelete ||
            canSetWeight ||
            (user.isAdmin && next != null)) ...[
          const SizedBox(height: 16),
          if (provider.isSaving) const LinearProgressIndicator(),
          if (canEdit)
            OutlinedButton.icon(
              onPressed: provider.canWrite
                  ? () => context.push('/customer/cargo/${cargo.trckCode}/edit')
                  : null,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Тайлбар засах'),
            ),
          if (canDelete) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error),
              onPressed:
                  provider.canWrite ? () => _delete(context, cargo) : null,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Ачаа устгах'),
            ),
          ],
          if (canSetWeight)
            OutlinedButton.icon(
              onPressed:
                  provider.canWrite ? () => _setWeight(context, cargo) : null,
              icon: const Icon(Icons.scale_outlined),
              label: const Text('Жин бүртгэх'),
            ),
          if (user.isAdmin && next != null) ...[
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: provider.canWrite &&
                      canAdvance &&
                      CargoStatusRules.canTransition(cargo, next)
                  ? () => _advance(context, cargo, next)
                  : null,
              icon: const Icon(Icons.arrow_forward),
              label: Text(next.label),
            ),
            if (next == CargoStatus.inTransit &&
                !CargoStatusRules.canTransition(cargo, next))
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Тээвэрлэхийн өмнө жинг бүртгэнэ үү.'),
              ),
          ],
        ],
        const SizedBox(height: 24),
        Text(
          'Төлөвийн түүх',
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        _History(
          // Reload after SQLite has synchronized a changed status.
          key: ValueKey(
              '${user.id}:${cargo.trckCode}:${cargo.createdAt}:${cargo.status.name}'),
          cargo: cargo,
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(height: 6),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _History extends StatefulWidget {
  const _History({super.key, required this.cargo});

  final Cargo cargo;

  @override
  State<_History> createState() => _HistoryState();
}

class _HistoryState extends State<_History> {
  late Future<List<CargoHistory>> _future;

  Future<List<CargoHistory>> _load() =>
      context.read<CargoProvider>().getHistory(widget.cargo);

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FutureBuilder<List<CargoHistory>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return PageNotice(
            icon: Icons.error_outline,
            message: 'Түүх татаж чадсангүй',
            onRetry: () => setState(() => _future = _load()),
          );
        }

        final history = snapshot.data ?? const <CargoHistory>[];
        if (history.isEmpty) {
          return PageNotice(
            icon: Icons.history,
            message: 'Төлөвийн түүх байхгүй',
            onRetry: () => setState(() => _future = _load()),
          );
        }

        final dates = {
          for (final entry in history) entry.status: entry.changedAt
        };
        return SurfacePanel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            children: [
              for (final status in CargoStatus.values)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    dates.containsKey(status)
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: dates.containsKey(status)
                        ? status.accent
                        : theme.colorScheme.outline,
                    size: 22,
                  ),
                  title: Text(
                    status.label,
                    style: TextStyle(
                      fontWeight: status == widget.cargo.status
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                  subtitle: Text(
                    dates[status] == null
                        ? (status.index <= widget.cargo.status.index
                            ? 'Огноо олдсонгүй'
                            : 'Хүлээгдэж байна')
                        : formatDate(dates[status]!),
                  ),
                  trailing: status == widget.cargo.status
                      ? Icon(Icons.location_on_outlined,
                          color: theme.colorScheme.primary)
                      : null,
                ),
            ],
          ),
        );
      },
    );
  }
}
