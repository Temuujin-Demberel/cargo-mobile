import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/cargo_form_validators.dart';
import '../../providers/auth_provider.dart';

import '../auth_layout.dart';
import '../cargo_ui.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    await context.read<AuthProvider>().register(
          _name.text.trim(),
          _phone.text.trim(),
          _password.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AuthLayout(
      title: 'Бүртгүүлэх',
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                enabled: !auth.isLoading,
                decoration: const InputDecoration(labelText: 'Нэр'),
                autofillHints: const [AutofillHints.name],
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: CargoFormValidators.name,
                onChanged: (_) => auth.clearError(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                enabled: !auth.isLoading,
                decoration: const InputDecoration(
                  labelText: 'Утасны дугаар',
                  prefixText: '+976 ',
                ),
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumberNational],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(8),
                ],
                textInputAction: TextInputAction.next,
                validator: CargoFormValidators.phone,
                onChanged: (_) => auth.clearError(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                enabled: !auth.isLoading,
                obscureText: _hidePassword,
                decoration: InputDecoration(
                  labelText: 'Нууц үг',
                  helperText: 'Хамгийн багадаа 6 тэмдэгт',
                  suffixIcon: IconButton(
                    tooltip: _hidePassword ? 'Нууц үг харах' : 'Нууц үг нуух',
                    icon: Icon(_hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
                    onPressed: () =>
                        setState(() => _hidePassword = !_hidePassword),
                  ),
                ),
                autofillHints: const [AutofillHints.newPassword],
                validator: CargoFormValidators.password,
                onChanged: (_) => auth.clearError(),
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) {
                  if (!auth.isLoading) _submit();
                },
              ),
              if (auth.error != null) InlineError(auth.error!),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: auth.isLoading ? null : _submit,
                child: auth.isLoading
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Бүртгэл үүсгэх'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: auth.isLoading
                    ? null
                    : () {
                        auth.clearError();
                        context.go('/login');
                      },
                child: const Text('Нэвтрэх рүү буцах'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }
}
