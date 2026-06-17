import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/firestore_service.dart';
import '../../models/santri.dart';

// Import halaman input yang akan kita buat setelah ini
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
                      
                      // Tombol Aksi (Hafalan & Absen)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Tombol Absen (Ikon checklist)
                          IconButton.filledTonal(
                            icon: const Icon(Icons.co_present_rounded),
                            tooltip: 'Input Absensi',
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => InputAbsensi(santri: santri),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          // Tombol Setor Hafalan (Ikon buku/quran)
                          IconButton.filled(
                            icon: const Icon(Icons.menu_book_rounded),
                            tooltip: 'Input Hafalan',
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => InputHafalan(santri: santri),
                                ),
                              );
                            },
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
