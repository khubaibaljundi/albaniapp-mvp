import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../models/santri.dart';
import '../../models/capaian_hafalan.dart';
import '../../services/firestore_service.dart';
import '../../quran_meta.dart';

/// ============================================================
/// InputHafalan — Form input setoran hafalan santri.
/// 
/// Menyediakan pilihan setoran dari Awal (Surah & Ayat)
/// sampai Akhir (Surah & Ayat) dengan perhitungan jumlah halaman
/// otomatis secara real-time.
/// ============================================================
class InputHafalan extends StatefulWidget {
  const InputHafalan({super.key});

  @override
  State<InputHafalan> createState() => _InputHafalanState();
}

class _InputHafalanState extends State<InputHafalan> {
  final FirestoreService _firestoreService = FirestoreService();
  final _formKey = GlobalKey<FormState>();

  // Controller untuk input ayat & catatan
  final _ayatMulaiController = TextEditingController();
  final _ayatSelesaiController = TextEditingController();
  final _catatanController = TextEditingController();

  // State Input
  DateTime _tanggalTerpilih = DateTime.now();
  String _jenisSetoran = 'sabaq'; // sabaq, sabqi, manzil, juziyyah
  String _surahAwal = 'Al-Faatiha';
  String _surahAkhir = 'Al-Faatiha';
  bool _isLoading = false;

  // State untuk Santri Dropdown
  List<Santri> _listSantri = [];
  String? _selectedSantriId;
  bool _isLoadingSantri = true;

  // Nilai dinamis hasil kalkulasi halaman
  int _halamanCount = 1;
  String _pageRangeStr = 'Halaman 1 s/d 1';

  final Map<String, String> _opsiJenis = {
    'sabaq': 'Sabaq (Tambahan Baru)',
    'sabqi': 'Sabqi (Ulang Terbaru)',
    'manzil': 'Manzil (Ulang Lama)',
    'juziyyah': 'Juziyyah (Sekali Duduk 1 Juz)',
  };

  @override
  void initState() {
    super.initState();
    // Default controller values
    _ayatMulaiController.text = '1';
    _ayatSelesaiController.text = '7';
    _ayatMulaiController.addListener(_onInputChanged);
    _ayatSelesaiController.addListener(_onInputChanged);
    _updateHalamanCount();
    _loadSantri();
  }

  void _loadSantri() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _firestoreService.streamSantriByPengampu(user.uid).first.then((list) {
        if (mounted) {
          setState(() {
            _listSantri = list;
            _isLoadingSantri = false;
            if (_listSantri.isNotEmpty) {
              _selectedSantriId = _listSantri.first.id;
            }
          });
        }
      }).catchError((e) {
        if (mounted) {
          setState(() {
            _isLoadingSantri = false;
          });
        }
      });
    } else {
      if (mounted) {
        setState(() {
          _isLoadingSantri = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _ayatMulaiController.removeListener(_onInputChanged);
    _ayatSelesaiController.removeListener(_onInputChanged);
    _ayatMulaiController.dispose();
    _ayatSelesaiController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  void _onInputChanged() {
    _updateHalamanCount();
  }

  /// Mendapatkan jumlah ayat maksimum untuk surah yang dipilih
  int _getMaxAyat(String surahName) {
    final idx = QuranMeta.getSuraIndexByName(surahName);
    return QuranMeta.suras[idx - 1].ayas;
  }

  /// Clamp nilai ayat agar tidak melebihi jumlah ayat surah terpilih
  void _clampAyat(TextEditingController controller, String surahName) {
    final maxAyat = _getMaxAyat(surahName);
    final current = int.tryParse(controller.text) ?? 1;
    if (current > maxAyat) {
      controller.text = '1';
    }
  }

  // Update jumlah halaman secara real-time
  void _updateHalamanCount() {
    final aMulai = int.tryParse(_ayatMulaiController.text) ?? 1;
    final aSelesai = int.tryParse(_ayatSelesaiController.text) ?? 1;

    final idxAwal = QuranMeta.getSuraIndexByName(_surahAwal);
    final idxAkhir = QuranMeta.getSuraIndexByName(_surahAkhir);

    final pageAwal = QuranMeta.getPage(idxAwal, aMulai);
    final pageAkhir = QuranMeta.getPage(idxAkhir, aSelesai);

    setState(() {
      _halamanCount = (pageAkhir - pageAwal).abs() + 1;
      _pageRangeStr = 'Halaman $pageAwal s/d $pageAkhir';
    });
  }

  // Validasi urutan ayat agar input akhir tidak mendahului input awal
  bool _isValidSequence() {
    final idxAwal = QuranMeta.getSuraIndexByName(_surahAwal);
    final idxAkhir = QuranMeta.getSuraIndexByName(_surahAkhir);
    final aMulai = int.tryParse(_ayatMulaiController.text) ?? 1;
    final aSelesai = int.tryParse(_ayatSelesaiController.text) ?? 1;

    if (idxAkhir < idxAwal) return false;
    if (idxAkhir == idxAwal && aSelesai < aMulai) return false;
    return true;
  }

  // Membuka dialog pemilih tanggal
  Future<void> _pilihTanggal() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _tanggalTerpilih,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now(),
    );

    if (picked != null && picked != _tanggalTerpilih) {
      setState(() {
        _tanggalTerpilih = picked;
      });
    }
  }

  // Aksi simpan data ke Firestore
  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_isValidSequence()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: Posisi Akhir tidak boleh mendahului posisi Awal!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedSantriId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: Pilih santri terlebih dahulu!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final hafalanBaru = CapaianHafalan(
        id: '',
        santriId: _selectedSantriId!,
        pengampuId: user.uid,
        tanggal: _tanggalTerpilih,
        surahAwal: _surahAwal,
        surahAkhir: _surahAkhir,
        ayatMulai: int.parse(_ayatMulaiController.text),
        ayatSelesai: int.parse(_ayatSelesaiController.text),
        jenis: _jenisSetoran,
        catatan: _catatanController.text.trim(),
      );

      await _firestoreService.simpanHafalan(hafalanBaru);

      if (mounted) {
        final santriTerpilih = _listSantri.firstWhere((s) => s.id == _selectedSantriId);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hafalan ${santriTerpilih.nama} berhasil dicatat!'),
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
  Widget build(BuildContext context) {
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
              // PILIHAN SANTRI DROPDOWN
              const Text(
                'Santri:',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey),
              ),
              const SizedBox(height: 6),
              _isLoadingSantri
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<String>(
                          value: _selectedSantriId,
                          decoration: const InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(),
                            hintText: 'Pilih Santri',
                            prefixIcon: Icon(Icons.person_rounded, color: Colors.green),
                          ),
                          items: _listSantri.map((s) {
                            return DropdownMenuItem<String>(
                              value: s.id,
                              child: Text(s.nama, style: const TextStyle(fontSize: 14)),
                            );
                          }).toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedSantriId = val;
                            });
                          },
                          validator: (val) {
                            if (val == null || val.isEmpty) {
                              return 'Harap pilih santri';
                            }
                            return null;
                          },
                        ),
                        if (_selectedSantriId != null) ...[
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              'Halaqah: ${_listSantri.firstWhere((s) => s.id == _selectedSantriId).kelas}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
              const SizedBox(height: 24),

              // TANGGAL & JENIS SETORAN
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tanggal Setoran:',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey),
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: _pilihTanggal,
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade400),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_month, color: Colors.green, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    DateFormat('dd/MM/yyyy').format(_tanggalTerpilih),
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Jenis Setoran:',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: _jenisSetoran,
                          decoration: const InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(),
                          ),
                          items: _opsiJenis.entries.map((entry) {
                            return DropdownMenuItem<String>(
                              value: entry.key,
                              child: Text(entry.value, style: const TextStyle(fontSize: 13)),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _jenisSetoran = val);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // BAGIAN 1: AWAL SETORAN
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Awal (Surah & Ayat)',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String>(
                            value: _surahAwal,
                            decoration: const InputDecoration(
                              labelText: 'Pilih Surah',
                              helperText: ' ', // Biar sejajar dengan input Ayat yang punya helperText
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(),
                            ),
                            items: QuranMeta.suras.map((sura) {
                              return DropdownMenuItem<String>(
                                value: sura.tname,
                                child: Text('${sura.index}. ${sura.tname}', style: const TextStyle(fontSize: 13)),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _surahAwal = val;
                                  // Auto-clamp ayat mulai ke batas surah baru
                                  _clampAyat(_ayatMulaiController, _surahAwal);
                                  // Auto sync surah akhir jika surah akhir dirasa tertinggal
                                  final idxAwal = QuranMeta.getSuraIndexByName(_surahAwal);
                                  final idxAkhir = QuranMeta.getSuraIndexByName(_surahAkhir);
                                  if (idxAkhir < idxAwal) {
                                    _surahAkhir = _surahAwal;
                                    _clampAyat(_ayatSelesaiController, _surahAkhir);
                                  }
                                });
                                _updateHalamanCount();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 1,
                          child: TextFormField(
                            controller: _ayatMulaiController,
                            decoration: InputDecoration(
                              labelText: 'Ayat',
                              helperText: '1 - ${_getMaxAyat(_surahAwal)}',
                              helperStyle: TextStyle(
                                color: (int.tryParse(_ayatMulaiController.text) ?? 0) > _getMaxAyat(_surahAwal)
                                    ? Colors.red
                                    : null,
                                fontWeight: (int.tryParse(_ayatMulaiController.text) ?? 0) > _getMaxAyat(_surahAwal)
                                    ? FontWeight.bold
                                    : null,
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: const OutlineInputBorder(),
                            ),
                            keyboardType: TextInputType.number,
                            validator: (val) {
                              if (val == null || val.isEmpty) return 'Wajib';
                              final num = int.tryParse(val);
                              if (num == null) return 'Angka';
                              if (num < 1) return 'Min 1';
                              // Validasi jumlah ayat surah terpilih
                              final idx = QuranMeta.getSuraIndexByName(_surahAwal);
                              final maxAyat = QuranMeta.suras[idx - 1].ayas;
                              if (num > maxAyat) return 'Maks $maxAyat';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // BAGIAN 2: AKHIR SETORAN
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Akhir (Surah & Ayat)',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String>(
                            value: _surahAkhir,
                            decoration: const InputDecoration(
                              labelText: 'Pilih Surah',
                              helperText: ' ', // Biar sejajar dengan input Ayat yang punya helperText
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(),
                            ),
                            items: QuranMeta.suras.map((sura) {
                              return DropdownMenuItem<String>(
                                value: sura.tname,
                                child: Text('${sura.index}. ${sura.tname}', style: const TextStyle(fontSize: 13)),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _surahAkhir = val;
                                  // Auto-clamp ayat selesai ke batas surah baru
                                  _clampAyat(_ayatSelesaiController, _surahAkhir);
                                });
                                _updateHalamanCount();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 1,
                          child: TextFormField(
                            controller: _ayatSelesaiController,
                            decoration: InputDecoration(
                              labelText: 'Ayat',
                              helperText: '1 - ${_getMaxAyat(_surahAkhir)}',
                              helperStyle: TextStyle(
                                color: (int.tryParse(_ayatSelesaiController.text) ?? 0) > _getMaxAyat(_surahAkhir)
                                    ? Colors.red
                                    : null,
                                fontWeight: (int.tryParse(_ayatSelesaiController.text) ?? 0) > _getMaxAyat(_surahAkhir)
                                    ? FontWeight.bold
                                    : null,
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: const OutlineInputBorder(),
                            ),
                            keyboardType: TextInputType.number,
                            validator: (val) {
                              if (val == null || val.isEmpty) return 'Wajib';
                              final num = int.tryParse(val);
                              if (num == null) return 'Angka';
                              if (num < 1) return 'Min 1';
                              // Validasi jumlah ayat surah terpilih
                              final idx = QuranMeta.getSuraIndexByName(_surahAkhir);
                              final maxAyat = QuranMeta.suras[idx - 1].ayas;
                              if (num > maxAyat) return 'Maks $maxAyat';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // PREVIEW DUST & CALCULATIONS
              Card(
                color: _isValidSequence()
                    ? Theme.of(context).colorScheme.primaryContainer.withAlpha(30)
                    : Colors.red.shade50,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: _isValidSequence()
                        ? Theme.of(context).colorScheme.primary.withAlpha(50)
                        : Colors.red.shade300,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Icon(
                        _isValidSequence() ? Icons.menu_book_rounded : Icons.warning_amber_rounded,
                        color: _isValidSequence() ? Colors.green.shade800 : Colors.red.shade800,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isValidSequence()
                                  ? 'Jumlah Halaman Setoran'
                                  : 'Urutan ayat tidak valid',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _isValidSequence() ? Colors.green.shade900 : Colors.red.shade900,
                              ),
                            ),
                            Text(
                              _isValidSequence()
                                  ? '$_halamanCount Halaman ($_pageRangeStr)'
                                  : 'Posisi Akhir mendahului posisi Awal.',
                              style: TextStyle(
                                fontSize: 14,
                                color: _isValidSequence() ? Colors.green.shade800 : Colors.red.shade800,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // CATATAN
              TextFormField(
                controller: _catatanController,
                decoration: const InputDecoration(
                  labelText: 'Catatan Pengampu (Opsional)',
                  border: OutlineInputBorder(),
                  hintText: 'Perlu lancarkan tajwid di surah ini...',
                  alignLabelWithHint: true,
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 28),

              // SAVE BUTTON
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _isLoading ? null : _simpan,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Simpan Capaian Hafalan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
