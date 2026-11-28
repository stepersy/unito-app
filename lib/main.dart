import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Run the app with provider observer for debugging
  runApp(
    const ProviderScope(
      child: UniToApp(),
    ),
  );
}