import 'package:cloud_firestore/cloud_firestore.dart';
import '../quran_meta.dart';

/// ============================================================
/// CapaianHafalan — Cetakan data untuk setoran hafalan santri.
/// 
/// Diperbarui untuk mendukung setoran antar-surah:
/// awal (surah & ayat) s/d akhir (surah & ayat).
/// ============================================================
class CapaianHafalan {
  final String id;          // ID unik dokumen setoran
  final String santriId;    // ID santri yang menyetor
  final String pengampuId;  // ID ustadz yang menyimak
  final DateTime tanggal;   // Kapan setoran dilakukan
  final String surahAwal;   // Nama Surah Awal (misal: "Al-Baqara")
  final String surahAkhir;  // Nama Surah Akhir (misal: "Aal-i-Imraan")
  final int ayatMulai;      // Dari ayat berapa
  final int ayatSelesai;    // Sampai ayat berapa
  final String jenis;       // Jenis setoran: sabaq, sabqi, manzil, juziyyah
  final String catatan;     // Catatan/keterangan dari pengampu

  CapaianHafalan({
    required this.id,
    required this.santriId,
    required this.pengampuId,
    required this.tanggal,
    required this.surahAwal,
    required this.surahAkhir,
    required this.ayatMulai,
    required this.ayatSelesai,
    required this.jenis,
    required this.catatan,
  });

  // Hitung jumlah halaman setoran berdasarkan metadata Al-Qur'an
  int get jumlahHalaman {
    final idxAwal = QuranMeta.getSuraIndexByName(surahAwal);
    final idxAkhir = QuranMeta.getSuraIndexByName(surahAkhir);
    return QuranMeta.hitungSelisihHalaman(
      suraAwal: idxAwal,
      ayatAwal: ayatMulai,
      suraAkhir: idxAkhir,
      ayatAkhir: ayatSelesai,
    );
  }

  // Mengubah data dari Firestore (Map) menjadi objek CapaianHafalan
  factory CapaianHafalan.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    // Firebase menyimpan tanggal sebagai 'Timestamp', kita ubah ke DateTime di Dart
    final Timestamp ts = data['tanggal'] ?? Timestamp.now();
    
    final sAwal = data['surah'] ?? '';
    // Backwards compatibility: jika 'surahAkhir' kosong, samakan dengan 'surah' (surahAwal)
    final sAkhir = data['surahAkhir'] ?? sAwal;

    return CapaianHafalan(
      id: doc.id,
      santriId: data['santriId'] ?? '',
      pengampuId: data['pengampuId'] ?? '',
      tanggal: ts.toDate(),
      surahAwal: sAwal,
      surahAkhir: sAkhir,
      ayatMulai: data['ayatMulai'] ?? 0,
      ayatSelesai: data['ayatSelesai'] ?? 0,
      jenis: data['jenis'] ?? 'sabaq',
      catatan: data['catatan'] ?? '',
    );
  }

  // Mengubah objek CapaianHafalan menjadi Map untuk Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'santriId': santriId,
      'pengampuId': pengampuId,
      'tanggal': Timestamp.fromDate(tanggal),
      'surah': surahAwal, // Tetap gunakan key 'surah' agar kompatibel dengan data lama
      'surahAkhir': surahAkhir,
      'ayatMulai': ayatMulai,
      'ayatSelesai': ayatSelesai,
      'jenis': jenis,
      'catatan': catatan,
    };
  }
}
