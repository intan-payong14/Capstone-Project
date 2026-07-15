import 'package:flutter/material.dart';

class AppColors {
  // Brand Colors (Sesuai Rumus Proporsi Kamu)
  static const Color primary = Color(0xFF022F85);     // Biru Utama (25% - Identitas & Struktur)
  static const Color accent = Color(0xFFF7C60F);      // Kuning Aksen (3% - Sorotan/Kompas)
  static const Color background = Color(0xFFF6F5F5);  // Putih/Abu Sangat Muda (65% - Dominan)
  static const Color surface = Colors.white;          // Putih Bersih (Untuk isi kontainer/card)
  static const Color neutral = Color(0xFFDCDEE0);
  
  // Status/Semantic Colors (Warna Aksi Kontekstual)
  static const Color success = Color(0xFF178E4D);     // Hijau (7% - Notif Sukses & Tombol Positif)
  static const Color danger = Color(0xFFE31B27);      // Merah (Notif Gagal & Tindakan Negatif/Logout)
  static const Color info = Color(0xFF17A2B8);        // Biru Muda (Informasi tambahan)

  // Text Colors
  static const Color textDark = Color(0xFF1F2937);    // Hitam Kalem untuk tulisan utama
  static const Color textGrey = Color(0xFF64748B);    // Abu-abu untuk sub-judul/hint
  static const Color textLight = Colors.white;        // Putih untuk teks di dalam tombol
}