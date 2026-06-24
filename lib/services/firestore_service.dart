import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/santri.dart';
import '../models/capaian_hafalan.dart';
import '../models/absensi.dart';
import '../quran_meta.dart';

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
  // Menggunakan Batch Write agar penambahan data setoran dan kenaikan counter sabaq
  // di dokumen santri berjalan secara atomik (semua berhasil atau semua gagal).
  Future<void> simpanHafalan(CapaianHafalan hafalan) async {
    final batch = _db.batch();

    // Buat referensi dokumen baru untuk log setoran
    final newHafalanRef = _db.collection('capaian_hafalan').doc();
    batch.set(newHafalanRef, hafalan.toFirestore());

    // Jika jenis setoran adalah sabaq (hafalan baru), tambahkan jumlah halamannya
    // ke field total_halaman_sabaq milik santri secara atomik
    if (hafalan.jenis == 'sabaq') {
      final santriRef = _db.collection('santri').doc(hafalan.santriId);
      batch.update(santriRef, {
        'total_halaman_sabaq': FieldValue.increment(hafalan.jumlahHalaman),
        'setoran_terakhir_surah': hafalan.surahAkhir,
        'setoran_terakhir_ayat': hafalan.ayatSelesai,
      });
    }

    await batch.commit();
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

  // 3b. MENYIMPAN ABSENSI SECARA BULK (BATCH WRITE)
  Future<void> simpanAbsensiBulk(List<Absensi> listAbsensi) async {
    if (listAbsensi.isEmpty) return;

    final tanggalHanyaHari = DateTime(
      listAbsensi.first.tanggal.year,
      listAbsensi.first.tanggal.month,
      listAbsensi.first.tanggal.day,
    );
    final sesi = listAbsensi.first.sesi;
    final pengampuId = listAbsensi.first.pengampuId;

    // Cari absensi di tanggal & sesi ini untuk pengampu terkait
    final querySnapshot = await _db
        .collection('absensi')
        .where('tanggal', isEqualTo: Timestamp.fromDate(tanggalHanyaHari))
        .where('sesi', isEqualTo: sesi)
        .where('pengampuId', isEqualTo: pengampuId)
        .get();

    // Petakan santriId -> document ID yang sudah ada
    final Map<String, String> existingDocs = {};
    for (var doc in querySnapshot.docs) {
      final sId = doc.data()['santriId'] as String?;
      if (sId != null) {
        existingDocs[sId] = doc.id;
      }
    }

    final batch = _db.batch();

    for (var absensi in listAbsensi) {
      if (existingDocs.containsKey(absensi.santriId)) {
        // Jika sudah ada, update statusnya
        final docRef = _db.collection('absensi').doc(existingDocs[absensi.santriId]);
        batch.update(docRef, {'status': absensi.status});
      } else {
        // Jika belum ada, buat baru dengan ID acak
        final docRef = _db.collection('absensi').doc();
        final absensiBaru = Absensi(
          id: docRef.id,
          santriId: absensi.santriId,
          pengampuId: absensi.pengampuId,
          tanggal: tanggalHanyaHari,
          status: absensi.status,
          sesi: absensi.sesi,
        );
        batch.set(docRef, absensiBaru.toFirestore());
      }
    }

    await batch.commit();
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

  // 7. SINKRONISASI DATA HISTORIS (MIGRASI)
  // Menghitung ulang total halaman sabaq historis untuk setiap santri dan
  // menyimpannya ke field 'total_halaman_sabaq' di dokumen santri.
  Future<void> syncAllSantriHafalanProgress() async {
    // Import QuranMeta secara dinamis jika belum di-import di awal
    final santriSnapshot = await _db.collection('santri').get();
    final hafalanSnapshot = await _db
        .collection('capaian_hafalan')
        .where('jenis', isEqualTo: 'sabaq')
        .get();

    final Map<String, int> sabaqPagesMap = {};
    for (var doc in hafalanSnapshot.docs) {
      final data = doc.data();
      final santriId = data['santriId'] as String?;
      if (santriId == null) continue;

      final sAwal = data['surah'] ?? '';
      final sAkhir = data['surahAkhir'] ?? sAwal;
      final aMulai = data['ayatMulai'] ?? 0;
      final aSelesai = data['ayatSelesai'] ?? 0;

      final idxAwal = QuranMeta.getSuraIndexByName(sAwal);
      final idxAkhir = QuranMeta.getSuraIndexByName(sAkhir);
      final jumlahHalaman = QuranMeta.hitungSelisihHalaman(
        suraAwal: idxAwal,
        ayatAwal: aMulai,
        suraAkhir: idxAkhir,
        ayatAkhir: aSelesai,
      );

      sabaqPagesMap[santriId] = (sabaqPagesMap[santriId] ?? 0) + jumlahHalaman;
    }

    final batch = _db.batch();
    for (var doc in santriSnapshot.docs) {
      final santriId = doc.id;
      final calculatedTotal = sabaqPagesMap[santriId] ?? 0;
      batch.update(doc.reference, {
        'total_halaman_sabaq': calculatedTotal,
      });
    }

    await batch.commit();
  }
}
