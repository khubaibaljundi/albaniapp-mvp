import 'package:cloud_firestore/cloud_firestore.dart';

/// ============================================================
/// CapaianHafalan — Cetakan data untuk setoran hafalan santri.
/// 
/// Menyimpan informasi kapan, surah apa, ayat berapa, dan
/// jenis setoran apa yang diserahkan santri.
/// ============================================================
class CapaianHafalan {
  final String id;          // ID unik dokumen setoran
  final String santriId;    // ID santri yang menyetor
  final String pengampuId;  // ID ustadz yang menyimak
  final DateTime tanggal;   // Kapan setoran dilakukan
  final String surah;       // Nama Surah (misal: "Al-Baqarah")
  final int ayatMulai;      // Dari ayat berapa
  final int ayatSelesai;    // Sampai ayat berapa
  final String jenis;       // Jenis setoran: sabaq, sabqi, manzil, juziyyah
  final String catatan;     // Catatan/keterangan dari pengampu

  CapaianHafalan({
    required this.id,
    required this.santriId,
    required this.pengampuId,
    required this.tanggal,
    required this.surah,
    required this.ayatMulai,
    required this.ayatSelesai,
    required this.jenis,
    required this.catatan,
  });

  // Mengubah data dari Firestore (Map) menjadi objek CapaianHafalan
  factory CapaianHafalan.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    // Firebase menyimpan tanggal sebagai 'Timestamp', kita ubah ke DateTime di Dart
    final Timestamp ts = data['tanggal'] ?? Timestamp.now();

    return CapaianHafalan(
      id: doc.id,
      santriId: data['santriId'] ?? '',
      pengampuId: data['pengampuId'] ?? '',
      tanggal: ts.toDate(),
      surah: data['surah'] ?? '',
      ayatMulai: data['ayatMulai'] ?? 0,
      ayatSelesai: data['ayatSelesai'] ?? 0,
      jenis: data['jenis'] ?? 'sabaq',
      catatan: data['catatan'] ?? '',
    );
  }

  // Fungsi kebalikannya: mengubah objek CapaianHafalan menjadi Map
  // agar bisa dikirim dan disimpan ke database Firestore.
  Map<String, dynamic> toFirestore() {
    return {
      'santriId': santriId,
      'pengampuId': pengampuId,
      'tanggal': Timestamp.fromDate(tanggal),
      'surah': surah,
      'ayatMulai': ayatMulai,
      'ayatSelesai': ayatSelesai,
      'jenis': jenis,
      'catatan': catatan,
    };
  }
}
