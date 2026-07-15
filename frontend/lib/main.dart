import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'halaman_splash_screen.dart';

void main() {
  runApp(const FuelCompassApp());
}

class FuelCompassApp extends StatelessWidget {
  const FuelCompassApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fuel Compass',
      theme: ThemeData(
        useMaterial3: true,
        textTheme: GoogleFonts.interTextTheme(
          Theme.of(context).textTheme,
        ),
      ),
      home: const HalamanSplashScreen(),
    );
  }
}