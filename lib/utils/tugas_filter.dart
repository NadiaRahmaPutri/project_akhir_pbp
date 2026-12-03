import '../services/beranda_service.dart';

/// Pilihan filter di beranda mahasiswa. [hari] diisi untuk pilihan batas
/// waktu ke depan; null untuk Semua dan Terlambat.
enum FilterTugas {
  semua('Semua', 'Semua', null),
  terlambat('Terlambat', 'Terlambat', null),
  hari3('3 hari', '3 hari ke depan', 3),
  hari5('5 hari', '5 hari ke depan', 5),
  hari7('7 hari', '7 hari ke depan', 7),
  hari30('30 hari', '30 hari ke depan', 30);

  const FilterTugas(this.singkat, this.menu, this.hari);

  final String singkat; // tulisan di tombol
  final String menu; // tulisan di daftar pilihan
  final int? hari;

  bool get batasHari => hari != null;
}

/// Penyaringan dan pencarian daftar kuis dan latihan di beranda mahasiswa.
class TugasFilter {
  const TugasFilter._();

  /// Menyaring [daftar] menurut [filter] dan [kata] (judul, nama kelas, atau
  /// jenis). Yang sudah selesai tidak pernah ikut. Hasil:
  /// - semua: yang masih berjalan (tenggat terdekat dulu), lalu yang terlambat
  /// - terlambat: yang paling baru lewat tenggat di atas
  /// - N hari ke depan: yang tenggatnya dari sekarang sampai N hari lagi;
  ///   yang tanpa tenggat dan yang terlambat tidak ikut
  static List<TugasAktif> saring(
    List<TugasAktif> daftar, {
    FilterTugas filter = FilterTugas.semua,
    String kata = '',
    DateTime? sekarang,
  }) {
    final jam = sekarang ?? DateTime.now();
    final kataKunci = kata
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((k) => k.isNotEmpty)
        .toList();

    final cocok = daftar.where((t) {
      if (t.selesai) return false;
      if (kataKunci.isEmpty) return true;
      final teks = '${t.judul} ${t.kelasNama} '
              '${t.adalahKuis ? 'kuis' : 'latihan'}'
          .toLowerCase();
      return kataKunci.every(teks.contains);
    }).toList();

    final berjalan = BerandaService.urutkan(
      cocok.where((t) => !t.terlambatPada(jam)).toList(),
    );
    final terlambat = cocok.where((t) => t.terlambatPada(jam)).toList()
      ..sort((a, b) => b.tutupPada!.compareTo(a.tutupPada!));

    switch (filter) {
      case FilterTugas.semua:
        return [...berjalan, ...terlambat];
      case FilterTugas.terlambat:
        return terlambat;
      default:
        final batas = jam.add(Duration(days: filter.hari!));
        return berjalan.where((t) {
          final tutup = t.tutupPada;
          return tutup != null && !tutup.isAfter(batas);
        }).toList();
    }
  }

  /// Jumlah tugas terlambat yang belum selesai (tanpa memperhitungkan kata).
  static int jumlahTerlambat(List<TugasAktif> daftar, {DateTime? sekarang}) {
    final jam = sekarang ?? DateTime.now();
    return daftar.where((t) => t.terlambatPada(jam)).length;
  }
}
