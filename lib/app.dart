import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/cargo_theme.dart';
import 'core/pricing.dart';
import 'data/auth_repository.dart';
import 'data/cargo_repository.dart';
import 'providers/auth_provider.dart';
import 'providers/cargo_provider.dart';
import 'router.dart';

class CargoApp extends StatefulWidget {
  const CargoApp({
    super.key,
    required this.authRepository,
    required this.cargoRepository,
    required this.pricing,
  });

  final AuthRepository authRepository;
  final CargoRepository cargoRepository;
  final Pricing pricing;

  @override
  State<CargoApp> createState() => _CargoAppState();
}

class _CargoAppState extends State<CargoApp> {
  late final AuthProvider _auth;
  late final CargoProvider _cargo;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _auth = AuthProvider(widget.authRepository);
    _cargo = CargoProvider(widget.cargoRepository);

    _auth.addListener(_onUserChanged);
    _onUserChanged();
    _router = createRouter(_auth);
  }

  void _onUserChanged() {
    _cargo.bind(_auth.user);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<Pricing>.value(value: widget.pricing),
        ChangeNotifierProvider.value(value: _auth),
        ChangeNotifierProvider.value(value: _cargo),
      ],
      child: MaterialApp.router(
        title: 'Cargo',
        debugShowCheckedModeBanner: false,
        routerConfig: _router,
        theme: buildCargoTheme(),
      ),
    );
  }

  @override
  void dispose() {
    _auth.removeListener(_onUserChanged);
    _router.dispose();
    _cargo.dispose();
    _auth.dispose();
    super.dispose();
  }
}
