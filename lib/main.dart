import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/date_symbol_data_local.dart'; // Impor lokalisasi tanggal

// Import halaman-halaman kita
import 'screens/login_screen.dart';
import 'screens/pengampu/pengampu_home.dart';
import 'screens/wali/wali_home.dart';

/// ============================================================
/// main() — Fungsi pertama yang dijalankan saat app dibuka.
/// 
/// Bayangkan ini seperti "saklar utama" yang:
/// 1. Menyalakan koneksi ke Firebase
/// 2. Menyalakan format tanggal lokalisasi Indonesia
/// 3. Menjalankan aplikasi Flutter
/// ============================================================
void main() async {
  // Baris ini WAJIB ada sebelum pakai Firebase.
  // Fungsinya: memastikan Flutter sudah siap sebelum kita
  // melakukan hal-hal async (seperti koneksi ke Firebase).
  WidgetsFlutterBinding.ensureInitialized();

  // Aktifkan format tanggal bahasa Indonesia
  await initializeDateFormatting('id_ID', null);

  // Menghubungkan aplikasi kita ke project Firebase.
  // firebase_options.dart berisi konfigurasi yang sudah
  // di-generate oleh flutterfire_cli tadi.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Jalankan aplikasi! AlbaniApp() adalah widget utama kita.
  runApp(const AlbaniApp());
}

/// ============================================================
/// AlbaniApp — Widget paling atas (root) dari seluruh aplikasi.
/// 
/// Ini mengatur:
/// - Tema/warna aplikasi
/// - Halaman pertama yang ditampilkan
/// ============================================================
class AlbaniApp extends StatelessWidget {
  const AlbaniApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Judul app (muncul di task manager/tab browser)
      title: 'AlbaniApp',

      // Hilangkan banner "DEBUG" di pojok kanan atas
      debugShowCheckedModeBanner: false,

      // Tema warna aplikasi — hijau khas islami, simpel dan bersih
      theme: ThemeData(
        // Warna utama: hijau tua yang tenang
        colorSchemeSeed: const Color(0xFF2E7D32),
        // Menggunakan Material Design 3 (lebih modern)
        useMaterial3: true,
        // Brightness: terang (light mode)
        brightness: Brightness.light,
      ),

      // Halaman pertama: AuthGate
      // AuthGate akan mengecek apakah user sudah login atau belum,
      // lalu mengarahkan ke halaman yang tepat.
      home: const AuthGate(),
    );
  }
}

/// ============================================================
/// AuthGate — "Penjaga Gerbang" autentikasi.
///
/// Widget ini memutuskan halaman mana yang ditampilkan:
/// - Belum login → tampilkan LoginScreen
/// - Sudah login → cek role di Firestore → arahkan ke dashboard
///
/// StreamBuilder mendengarkan perubahan status login secara
/// real-time. Jadi kalau user logout, otomatis kembali ke login.
/// ============================================================
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      // authStateChanges() = "beritahu saya setiap kali status
      // login berubah" (login/logout)
      stream: FirebaseAuth.instance.authStateChanges(),

      builder: (context, snapshot) {
        // Sedang mengecek status login... tampilkan loading
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Tidak ada user yang login → tampilkan halaman login
        if (!snapshot.hasData) {
          return const LoginScreen();
        }

        // Ada user yang login! Sekarang cek role-nya di Firestore
        // untuk menentukan dashboard mana yang ditampilkan
        return RoleRouter(userId: snapshot.data!.uid);
      },
    );
  }
}

/// ============================================================
/// RoleRouter — Mengarahkan user ke dashboard sesuai role-nya.
///
/// Setelah user login, kita perlu tahu: apakah dia Pengampu
/// atau Wali? Informasi ini disimpan di Firestore collection
/// 'users', di dokumen dengan ID = userId.
/// ============================================================
class RoleRouter extends StatelessWidget {
  final String userId;
  const RoleRouter({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      // Ambil dokumen user dari Firestore berdasarkan userId
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get(),

      builder: (context, snapshot) {
        // Sedang mengambil data role...
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Kalau gagal ambil data atau dokumen tidak ada
        if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Akun tidak ditemukan di database.'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => FirebaseAuth.instance.signOut(),
                    child: const Text('Logout'),
                  ),
                ],
              ),
            ),
          );
        }

        // Ambil data dari dokumen Firestore
        final data = snapshot.data!.data() as Map<String, dynamic>;
        final role = data['role'] as String? ?? '';

        // Arahkan berdasarkan role
        if (role == 'pengampu') {
          return const PengampuHome();
        } else if (role == 'wali') {
          return const WaliHome();
        } else {
          // Role tidak dikenal — mungkin salah input di database
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Role "$role" tidak dikenal.'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => FirebaseAuth.instance.signOut(),
                    child: const Text('Logout'),
                  ),
                ],
              ),
            ),
          );
        }
      },
    );
  }
}
