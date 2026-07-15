import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/app_colors.dart';
import 'halaman_home.dart';
import 'halaman_onboarding.dart';

class HalamanSplashScreen extends StatefulWidget {
  const HalamanSplashScreen({super.key});

  @override
  State<HalamanSplashScreen> createState() => _HalamanSplashScreenState();
}

class _HalamanSplashScreenState extends State<HalamanSplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateAfterSplash();
  }

  Future<void> _navigateAfterSplash() async {
    await Future.delayed(const Duration(seconds: 3));
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token_user')?.trim();
    final userName = prefs.getString('user_name')?.trim();

    if (!mounted) return;

    if (token != null && token.isNotEmpty) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => HalamanHome(initialUserName: userName),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HalamanOnboarding()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Stack(
        children: [
          // 1. SILUET GEDUNG 
          Align(
            alignment: Alignment.bottomCenter,
            child: Image.asset(
              'assets/images/splash_screen.png',
              width: double.infinity,
              fit: BoxFit.contain,
              isAntiAlias: true,
              filterQuality: FilterQuality.high,
            ),
          ),

          // 2. Logo
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/fuel_compass_logo.png',
                  width: 135,
                  isAntiAlias: true,
                  filterQuality: FilterQuality.high,
                ),
                
                const SizedBox(height: 24),

                const Text(
                  'FUEL COMPASS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 33,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Predict Smarter, Drive Further',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                
                const SizedBox(height: 80), 
              ],
            ),
          ),
        ],
      ),
    );
  }
}