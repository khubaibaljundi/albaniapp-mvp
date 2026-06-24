import '../quran_meta.dart';

class TargetRange {
  final String surahAwal;
  final int ayatMulai;
  final String surahAkhir;
  final int ayatSelesai;

  const TargetRange({
    required this.surahAwal,
    required this.ayatMulai,
    required this.surahAkhir,
    required this.ayatSelesai,
  });

  // Helper to get total pages for this range
  int get totalHalaman {
    final idxAwal = QuranMeta.getSuraIndexByName(surahAwal);
    final idxAkhir = QuranMeta.getSuraIndexByName(surahAkhir);
    return QuranMeta.hitungSelisihHalaman(
      suraAwal: idxAwal,
      ayatAwal: ayatMulai,
      suraAkhir: idxAkhir,
      ayatAkhir: ayatSelesai,
    );
  }
}

class TargetSemester {
  final String label;
  final List<TargetRange> ranges;
  final int jumlahJuz;
  final String deskripsi;

  const TargetSemester({
    required this.label,
    required this.ranges,
    required this.jumlahJuz,
    required this.deskripsi,
  });

  // Helper to get total pages across all ranges in this semester target
  int get totalHalaman {
    return ranges.fold(0, (sum, range) => sum + range.totalHalaman);
  }
}

class TargetKelas {
  final String kelas;
  final TargetSemester semesterGanjil;
  final TargetSemester semesterGenap;

  const TargetKelas({
    required this.kelas,
    required this.semesterGanjil,
    required this.semesterGenap,
  });
}

class TargetHafalanConfig {
  static const List<TargetKelas> listTarget = [
    TargetKelas(
      kelas: "1 Mutawasithah",
      semesterGanjil: TargetSemester(
        label: "An Naas - An Naba",
        ranges: [
          TargetRange(surahAwal: "An-Naba", ayatMulai: 1, surahAkhir: "An-Naas", ayatSelesai: 6),
        ],
        jumlahJuz: 1,
        deskripsi: "An Naas - An Naba (Juz 30)",
      ),
      semesterGenap: TargetSemester(
        label: "Al Mursalat - Al Mulk",
        ranges: [
          TargetRange(surahAwal: "Al-Mulk", ayatMulai: 1, surahAkhir: "Al-Mursalaat", ayatSelesai: 50),
        ],
        jumlahJuz: 1,
        deskripsi: "Al Mursalat - Al Mulk (Juz 29)",
      ),
    ),
    TargetKelas(
      kelas: "2 Mutawassithah",
      semesterGanjil: TargetSemester(
        label: "At Tahrim - Al Mujadilah, Al Fatihah - Al Baqarah (141)",
        ranges: [
          TargetRange(surahAwal: "Al-Mujaadila", ayatMulai: 1, surahAkhir: "At-Tahrim", ayatSelesai: 12),
          TargetRange(surahAwal: "Al-Faatiha", ayatMulai: 1, surahAkhir: "Al-Baqara", ayatSelesai: 141),
        ],
        jumlahJuz: 2,
        deskripsi: "At Tahrim - Al Mujadilah (Juz 28) & Al Fatihah - Al Baqarah:141 (Juz 1)",
      ),
      semesterGenap: TargetSemester(
        label: "Al Baqarah (142) - Ali Imran (91)",
        ranges: [
          TargetRange(surahAwal: "Al-Baqara", ayatMulai: 142, surahAkhir: "Aal-i-Imraan", ayatSelesai: 91),
        ],
        jumlahJuz: 2,
        deskripsi: "Al Baqarah:142 - Ali Imran:91 (Juz 2 - Juz 3)",
      ),
    ),
    TargetKelas(
      kelas: "3 Mutawassithah",
      semesterGanjil: TargetSemester(
        label: "Ali Imran (92) - An Nisa (147)",
        ranges: [
          TargetRange(surahAwal: "Aal-i-Imraan", ayatMulai: 92, surahAkhir: "An-Nisaa", ayatSelesai: 147),
        ],
        jumlahJuz: 2,
        deskripsi: "Ali Imran:92 - An Nisa:147 (Juz 4 - Juz 5)",
      ),
      semesterGenap: TargetSemester(
        label: "An Nisa (148) - Al An'am (110)",
        ranges: [
          TargetRange(surahAwal: "An-Nisaa", ayatMulai: 148, surahAkhir: "Al-An'aam", ayatSelesai: 110),
        ],
        jumlahJuz: 2,
        deskripsi: "An Nisa:148 - Al An'am:110 (Juz 6 - Juz 7)",
      ),
    ),
    TargetKelas(
      kelas: "1 Tsanawiyah",
      semesterGanjil: TargetSemester(
        label: "Al An'am (111) - Al Anfal (40)",
        ranges: [
          TargetRange(surahAwal: "Al-An'aam", ayatMulai: 111, surahAkhir: "Al-Anfaal", ayatSelesai: 40),
        ],
        jumlahJuz: 2,
        deskripsi: "Al An'am:111 - Al Anfal:40 (Juz 8 - Juz 9)",
      ),
      semesterGenap: TargetSemester(
        label: "Al Anfal (41) - Hud (5)",
        ranges: [
          TargetRange(surahAwal: "Al-Anfaal", ayatMulai: 41, surahAkhir: "Hud", ayatSelesai: 5),
        ],
        jumlahJuz: 2,
        deskripsi: "Al Anfal:41 - Hud:5 (Juz 10 - Juz 11)",
      ),
    ),
    TargetKelas(
      kelas: "2 Tsanawiyah",
      semesterGanjil: TargetSemester(
        label: "Hud (6) - Ibrahim",
        ranges: [
          TargetRange(surahAwal: "Hud", ayatMulai: 6, surahAkhir: "Ibrahim", ayatSelesai: 52),
        ],
        jumlahJuz: 2,
        deskripsi: "Hud:6 - Ibrahim (Juz 12 - Juz 13)",
      ),
      semesterGenap: TargetSemester(
        label: "Al Hijr - Al Kahfi (74)",
        ranges: [
          TargetRange(surahAwal: "Al-Hijr", ayatMulai: 1, surahAkhir: "Al-Kahf", ayatSelesai: 74),
        ],
        jumlahJuz: 2,
        deskripsi: "Al Hijr - Al Kahfi:74 (Juz 14 - Juz 15)",
      ),
    ),
    TargetKelas(
      kelas: "3 Tsanawiyah",
      semesterGanjil: TargetSemester(
        label: "Al Kahfi (75) - Thaha",
        ranges: [
          TargetRange(surahAwal: "Al-Kahf", ayatMulai: 75, surahAkhir: "Taa-Haa", ayatSelesai: 135),
        ],
        jumlahJuz: 1,
        deskripsi: "Al Kahfi:75 - Thaha (Juz 16)",
      ),
      semesterGenap: TargetSemester(
        label: "Al Anbiya - Al Hajj",
        ranges: [
          TargetRange(surahAwal: "Al-Anbiyaa", ayatMulai: 1, surahAkhir: "Al-Hajj", ayatSelesai: 78),
        ],
        jumlahJuz: 1,
        deskripsi: "Al Anbiya - Al Hajj (Juz 17)",
      ),
    ),
  ];

  /// Mendapatkan target kelas berdasarkan nama kelas.
  /// Mendukung normalisasi ejaan seperti '1 Mutawasithah' / '1 Mutawassithah'.
  static TargetKelas? getTargetForKelas(String kelasName) {
    if (kelasName.isEmpty) return null;

    final normalizedInput = kelasName.trim().toLowerCase()
        .replaceAll('mutawasithah', 'mutawassithah')
        .replaceAll(' ', '');

    for (var target in listTarget) {
      final normalizedTarget = target.kelas.trim().toLowerCase()
          .replaceAll('mutawasithah', 'mutawassithah')
          .replaceAll(' ', '');

      if (normalizedInput == normalizedTarget || normalizedInput.contains(normalizedTarget) || normalizedTarget.contains(normalizedInput)) {
        return target;
      }
    }
    return null;
  }

  /// Menghitung target kumulatif (dalam halaman) dari tingkat kelas terendah
  /// hingga kelas tertentu (inklusif).
  static int getTargetKumulatifHinggaKelas(String kelasName) {
    if (kelasName.isEmpty) return 0;

    final normalizedInput = kelasName.trim().toLowerCase()
        .replaceAll('mutawasithah', 'mutawassithah')
        .replaceAll(' ', '');

    int totalHalamanKumulatif = 0;
    for (var target in listTarget) {
      final normalizedTarget = target.kelas.trim().toLowerCase()
          .replaceAll('mutawasithah', 'mutawassithah')
          .replaceAll(' ', '');

      // Tambahkan target tahunan kelas ini ke jumlah kumulatif
      totalHalamanKumulatif += target.semesterGanjil.totalHalaman + target.semesterGenap.totalHalaman;

      if (normalizedInput == normalizedTarget ||
          normalizedInput.contains(normalizedTarget) ||
          normalizedTarget.contains(normalizedInput)) {
        return totalHalamanKumulatif;
      }
    }
    // Jika tidak ditemukan kelas yang cocok, kembalikan 0
    return 0;
  }

  /// Menghitung target kumulatif (dalam halaman) dari tingkat kelas terendah
  /// hingga tingkat kelas sebelum kelas tertentu (eksklusif).
  /// Berguna untuk menentukan batas minimal target tahun lalu.
  static int getTargetKumulatifSebelumKelas(String kelasName) {
    if (kelasName.isEmpty) return 0;

    final normalizedInput = kelasName.trim().toLowerCase()
        .replaceAll('mutawasithah', 'mutawassithah')
        .replaceAll(' ', '');

    int totalHalamanKumulatifSebelum = 0;
    for (var target in listTarget) {
      final normalizedTarget = target.kelas.trim().toLowerCase()
          .replaceAll('mutawasithah', 'mutawassithah')
          .replaceAll(' ', '');

      if (normalizedInput == normalizedTarget ||
          normalizedInput.contains(normalizedTarget) ||
          normalizedTarget.contains(normalizedInput)) {
        return totalHalamanKumulatifSebelum;
      }

      // Tambahkan target tahunan kelas ini ke jumlah kumulatif sebelum
      totalHalamanKumulatifSebelum += target.semesterGanjil.totalHalaman + target.semesterGenap.totalHalaman;
    }
    return 0;
  }
}
