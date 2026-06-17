import 'package:cloud_firestore/cloud_firestore.dart';

/// ============================================================
/// Absensi — Cetakan data kehadiran santri.
/// ============================================================
class Absensi {
  final String id;
  final String santriId;
  final String pengampuId;
  final DateTime tanggal;
  final String status; // hadir, sakit, izin, alpa
  final String sesi;   // Subuh, Ashar, Maghrib

  // Konstruktor
  Absensi({
    required this.id,
    required this.santriId,
    required this.pengampuId,
    required this.tanggal,
    required this.status,
    required this.sesi,
  });

  // Ambil dari Firestore
  factory Absensi.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final Timestamp ts = data['tanggal'] ?? Timestamp.now();

    return Absensi(
      id: doc.id,
      santriId: data['santriId'] ?? '',
      pengampuId: data['pengampuId'] ?? '',
      tanggal: ts.toDate(),
      status: data['status'] ?? 'hadir',
      sesi: data['sesi'] ?? 'Subuh',
    );
  }

  // Kirim ke Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'santriId': santriId,
      'pengampuId': pengampuId,
      'tanggal': Timestamp.fromDate(tanggal),
      'status': status,
      'sesi': sesi,
    };
  }
}
