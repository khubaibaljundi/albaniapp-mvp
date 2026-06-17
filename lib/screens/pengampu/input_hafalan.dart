import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../models/santri.dart';
import '../../models/capaian_hafalan.dart';
import '../../services/firestore_service.dart';

/// ============================================================
/// InputHafalan — Form input setoran hafalan santri.
/// 
/// Menyediakan pilihan tanggal manual, pilihan jenis setoran,
/// list surah drop-down, input ayat, dan catatan guru.
/// ============================================================
class InputHafalan extends StatefulWidget {
  final Santri santri;
  const InputHafalan({super.key, required this.santri});

  @override
  State<InputHafalan> createState() => _InputHafalanState();
}

class _InputHafalanState extends State<InputHafalan> {
  final FirestoreService _firestoreService = FirestoreService();
  final _formKey = GlobalKey<FormState>();

  // Controller untuk field teks
  final _ayatMulaiController = TextEditingController();
  final _ayatSelesaiController = TextEditingController();
  final _catatanController = TextEditingController();

  // State Input
  DateTime _tanggalTerpilih = DateTime.now();
  String _jenisSetoran = 'sabaq'; // Sabaq, Sabqi, Manzil, Juziyyah
  String _surahTerpilih = 'Al-Fatihah';
  bool _isLoading = false;

  // 4 Jenis setoran hafalan sesuai aturan MVP
  final Map<String, String> _opsiJenis = {
    'sabaq': 'Sabaq (Tambahan Baru)',
    'sabqi': 'Sabqi (Ulang Terbaru)',
    'manzil': 'Manzil (Ulang Lama)',
    'juziyyah': 'Juziyyah (Sekali Duduk 1 Juz)',
  };

  // Daftar 114 Surah Al-Qur'an populer secara urut untuk drop-down
  final List<String> _daftarSurah = [
    'Al-Fatihah', 'Al-Baqarah', 'Ali ' 'Imran', 'An-Nisa' '\'', 'Al-Ma' 'idah', 'Al-An' 'am', 'Al-A' 'raf', 'Al-Anfal', 'At-Taubah', 'Yunus', 'Hud', 'Yusuf', 'Ar-Ra' 'd', 'Ibrahim', 'Al-Hijr', 'An-Nahl', 'Al-Isra' '\'', 'Al-Kahfi', 'Maryam', 'Thaha', 'Al-Anbiya' '\'', 'Al-Hajj', 'Al-Mu' 'minun', 'An-Nur', 'Al-Furqan', 'Asy-Syu' 'ara', 'An-Naml', 'Al-Qashash', 'Al-`Ankabut', 'Ar-Rum', 'Luqman', 'As-Sajdah', 'Al-Ahzab', 'Saba' '\'', 'Fathir', 'Yasin', 'Ash-Shaffat', 'Shad', 'Az-Zumar', 'Ghafir', 'Fushshilat', 'Asy-Syura', 'Az-Zukhruf', 'Ad-Dukhan', 'Al-Jatsiyah', 'Al-Ahqaf', 'Muhammad', 'Al-Fath', 'Al-Hujurat', 'Qaf', 'Adz-Dzariyat', 'Ath-Thur', 'An-Najm', 'Al-Qamar', 'Ar-Rahman', 'Al-Waqi' 'ah', 'Al-Hadid', 'Al-Mujadilah', 'Al-Hasyr', 'Al-Mumtahanah', 'Al-Shaff', 'Al-Jumu' 'ah', 'Al-Munafiqun', 'At-Taghabun', 'Ath-Thalaq', 'At-Tahrim', 'Al-Mulk', 'Al-Qalam', 'Al-Haqqah', 'Al-Ma' 'arij', 'Nuh', 'Al-Jinn', 'Al-Muzzammil', 'Al-Muddatstsir', 'Al-Qiyamah', 'Al-Insan', 'Al-Mursalat', 'An-Naba' '\'', 'An-Nazi' 'at', '`Abasa', 'At-Takwir', 'Al-Infitar', 'Al-Muthaffifin', 'Al-Insyiqaq', 'Al-Buruj', 'Ath-Thariq', 'Al-A' 'la', 'Al-Ghasyiyah', 'Al-Fajr', 'Al-Balad', 'Asy-Syams', 'Al-Lail', 'Adh-Duha', 'Asy-Syarh', 'At-Tin', 'Al-`Alaq', 'Al-Qadr', 'Al-Bayyinah', 'Az-Zalzalah', 'Al-`Adiyat', 'Al-Qari' 'ah', 'At-Takatsur', 'Al-`Asr', 'Al-Humazah', 'Al-Fil', 'Quraisy', 'Al-Ma' 'un', 'Al-Kautsar', 'Al-Kafirun', 'An-Nashr', 'Al-Masad', 'Al-Ikhlash', 'Al-Falaq', 'An-Nas'
  ];

  // Membuka dialog pemilih tanggal
  Future<void> _pilihTanggal() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _tanggalTerpilih,
      firstDate: DateTime.now().subtract(const Duration(days: 90)), // Maks mundur 90 hari
      lastDate: DateTime.now(), // Tidak bisa pilih tanggal esok hari
    );

    if (picked != null && picked != _tanggalTerpilih) {
      setState(() {
        _tanggalTerpilih = picked;
      });
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final hafalanBaru = CapaianHafalan(
        id: '',
        santriId: widget.santri.id,
        pengampuId: user.uid,
        tanggal: _tanggalTerpilih,
        surah: _surahTerpilih,
        ayatMulai: int.parse(_ayatMulaiController.text),
        ayatSelesai: int.parse(_ayatSelesaiController.text),
        jenis: _jenisSetoran,
        catatan: _catatanController.text.trim(),
      );

      await _firestoreService.simpanHafalan(hafalanBaru);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hafalan ${widget.santri.nama} berhasil dicatat!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mencatat hafalan: $e'),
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
  void dispose() {
    _ayatMulaiController.dispose();
    _ayatSelesaiController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final formatTanggalStr = DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(_tanggalTerpilih);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Input Setoran Hafalan'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info Santri
              Card(
                color: Theme.of(context).colorScheme.primaryContainer.withAlpha(40),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      const Icon(Icons.menu_book, size: 40, color: Colors.green),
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
                'Tanggal Setoran:',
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

              // 2. DROPDOWN JENIS SETORAN
              DropdownButtonFormField<String>(
                initialValue: _jenisSetoran,
                decoration: const InputDecoration(
                  labelText: 'Jenis Setoran',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.bookmark_outline),
                ),
                items: _opsiJenis.entries.map((entry) {
                  return DropdownMenuItem<String>(
                    value: entry.key,
                    child: Text(entry.value),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _jenisSetoran = val);
                  }
                },
              ),
              const SizedBox(height: 16),

              // 3. DROPDOWN PILIHAN SURAH
              DropdownButtonFormField<String>(
                initialValue: _surahTerpilih,
                decoration: const InputDecoration(
                  labelText: 'Pilih Surah',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.library_books_outlined),
                ),
                items: _daftarSurah.map((surah) {
                  return DropdownMenuItem<String>(
                    value: surah,
                    child: Text(surah),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _surahTerpilih = val);
                  }
                },
              ),
              const SizedBox(height: 16),

              // 4. BARIS INPUT AYAT (MULAI & SELESAI)
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _ayatMulaiController,
                      decoration: const InputDecoration(
                        labelText: 'Dari Ayat',
                        border: OutlineInputBorder(),
                        hintText: 'Misal: 1',
                      ),
                      keyboardType: TextInputType.number,
                      validator: (val) {
                        if (val == null || val.isEmpty) return 'Wajib isi';
                        if (int.tryParse(val) == null) return 'Harus angka';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _ayatSelesaiController,
                      decoration: const InputDecoration(
                        labelText: 'Sampai Ayat',
                        border: OutlineInputBorder(),
                        hintText: 'Misal: 10',
                      ),
                      keyboardType: TextInputType.number,
                      validator: (val) {
                        if (val == null || val.isEmpty) return 'Wajib isi';
                        final mulai = int.tryParse(_ayatMulaiController.text);
                        final selesai = int.tryParse(val);
                        if (selesai == null) return 'Harus angka';
                        if (mulai != null && selesai < mulai) {
                          return 'Harus ≥ Dari Ayat';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 5. INPUT CATATAN
              TextFormField(
                controller: _catatanController,
                decoration: const InputDecoration(
                  labelText: 'Catatan Pengampu (Opsional)',
                  border: OutlineInputBorder(),
                  hintText: 'Misal: Tajwid bagus, ulang ayat 7',
                  alignLabelWithHint: true,
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 32),

              // TOMBOL SIMPAN
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _isLoading ? null : _simpan,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Simpan Capaian Hafalan', style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
