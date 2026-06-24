import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../models/santri.dart';
import '../../models/capaian_hafalan.dart';
import '../../models/absensi.dart';
import '../../models/target_hafalan.dart';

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

  // Linear Progress Tracker untuk hafalan santri (Optimal & Kumulatif)
  Widget _buildProgressTracker(Santri santri) {
    // 1. Dapatkan target kumulatif kelas (dari kelas pertama hingga kelas santri saat ini)
    final int targetHalaman = TargetHafalanConfig.getTargetKumulatifHinggaKelas(santri.kelas);
    
    // Fallback: Jika target tidak valid atau 0 (misal kelas tidak terdaftar/kosong), sembunyikan bar
    if (targetHalaman <= 0) {
      return const Text(
        'Target N/A',
        style: TextStyle(fontSize: 12, color: Colors.grey),
      );
    }

    // Helper lokal untuk mengambil informasi Juz berdasarkan nama kelas
    String getJuzInfoForKelas(String kelasName) {
      final normalized = kelasName.toLowerCase().replaceAll('mutawasithah', 'mutawassithah').replaceAll(' ', '');
      if (normalized.contains('1mutawassithah')) return 'Juz 30 - 29';
      if (normalized.contains('2mutawassithah')) return 'Juz 28, 1 - 3';
      if (normalized.contains('3mutawassithah')) return 'Juz 4 - 7';
      if (normalized.contains('1tsanawiyah')) return 'Juz 8 - 11';
      if (normalized.contains('2tsanawiyah')) return 'Juz 12 - 15';
      if (normalized.contains('3tsanawiyah')) return 'Juz 16 - 17';
      return '';
    }

    // 2. Hitung target kumulatif dari kelas-kelas sebelumnya
    final List<Map<String, dynamic>> previousTargets = [];
    int currentCumulative = 0;
    final String normalizedCurrentKelas = santri.kelas.trim().toLowerCase()
        .replaceAll('mutawasithah', 'mutawassithah')
        .replaceAll(' ', '');

    for (var target in TargetHafalanConfig.listTarget) {
      final normalizedTargetKelas = target.kelas.trim().toLowerCase()
          .replaceAll('mutawasithah', 'mutawassithah')
          .replaceAll(' ', '');

      if (normalizedCurrentKelas == normalizedTargetKelas ||
          normalizedCurrentKelas.contains(normalizedTargetKelas) ||
          normalizedTargetKelas.contains(normalizedCurrentKelas)) {
        break;
      }

      currentCumulative += target.semesterGanjil.totalHalaman + target.semesterGenap.totalHalaman;
      previousTargets.add({
        'pages': currentCumulative,
        'kelas': target.kelas,
      });
    }

    // 3. Ekstrak nomor kelas dan tipe kelas untuk indikator lingkaran
    final String kelas = santri.kelas;
    final String firstChar = kelas.trim().isNotEmpty ? kelas.trim().substring(0, 1) : '';
    final int? classNum = int.tryParse(firstChar);
    final String labelClassNum = classNum != null ? classNum.toString() : '';
    final bool isMutawassithah = kelas.toLowerCase().contains('mutawas');
    final bool isTsanawiyah = kelas.toLowerCase().contains('tsanawiyah');

    Color circleColor;
    Color numColor;
    if (isMutawassithah) {
      circleColor = const Color(0xFF90CAF9); // Biru muda
      numColor = const Color(0xFF0D47A1);    // Kontras biru tua
    } else if (isTsanawiyah) {
      circleColor = const Color(0xFFA5D6A7); // Kehijauan
      numColor = const Color(0xFF1B5E20);    // Kontras hijau tua
    } else {
      circleColor = Colors.grey.shade300;
      numColor = Colors.black87;
    }

    // 4. Hitung total hafalan keseluruhan (Sabaq + Saldo Awal)
    final totalHafalan = santri.totalHalamanSabaq + santri.hafalanAwalHalaman;
    
    // 5. Hitung persentase progres saat ini
    final double rawPercent = totalHafalan / targetHalaman;
    final double percent = rawPercent.clamp(0.0, 1.0);
    final int percentInt = (rawPercent * 100).toInt();

    // Helper lokal: Dapatkan warna lingkaran berdasarkan nama kelas
    Color getCircleColorForKelas(String kelasName) {
      if (kelasName.toLowerCase().contains('mutawas')) {
        return const Color(0xFF90CAF9); // Biru muda
      } else if (kelasName.toLowerCase().contains('tsanawiyah')) {
        return const Color(0xFFA5D6A7); // Kehijauan
      }
      return Colors.grey.shade300;
    }

    Color getNumColorForKelas(String kelasName) {
      if (kelasName.toLowerCase().contains('mutawas')) {
        return const Color(0xFF0D47A1); // Kontras biru tua
      } else if (kelasName.toLowerCase().contains('tsanawiyah')) {
        return const Color(0xFF1B5E20); // Kontras hijau tua
      }
      return Colors.black87;
    }

    String getClassNumFromKelas(String kelasName) {
      final firstChar = kelasName.trim().isNotEmpty ? kelasName.trim().substring(0, 1) : '';
      return int.tryParse(firstChar)?.toString() ?? '';
    }

    const double barWidth = 200.0;
    const double barHeight = 8.0;
    const double circleSize = 16.0;

    final String labelTarget = rawPercent >= 1.0 ? ' - Melampaui Target!' : '';

    // Informasi Juz untuk kelas saat ini
    final String currentJuzInfo = getJuzInfoForKelas(kelas);

    return Padding(
      padding: const EdgeInsets.only(right: 9.0), // Ruang untuk lingkaran agar tidak terpotong di ujung kanan
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Angka detail progres: e.g. 15 / 30 Halaman
          Text(
            '$totalHafalan/$targetHalaman hal ($percentInt%)$labelTarget',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: rawPercent >= 1.0 ? Colors.amber.shade800 : Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          // Progress Bar & Penanda Lingkaran Stack
          SizedBox(
            width: barWidth,
            height: barHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Background & Fill Progress Bar
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: percent,
                      minHeight: barHeight,
                      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        rawPercent >= 1.0 ? Colors.amber : Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ),
                // Lingkaran penanda target kelas-kelas sebelumnya
                ...previousTargets.map((prev) {
                  final int prevPages = prev['pages'] as int;
                  final String prevKelas = prev['kelas'] as String;
                  final double fraction = (prevPages / targetHalaman).clamp(0.0, 1.0);
                  final String prevClassNum = getClassNumFromKelas(prevKelas);
                  final Color prevCircleColor = getCircleColorForKelas(prevKelas);
                  final Color prevNumColor = getNumColorForKelas(prevKelas);

                  return Positioned(
                    left: (fraction * barWidth) - (circleSize / 2),
                    top: (barHeight - circleSize) / 2,
                    child: Tooltip(
                      message: 'Target $prevKelas: ${getJuzInfoForKelas(prevKelas)}',
                      triggerMode: TooltipTriggerMode.tap,
                      preferBelow: false,
                      child: Container(
                        width: circleSize,
                        height: circleSize,
                        decoration: BoxDecoration(
                          color: prevCircleColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 2,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          prevClassNum,
                          style: TextStyle(
                            fontSize: 8.0,
                            fontWeight: FontWeight.bold,
                            color: prevNumColor,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                // Lingkaran penanda nomor kelas saat ini di ujung kanan bar + label Juz
                if (labelClassNum.isNotEmpty)
                  Positioned(
                    right: -9.0, // Setengah dari lebar lingkaran (18px) agar pas di ujung
                    top: (barHeight - 18.0) / 2,
                    child: Tooltip(
                      message: 'Target $kelas: $currentJuzInfo',
                      triggerMode: TooltipTriggerMode.tap,
                      preferBelow: false,
                      child: Container(
                        width: 18.0,
                        height: 18.0,
                        decoration: BoxDecoration(
                          color: circleColor,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 2,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          labelClassNum,
                          style: TextStyle(
                            fontSize: 10.0,
                            fontWeight: FontWeight.bold,
                            color: numColor,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Baris info di bawah bar: setoran terakhir (kiri) & target Juz (kanan)
          Padding(
            padding: const EdgeInsets.only(top: 3.0),
            child: SizedBox(
              width: barWidth,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Kiri: Setoran terakhir
                  if (santri.setoranTerakhirSurah != null && santri.setoranTerakhirSurah!.isNotEmpty)
                    Flexible(
                      child: Text(
                        'Terakhir: ${santri.setoranTerakhirSurah}${santri.setoranTerakhirAyat != null && santri.setoranTerakhirAyat != 0 ? ': ${santri.setoranTerakhirAyat}' : ''}',
                        style: TextStyle(
                          fontSize: 9,
                          color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.8),
                          fontStyle: FontStyle.italic,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  // Kanan: Target Juz kelas saat ini
                  if (currentJuzInfo.isNotEmpty)
                    Text(
                      currentJuzInfo,
                      style: TextStyle(
                        fontSize: 9,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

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

          // Perbarui referensi _santriTerpilih dari stream snapshot yang paling update
          // agar jika total_halaman_sabaq berubah di database, widget langsung ber-reaksi
          _santriTerpilih = anakList.firstWhere(
            (anak) => anak.id == _santriTerpilih!.id,
            orElse: () => anakList.first,
          );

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
                          child: Text(
                            _santriTerpilih!.inisial,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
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
                        const SizedBox(width: 8),
                        _buildProgressTracker(_santriTerpilih!),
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
                    // Detail Surah & Ayat
                    if (log.surahAwal == log.surahAkhir) ...[
                      Text(
                        'Surah ${log.surahAwal}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Ayat ${log.ayatMulai} s/d ${log.ayatSelesai} (${log.jumlahHalaman} Halaman)',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ] else ...[
                      Text(
                        '${log.surahAwal} s/d ${log.surahAkhir}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Ayat ${log.ayatMulai} s/d ${log.ayatSelesai} (${log.jumlahHalaman} Halaman)',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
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
