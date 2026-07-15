import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/app_colors.dart';
import 'widgets/custom_button.dart';
import 'widgets/custom_textfield.dart';
import 'halaman_hasil_prediksi.dart';

class HalamanPrediksi extends StatefulWidget {
  final VoidCallback? onBack;
  const HalamanPrediksi({super.key, this.onBack});

  @override
  State<HalamanPrediksi> createState() => _HalamanPrediksiState();
}

class _HalamanPrediksiState extends State<HalamanPrediksi> {
  // Controller input kendaraan
  final TextEditingController _namaMobilController = TextEditingController();
  final TextEditingController _beratController = TextEditingController();
  final TextEditingController _kapasitasMesinController = TextEditingController();
  final TextEditingController _dayaMesinController = TextEditingController();
  final TextEditingController _emisiController = TextEditingController();

  // Pilihan dropdown
  String? _jenisBahanBakarSelected;
  int? _kelasKendaraanSelected;

  bool _isLoading = false;

  // Data opsi bahan bakar dan kelas kendaraan
  final List<String> _listBahanBakar = ['Bensin', 'Diesel', 'Listrik / Hybrid'];
  final List<Map<String, dynamic>> _listKelasKendaraan = [
    {'label': 'Sedan / Compact / Hatchback', 'value': 1},
    {'label': 'SUV / MPV / Minivan', 'value': 2},
    {'label': 'Truck / Bus / Kendaraan Besar', 'value': 3},
  ];

  // Proses request prediksi
  Future<void> prosesHitungPrediksi() async {
    setState(() { _isLoading = true; });

    // Ambil dan validasi input
    final nama = _namaMobilController.text.trim();
    final berat = int.tryParse(_beratController.text.trim());
    final cc = int.tryParse(_kapasitasMesinController.text.trim());
    final daya = int.tryParse(_dayaMesinController.text.trim());
    final co2 = double.tryParse(_emisiController.text.trim());
    final bbm = _jenisBahanBakarSelected;
    // Validasi nilai kelas kendaraan
    int? kelasVal = _kelasKendaraanSelected;

    if (nama.isEmpty || berat == null || cc == null || daya == null || co2 == null || bbm == null || kelasVal == null) {
      if (mounted) {
        setState(() { _isLoading = false; });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Periksa kembali semua input, pastikan terisi dan benar.'), backgroundColor: AppColors.danger),
        );
      }
      return;
    }

    final payload = {
      'nama_mobil': nama,
      'mass': berat,
      'engine_capacity': cc,
      'engine_power': daya,
      'co2_emission': co2,
      'fuel_type': bbm,
      'vehicle_class': kelasVal,
    };

    try {
      // Ambil token dari SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token_user')?.trim();
      if (token == null || token.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Anda perlu login sebelum melakukan prediksi.'), backgroundColor: AppColors.danger),
          );
        }
        throw Exception('Tidak ada token autentikasi');
      }

      final uri = Uri.parse('http://10.0.2.2:5000/api/predict');
      final resp = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(payload),
      );

      if (resp.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(resp.body) as Map<String, dynamic>;

        double? hasilLinear;
        double? hasilDecisionTree;

        // Ambil hasil prediksi dari response baru backend
        if (data['hasil_prediksi'] is Map) {
          final prediksi = data['hasil_prediksi'] as Map<String, dynamic>;
          if (prediksi['linear_regression'] != null) hasilLinear = (prediksi['linear_regression'] as num).toDouble();
          if (prediksi['decision_tree'] != null) hasilDecisionTree = (prediksi['decision_tree'] as num).toDouble();
        }

        // Fallback jika respons menggunakan struktur lama
        if (hasilLinear == null && data['linear_regression'] != null) hasilLinear = (data['linear_regression'] as num).toDouble();
        if (hasilDecisionTree == null && data['decision_tree'] != null) hasilDecisionTree = (data['decision_tree'] as num).toDouble();

        if (hasilLinear != null && hasilDecisionTree != null) {
          final rekomendasiModel = data['best_model_recommended']?.toString();
          final kelasLabel = _listKelasKendaraan.firstWhere(
            (item) => item['value'] == kelasVal,
            orElse: () => {'label': 'Tidak diketahui', 'value': kelasVal},
          )['label'] as String;

          final displayData = {
            'nama': nama,
            'berat': berat,
            'cc': cc,
            'daya': daya,
            'hp': daya,
            'co2': co2,
            'bbm': bbm,
            'kelas': kelasLabel,
            'kelasValue': kelasVal,
          };

          if (mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => HalamanHasilPrediksi(
                  dataKendaraan: displayData,
                  hasilLinear: hasilLinear!,
                  hasilDecisionTree: hasilDecisionTree!,
                  recommendedModel: rekomendasiModel,
                ),
              ),
            );
          }
        } else {
          throw Exception('Response backend tidak berisi hasil prediksi di field yang diharapkan');
        }
      } else {
        if (resp.statusCode == 401) {
          // Tangani token tidak valid
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Autentikasi gagal (401). Silakan login ulang.'), backgroundColor: AppColors.danger),
            );
          }
          throw Exception('Unauthorized (401)');
        }
        throw Exception('Backend error: ${resp.statusCode}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memproses prediksi: ${e.toString()}'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  @override
  void dispose() {
    _namaMobilController.dispose();
    _beratController.dispose();
    _kapasitasMesinController.dispose();
    _dayaMesinController.dispose();
    _emisiController.dispose();
    super.dispose();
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
            // Header halaman
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: AppColors.primary),
                  onPressed: () {
                    if (widget.onBack != null) {
                      widget.onBack!();
                    }
                  },
                ),
                const SizedBox(width: 8),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Prediksi Baru',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                    Text(
                      'Masukkan spesifikasi kendaraan Anda',
                      style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
                    ),
                  ],
                )
              ],
            ),

            const SizedBox(height: 24),

            // Form input
            CustomTextField(
              controller: _namaMobilController,
              label: 'Nama Mobil',
              hintText: 'Masukkan nama mobil',
            ),

            CustomTextField(
              controller: _beratController,
              label: 'Berat Kendaraan (kg)',
              hintText: 'Contoh: 1200',
              keyboardType: TextInputType.number, // Memunculkan keyboard angka
            ),

            CustomTextField(
              controller: _kapasitasMesinController,
              label: 'Kapasitas Mesin (cc)',
              hintText: 'Contoh: 1500',
              keyboardType: TextInputType.number,
            ),

            CustomTextField(
              controller: _dayaMesinController,
              label: 'Daya Mesin (kW)',
              hintText: 'Contoh: 110',
              keyboardType: TextInputType.number,
            ),

            CustomTextField(
              controller: _emisiController,
              label: 'Emisi CO₂ (gr/km)',
              hintText: 'Contoh: 120',
              keyboardType: TextInputType.number,
            ),

            // Label bahan bakar
            const Padding(
              padding: EdgeInsets.only(bottom: 8.0),
              child: Text(
                'Pilih jenis bahan bakar',
                style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 13),
              ),
            ),
            DropdownButtonFormField<String>(
              value: _jenisBahanBakarSelected,
              hint: const Text('Pilih jenis bahan bakar', style: TextStyle(fontSize: 13, color: Colors.grey)),
              decoration: _buildDropdownDecoration(),
              items: _listBahanBakar.map((String value) {
                return DropdownMenuItem<String>(value: value, child: Text(value, style: const TextStyle(fontSize: 13)));
              }).toList(),
              onChanged: (newValue) {
                setState(() { _jenisBahanBakarSelected = newValue; });
              },
            ),

            const SizedBox(height: 16),

            // Label kelas kendaraan
            const Padding(
              padding: EdgeInsets.only(bottom: 8.0),
              child: Text(
                'Pilih kelas kendaraan',
                style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 13),
              ),
            ),
            DropdownButtonFormField<int>(
              value: _kelasKendaraanSelected,
              hint: const Text('Pilih kelas kendaraan', style: TextStyle(fontSize: 13, color: Colors.grey)),
              decoration: _buildDropdownDecoration(),
              items: _listKelasKendaraan.map((item) {
                return DropdownMenuItem<int>(
                  value: item['value'] as int,
                  child: Text(item['label'] as String, style: const TextStyle(fontSize: 13)),
                );
              }).toList(),
              onChanged: (int? newValue) {
                  setState(() { _kelasKendaraanSelected = newValue; });
                },
            ),

            const SizedBox(height: 32),

            // Tombol prediksi
            CustomButton(
              text: _isLoading ? 'Memproses...' : 'Prediksi',
              onPressed: () {
                if (_isLoading) return;

                // Validasi form kosong
                if (_namaMobilController.text.isEmpty ||
                    _beratController.text.isEmpty ||
                    _kapasitasMesinController.text.isEmpty ||
                    _dayaMesinController.text.isEmpty ||
                    _emisiController.text.isEmpty ||
                    _jenisBahanBakarSelected == null ||
                    _kelasKendaraanSelected == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Semua data spesifikasi wajib diisi!'), backgroundColor: AppColors.danger),
                  );
                  return;
                }

                prosesHitungPrediksi();
              },
            ),
          ],
        ),
        ),
      ),
    );
  }

  // Helper styling dekorasi Dropdown agar seragam dengan CustomTextField
  InputDecoration _buildDropdownDecoration() {
    return InputDecoration(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      filled: true,
      fillColor: Colors.white,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }
}