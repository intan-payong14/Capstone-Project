import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'core/app_colors.dart';
import 'halaman_login.dart'; 

class HalamanProfil extends StatefulWidget {
  final VoidCallback? onBack; 

  const HalamanProfil({super.key, this.onBack});

  @override
  State<HalamanProfil> createState() => _HalamanProfilState();
}

class _HalamanProfilState extends State<HalamanProfil> {
  bool _isLoading = false;
  String _namaUser = "Pengguna";
  String _emailUser = "-";
  final String _password = "********";
  String _tanggalBergabung = "-";

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString('user_name')?.trim();
    final savedEmail = prefs.getString('user_email')?.trim();
    final savedJoinedAt = prefs.getString('user_created_at')?.trim();

    if (!mounted) return;

    setState(() {
      if (savedName != null && savedName.isNotEmpty) {
        _namaUser = savedName;
      }
      if (savedEmail != null && savedEmail.isNotEmpty) {
        _emailUser = savedEmail;
      }
      _tanggalBergabung = _formatJoinDate(savedJoinedAt);
    });

    final token = prefs.getString('token_user')?.trim();
    if (token == null || token.isEmpty) return;

    try {
      final response = await http.get(
        Uri.parse('http://10.0.2.2:5000/api/user/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final data = body['data'] as Map<String, dynamic>?;
        final profileName = data?['nama']?.toString().trim() ?? '';
        final profileEmail = data?['email']?.toString().trim() ?? '';
        final createdAt = data?['created_at']?.toString().trim() ?? '';

        if (!mounted) return;

        setState(() {
          if (profileName.isNotEmpty) {
            _namaUser = profileName;
          }
          if (profileEmail.isNotEmpty) {
            _emailUser = profileEmail;
          }
          _tanggalBergabung = _formatJoinDate(createdAt);
        });

        if (profileName.isNotEmpty) {
          await prefs.setString('user_name', profileName);
        }
        if (profileEmail.isNotEmpty) {
          await prefs.setString('user_email', profileEmail);
        }
        if (createdAt.isNotEmpty) {
          await prefs.setString('user_created_at', createdAt);
        }
      }
    } catch (_) {
    }
  }

  // Tampilan dialog konfirmasi logout
  Future<void> _prosesLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            "Konfirmasi Logout",
            style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
          ),
          content: const Text(
            "Apakah Anda yakin ingin keluar dari akun ini?",
            style: TextStyle(color: AppColors.primary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                "Batal",
                style: TextStyle(
                  color: AppColors.textGrey, 
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Keluar"),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('token_user');
      await prefs.remove('user_name');
      await prefs.remove('user_email');
      await prefs.remove('user_created_at');

      if (!mounted) return;
      
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const HalamanLogin(),
        ),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Buat inisial dari nama
    String inisial = "";
    List<String> namaSplit = _namaUser.split(" ");
    if (namaSplit.length >= 2) {
      inisial = "${namaSplit[0][0]}${namaSplit[1][0]}".toUpperCase();
    } else if (namaSplit.isNotEmpty) {
      inisial = namaSplit[0][0].toUpperCase();
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  
                  // Bar navigasi atas
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                          onPressed: () {
                            if (widget.onBack != null) {
                              widget.onBack!();
                            } else if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            }
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.logout, color: AppColors.danger),
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                          onPressed: _prosesLogout,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Header profil
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            inisial,
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _namaUser,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Daftar informasi profil
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _buildInfoRow(
                          icon: Icons.email_outlined,
                          label: "Email",
                          value: _emailUser,
                        ),
                        const Divider(height: 1, color: Color(0xFFE5E7EB)),

                        _buildInfoRow(
                          icon: Icons.lock_outline,
                          label: "Password",
                          value: _password,
                        ),
                        const Divider(height: 1, color: Color(0xFFE5E7EB)),

                        _buildInfoRow(
                          icon: Icons.calendar_today_outlined,
                          label: "Bergabung Sejak",
                          value: _tanggalBergabung,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  String _formatJoinDate(String? rawDate) {
    final value = rawDate?.trim();
    if (value == null || value.isEmpty || value.toLowerCase() == 'null') {
      return '-';
    }

    try {
      final parsed = DateTime.tryParse(value.replaceFirst(' ', 'T'));
      if (parsed != null) {
        return '${parsed.day} ${_monthName(parsed.month)} ${parsed.year}';
      }
    } catch (_) {}

    return value;
  }

  String _monthName(int month) {
    switch (month) {
      case 1:
        return 'Januari';
      case 2:
        return 'Februari';
      case 3:
        return 'Maret';
      case 4:
        return 'April';
      case 5:
        return 'Mei';
      case 6:
        return 'Juni';
      case 7:
        return 'Juli';
      case 8:
        return 'Agustus';
      case 9:
        return 'September';
      case 10:
        return 'Oktober';
      case 11:
        return 'November';
      case 12:
        return 'Desember';
      default:
        return '-';
    }
  }

  // Builder baris informasi
  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 20),
              const SizedBox(width: 10),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 30.0), 
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}