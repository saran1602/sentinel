import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(const GroomGuardApp());
}

class GroomGuardApp extends StatelessWidget {
  const GroomGuardApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GroomGuard AI',
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.deepPurple,
        scaffoldBackgroundColor: const Color(0xFF151521),
        textTheme: GoogleFonts.interTextTheme(Theme.of(context).textTheme.apply(
          bodyColor: Colors.white,
          displayColor: Colors.white,
        )),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1F1F33),
          elevation: 0,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
