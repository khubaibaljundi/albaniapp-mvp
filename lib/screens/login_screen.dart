import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// ============================================================
/// LoginScreen — Halaman login yang dipakai oleh semua role.
///
/// Simpel: hanya ada 2 field (email & password) + tombol login.
/// Tidak ada tombol register, karena akun dibuat manual oleh
/// Admin lewat Firebase Console.
/// ============================================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Controller = "pengendali" yang menyimpan teks yang diketik user.
  // Kita butuh 2: satu untuk email, satu untuk password.
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Variabel untuk menyimpan pesan error (kalau ada)
  String? _errorMessage;

  // Variabel untuk menandakan apakah sedang proses login
  bool _isLoading = false;

  /// Fungsi login — dipanggil saat tombol "Masuk" ditekan
  Future<void> _login() async {
    // Set loading = true, agar tombol berubah jadi loading spinner
    setState(() {
      _isLoading = true;
      _errorMessage = null; // Reset error sebelumnya
    });

    try {
      // Coba login ke Firebase dengan email & password
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      // Kalau berhasil, AuthGate di main.dart akan otomatis
      // mendeteksi perubahan dan mengarahkan ke dashboard.
      // Kita tidak perlu navigasi manual di sini!
    } on FirebaseAuthException catch (e) {
      // Kalau gagal, tampilkan pesan error yang mudah dipahami
      setState(() {
        _errorMessage = _getErrorMessage(e.code);
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Terjadi kesalahan. Coba lagi.';
      });
    } finally {
      // Apapun hasilnya, matikan loading
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Mengubah kode error Firebase menjadi pesan bahasa Indonesia
  String _getErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'Akun tidak ditemukan. Hubungi Admin.';
      case 'wrong-password':
        return 'Password salah. Coba lagi.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Tunggu beberapa menit.';
      default:
        return 'Login gagal. Periksa email dan password.';
    }
  }

  @override
  void dispose() {
    // Bersihkan controller saat halaman ditutup (cegah memory leak)
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Warna latar belakang yang lembut
      backgroundColor: Theme.of(context).colorScheme.surface,

      body: Center(
        // SingleChildScrollView agar tidak error saat keyboard muncul
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ---- LOGO / IKON ----
              Icon(
                Icons.mosque_rounded,
                size: 80,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),

              // ---- NAMA APLIKASI ----
              Text(
                'AlbaniApp',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
              const SizedBox(height: 8),

              // ---- SUBTITLE ----
              Text(
                'Manajemen Pesantren',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 48),

              // ---- FIELD EMAIL ----
              TextField(
                controller: _emailController,
                // keyboardType = jenis keyboard yang muncul.
                // emailAddress akan menampilkan @ di keyboard.
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // ---- FIELD PASSWORD ----
              TextField(
                controller: _passwordController,
                // obscureText = true → teks ditampilkan sebagai titik-titik
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock_outlined),
                  border: OutlineInputBorder(),
                ),
                // Saat user tekan Enter di keyboard, langsung login
                onSubmitted: (_) => _login(),
              ),
              const SizedBox(height: 8),

              // ---- PESAN ERROR (kalau ada) ----
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 16),

              // ---- TOMBOL LOGIN ----
              SizedBox(
                width: double.infinity, // Selebar layar
                height: 48,
                child: FilledButton(
                  // Kalau sedang loading, tombol dinonaktifkan (null)
                  onPressed: _isLoading ? null : _login,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Masuk',
                          style: TextStyle(fontSize: 16),
                        ),
                ),
              ),
              const SizedBox(height: 24),

              // ---- KETERANGAN BAWAH ----
              Text(
                'Belum punya akun? Hubungi Administrator.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
