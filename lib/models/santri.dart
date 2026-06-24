import 'package:cloud_firestore/cloud_firestore.dart';

/// ============================================================
/// Santri — Cetakan data untuk profil santri.
/// 
/// Ini mencocokkan data dari Firestore agar bisa dibaca oleh Flutter
/// dengan mudah sebagai objek (bukan sekadar teks biasa).
/// ============================================================
class Santri {
  final String id;          // ID unik santri dari Firestore
  final String nama;        // Nama lengkap santri
  final String kelas;       // Nama halaqah / kelas
  final String pengampuId;  // UID Ustadz/Pengampu yang membimbingnya
  final String waliId;      // UID Wali Santri (orang tuanya)
  final int totalHalamanSabaq;  // Total halaman sabaq (baru) yang sudah tercatat
  final int hafalanAwalHalaman; // Saldo awal hafalan dalam satuan halaman
  final String setoranTerakhirSurah; // Surah terakhir yang disetorkan (sabaq)
  final int setoranTerakhirAyat;     // Ayat terakhir yang disetorkan (sabaq)
  final int totalHadisBaru;     // Total hadis baru yang sudah disetorkan
  final int hadisAwal;          // Saldo awal hafalan hadis

  // Getter untuk mengambil inisial dari nama santri (misal: "Ahmad Fauzi" -> "AF")
  String get inisial {
    if (nama.trim().isEmpty) return '';
    List<String> parts = nama.trim().split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  // Konstruktor: cara membuat objek Santri di kode Flutter
  Santri({
    required this.id,
    required this.nama,
    required this.kelas,
    required this.pengampuId,
    required this.waliId,
    required this.totalHalamanSabaq,
    required this.hafalanAwalHalaman,
    required this.setoranTerakhirSurah,
    required this.setoranTerakhirAyat,
    required this.totalHadisBaru,
    required this.hadisAwal,
  });

  // Fungsi khusus untuk mengubah data mentah dari Firestore (Map) 
  // menjadi objek Santri yang siap pakai di Flutter.
  factory Santri.fromFirestore(DocumentSnapshot doc) {
    // doc.data() mengambil data mentah di dalam dokumen Firestore
    final data = doc.data() as Map<String, dynamic>;
    
    return Santri(
      id: doc.id, // ID dokumen itu sendiri
      nama: data['nama'] ?? '',
      kelas: data['kelas'] ?? '',
      pengampuId: data['pengampuId'] ?? '',
      waliId: data['waliId'] ?? '',
      totalHalamanSabaq: (data['total_halaman_sabaq'] as num? ?? 0).toInt(),
      hafalanAwalHalaman: (data['hafalan_awal_halaman'] as num? ?? 0).toInt(),
      setoranTerakhirSurah: data['setoran_terakhir_surah'] ?? '',
      setoranTerakhirAyat: (data['setoran_terakhir_ayat'] as num? ?? 0).toInt(),
    );
  }
}
