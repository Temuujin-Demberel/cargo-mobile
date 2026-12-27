import 'package:flutter/material.dart';

import '../models/cargo_status.dart';

extension CargoStatusUi on CargoStatus {
  String get label => switch (this) {
        CargoStatus.registered => 'Бүртгүүлсэн',
        CargoStatus.arrivedStorage => 'Агуулахад ирсэн',
        CargoStatus.inTransit => 'Тээвэрлэж байна',
        CargoStatus.arrivedUB => 'УБ-д ирсэн',
        CargoStatus.delivered => 'Олгосон',
      };

  Color get accent => switch (this) {
        CargoStatus.registered => const Color(0xFF56636F),
        CargoStatus.arrivedStorage => const Color(0xFF9B4906),
        CargoStatus.inTransit => const Color(0xFF225D92),
        CargoStatus.arrivedUB => const Color(0xFF426C72),
        CargoStatus.delivered => const Color(0xFF317047),
      };

  Color get tint => switch (this) {
        CargoStatus.registered => const Color(0xFFECEFEE),
        CargoStatus.arrivedStorage => const Color(0xFFFBEBDD),
        CargoStatus.inTransit => const Color(0xFFE4EEF8),
        CargoStatus.arrivedUB => const Color(0xFFE4EFED),
        CargoStatus.delivered => const Color(0xFFE3F0E5),
      };
}

String money(int amount) {
  final grouped = amount.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => ' ',
      );
  return '$grouped ₮';
}

String formatDate(DateTime date) {
  final d = date.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}.${two(d.month)}.${two(d.day)}  '
      '${two(d.hour)}:${two(d.minute)}';
}

String weightText(double? weight) {
  if (weight == null) return 'Бүртгээгүй';
  return '${weight.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '')} кг';
}

void showCargoMessage(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Болих'),
            ),
            FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(
                      backgroundColor:
                          Theme.of(dialogContext).colorScheme.error,
                    )
                  : null,
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(confirmLabel),
            ),
          ],
        ),
      ) ??
      false;
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});

  final CargoStatus status;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: status.tint,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          status.label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: status.accent,
          ),
        ),
      ),
    );
  }
}

class SurfacePanel extends StatelessWidget {
  const SurfacePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          border:
              Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(10),
        ),
        child: child,
      );
}

class PageNotice extends StatelessWidget {
  const PageNotice({
    super.key,
    required this.icon,
    required this.message,
    this.onRetry,
    this.actionLabel = 'Дахин оролдох',
  });

  final IconData icon;
  final String message;
  final VoidCallback? onRetry;
  final String actionLabel;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 38, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onRetry,
                child: Text(actionLabel),
              ),
            ],
          ],
        ),
      );
}

class InlineError extends StatelessWidget {
  const InlineError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          message,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      );
}
