import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/cargo_form_validators.dart';
import '../core/permissions.dart';
import '../models/cargo.dart';
import '../providers/cargo_provider.dart';
import 'cargo_ui.dart';

class CargoFormScreen extends StatelessWidget {
  const CargoFormScreen({super.key, this.trckCode});

  final String? trckCode;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CargoProvider>();
    final user = provider.user;
    Cargo? cargo;
    for (final item in provider.allCargos) {
      if (item.trckCode == trckCode) {
        cargo = item;
        break;
      }
    }
    final editing = trckCode != null;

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
    } else if (user == null ||
        !user.isCustomer ||
        (editing && (cargo == null || !Permissions.canEdit(user, cargo)))) {
      body = const Center(
          child: PageNotice(
        icon: Icons.lock_outline,
        message: 'Ачааг нэмэх, засах боломжгүй',
      ));
    } else {
      body = _CargoForm(cargo: cargo);
    }

    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Ачаа засах' : 'Ачаа нэмэх')),
      body: SafeArea(child: body),
    );
  }
}

class _CargoForm extends StatefulWidget {
  const _CargoForm({this.cargo});

  final Cargo? cargo;

  @override
  State<_CargoForm> createState() => _CargoFormState();
}

class _CargoFormState extends State<_CargoForm> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _tracking;
  late final TextEditingController _description;

  @override
  void initState() {
    super.initState();
    _tracking = TextEditingController(text: widget.cargo?.trckCode ?? '');
    _description = TextEditingController(text: widget.cargo?.description ?? '');
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final provider = context.read<CargoProvider>();
    FocusScope.of(context).unfocus();
    final code = _tracking.text.trim().toUpperCase();
    final editing = widget.cargo != null;

    if (!editing && provider.allCargos.any((c) => c.trckCode == code)) {
      showCargoMessage(context, 'Энэ трак код бүртгэлтэй байна');
      return;
    }

    final ok = editing
        ? await provider.updateDescription(
            widget.cargo!, _description.text.trim())
        : await provider.create(code, _description.text.trim());
    if (!mounted) return;

    if (ok) {
      showCargoMessage(
          context, editing ? 'Ачааг шинэчиллээ' : 'Ачаа бүртгэлээ');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/customer');
      }
    } else {
      showCargoMessage(context, provider.actionError ?? 'Хадгалж чадсангүй');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CargoProvider>();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _tracking,
                readOnly: widget.cargo != null,
                enabled: !provider.isSaving,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [LengthLimitingTextInputFormatter(20)],
                decoration: InputDecoration(
                  labelText: 'Трак код',
                  helperText: widget.cargo == null
                      ? '8–20 латин үсэг, тоо'
                      : 'Трак кодыг өөрчлөхгүй',
                ),
                validator: CargoFormValidators.tracking,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                enabled: !provider.isSaving,
                decoration: const InputDecoration(
                  labelText: 'Барааны тайлбар',
                  alignLabelWithHint: true,
                ),
                validator: CargoFormValidators.description,
                minLines: 3,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
              ),
              if (provider.isOffline)
                const InlineError('Өөрчлөлт хийхэд интернэт шаардлагатай'),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: provider.canWrite ? _save : null,
                child: provider.isSaving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Хадгалах'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _tracking.dispose();
    _description.dispose();
    super.dispose();
  }
}
