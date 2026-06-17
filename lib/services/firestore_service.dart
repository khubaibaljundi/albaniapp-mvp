import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/santri.dart';
import '../models/capaian_hafalan.dart';
import '../models/absensi.dart';

/// ============================================================
/// FirestoreService — Layanan khusus untuk baca/tulis data ke Firestore.
/// 
/// Ini memisahkan logika database dari tampilan (UI) agar kode
/// tetap bersih dan mudah dibaca (clean code).
/// ============================================================
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 1. MENGAMBIL DAFTAR SANTRI milik Ustadz/Pengampu tertentu
  // Kita menggunakan 'Stream' agar jika ada perubahan data santri
  // di Firebase, tampilan di HP Ustadz akan otomatis ter-update seketika.
  Stream<List<Santri>> streamSantriByPengampu(String pengampuId) {
    return _db
        .collection('santri')
        .where('pengampuId', isEqualTo: pengampuId)
        .snapshots() // Mendengarkan perubahan secara real-time
        .map((snapshot) {
          // Mengubah list dokumen Firestore menjadi list objek Santri
          return snapshot.docs.map((doc) => Santri.fromFirestore(doc)).toList();
        });
  }

  // 2. MENYIMPAN CAPAIAN HAFALAN BARU
  // Menggunakan 'Future' karena ini operasi satu kali jalan (tulis data).
  Future<void> simpanHafalan(CapaianHafalan hafalan) async {
    await _db.collection('capaian_hafalan').add(hafalan.toFirestore());
  }

  // 3. MENYIMPAN ABSENSI BARU
  // Kita simpan absensi dengan aturan: satu santri hanya punya satu
  // status absen per hari.
  Future<void> simpanAbsensi(Absensi absensi) async {
    // Kita buat format tanggal tanpa jam (YYYY-MM-DD) agar mudah dicek per hari
    final tanggalHanyaHari = DateTime(
      absensi.tanggal.year,
      absensi.tanggal.month,
      absensi.tanggal.day,
    );

    // Cari dulu apakah hari ini santri tersebut sudah pernah di-absen di sesi yang sama
    final query = await _db
        .collection('absensi')
        .where('santriId', isEqualTo: absensi.santriId)
        .where('tanggal', isEqualTo: Timestamp.fromDate(tanggalHanyaHari))
        .where('sesi', isEqualTo: absensi.sesi)
        .get();

    if (query.docs.isNotEmpty) {
      // Jika sudah ada absen pada sesi itu hari ini, update statusnya (misal dari hadir jadi sakit)
      await _db
          .collection('absensi')
          .doc(query.docs.first.id)
          .update({'status': absensi.status});
    } else {
      // Jika belum ada, buat baru
      final absensiBaru = Absensi(
        id: '',
        santriId: absensi.santriId,
        pengampuId: absensi.pengampuId,
        tanggal: tanggalHanyaHari,
        status: absensi.status,
        sesi: absensi.sesi,
      );
      await _db.collection('absensi').add(absensiBaru.toFirestore());
    }
  }

  // 4. MENGAMBIL DAFTAR ANAK milik Wali Santri tertentu
  Stream<List<Santri>> streamSantriByWali(String waliId) {
    return _db
        .collection('santri')
        .where('waliId', isEqualTo: waliId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) => Santri.fromFirestore(doc)).toList();
        });
  }

  // 5. MENGAMBIL RIWAYAT HAFALAN untuk Santri tertentu (diurutkan dari yang terbaru)
  Stream<List<CapaianHafalan>> streamHafalanBySantri(String santriId) {
    return _db
        .collection('capaian_hafalan')
        .where('santriId', isEqualTo: santriId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => CapaianHafalan.fromFirestore(doc))
              .toList();
          // Urutkan di memori (in-memory sort) berdasarkan tanggal terbaru
          list.sort((a, b) => b.tanggal.compareTo(a.tanggal));
          return list;
        });
  }

  // 6. MENGAMBIL RIWAYAT ABSENSI untuk Santri tertentu (diurutkan dari yang terbaru)
  Stream<List<Absensi>> streamAbsensiBySantri(String santriId) {
    return _db
        .collection('absensi')
        .where('santriId', isEqualTo: santriId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs.map((doc) => Absensi.fromFirestore(doc)).toList();
          // Urutkan di memori (in-memory sort) berdasarkan tanggal terbaru
          list.sort((a, b) => b.tanggal.compareTo(a.tanggal));
          return list;
        });
  }
}
