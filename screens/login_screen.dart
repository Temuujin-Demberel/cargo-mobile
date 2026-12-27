import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/validators.dart';
import '../providers/auth_provider.dart';
import '../providers/cloud_auth_provider.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, this.from});

  final String? from;

  @override
  Widget build(BuildContext context){
    final cloud = context.watch<CloudAuthProvider?>();

    if (cloud == null){
      return Scaffold(
        appBar: AppBar(title: const Text('Нэвтрэх')),
        body: 
      ) 
    }
  }
}