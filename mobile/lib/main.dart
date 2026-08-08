import 'package:flutter/material.dart';
import 'screens/auth_gate.dart';

void main() {
  runApp(const PokedexAnimauxApp());
}

class PokedexAnimauxApp extends StatelessWidget {
  const PokedexAnimauxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pokédex Animaux',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.dark,
        ),
      ),
      home: const AuthGate(),
    );
  }
}
