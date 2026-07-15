import 'package:flutter/material.dart';
import 'package:frontend/halaman_home.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'core/app_colors.dart';
import 'widgets/custom_button.dart';
import 'widgets/custom_textfield.dart';
import 'halaman_register.dart';

class HalamanLogin extends StatefulWidget {
  const HalamanLogin({super.key});

  @override
  State<HalamanLogin> createState() => _HalamanLoginState();
}

class _HalamanLoginState extends State<HalamanLogin> {
  bool _obscurePassword = true; 
  bool _isLoading = false; // Status loading saat request API

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Proses login ke backend
  Future<void> prosesLogin() async {
    setState(() {
      _isLoading = true;
    });

    // Menggunakan 10.0.2.2 untuk akses localhost dari emulator Android dan menyesuaikan endpoint dengan backend yang digunakan
    final String urlAPI = "http://10.0.2.2:5000/api/login";

    try {
      final response = await http.post(
        Uri.parse(urlAPI),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": _emailController.text.trim(),
          "password": _passwordController.text,
        }),
      );

      // Jika Backend Python merespons status sukses (200 OK)
      if (response.statusCode == 200) {
        final Map<String, dynamic> dataRespon = jsonDecode(response.body);

        // Ambil token dari respons login
        String tokenStr = dataRespon['token'] ?? dataRespon['access_token'] ?? '';

        // Simpan token ke penyimpanan lokal HP (Shared Preferences)
        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('token_user', tokenStr);

        final dynamic rawUser = dataRespon['user'] ?? dataRespon['data'] ?? dataRespon;
        String userName = '';
        String userEmail = '';
        String userCreatedAt = '';
        if (rawUser is Map) {
          userName = rawUser['nama']?.toString() ?? rawUser['name']?.toString() ?? '';
          userEmail = rawUser['email']?.toString() ?? '';
          userCreatedAt = rawUser['created_at']?.toString() ?? '';
        }
        userName = userName.trim();
        userEmail = userEmail.trim();
        if (userName.isEmpty) {
          userName = dataRespon['nama']?.toString().trim() ?? dataRespon['name']?.toString().trim() ?? '';
        }
        if (userEmail.isEmpty) {
          userEmail = dataRespon['email']?.toString().trim() ?? '';
        }
        if (userCreatedAt.isEmpty) {
          userCreatedAt = dataRespon['created_at']?.toString().trim() ?? '';
        }

        if (userName.isNotEmpty) {
          await prefs.setString('user_name', userName);
        } else {
          await prefs.remove('user_name');
        }

        if (userEmail.isNotEmpty) {
          await prefs.setString('user_email', userEmail);
        } else {
          await prefs.remove('user_email');
        }

        if (userCreatedAt.isNotEmpty) {
          await prefs.setString('user_created_at', userCreatedAt);
        } else {
          await prefs.remove('user_created_at');
        }

        setState(() {
          _isLoading = false;
        });

        if (mounted) {
          // Meluncur langsung ke HalamanHome
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => HalamanHome(initialUserName: userName)),
          );
        }
      } else {
        // Jika respons bukan 200 (misal: password salah / user tidak terdaftar)
        setState(() {
          _isLoading = false;
        });
        final Map<String, dynamic> errorData = jsonDecode(response.body);
        _showNotif(errorData['message'] ?? 'Login gagal, periksa kembali data Anda.');
      }
    } catch (e) {
      // Jika server Python mati atau IP salah ketik
      setState(() {
        _isLoading = false;
      });
      _showNotif("Gagal terhubung ke backend Python.");
    }
  }

  // Fungsi helper untuk memunculkan pesan error 
  void _showNotif(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        backgroundColor: AppColors.danger,
      ),
    );
  }

  @override
  void dispose() {
    // Membersihkan memori controller saat halaman ditinggalkan
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  
                  // 1. LOGO LOGIN
                  Image.asset(
                    'assets/images/login_logo.png',
                    height: 100,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'FUEL COMPASS',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                      letterSpacing: 1.2,
                    ),
                  ),

                  const SizedBox(height: 32),

                  // 2. TEKS UTAMA
                  const Text(
                    'Login',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Silahkan masuk ke akun Anda',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Input email
                  CustomTextField(
                    controller: _emailController,
                    label: 'Email',
                    hintText: 'Masukkan email',
                    suffixIcon: Icon(Icons.email_outlined, color: AppColors.primary.withOpacity(0.6)),
                  ),

                  // Input password
                  CustomTextField(
                    controller: _passwordController,
                    label: 'Password',
                    hintText: 'Masukkan password',
                    isPassword: _obscurePassword, 
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: AppColors.primary.withOpacity(0.6),
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword; 
                        });
                      },
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Tombol login
                  CustomButton(
                    text: _isLoading ? 'Memuat...' : 'Masuk',
                    onPressed: () {
                      if (_isLoading) return; 

                      // Validasi input kosong
                      if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
                        _showNotif("Email dan Password tidak boleh kosong!");
                      } else {
                        prosesLogin(); 
                      }
                    },
                  ),

                  const SizedBox(height: 24),

                  // 6. TEKS LINK REGISTER
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Belum punya akun? ',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const HalamanRegister(),
                              ),
                            );
                          },
                          child: const Text(
                            'Daftar di sini',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}