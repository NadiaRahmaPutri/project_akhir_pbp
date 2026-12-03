import 'dart:math' as math;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'kuis_service.dart';

int _n(dynamic v) => (v as num?)?.toInt() ?? 0;
DateTime? _w(dynamic v) =>
    v == null ? null : DateTime.parse(v as String).toLocal();

/// Ringkasan satu kelas untuk mahasiswa (dipakai di beranda).
class RingkasanKelasMhs {
  final int kelasId;
  final String nama;
  final int jumlahMateri;
  final int jumlahKuis;
  final int kuisSelesai;
  final int jumlahLatihan;
  final int latihanSelesai;
  final int kuisAktif; // kuis yang sedang dibuka dan belum dikerjakan

  const RingkasanKelasMhs({
    required this.kelasId,
    required this.nama,
    required this.jumlahMateri,
    required this.jumlahKuis,
    required this.kuisSelesai,
    required this.jumlahLatihan,
    required this.latihanSelesai,
    required this.kuisAktif,
  });

  factory RingkasanKelasMhs.fromMap(Map<String, dynamic> m) =>
      RingkasanKelasMhs(
        kelasId: _n(m['kelas_id']),
        nama: (m['nama'] as String?) ?? '',
        jumlahMateri: _n(m['jumlah_materi']),
        jumlahKuis: _n(m['jumlah_kuis']),
        kuisSelesai: _n(m['kuis_selesai']),
        jumlahLatihan: _n(m['jumlah_latihan']),
        latihanSelesai: _n(m['latihan_selesai']),
        kuisAktif: _n(m['kuis_aktif']),
      );

  /// Jumlah kuis dan latihan di kelas ini.
  int get total => jumlahKuis + jumlahLatihan;

  /// Jumlah yang sudah dikerjakan mahasiswa.
  int get selesai =>
      math.min(kuisSelesai, jumlahKuis) +
      math.min(latihanSelesai, jumlahLatihan);

  /// Progres belajar 0.0 sampai 1.0: (kuis + latihan selesai) / (kuis + latihan).
  double get progres => total == 0 ? 0 : selesai / total;
}

/// Ringkasan satu kelas untuk dosen.
class RingkasanKelasDosen {
  final int kelasId;
  final String nama;
  final int jumlahMateri;
  final int jumlahKuis;
  final int jumlahMahasiswa;
  final int kuisSelesai; // jumlah pengerjaan kuis yang selesai
  final int kuisDibuka; // kuis yang jadwal bukanya sudah lewat

  const RingkasanKelasDosen({
    required this.kelasId,
    required this.nama,
    required this.jumlahMateri,
    required this.jumlahKuis,
    required this.jumlahMahasiswa,
    required this.kuisSelesai,
    required this.kuisDibuka,
  });

  factory RingkasanKelasDosen.fromMap(Map<String, dynamic> m) =>
      RingkasanKelasDosen(
        kelasId: _n(m['kelas_id']),
        nama: (m['nama'] as String?) ?? '',
        jumlahMateri: _n(m['jumlah_materi']),
        jumlahKuis: _n(m['jumlah_kuis']),
        jumlahMahasiswa: _n(m['jumlah_mahasiswa']),
        kuisSelesai: _n(m['kuis_selesai']),
        kuisDibuka: _n(m['kuis_dibuka']),
      );

  /// Target pengerjaan: tiap mahasiswa mengerjakan tiap kuis yang sudah dibuka.
  int get target => jumlahMahasiswa * kuisDibuka;

  /// Tingkat partisipasi kuis 0.0 sampai 1.0.
  double get partisipasi =>
      target == 0 ? 0 : math.min(1.0, kuisSelesai / target);
}

/// Kuis atau latihan yang masih berjalan (belum lewat tenggat).
class TugasAktif {
  final String jenis; // 'kuis' atau 'latihan'
  final int kelasId;
  final String kelasNama;
  final int refId; // id kuis, atau id materi untuk latihan
  final String judul;
  final DateTime? bukaPada;
  final DateTime? tutupPada;
  final bool dimulai;
  final bool selesai;
  final int? nilai;

  const TugasAktif({
    required this.jenis,
    required this.kelasId,
    required this.kelasNama,
    required this.refId,
    required this.judul,
    required this.dimulai,
    required this.selesai,
    this.bukaPada,
    this.tutupPada,
    this.nilai,
  });

  factory TugasAktif.fromMap(Map<String, dynamic> m) => TugasAktif(
        jenis: (m['jenis'] as String?) ?? 'kuis',
        kelasId: _n(m['kelas_id']),
        kelasNama: (m['kelas_nama'] as String?) ?? '',
        refId: _n(m['ref_id']),
        judul: (m['judul'] as String?) ?? '',
        bukaPada: _w(m['buka_pada']),
        tutupPada: _w(m['tutup_pada']),
        dimulai: (m['dimulai'] as bool?) ?? false,
        selesai: (m['selesai'] as bool?) ?? false,
        nilai: (m['nilai'] as num?)?.toInt(),
      );

  /// Kuis dari daftar kuis per kelas (dipakai untuk kuis yang sudah lewat).
  factory TugasAktif.dariKuis(
    KuisMahasiswa k, {
    required int kelasId,
    required String kelasNama,
  }) =>
      TugasAktif(
        jenis: 'kuis',
        kelasId: kelasId,
        kelasNama: kelasNama,
        refId: k.kuisId,
        judul: k.judul,
        bukaPada: k.bukaPada,
        tutupPada: k.tutupPada,
        dimulai: k.percobaanId != null,
        selesai: k.selesaiPada != null,
        nilai: k.skor,
      );

  bool get adalahKuis => jenis == 'kuis';

  /// Sudah lewat tenggat dan belum selesai dikerjakan.
  bool terlambatPada(DateTime sekarang) {
    final tutup = tutupPada;
    return !selesai && tutup != null && tutup.isBefore(sekarang);
  }
}

class BerandaService {
  static SupabaseClient get _db => Supabase.instance.client;

  static List<Map<String, dynamic>> _daftar(dynamic data) => (data as List)
      .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e as Map))
      .toList();

  static Future<List<RingkasanKelasMhs>> ringkasanMahasiswa() async {
    final data = await _db.rpc('ringkasan_kelas_saya');
    return _daftar(data).map(RingkasanKelasMhs.fromMap).toList();
  }

  static Future<List<RingkasanKelasDosen>> ringkasanDosen() async {
    final data = await _db.rpc('ringkasan_kelas_dosen');
    return _daftar(data).map(RingkasanKelasDosen.fromMap).toList();
  }

  /// Kuis dan latihan yang belum lewat tenggat dan belum selesai dikerjakan,
  /// diurutkan dari tenggat terdekat.
  static Future<List<TugasAktif>> tugasAktif() async {
    final data = await _db.rpc('tugas_aktif_saya');
    return tampilkan(_daftar(data).map(TugasAktif.fromMap).toList());
  }

  /// Kuis yang sudah lewat tenggat dan belum dikerjakan, dari semua kelas.
  /// Kelas yang gagal dimuat dilewati supaya beranda tetap tampil.
  static Future<List<TugasAktif>> kuisTerlambat(
    List<RingkasanKelasMhs> kelas,
  ) async {
    final per = await Future.wait(kelas.map((k) async {
      try {
        final daftar = await KuisService.daftarKuisMahasiswa(k.kelasId);
        return daftar
            .where((q) =>
                q.selesaiPada == null && q.sekarang.isAfter(q.tutupPada))
            .map((q) => TugasAktif.dariKuis(
                  q,
                  kelasId: k.kelasId,
                  kelasNama: k.nama,
                ))
            .toList();
      } catch (_) {
        return <TugasAktif>[];
      }
    }));
    return [for (final daftar in per) ...daftar];
  }

  /// Menggabungkan tugas berjalan dan kuis terlambat tanpa duplikat.
  /// Yang sudah selesai dikerjakan dibuang.
  static List<TugasAktif> gabung(
    List<TugasAktif> aktif,
    List<TugasAktif> terlambat,
  ) {
    final terlihat = <String>{};
    final hasil = <TugasAktif>[];
    for (final t in [...aktif, ...terlambat]) {
      if (t.selesai) continue;
      if (terlihat.add('${t.jenis}:${t.refId}')) hasil.add(t);
    }
    return hasil;
  }

  /// Yang sudah selesai dikerjakan tidak ditampilkan di beranda.
  static List<TugasAktif> tampilkan(List<TugasAktif> semua) {
    return urutkan(semua.where((t) => !t.selesai).toList());
  }

  /// Urutan tampilan: yang belum selesai dulu, lalu tenggat terdekat, lalu
  /// yang tanpa tenggat. Mengembalikan salinan baru.
  static List<TugasAktif> urutkan(List<TugasAktif> daftar) {
    final hasil = List<TugasAktif>.of(daftar);
    hasil.sort((a, b) {
      if (a.selesai != b.selesai) return a.selesai ? 1 : -1;
      final ta = a.tutupPada;
      final tb = b.tutupPada;
      if (ta == null && tb == null) return a.judul.compareTo(b.judul);
      if (ta == null) return 1;
      if (tb == null) return -1;
      return ta.compareTo(tb);
    });
    return hasil;
  }
}
