import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/firestore_service.dart';
import '../../models/santri.dart';
import '../../models/target_hafalan.dart';
import '../../widgets/minimalist_speed_dial.dart';

// Import halaman input
import 'input_hafalan.dart';
import 'input_absensi.dart';

/// ============================================================
/// PengampuHome — Dashboard utama bagi Ustadz/Pengampu.
/// 
/// Halaman ini menampilkan daftar santri secara real-time.
/// Ustadz bisa langsung klik tombol aksi untuk setoran/absen.
/// ============================================================
class PengampuHome extends StatefulWidget {
  const PengampuHome({super.key});

  @override
  State<PengampuHome> createState() => _PengampuHomeState();
}

class _PengampuHomeState extends State<PengampuHome> {
  final FirestoreService _firestoreService = FirestoreService();
  
  // Mengambil user login saat ini dari Firebase Auth
  final User? _currentUser = FirebaseAuth.instance.currentUser;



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
    // Jika entah bagaimana tidak ada user yang login (safety check)
    if (_currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Error: Pengguna tidak terautentikasi.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('AlbaniApp', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            Text('Portal Pengampu Halaqah', style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          // Tombol logout
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Keluar Aplikasi',
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: StreamBuilder<List<Santri>>(
        // Gunakan stream dari FirestoreService
        stream: _firestoreService.streamSantriByPengampu(_currentUser.uid),
        builder: (context, snapshot) {
          // 1. Sedang loading data
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 2. Jika ada error saat ambil data
          if (snapshot.hasError) {
            return Center(
              child: Text('Terjadi kesalahan: ${snapshot.error}'),
            );
          }

          // Ambil list santri dari snapshot data
          final listSantri = snapshot.data ?? [];

          // 3. Jika data kosong (tidak ada santri di bawah bimbingan ustadz ini)
          if (listSantri.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Text(
                  'Belum ada data santri dibimbing.\nSilakan hubungi Admin untuk menghubungkan santri ke akun Anda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            );
          }

          // 4. Tampilkan daftar santri dalam bentuk List
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: listSantri.length,
            itemBuilder: (context, index) {
              final santri = listSantri[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      // Avatar bulat dengan inisial nama santri
                      CircleAvatar(
                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                        foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                        child: Text(
                          santri.nama.isNotEmpty ? santri.nama[0].toUpperCase() : 'S',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 16),
                      
                      // Detail Nama & Halaqah
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              santri.nama,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              santri.kelas,
                              style: TextStyle(
                                fontSize: 13,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Progress Tracker hafalan santri
                      _buildProgressTracker(santri),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: MinimalistSpeedDial(
        items: [
          SpeedDialItem(
            label: 'Presensi',
            icon: Icons.person,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const InputAbsensi(),
                ),
              );
            },
          ),
          SpeedDialItem(
            label: 'Al-Qur\'an',
            icon: Icons.menu_book_rounded,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const InputHafalan(),
                ),
              );
            },
          ),
          SpeedDialItem(
            label: 'Hadis',
            icon: Icons.list_alt_rounded,
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Fitur segera hadir'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
