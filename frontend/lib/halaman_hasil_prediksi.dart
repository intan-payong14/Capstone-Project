import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'core/app_colors.dart';
import 'halaman_home.dart';
import 'halaman_prediksi.dart';

class HalamanHasilPrediksi extends StatefulWidget {
  // Data kendaraan dan hasil prediksi
  final Map<String, dynamic> dataKendaraan;
  final double hasilLinear;
  final double hasilDecisionTree;
  final bool fromHistory;
  final String? recommendedModel;

  const HalamanHasilPrediksi({
    super.key,
    required this.dataKendaraan,
    required this.hasilLinear,
    required this.hasilDecisionTree,
    this.fromHistory = false,
    this.recommendedModel,
  });

  @override
  State<HalamanHasilPrediksi> createState() => _HalamanHasilPrediksiState();
}

class _HalamanHasilPrediksiState extends State<HalamanHasilPrediksi> {
  bool _isSaving = false;

  // Simpan hasil prediksi ke riwayat
  Future<void> simpanKeRiwayat() async {
    setState(() { _isSaving = true; });
    
    try {
      // Ambil token
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token_user');
      
      if (token == null || token.isEmpty) {
        throw Exception('Token tidak ditemukan. Silakan login kembali.');
      }

      // Buat payload untuk request
      final kelasValueRaw = widget.dataKendaraan['kelasValue'] ?? widget.dataKendaraan['kelas'];
      final vehicleClass = kelasValueRaw is int
          ? kelasValueRaw
          : int.tryParse(kelasValueRaw.toString()) ?? 0;

      final payload = {
        'nama_mobil': widget.dataKendaraan['nama'],
        'mass': double.parse(widget.dataKendaraan['berat'].toString()),
        'engine_capacity': double.parse(widget.dataKendaraan['cc'].toString()),
        'engine_power': double.parse(widget.dataKendaraan['hp'].toString()),
        'co2_emission': double.parse(widget.dataKendaraan['co2'].toString()),
        'fuel_type': widget.dataKendaraan['bbm'].toString().toUpperCase(),
        'vehicle_class': vehicleClass,
        'hasil_linear_regression': widget.hasilLinear,
        'hasil_decision_tree': widget.hasilDecisionTree,
      };

      // Kirim data ke endpoint riwayat
      final response = await http.post(
        Uri.parse('http://10.0.2.2:5000/api/history/save'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        setState(() { _isSaving = false; });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: Colors.green,
              content: Row(
                children: const [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 10),
                  Expanded(child: Text('Hasil prediksi berhasil disimpan ke Riwayat!')),
                ],
              ),
            ),
          );
          // Kembali ke halaman home setelah simpan
          Future.delayed(const Duration(milliseconds: 800), () {
            if (mounted) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const HalamanHome()),
                (route) => false,
              );
            }
          });
        }
      } else {
        final errorData = jsonDecode(response.body) as Map<String, dynamic>;
        throw Exception(errorData['message'] ?? 'Gagal menyimpan riwayat: ${response.statusCode}');
      }
    } catch (e) {
      setState(() { _isSaving = false; });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  


  String _formatNumber(dynamic value) {
    if (value == null) return '-';

    if (value is int) return value.toString();

    if (value is double) {
      if (value == value.toInt()) {
        return value.toInt().toString(); // 120.0 -> 120
      }
      return value.toString(); // 120.5 -> 120.5
    }

    final number = double.tryParse(value.toString());
    if (number != null) {
      if (number == number.toInt()) {
        return number.toInt().toString();
      }
      return number.toString();
    }

    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 24.0, bottom: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              
              // 1. APP BAR 
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: AppColors.primary),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hasil Prediksi',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                      Text(
                        'Perbandingan hasil dari dua metode',
                        style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
                      ),
                    ],
                  )
                ],
              ),

              const SizedBox(height: 24),

              // 2. CARD HASIL MODEL 
              Row(
                children: [
                  // CARD LINEAR REGRESSION
                  Expanded(
                    child: _buildCardModel(
                      title: 'Linear Regression',
                      hasil: widget.hasilLinear.toStringAsFixed(2),
                      icon: Icons.analytics_outlined,
                      colorTheme: AppColors.primary,
                              hasRecommendation: widget.recommendedModel == 'Linear Regression', // Aktif untuk model Linear Regression
                    ),
                  ),
                  const SizedBox(width: 12),
                  
                  // CARD DECISION TREE
                  Expanded(
                    child: _buildCardModel(
                      title: 'Decision Tree',
                      hasil: widget.hasilDecisionTree.toStringAsFixed(2),
                      icon: Icons.account_tree_outlined,
                      colorTheme: AppColors.success,
                      // Aktif jika model Decision Tree atau default
                      hasRecommendation: widget.recommendedModel == 'Decision Tree' || widget.recommendedModel == null, 
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // 3. DETAIL SPESIFIKASI KENDARAAN 
              const Text(
                'Detail Spesifikasi',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade100),
                ),
                child: Column(
                  children: [
                    _buildDetailRow('Nama Mobil', widget.dataKendaraan['nama'] ?? '-'),
                    _buildDetailRow('Berat Kendaraan', '${_formatNumber(widget.dataKendaraan['berat'])} kg'),
                    _buildDetailRow('Kapasitas Mesin', '${_formatNumber(widget.dataKendaraan['cc'])} cc'),
                    _buildDetailRow('Daya Mesin', '${_formatNumber(widget.dataKendaraan['daya'] ?? widget.dataKendaraan['hp'])} kW'),
                    _buildDetailRow('Emisi CO₂', '${_formatNumber(widget.dataKendaraan['co2'])} g/km',),
                    _buildDetailRow('Jenis Bahan Bakar', widget.dataKendaraan['bbm'] ?? '-'),
                    _buildDetailRow('Kelas Kendaraan', widget.dataKendaraan['kelas']?.toString() ?? '-'),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // 4. STRUKTUR TOMBOL AKSI 
              Row(
                children: [
                  // Tombol Simpan ke Riwayat 
                  if (!widget.fromHistory)
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.bookmark_border, size: 18),
                        label: Text(_isSaving ? 'Menyimpan...' : 'Simpan ke Riwayat'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary, width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        onPressed: _isSaving ? null : () => simpanKeRiwayat(),
                      ),
                    ),
                  if (!widget.fromHistory) const SizedBox(width: 12),

                  // Tombol Prediksi Lagi 
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.refresh, size: 18, color: Colors.white),
                      label: const Text('Prediksi Lagi'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const HalamanPrediksi()),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Builder card perbandingan model
  Widget _buildCardModel({
    required String title,
    required String hasil,
    required IconData icon,
    required Color colorTheme,
    required bool hasRecommendation,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          height: 156,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasRecommendation ? colorTheme : colorTheme.withOpacity(0.2),
              width: hasRecommendation ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.bold, color: colorTheme, fontSize: 13),
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  hasil,
                  style: TextStyle(fontWeight: FontWeight.bold, color: colorTheme, fontSize: 24),
                ),
              ),
              const Text(
                'L/100km',
                style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: colorTheme.withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(icon, color: colorTheme, size: 20),
              )
            ],
          ),
        ),
        
        // Lencana "DIREKOMENDASIKAN" di Atas Card 
        if (hasRecommendation)
          Positioned(
            top: -10,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF27AE60), // Hijau badge rekomendasi
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'DIREKOMENDASIKAN',
                  style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // Builder baris detail spesifikasi
  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 1,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 1,
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}