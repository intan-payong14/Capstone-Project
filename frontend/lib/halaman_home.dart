import 'halaman_prediksi.dart';
import 'halaman_riwayat.dart';
import 'halaman_profil.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'core/app_colors.dart';


class HalamanHome extends StatefulWidget {
  final String? initialUserName;
  const HalamanHome({super.key, this.initialUserName});

  @override
  State<HalamanHome> createState() => _HalamanHomeState();
}

class _HalamanHomeState extends State<HalamanHome> {
  int _currentIndex = 0;
  final List<int> _navigationStack = [0];
  String _userName = 'Pengguna';

  @override
  void initState() {
    super.initState();
    if (widget.initialUserName != null && widget.initialUserName!.trim().isNotEmpty) {
      _userName = widget.initialUserName!.trim();
    }
    _loadUserName();
    _fetchUserProfile();
  }

  // Set current tab and keep history for back navigation across multiple pages
  void _setCurrentIndex(int newIndex) {
    if (newIndex == _currentIndex) return;
    setState(() {
      _navigationStack.add(_currentIndex);
      _currentIndex = newIndex;
    });
  }

  void _navigateToPrediksi() {
    _setCurrentIndex(1);
  }

  void _goBackToPreviousPage() {
    if (_navigationStack.isEmpty) {
      setState(() {
        _currentIndex = 0;
      });
      return;
    }

    final previousIndex = _navigationStack.removeLast();
    setState(() {
      _currentIndex = previousIndex;
    });
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString('user_name')?.trim();
    if (savedName != null && savedName.isNotEmpty) {
      setState(() {
        _userName = savedName;
      });
    }
  }

  Future<void> _fetchUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token_user')?.trim();
    if (token == null || token.isEmpty) {
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('http://10.0.2.2:5000/api/user/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> dataResponse = jsonDecode(response.body);
        final String profileName = dataResponse['data']?['nama']?.toString().trim() ?? '';
        final String createdAt = dataResponse['data']?['created_at']?.toString().trim() ?? '';
        if (profileName.isNotEmpty && profileName != _userName) {
          await prefs.setString('user_name', profileName);
          if (mounted) {
            setState(() {
              _userName = profileName;
            });
          }
        }

        if (createdAt.isNotEmpty) {
          await prefs.setString('user_created_at', createdAt);
        }
      }
    } catch (_) {
      // ignore failures; home can still use stored nama or default
    }
  }

  String _buildInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) {
      return parts.first.length >= 2 ? parts.first.substring(0, 2).toUpperCase() : parts.first.toUpperCase();
    }
    return parts.take(2).map((part) => part.substring(0, 1).toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _buildPage(_currentIndex),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        currentIndex: _currentIndex,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: Colors.grey.shade500,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
        onTap: (index) {
          _setCurrentIndex(index);
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics_outlined),
            activeIcon: Icon(Icons.analytics),
            label: 'Prediksi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'Riwayat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  // Widget untuk menampilkan halaman berdasarkan index
  Widget _buildPage(int index) {
    switch (index) {
      case 1:
        return HalamanPrediksi(onBack: _goBackToPreviousPage);
      case 2:
        return _buildHalamanRiwayat();
      case 3:
        return _buildHalamanProfil();
      case 0:
      default:
        return _buildHomeContent();
    }
  }

  // Konten halaman beranda
  Widget _buildHomeContent() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 32.0, bottom: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. HEADER 
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Halo, $_userName!',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text('👋', style: TextStyle(fontSize: 18)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Selamat datang di Fuel Compass',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _buildInitials(_userName),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // 2. BANNER PREDIKSI UTAMA
            GestureDetector(
              onTap: _navigateToPrediksi,
              child: Container(
                width: double.infinity,
                height: 215,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  image: const DecorationImage(
                    image: AssetImage('assets/images/home_banner.png'),
                    fit: BoxFit.cover,
                  ),
                ),
                child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Prediksi konsumsi\nBBM dengan cepat\ndan akurat',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Gunakan mesin prediksi berbasis\nLinear Regression dan Decision Tree\nuntuk hasil yang lebih akurat.',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 10,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1C40F),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Prediksi Sekarang',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Icon(Icons.arrow_forward, size: 14, color: AppColors.primary),
                              ],
                            ),
                          )
                        ],
                      ),
                    )
                  ],
                ),
              ),
            ),

            const SizedBox(height: 28),

            // 3. MENU CEPAT
            const Text(
              'Menu Cepat',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: _buildMenuCard(
                    icon: Icons.analytics_outlined,
                    iconColor: Colors.blue,
                    title: 'Prediksi',
                    desc: 'Hitung prediksi konsumsi BBM',
                    onTap: _navigateToPrediksi,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMenuCard(
                    icon: Icons.assignment_outlined,
                    iconColor: AppColors.success,
                    title: 'Riwayat',
                    desc: 'Lihat riwayat prediksi Anda',
                    onTap: () {
                      _setCurrentIndex(2);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMenuCard(
                    icon: Icons.person_outline_rounded,
                    iconColor: Colors.purple,
                    title: 'Profil',
                    desc: 'Lihat informasi akun Anda',
                    onTap: () {
                      _setCurrentIndex(3);
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildHalamanRiwayat() {
    return HalamanRiwayat(onBack: _goBackToPreviousPage);
  }

  // Panggil halaman profil dengan callback kembali
  Widget _buildHalamanProfil() {
    return HalamanProfil(onBack: _goBackToPreviousPage);
  }

  // Builder card menu
  Widget _buildMenuCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String desc,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 155, // Tinggi card menu
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade100, width: 1),
          boxShadow: [
            // Tambah shadow ringan untuk tampilan
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 13),
            ),
            const SizedBox(height: 6),
            Text(
              desc,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade500, fontSize: 9, height: 1.2),
            ),
          ],
        ),
      ),
    );
  }
}