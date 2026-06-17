import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../models/santri.dart';
import '../../models/absensi.dart';
import '../../services/firestore_service.dart';

/// ============================================================
/// InputAbsensi — Form untuk mencatat kehadiran santri.
/// 
/// Mendukung pemilihan tanggal manual, serta mendeteksi sesi
/// halaqah secara dinamis berdasarkan hari yang dipilih.
/// ============================================================
class InputAbsensi extends StatefulWidget {
  final Santri santri;
  const InputAbsensi({super.key, required this.santri});

  @override
  State<InputAbsensi> createState() => _InputAbsensiState();
}

class _InputAbsensiState extends State<InputAbsensi> {
  final FirestoreService _firestoreService = FirestoreService();
  
  // State Input
  DateTime _tanggalTerpilih = DateTime.now();
  String _statusTerpilih = 'hadir';
  String _sesiTerpilih = 'Subuh';
  bool _isLoading = false;

  // Daftar opsi status kehadiran
  final List<Map<String, String>> _opsiStatus = [
    {'value': 'hadir', 'label': 'Hadir', 'icon': '✅'},
    {'value': 'sakit', 'label': 'Sakit', 'icon': '🤒'},
    {'value': 'izin', 'label': 'Izin', 'icon': '✉️'},
    {'value': 'alpa', 'label': 'Alpa (Tanpa Keterangan)', 'icon': '❌'},
  ];

  @override
  void initState() {
    super.initState();
    // Atur sesi pertama secara otomatis berdasarkan hari ini
    _sesiTerpilih = _dapatkanSesiBerdasarkanHari(_tanggalTerpilih).first;
  }

  // Aturan jadwal halaqah berdasarkan hari:
  // - Senin-Jumat: Subuh, Ashar, Maghrib
  // - Sabtu: Subuh
  // - Ahad: Maghrib
  List<String> _dapatkanSesiBerdasarkanHari(DateTime tanggal) {
    final weekday = tanggal.weekday; // 1 = Senin, ..., 7 = Ahad
    if (weekday == DateTime.saturday) {
      return ['Subuh'];
    } else if (weekday == DateTime.sunday) {
      return ['Maghrib'];
    } else {
      return ['Subuh', 'Ashar', 'Maghrib'];
    }
  }

  // Membuka dialog pemilih tanggal
  Future<void> _pilihTanggal() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _tanggalTerpilih,
      firstDate: DateTime.now().subtract(const Duration(days: 30)), // Maks mundur 30 hari
      lastDate: DateTime.now(), // Tidak bisa pilih tanggal esok hari
    );

    if (picked != null && picked != _tanggalTerpilih) {
      setState(() {
        _tanggalTerpilih = picked;
        // Reset sesi terpilih jika tidak tersedia di hari yang baru dipilih
        final listSesi = _dapatkanSesiBerdasarkanHari(picked);
        if (!listSesi.contains(_sesiTerpilih)) {
          _sesiTerpilih = listSesi.first;
        }
      });
    }
  }

  Future<void> _simpan() async {
    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final absensiBaru = Absensi(
        id: '',
        santriId: widget.santri.id,
        pengampuId: user.uid,
        tanggal: _tanggalTerpilih,
        status: _statusTerpilih,
        sesi: _sesiTerpilih,
      );

      await _firestoreService.simpanAbsensi(absensiBaru);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Absensi ${widget.santri.nama} ($_sesiTerpilih) berhasil disimpan!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan absensi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final listSesiTersedia = _dapatkanSesiBerdasarkanHari(_tanggalTerpilih);
    final formatTanggalStr = DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(_tanggalTerpilih);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Input Kehadiran'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info Santri
            Card(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const Icon(Icons.person, size: 40),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.santri.nama,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          Text('Halaqah: ${widget.santri.kelas}'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 1. PEMILIH TANGGAL
            const Text(
              'Tanggal Presensi:',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pilihTanggal,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_month, color: Colors.green),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        formatTanggalStr,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 2. PEMILIH SESI HALAQAH (Dinamis)
            const Text(
              'Sesi Halaqah:',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _sesiTerpilih,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.access_time),
              ),
              items: listSesiTersedia.map((sesi) {
                return DropdownMenuItem<String>(
                  value: sesi,
                  child: Text('Halaqah $sesi'),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _sesiTerpilih = val);
                }
              },
            ),
            const SizedBox(height: 24),
            
            // 3. PILIHAN STATUS KEHADIRAN
            const Text(
              'Pilih Kehadiran:',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            ..._opsiStatus.map((opsi) {
              final isTerpilih = _statusTerpilih == opsi['value'];
              return Card(
                elevation: isTerpilih ? 2 : 0,
                color: isTerpilih 
                    ? Theme.of(context).colorScheme.primaryContainer
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                shape: RoundedRectangleBorder(
                  side: BorderSide(
                    color: isTerpilih 
                        ? Theme.of(context).colorScheme.primary
                        : Colors.grey.shade300,
                    width: isTerpilih ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                margin: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _statusTerpilih = opsi['value']!;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
                    child: Row(
                      children: [
                        Text(opsi['icon']!, style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: 12),
                        Text(
                          opsi['label']!,
                          style: TextStyle(
                            fontWeight: isTerpilih ? FontWeight.bold : FontWeight.normal,
                            color: isTerpilih
                                ? Theme.of(context).colorScheme.onPrimaryContainer
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const Spacer(),
                        if (isTerpilih)
                          Icon(
                            Icons.check_circle,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 24),

            // TOMBOL SIMPAN
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _isLoading ? null : _simpan,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Simpan Kehadiran', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
