import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../models/santri.dart';
import '../../models/absensi.dart';
import '../../services/firestore_service.dart';

/// ============================================================
/// InputAbsensi — Halaman Presensi Halaqah (Bulk Attendance).
/// 
/// Memungkinkan pengampu untuk mengabsen semua santri secara
/// bersamaan, menyimpan perubahan ke local state terlebih dahulu,
/// kemudian menyimpan semua data secara bulk/batch write ke Firestore.
/// ============================================================
class InputAbsensi extends StatefulWidget {
  const InputAbsensi({super.key});

  @override
  State<InputAbsensi> createState() => _InputAbsensiState();
}

class _InputAbsensiState extends State<InputAbsensi> {
  final FirestoreService _firestoreService = FirestoreService();
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  // State Input Utama
  DateTime _tanggalTerpilih = DateTime.now();
  String _sesiTerpilih = 'Subuh';
  bool _isLoading = false; // Loading saat simpan
  bool _isAbsensiLoading = false; // Loading saat memuat data absensi lama

  // Local state untuk menyimpan absensi sementara: Map<santriId, status>
  Map<String, String> _statusMap = {};

  // Daftar opsi status kehadiran untuk UI
  final List<Map<String, dynamic>> _daftarOpsi = [
    {
      'value': 'hadir',
      'label': 'H',
      'tooltip': 'Hadir',
      'color': Colors.green.shade700,
      'bgColor': Colors.green.shade50,
    },
    {
      'value': 'izin',
      'label': 'I',
      'tooltip': 'Izin',
      'color': Colors.blue.shade700,
      'bgColor': Colors.blue.shade50,
    },
    {
      'value': 'sakit',
      'label': 'S',
      'tooltip': 'Sakit',
      'color': Colors.orange.shade700,
      'bgColor': Colors.orange.shade50,
    },
    {
      'value': 'alpa',
      'label': 'A',
      'tooltip': 'Alpa',
      'color': Colors.red.shade700,
      'bgColor': Colors.red.shade50,
    },
  ];

  @override
  void initState() {
    super.initState();
    // Atur sesi pertama secara otomatis berdasarkan hari ini
    _sesiTerpilih = _dapatkanSesiBerdasarkanHari(_tanggalTerpilih).first;
    // Muat absensi lama yang mungkin sudah tersimpan di Firebase
    _muatAbsensiLama();
  }

  // Aturan jadwal halaqah berdasarkan hari:
  // Senin-Jumat: Subuh, Ashar, Maghrib
  // Sabtu: Subuh
  // Ahad: Maghrib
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

  // Mengambil data absensi yang sudah ada di tanggal dan sesi ini dari Firestore
  Future<void> _muatAbsensiLama() async {
    if (_currentUser == null) return;

    setState(() => _isAbsensiLoading = true);

    try {
      final tanggalHanyaHari = DateTime(
        _tanggalTerpilih.year,
        _tanggalTerpilih.month,
        _tanggalTerpilih.day,
      );

      final querySnapshot = await FirebaseFirestore.instance
          .collection('absensi')
          .where('tanggal', isEqualTo: Timestamp.fromDate(tanggalHanyaHari))
          .where('sesi', isEqualTo: _sesiTerpilih)
          .where('pengampuId', isEqualTo: _currentUser.uid)
          .get();

      final Map<String, String> loadedStatus = {};
      for (var doc in querySnapshot.docs) {
        final sId = doc.data()['santriId'] as String?;
        final status = doc.data()['status'] as String?;
        if (sId != null && status != null) {
          loadedStatus[sId] = status;
        }
      }

      setState(() {
        _statusMap = loadedStatus;
        _isAbsensiLoading = false;
      });
    } catch (e) {
      setState(() => _isAbsensiLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memuat absensi sebelumnya: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Membuka dialog pemilih tanggal
  Future<void> _pilihTanggal() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _tanggalTerpilih,
      firstDate: DateTime.now().subtract(const Duration(days: 90)), // Maks mundur 90 hari
      lastDate: DateTime.now(), // Tidak bisa pilih esok hari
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
      // Ambil ulang data lama untuk tanggal baru ini
      _muatAbsensiLama();
    }
  }

  // Menyimpan semua absensi santri ke Firestore secara bulk
  Future<void> _simpanSemua(List<Santri> listSantri) async {
    if (_currentUser == null) return;

    setState(() => _isLoading = true);

    try {
      final List<Absensi> absensiListToSave = [];

      for (var santri in listSantri) {
        final status = _statusMap[santri.id] ?? 'hadir'; // Default hadir
        absensiListToSave.add(Absensi(
          id: '',
          santriId: santri.id,
          pengampuId: _currentUser.uid,
          tanggal: _tanggalTerpilih,
          status: status,
          sesi: _sesiTerpilih,
        ));
      }

      await _firestoreService.simpanAbsensiBulk(absensiListToSave);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Presensi halaqah ($_sesiTerpilih) berhasil disimpan!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan presensi: $e'),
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
    if (_currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Error: Pengguna tidak terautentikasi.')),
      );
    }

    final listSesiTersedia = _dapatkanSesiBerdasarkanHari(_tanggalTerpilih);
    final formatTanggalStr = DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(_tanggalTerpilih);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Presensi Halaqah'),
        elevation: 0,
      ),
      body: StreamBuilder<List<Santri>>(
        stream: _firestoreService.streamSantriByPengampu(_currentUser.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Terjadi kesalahan: ${snapshot.error}'),
            );
          }

          final listSantri = snapshot.data ?? [];

          if (listSantri.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Text(
                  'Belum ada data santri dibimbing.\nSilakan hubungi Admin untuk menghubungkan santri ke halaqah Anda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            );
          }

          return Column(
            children: [
              // PANEL CONFIG (TANGGAL & SESI)
              Card(
                margin: const EdgeInsets.all(16),
                elevation: 0,
                color: Theme.of(context).colorScheme.primaryContainer.withAlpha(25),
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Theme.of(context).colorScheme.primary.withAlpha(40)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // PILIHAN TANGGAL
                      InkWell(
                        onTap: _isAbsensiLoading ? null : _pilihTanggal,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Row(
                            children: [
                              Icon(Icons.calendar_month_rounded, color: Theme.of(context).colorScheme.primary),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Tanggal Presensi', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                    Text(
                                      formatTanggalStr,
                                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.arrow_drop_down),
                            ],
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Divider(height: 1),
                      ),
                      // PILIHAN SESI HALAQAH
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            Icon(Icons.schedule_rounded, color: Theme.of(context).colorScheme.primary),
                            const SizedBox(width: 12),
                            const Text(
                              'Sesi Halaqah',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                            ),
                            const Spacer(),
                            DropdownButton<String>(
                              value: _sesiTerpilih,
                              elevation: 2,
                              underline: Container(),
                              onChanged: _isAbsensiLoading
                                  ? null
                                  : (String? newValue) {
                                      if (newValue != null) {
                                        setState(() {
                                          _sesiTerpilih = newValue;
                                        });
                                        _muatAbsensiLama();
                                      }
                                    },
                              items: listSesiTersedia.map<DropdownMenuItem<String>>((String value) {
                                return DropdownMenuItem<String>(
                                  value: value,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    child: Text(
                                      'Halaqah $value',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // STATUS LOADER MEMUAT PRESENSI LAMA
              if (_isAbsensiLoading)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 8),
                      Text('Sinkronisasi data presensi...', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),

              // DAFTAR SANTRI
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: listSantri.length,
                  itemBuilder: (context, index) {
                    final santri = listSantri[index];
                    final currentStatus = _statusMap[santri.id] ?? 'hadir';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        side: BorderSide(color: Colors.grey.shade200),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            // AVATAR / INITIALS
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                              foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                              child: Text(
                                santri.nama.isNotEmpty ? santri.nama[0].toUpperCase() : 'S',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ),
                            const SizedBox(width: 12),

                            // NAMA SANTRI
                            Expanded(
                              child: Text(
                                santri.nama,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),

                            // PEMILIH STATUS H/I/S/A
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: _daftarOpsi.map((opsi) {
                                final isSelected = currentStatus == opsi['value'];
                                return Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2.0),
                                  child: Tooltip(
                                    message: opsi['tooltip'],
                                    child: InkWell(
                                      onTap: _isAbsensiLoading
                                          ? null
                                          : () {
                                              setState(() {
                                                _statusMap[santri.id] = opsi['value'];
                                              });
                                            },
                                      borderRadius: BorderRadius.circular(20),
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 150),
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: isSelected ? opsi['color'] : Colors.grey.shade100,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: isSelected ? opsi['color'] : Colors.grey.shade300,
                                            width: 1,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          opsi['label'],
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: isSelected ? Colors.white : Colors.grey.shade600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // ACTION BUTTON (SIMPAN SEMUA)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(15),
                      blurRadius: 10,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: _isLoading || _isAbsensiLoading ? null : () => _simpanSemua(listSantri),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.check_circle_outline, size: 20),
                                SizedBox(width: 8),
                                Text(
                                  'Simpan Semua Presensi',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
