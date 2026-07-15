import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'core/app_colors.dart';
import 'halaman_hasil_prediksi.dart';

class HalamanRiwayat extends StatefulWidget {
  final VoidCallback? onBack;
  const HalamanRiwayat({super.key, this.onBack});

  @override
  State<HalamanRiwayat> createState() => _HalamanRiwayatState();
}

class _HalamanRiwayatState extends State<HalamanRiwayat> {
  bool _isLoading = true;
  bool _isDeleting = false;
  bool _isFetchingDetail = false;
  String _searchQuery = '';
  List<Map<String, dynamic>> _historyItems = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token_user')?.trim();

      if (token == null || token.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Silakan login terlebih dahulu untuk melihat riwayat.',
              ),
              backgroundColor: AppColors.danger,
            ),
          );
        }
        return;
      }

      final response = await http
          .get(
            Uri.parse('http://10.0.2.2:5000/api/history'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final items = body['data'] as List<dynamic>?;
        if (items != null) {
          _historyItems = items
              .map((e) => Map<String, dynamic>.from(e as Map<String, dynamic>))
              .toList();
        } else {
          _historyItems = [];
        }
      } else {
        final errorBody = jsonDecode(response.body) as Map<String, dynamic>;
        final message = errorBody['message'] ?? 'Gagal memuat riwayat';
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message.toString()),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memuat riwayat: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteHistory(int historyId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) { 
        return AlertDialog(
          // Atur radius dialog
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Hapus riwayat?',
            style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
          ),
          content: const Text(
            'Apakah Anda yakin ingin menghapus riwayat prediksi ini?',
            style: TextStyle(color: AppColors.primary),
          ),
          actions: [
            // Tombol batal
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'Batal',
                style: TextStyle(
                  color: AppColors.textGrey,
                ),
              ),
            ),
            
            // Tombol hapus
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    // Proses hapus riwayat setelah konfirmasi

    if (confirmed != true) {
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token_user')?.trim();
      if (token == null || token.isEmpty) {
        throw Exception('Token tidak ditemukan.');
      }

      final response = await http
          .delete(
            Uri.parse('http://10.0.2.2:5000/api/history/$historyId'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        setState(() {
          _historyItems.removeWhere((item) => item['history_id'] == historyId);
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Riwayat berhasil dihapus.'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } else {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final message = body['message'] ?? 'Gagal menghapus riwayat';
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message.toString()),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menghapus riwayat: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  Future<void> _openHistoryDetail(Map<String, dynamic> item) async {
    setState(() {
      _isFetchingDetail = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token_user')?.trim();
      if (token == null || token.isEmpty) {
        throw Exception('Token tidak ditemukan.');
      }

      final response = await http
          .get(
            Uri.parse(
              'http://10.0.2.2:5000/api/history/detail/${item['history_id']}',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final detail = body['data'] as Map<String, dynamic>?;
        if (detail == null) {
          throw Exception('Data detail riwayat tidak ditemukan.');
        }

        final vehicleClass = detail['vehicle_class'];
        final displayData = {
          'nama': detail['nama_mobil'] ?? '-',
          'berat': detail['mass'] ?? 0,
          'cc': detail['engine_capacity'] ?? 0,
          'daya': detail['engine_power'] ?? 0,
          'hp': detail['engine_power'] ?? 0,
          'co2': detail['co2_emission'] ?? 0,
          'bbm': detail['fuel_type'] ?? '-',
          'kelas': _vehicleClassLabel(vehicleClass),
          'kelasValue': vehicleClass,
          'recommendedModel': detail['best_model_recommended']?.toString(),
        };

        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => HalamanHasilPrediksi(
                dataKendaraan: displayData,
                hasilLinear: (detail['hasil_lr'] as num).toDouble(),
                hasilDecisionTree: (detail['hasil_dc'] as num).toDouble(),
                recommendedModel: displayData['recommendedModel']?.toString(),
                fromHistory: true,
              ),
            ),
          );
        }
      } else {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final message = body['message'] ?? 'Gagal memuat detail riwayat';
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message.toString()),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memuat detail: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isFetchingDetail = false;
        });
      }
    }
  }

  String _vehicleClassLabel(dynamic value) {
    switch (value) {
      case 1:
        return 'Sedan / Compact / Hatchback';
      case 2:
        return 'SUV / MPV / Minivan';
      case 3:
        return 'Truck / Bus / Kendaraan Besar';
      default:
        return 'Tidak diketahui';
    }
  }

  String _formatPredictionValue(double value) {
    final text = value.toStringAsFixed(2);
    if (!text.contains('.')) return text;
    final stripped = text.replaceAll(RegExp(r'0+$'), '');
    return stripped.endsWith('.') ? stripped.substring(0, stripped.length - 1) : stripped;
  }

  String _formatDate(String raw) {
    if (raw.isEmpty) return '';

    final monthWords = {
      'jan': 1,
      'january': 1,
      'feb': 2,
      'february': 2,
      'mar': 3,
      'march': 3,
      'apr': 4,
      'april': 4,
      'mei': 5,
      'may': 5,
      'jun': 6,
      'june': 6,
      'jul': 7,
      'july': 7,
      'agu': 8,
      'aug': 8,
      'august': 8,
      'sep': 9,
      'sept': 9,
      'september': 9,
      'okt': 10,
      'oct': 10,
      'october': 10,
      'nov': 11,
      'november': 11,
      'des': 12,
      'dec': 12,
      'december': 12,
    };

    final cleaned = raw
        .trim()
        .replaceAll(
          RegExp(
            r'^(?:Senin|Selasa|Rabu|Kamis|Jumat|Sabtu|Minggu|Mon|Tue|Wed|Thu|Fri|Sat|Sun)[,\s]+',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'\b(?:GMT|UTC)[+-]?\d{1,4}\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'[+-]\d{2}:?\d{2}$'), '')
        .replaceAll(RegExp(r'Z$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    DateTime? parsed = DateTime.tryParse(cleaned);
    if (parsed == null) {
      final isoMatch = RegExp(r'(\d{4}-\d{2}-\d{2})[T\s]+(\d{2}):(\d{2})(?::\d{2})?').firstMatch(cleaned);
      if (isoMatch != null) {
        parsed = DateTime.tryParse('${isoMatch.group(1)} ${isoMatch.group(2)}:${isoMatch.group(3)}');
      }
    }

    if (parsed == null) {
      final numericMatch = RegExp(r'(\d{1,2})[\/\-](\d{1,2})[\/\-](\d{2,4})[^\d]*(\d{1,2}):(\d{2})').firstMatch(cleaned);
      if (numericMatch != null) {
        final day = int.parse(numericMatch.group(1)!);
        final month = int.parse(numericMatch.group(2)!);
        var year = int.parse(numericMatch.group(3)!);
        if (year < 100) year += 2000;
        final hour = int.parse(numericMatch.group(4)!);
        final minute = int.parse(numericMatch.group(5)!);
        parsed = DateTime(year, month, day, hour, minute);
      }
    }

    if (parsed == null) {
      final monthNameMatch = RegExp(r'(\d{1,2})\s+([A-Za-z]+)\s+(\d{4})\s+(\d{1,2}):(\d{2})(?::\d{2})?').firstMatch(cleaned);
      if (monthNameMatch != null) {
        final day = int.parse(monthNameMatch.group(1)!);
        final month = monthWords[monthNameMatch.group(2)!.toLowerCase()];
        final year = int.parse(monthNameMatch.group(3)!);
        final hour = int.parse(monthNameMatch.group(4)!);
        final minute = int.parse(monthNameMatch.group(5)!);
        if (month != null) {
          parsed = DateTime(year, month, day, hour, minute);
        }
      }
    }

    if (parsed == null) {
      return cleaned;
    }

    const monthNames = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final day = parsed.day.toString();
    final month = monthNames[parsed.month - 1];
    final year = parsed.year.toString();
    final hour = parsed.hour.toString().padLeft(2, '0');
    final minute = parsed.minute.toString().padLeft(2, '0');

    return '$day $month $year • $hour:$minute';
  }

  List<Map<String, dynamic>> get _filteredItems {
    if (_searchQuery.trim().isEmpty) return _historyItems;
    return _historyItems.where((item) {
      final nama = item['nama_mobil']?.toString().toLowerCase() ?? '';
      return nama.contains(_searchQuery.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background, 
      body: SafeArea(
        child: Column( 
          children: [
            
            // Header halaman riwayat
            Padding(
              padding: const EdgeInsets.only(
                left: 20.0,  
                right: 20.0,
                top: 24.0,   
                bottom: 0.0,
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: AppColors.primary),
                    constraints: const BoxConstraints(), // Hapus batas lebar default
                    padding: EdgeInsets.zero,            // Hapus padding default icon
                    onPressed: () {
                      if (widget.onBack != null) {
                        widget.onBack!();
                      } else {
                        Navigator.maybePop(context);
                      }
                    },
                  ),
                  const SizedBox(width: 8), 
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Riwayat Prediksi',
                        style: TextStyle(
                          fontSize: 18, 
                          fontWeight: FontWeight.bold, 
                          color: AppColors.primary
                        ),
                      ),
                      Text(
                        'Lihat kembali hasil prediksi kendaraan Anda.',
                        style: TextStyle(
                          fontSize: 12, 
                          color: Colors.grey, 
                          fontWeight: FontWeight.w500
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.only(
                left: 20.0,
                right: 20.0,
                top: 12.0,
                bottom: 12.0,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: MediaQuery.of(context).size.width,
                  child: TextField(
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                    style: const TextStyle(fontSize: 13, color: AppColors.primary),
                    decoration: InputDecoration(
                      hintText: 'Cari nama mobil, contoh: Avanza',
                      hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppColors.primary,
                        size: 20, 
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12), 
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                      // Atur tinggi kolom search
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 10, 
                        horizontal: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // 3. LIST DATA RIWAYAT 
            Expanded(
              child: _isLoading 
                  ? const Center(child: CircularProgressIndicator()) 
                  : _historyItems.isEmpty 
                  ? _buildEmptyState() 
                  : _filteredItems.isEmpty 
                  ? _buildNoResults() 
                  : RefreshIndicator(
                      onRefresh: _loadHistory, 
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20.0, 
                          vertical: 12.0, 
                        ),
                        itemBuilder: (context, index) {
                          final item = _filteredItems[index]; 
                          return _buildHistoryCard(item); 
                        },
                        separatorBuilder: (_, __) => const SizedBox(height: 14), 
                        itemCount: _filteredItems.length, 
                      ),
                    ),
            ),
            
            // Indikator loading aksi
            if (_isDeleting || _isFetchingDetail)
              Container(
                color: Colors.black.withOpacity(0.1), 
                child: const LinearProgressIndicator(
                  minHeight: 4, 
                  color: AppColors.primary, 
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResults() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.search_off_outlined,
              size: 64,
              color: AppColors.primary,
            ),
            const SizedBox(height: 16),
            const Text(
              'Hasil tidak ditemukan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Coba kata kunci lain atau hapus filter pencarian.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assignment_outlined,
              size: 70,
              color: AppColors.primary.withOpacity(0.25),
            ),
            const SizedBox(height: 18),
            const Text(
              'Belum ada riwayat prediksi.',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            const Text(
              'Silakan lakukan prediksi terlebih dahulu.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadHistory,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 26,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Muat ulang riwayat'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> item) {
    final hasilLR = (item['hasil_lr'] as num?)?.toDouble() ?? 0;
    final hasilDT = (item['hasil_dc'] as num?)?.toDouble() ?? 0;
    final recommendedModel = item['best_model_recommended']?.toString().toLowerCase().trim();
    final isLrRecommended = recommendedModel != null
        ? recommendedModel.contains('linear')
        : hasilLR < hasilDT;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openHistoryDetail(item),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nama Mobil 
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['nama_mobil']?.toString() ?? '-',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatDate(item['created_at']?.toString() ?? ''),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  
                  // Kumpulan Aksi 
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildResultChip(
                        label: 'LR',
                        value: hasilLR,
                        isRecommended: isLrRecommended,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      _buildResultChip(
                        label: 'DT',
                        value: hasilDT,
                        isRecommended: !isLrRecommended,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _deleteHistory(item['history_id'] as int),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.delete_outline,
                            color: AppColors.danger,
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: const [
                  Text(
                    'Lihat detail',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  SizedBox(width: 4),
                  Icon(Icons.chevron_right, size: 18, color: Colors.grey),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultChip({
    required String label,
    required double value,
    required bool isRecommended,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: isRecommended ? color.withOpacity(0.16) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isRecommended ? color.withOpacity(0.3) : Colors.transparent,
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              if (isRecommended) ...[
                const SizedBox(width: 4),
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(Icons.thumb_up, size: 10, color: color),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _formatPredictionValue(value),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
