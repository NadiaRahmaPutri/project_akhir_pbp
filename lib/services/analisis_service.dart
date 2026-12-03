import 'package:supabase_flutter/supabase_flutter.dart';

List<int> _daftarAngka(dynamic v) =>
    v is List ? v.map<int>((e) => (e as num).toInt()).toList() : <int>[];

/// Hasil analisis satu soal kuis untuk dosen.
class AnalisisSoal {
  final int kuisId;
  final String kuisJudul;
  final int soalId;
  final int nomor; // urutan soal di dalam kuisnya
  final String pertanyaan;
  final List<String> pilihan;
  final List<int> bobot;
  final int jumlah; // pengerjaan yang dianalisis
  final int terbaik; // yang memilih jawaban berbobot tertinggi
  final int kosong; // yang tidak menjawab
  final List<int> dipilih; // jumlah pemilih tiap pilihan

  const AnalisisSoal({
    required this.kuisId,
    required this.kuisJudul,
    required this.soalId,
    required this.nomor,
    required this.pertanyaan,
    required this.pilihan,
    required this.bobot,
    required this.jumlah,
    required this.terbaik,
    required this.kosong,
    required this.dipilih,
  });

  factory AnalisisSoal.fromMap(Map<String, dynamic> m) {
    final pilihan = m['pilihan'];
    return AnalisisSoal(
      kuisId: (m['kuis_id'] as num).toInt(),
      kuisJudul: (m['kuis_judul'] as String?) ?? '',
      soalId: (m['soal_id'] as num).toInt(),
      nomor: (m['nomor'] as num?)?.toInt() ?? 0,
      pertanyaan: (m['pertanyaan'] as String?) ?? '',
      pilihan: pilihan is List
          ? pilihan.map<String>((e) => e.toString()).toList()
          : <String>[],
      bobot: _daftarAngka(m['bobot']),
      jumlah: (m['jumlah'] as num?)?.toInt() ?? 0,
      terbaik: (m['terbaik'] as num?)?.toInt() ?? 0,
      kosong: (m['kosong'] as num?)?.toInt() ?? 0,
      dipilih: _daftarAngka(m['dipilih']),
    );
  }

  /// Bagian yang memilih jawaban terbaik, 0.0 sampai 1.0 (null = belum ada data).
  double? get persenTerbaik => jumlah == 0 ? null : terbaik / jumlah;

  /// Soal yang kurang dari separuh pengerjanya memilih jawaban terbaik.
  bool get perluDibahas {
    final p = persenTerbaik;
    return p != null && p < 0.5;
  }

  /// Indeks pilihan terbaik (bisa lebih dari satu bila bobotnya sama).
  List<int> get pilihanTerbaik {
    if (bobot.isEmpty) return const [];
    final maks = bobot.reduce((a, b) => a > b ? a : b);
    return [
      for (var i = 0; i < bobot.length; i++)
        if (bobot[i] == maks) i,
    ];
  }

  /// Indeks pilihan yang paling banyak dipilih (null bila belum ada yang memilih).
  int? get pilihanTerbanyak {
    if (dipilih.isEmpty) return null;
    var idx = 0;
    for (var i = 1; i < dipilih.length; i++) {
      if (dipilih[i] > dipilih[idx]) idx = i;
    }
    return dipilih[idx] == 0 ? null : idx;
  }
}

class AnalisisService {
  static SupabaseClient get _db => Supabase.instance.client;

  /// Soal-soal kuis di satu kelas, diurutkan dari yang paling banyak meleset.
  static Future<List<AnalisisSoal>> kelas(int kelasId) async {
    final data = await _db.rpc('analisis_soal', params: {'p_kelas_id': kelasId});
    final daftar = (data as List)
        .map<AnalisisSoal>(
            (m) => AnalisisSoal.fromMap(Map<String, dynamic>.from(m as Map)))
        .toList();
    return urutkan(daftar);
  }

  /// Persentase terbaik terendah dulu; yang belum ada datanya paling akhir.
  /// Bila sama, yang pengerjanya lebih banyak dulu. Mengembalikan salinan.
  static List<AnalisisSoal> urutkan(List<AnalisisSoal> daftar) {
    final hasil = List<AnalisisSoal>.of(daftar);
    hasil.sort((a, b) {
      final pa = a.persenTerbaik;
      final pb = b.persenTerbaik;
      if (pa == null && pb == null) {
        final k = a.kuisId.compareTo(b.kuisId);
        return k != 0 ? k : a.nomor.compareTo(b.nomor);
      }
      if (pa == null) return 1;
      if (pb == null) return -1;
      final c = pa.compareTo(pb);
      if (c != 0) return c;
      final j = b.jumlah.compareTo(a.jumlah);
      if (j != 0) return j;
      final k = a.kuisId.compareTo(b.kuisId);
      return k != 0 ? k : a.nomor.compareTo(b.nomor);
    });
    return hasil;
  }
}
