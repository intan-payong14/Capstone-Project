import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'core/app_colors.dart';
import 'widgets/custom_button.dart';
import 'widgets/custom_textfield.dart';

class HalamanRegister extends StatefulWidget {
  const HalamanRegister({super.key});

  @override
  State<HalamanRegister> createState() => _HalamanRegisterState();
}

class _HalamanRegisterState extends State<HalamanRegister> {
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false; // Status loading saat register

  // Controller input user
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  // Proses register ke backend
  Future<void> prosesRegister() async {
    setState(() {
      _isLoading = true;
    });

    final String urlAPI = "http://10.0.2.2:5000/api/register";

    try {
      final response = await http.post(
        Uri.parse(urlAPI),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "nama": _nameController.text.trim(),
          "email": _emailController.text.trim(),
          "password": _passwordController.text,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        setState(() {
          _isLoading = false;
        });
        
        _showNotif("Registrasi Berhasil! Silakan masuk.", isSuccess: true);
        
        if (mounted) {
          Navigator.pop(context); 
        }
      } else {
        setState(() {
          _isLoading = false;
        });
        final Map<String, dynamic> errorData = jsonDecode(response.body);
        _showNotif(errorData['message'] ?? 'Registrasi gagal, coba lagi.');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showNotif("Gagal terhubung ke server Python.");
    }
  }

  void _showNotif(String pesan, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        backgroundColor: isSuccess ? Colors.green : AppColors.danger,
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                
                // 1. TOMBOL KEMBALI
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: AppColors.primary, size: 28),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                  ),
                ),

                const SizedBox(height: 24),

                // 2. JUDUL
                const Text(
                  'Registrasi Akun',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Lengkapi data berikut untuk membuat akun',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 40),

                // 3. INPUT NAMA LENGKAP
                CustomTextField(
                  controller: _nameController,
                  label: 'Nama Lengkap',
                  hintText: 'Masukkan nama lengkap',
                  suffixIcon: Icon(Icons.person_outline, color: AppColors.primary.withOpacity(0.6)),
                ),

                // 4. INPUT EMAIL
                CustomTextField(
                  controller: _emailController,
                  label: 'Email',
                  hintText: 'Masukkan email',
                  suffixIcon: Icon(Icons.email_outlined, color: AppColors.primary.withOpacity(0.6)),
                ),

                // 5. INPUT PASSWORD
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

                // 6. INPUT KONFIRMASI PASSWORD
                CustomTextField(
                  controller: _confirmPasswordController,
                  label: 'Konfirmasi Password',
                  hintText: 'Konfirmasi password',
                  isPassword: _obscureConfirmPassword,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      color: AppColors.primary.withOpacity(0.6),
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureConfirmPassword = !_obscureConfirmPassword;
                      });
                    },
                  ),
                ),

                const SizedBox(height: 24),

                // 7. TOMBOL DAFTAR UTAMA 
                CustomButton(
                  text: _isLoading ? 'Memproses...' : 'Daftar',
                  onPressed: () {
                    if (_isLoading) return;

                    // Validasi Dasar
                    if (_nameController.text.isEmpty ||
                        _emailController.text.isEmpty ||
                        _passwordController.text.isEmpty ||
                        _confirmPasswordController.text.isEmpty) {
                      _showNotif("Semua field wajib diisi!");
                      return;
                    }

                    if (_passwordController.text != _confirmPasswordController.text) {
                      _showNotif("Password dan Konfirmasi Password tidak cocok!");
                      return;
                    }

                    prosesRegister(); // Kirim request register
                  },
                ),

                const SizedBox(height: 24),

                // 8. TEKS LINK NAVIGASI KE LOGIN
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Sudah punya akun? ',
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
                          Navigator.pop(context);
                        },
                        child: const Text(
                          'Masuk di sini',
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
    );
  }
}