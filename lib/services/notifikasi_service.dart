import 'package:supabase_flutter/supabase_flutter.dart';

class Notifikasi {
  final int id;
  final int? kelasId;
  final int? refId; // id kuis, atau id materi untuk latihan
  final String jenis;
  final String judul;
  final String? isi;
  final DateTime dibuat;
  final bool dibaca;

  const Notifikasi({
    required this.id,
    required this.jenis,
    required this.judul,
    required this.dibuat,
    required this.dibaca,
    this.kelasId,
    this.refId,
    this.isi,
  });

  factory Notifikasi.fromMap(Map<String, dynamic> m) => Notifikasi(
        id: (m['id'] as num).toInt(),
        kelasId: (m['kelas_id'] as num?)?.toInt(),
        refId: (m['ref_id'] as num?)?.toInt(),
        jenis: (m['jenis'] as String?) ?? '',
        judul: (m['judul'] as String?) ?? '',
        isi: m['isi'] as String?,
        dibuat: DateTime.parse(m['dibuat_pada'] as String).toLocal(),
        dibaca: (m['dibaca'] as bool?) ?? false,
      );

  /// Notifikasi dosen yang bisa diketuk untuk membuka nilai atau hasil.
  bool get bisaDibuka =>
      kelasId != null && (jenis == 'kuis_berakhir' || jenis == 'latihan_berakhir');
}

/// Notifikasi di dalam aplikasi. Notifikasi dibuat oleh database (materi baru,
/// kuis baru, latihan baru, masuk kelas) dan saat aplikasi dibuka (tenggat).
class NotifikasiService {
  static SupabaseClient get _db => Supabase.instance.client;

  /// Membuat notifikasi berbasis tenggat (kuis segera atau sudah berakhir).
  static Future<void> sinkron() async {
    await _db.rpc('sinkron_notifikasi');
  }

  static Future<String> namaKelas(int kelasId) async {
    final data = await _db
        .from('kelas')
        .select('nama')
        .eq('id', kelasId)
        .maybeSingle();
    return (data?['nama'] as String?) ?? 'Kelas';
  }

  static Future<int> jumlahBaru() async {
    final data = await _db.rpc('jumlah_notifikasi_baru');
    return (data as num?)?.toInt() ?? 0;
  }

  static Future<List<Notifikasi>> daftar() async {
    final data = await _db
        .from('notifikasi')
        .select()
        .order('dibuat_pada', ascending: false)
        .limit(50);
    return data.map<Notifikasi>((m) => Notifikasi.fromMap(m)).toList();
  }

  /// Menandai satu notifikasi (atau semuanya bila [id] null) sudah dibaca.
  static Future<void> tandaiDibaca([int? id]) async {
    await _db.rpc(
      'tandai_notifikasi_dibaca',
      params: {if (id != null) 'p_id': id},
    );
  }
}
