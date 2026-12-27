import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/cargo_form_validators.dart';
import '../../providers/auth_provider.dart';

import '../auth_layout.dart';
import '../cargo_ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();

  final _phone = TextEditingController();
  final _password = TextEditingController();

  bool _hidePassword = true;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    await context.read<AuthProvider>().login(
          _phone.text.trim(),
          _password.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AuthLayout(
      title: 'Нэвтрэх',
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _phone,
              enabled: !auth.isLoading,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Утасны дугаар',
                prefixText: '+976 ',
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
              validator: CargoFormValidators.phone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              enabled: !auth.isLoading,
              obscureText: _hidePassword,
              validator: CargoFormValidators.password,
              decoration: InputDecoration(
                labelText: 'Нууц үг',
                suffixIcon: IconButton(
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () {
                    setState(() {
                      _hidePassword = !_hidePassword;
                    });
                  },
                ),
              ),
            ),
            if (auth.error != null) InlineError(auth.error!),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: auth.isLoading ? null : _submit,
              child: auth.isLoading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Нэвтрэх'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: auth.isLoading
                  ? null
                  : () {
                      auth.clearError();
                      context.go('/register');
                    },
              child: const Text('Шинээр бүртгүүлэх'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }
}
