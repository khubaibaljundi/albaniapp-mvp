import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../models/santri.dart';
import '../../models/capaian_hafalan.dart';
import '../../models/absensi.dart';

/// ============================================================
/// WaliHome — Halaman utama portal Wali Santri (Orang Tua).
/// 
/// Ini adalah dashboard view-only yang menyajikan:
/// - Pilihan anak (jika anak lebih dari satu)
/// - Tab Capaian Hafalan (dengan rincian jenis Sabaq, Sabqi, dll)
/// - Tab Riwayat Kehadiran
/// ============================================================
class WaliHome extends StatefulWidget {
  const WaliHome({super.key});

  @override
  State<WaliHome> createState() => _WaliHomeState();
}

class _WaliHomeState extends State<WaliHome> {
  final FirestoreService _firestoreService = FirestoreService();
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  // Menyimpan santri mana yang sedang aktif dilihat progresnya
  Santri? _santriTerpilih;

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Error: Wali tidak terautentikasi.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('AlbaniApp', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            Text('Portal Wali Santri', style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Keluar',
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: StreamBuilder<List<Santri>>(
        stream: _firestoreService.streamSantriByWali(_currentUser.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Terjadi kesalahan: ${snapshot.error}'));
          }

          final anakList = snapshot.data ?? [];

          if (anakList.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Text(
                  'Belum ada data anak yang dikaitkan dengan akun Anda.\nSilakan hubungi Admin Pesantren.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            );
          }

          // Otomatis pilih anak pertama jika belum ada yang dipilih
          _santriTerpilih ??= anakList.first;

          return Column(
            children: [
              // 1. SELECTOR ANAK (Jika anak lebih dari 1)
              if (anakList.length > 1)
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withAlpha(80),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: anakList.length,
                    itemBuilder: (context, index) {
                      final anak = anakList[index];
                      final isSelected = _santriTerpilih?.id == anak.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(anak.nama),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _santriTerpilih = anak;
                              });
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),

              // 2. KARTU DETAIL ANAK YANG AKTIF
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Card(
                  elevation: 0,
                  color: Theme.of(context).colorScheme.primaryContainer.withAlpha(40),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          foregroundColor: Theme.of(context).colorScheme.onPrimary,
                          child: const Icon(Icons.face_rounded),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _santriTerpilih!.nama,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text('Halaqah: ${_santriTerpilih!.kelas}'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 3. TAB AREA (Hafalan & Kehadiran)
              Expanded(
                child: DefaultTabController(
                  length: 2,
                  child: Column(
                    children: [
                      TabBar(
                        tabs: const [
                          Tab(icon: Icon(Icons.menu_book), text: 'Progres Hafalan'),
                          Tab(icon: Icon(Icons.co_present), text: 'Kehadiran'),
                        ],
                        labelColor: Theme.of(context).colorScheme.primary,
                        unselectedLabelColor: Colors.grey,
                        indicatorColor: Theme.of(context).colorScheme.primary,
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            // TAB 1: RIWAYAT HAFALAN
                            _buildHafalanTab(_santriTerpilih!.id),
                            
                            // TAB 2: RIWAYAT KEHADIRAN
                            _buildKehadiranTab(_santriTerpilih!.id),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // TAMPILAN TAB HAFALAN
  Widget _buildHafalanTab(String santriId) {
    return StreamBuilder<List<CapaianHafalan>>(
      stream: _firestoreService.streamHafalanBySantri(santriId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'Terjadi kesalahan: ${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        }

        final riwayat = snapshot.data ?? [];

        if (riwayat.isEmpty) {
          return const Center(
            child: Text(
              'Belum ada riwayat setoran hafalan.',
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: riwayat.length,
          itemBuilder: (context, index) {
            final log = riwayat[index];
            
            // Format label jenis setoran
            String labelJenis = log.jenis.toUpperCase();
            Color colorJenis = Colors.grey;
            if (log.jenis == 'sabaq') {
              labelJenis = 'Sabaq (Baru)';
              colorJenis = Colors.green;
            } else if (log.jenis == 'sabqi') {
              labelJenis = 'Sabqi (Ulang Baru)';
              colorJenis = Colors.blue;
            } else if (log.jenis == 'manzil') {
              labelJenis = 'Manzil (Ulang Lama)';
              colorJenis = Colors.orange;
            } else if (log.jenis == 'juziyyah') {
              labelJenis = 'Juziyyah';
              colorJenis = Colors.purple;
            }

            final tglFormat = DateFormat('dd MMM yyyy').format(log.tanggal);

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Badge Jenis Setoran
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: colorJenis.withAlpha(30),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: colorJenis, width: 0.5),
                          ),
                          child: Text(
                            labelJenis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: colorJenis,
                            ),
                          ),
                        ),
                        Text(
                          tglFormat,
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Detail Surah & Ayat
                    Text(
                      'Surah ${log.surah}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Ayat ${log.ayatMulai} s/d ${log.ayatSelesai}',
                      style: const TextStyle(fontSize: 14),
                    ),
                    // Catatan Ustadz (jika ada)
                    if (log.catatan.isNotEmpty) ...[
                      const Divider(height: 16),
                      Text(
                        'Catatan Ustadz: "${log.catatan}"',
                        style: const TextStyle(
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // TAMPILAN TAB KEHADIRAN
  Widget _buildKehadiranTab(String santriId) {
    return StreamBuilder<List<Absensi>>(
      stream: _firestoreService.streamAbsensiBySantri(santriId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'Terjadi kesalahan: ${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        }

        final riwayatAbsen = snapshot.data ?? [];

        if (riwayatAbsen.isEmpty) {
          return const Center(
            child: Text(
              'Belum ada riwayat kehadiran.',
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: riwayatAbsen.length,
          itemBuilder: (context, index) {
            final absen = riwayatAbsen[index];
            final tglFormat = DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(absen.tanggal);

            // Tentukan indikator visual status
            String labelStatus = 'Hadir';
            Color warnaStatus = Colors.green;
            IconData ikonStatus = Icons.check_circle;

            if (absen.status == 'sakit') {
              labelStatus = 'Sakit';
              warnaStatus = Colors.orange;
              ikonStatus = Icons.sick;
            } else if (absen.status == 'izin') {
              labelStatus = 'Izin';
              warnaStatus = Colors.blue;
              ikonStatus = Icons.email;
            } else if (absen.status == 'alpa') {
              labelStatus = 'Alpa (Tanpa Keterangan)';
              warnaStatus = Colors.red;
              ikonStatus = Icons.cancel;
            }

            return ListTile(
              leading: Icon(ikonStatus, color: warnaStatus, size: 28),
              title: Text(
                tglFormat,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              subtitle: Text(
                'Sesi: Halaqah ${absen.sesi}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              trailing: Text(
                labelStatus,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: warnaStatus,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
