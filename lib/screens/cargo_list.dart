import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/cargo.dart';
import '../models/user.dart';
import '../providers/cargo_provider.dart';
import 'cargo_ui.dart';

class CargoList extends StatelessWidget {
  const CargoList({
    super.key,
    required this.header,
    required this.onCargoTap,
    required this.onRetry,
    this.showOwner = false,
    this.emptyMessage = 'Ачаа бүртгэгдээгүй байна',
  });

  final Widget header;
  final ValueChanged<Cargo> onCargoTap;
  final VoidCallback onRetry;
  final bool showOwner;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CargoProvider>();
    final cargos = provider.cargos;

    final Widget? notice = switch (provider.state) {
      CargoListState.loading => const Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()),
        ),
      CargoListState.error => PageNotice(
          icon: Icons.error_outline,
          message: provider.error ?? 'Ачааны мэдээлэл татаж чадсангүй',
          onRetry: onRetry,
        ),
      CargoListState.empty => PageNotice(
          icon: Icons.inventory_2_outlined,
          message: emptyMessage,
        ),
      CargoListState.data => null,
    };

    return ListView.separated(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: 1 + (notice == null ? cargos.length : 1),
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) return header;
        if (notice != null) return notice;

        final cargo = cargos[index - 1];
        return CargoListTile(
          cargo: cargo,
          owner: showOwner ? provider.ownerOf(cargo) : null,
          showOwner: showOwner,
          onTap: () => onCargoTap(cargo),
        );
      },
    );
  }
}

class CargoListTile extends StatelessWidget {
  const CargoListTile({
    super.key,
    required this.cargo,
    required this.onTap,
    this.owner,
    this.showOwner = false,
  });

  final Cargo cargo;
  final VoidCallback onTap;
  final User? owner;
  final bool showOwner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cargo.trckCode,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                    if (cargo.description.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        cargo.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    if (showOwner) ...[
                      const SizedBox(height: 5),
                      Text(
                        owner == null
                            ? 'Эзэмшигчийн мэдээлэл байхгүй'
                            : '${owner!.username} · ${owner!.phone}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge(cargo.status),
                        Text(
                          money(cargo.price),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: theme.colorScheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}
