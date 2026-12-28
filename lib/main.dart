import 'package:flutter/material.dart';

import 'screens/scanner_screen.dart';
import 'services/api_service.dart';

void main() {
  runApp(const LibrairieScannerApp());
}

class LibrairieScannerApp extends StatelessWidget {
  const LibrairieScannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final apiService = LibrairieApiService();
    return MaterialApp(
      title: 'Librairie Scanner',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: ScannerScreen(apiService: apiService),
    );
  }
}