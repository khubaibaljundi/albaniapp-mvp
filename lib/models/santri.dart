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

  // Konstruktor: cara membuat objek Santri di kode Flutter
  Santri({
    required this.id,
    required this.nama,
    required this.kelas,
    required this.pengampuId,
    required this.waliId,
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
    );
  }
}
