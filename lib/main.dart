import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';
import 'app.dart';

import 'core/pricing.dart';
import 'core/cargo_theme.dart';

import 'data/local/app_database.dart';
import 'data/local/user_dao.dart';
import 'data/local/cargo_dao.dart';
import 'data/local/cargo_history_dao.dart';

import 'data/firebase/cargo_cloud_repository.dart';

import 'data/auth_repository.dart';
import 'data/cargo_repository.dart';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await _startApp();
  } catch (error, stack) {
    if (kDebugMode) {
      debugPrint('Cargo startup error: $error');
      debugPrintStack(stackTrace: stack);
    }
    // Show a useful error instead of leaving a blank page on initialization failure.
    runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildCargoTheme(),
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(kDebugMode
                ? 'Апп эхлүүлж чадсангүй.\n$error'
                : 'Апп эхлүүлж чадсангүй. Дахин нээнэ үү.'),
          ),
        ),
      ),
    ));
  }
}

Future<void> _startApp() async {
  // Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }

  // SQLite
  final db = await openAppDatabase();

  // DAOs
  final userDao = UserDao(db);
  final cargoDao = CargoDao(db);
  final historyDao = CargoHistoryDao(db);

  // Pricing
  final pricing = Pricing(8);

  // Cloud Repository
  final cargoCloudRepository = CargoCloudRepository(
    FirebaseFirestore.instance,
    pricing,
  );

  // Repositories
  final authRepository = AuthRepository(userDao);

  final cargoRepository = CargoRepository(
    cargoDao,
    cargoCloudRepository,
    historyDao,
    userDao,
  );

  runApp(
    CargoApp(
      authRepository: authRepository,
      cargoRepository: cargoRepository,
      pricing: pricing,
    ),
  );
}
