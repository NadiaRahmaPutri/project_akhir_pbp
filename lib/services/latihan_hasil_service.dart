import 'package:supabase_flutter/supabase_flutter.dart';

/// Catatan pengerjaan latihan satu mahasiswa pada satu materi.
class LatihanHasil {
  final int id;
  final int materiId;
  final String userId;
  final int? benar;
  final int total;
  final DateTime mulai;
  final DateTime? selesai;

  const LatihanHasil({
    required this.id,
    required this.materiId,
    required this.userId,
    required this.benar,
    required this.total,
    required this.mulai,
    required this.selesai,
  });

  bool get selesaiDikerjakan => selesai != null;

  factory LatihanHasil.fromMap(Map<String, dynamic> m) {
    final selesaiTeks = m['selesai_pada'] as String?;
    return LatihanHasil(
      id: m['id'] as int,
      materiId: m['materi_id'] as int,
      userId: m['user_id'] as String,
      benar: m['benar'] as int?,
      total: m['total'] as int,
      mulai: DateTime.parse(m['mulai_pada'] as String).toLocal(),
      selesai:
          selesaiTeks == null ? null : DateTime.parse(selesaiTeks).toLocal(),
    );
  }
}

/// Latihan hanya bisa dikerjakan sekali per mahasiswa. Hal itu dijaga
/// database (kolom unik materi_id + user_id), bukan hanya oleh aplikasi.
class LatihanHasilService {
  static SupabaseClient get _db => Supabase.instance.client;

  /// Hasil milik pengguna yang sedang masuk (null = belum pernah mulai).
  static Future<LatihanHasil?> fetchMilikku(int materiId) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;
    final data = await _db
        .from('latihan_hasil')
        .select()
        .eq('materi_id', materiId)
        .eq('user_id', uid)
        .maybeSingle();
    return data == null ? null : LatihanHasil.fromMap(data);
  }

  /// Menandai latihan dimulai. Gagal (kode 23505) jika sudah pernah dimulai.
  static Future<void> mulai(int materiId, int total) async {
    final materi =
        await _db.from('materi').select('kelas_id').eq('id', materiId).single();
    await _db.from('latihan_hasil').insert({
      'materi_id': materiId,
      'kelas_id': materi['kelas_id'],
      'total': total,
    });
  }

  static Future<void> selesai(int materiId, int benar) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return;
    await _db
        .from('latihan_hasil')
        .update({
          'benar': benar,
          'selesai_pada': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('materi_id', materiId)
        .eq('user_id', uid);
  }

  /// Batas waktu latihan sebuah materi, dalam detik (null = tanpa batas).
  static Future<int?> fetchWaktu(int materiId) async {
    final data = await _db
        .from('materi')
        .select('latihan_waktu_detik')
        .eq('id', materiId)
        .maybeSingle();
    return data?['latihan_waktu_detik'] as int?;
  }

  /// Dosen: mengatur batas waktu latihan. null = tanpa batas waktu.
  static Future<void> simpanWaktu(int materiId, int? detik) async {
    await _db
        .from('materi')
        .update({'latihan_waktu_detik': detik}).eq('id', materiId);
  }

  /// Batas tanggal latihan sebuah materi (null = tanpa batas tanggal).
  static Future<DateTime?> fetchTutup(int materiId) async {
    final data = await _db
        .from('materi')
        .select('latihan_tutup_pada')
        .eq('id', materiId)
        .maybeSingle();
    final teks = data?['latihan_tutup_pada'] as String?;
    return teks == null ? null : DateTime.parse(teks).toLocal();
  }

  /// Dosen: mengatur batas tanggal latihan. null = tanpa batas tanggal.
  static Future<void> simpanTutup(int materiId, DateTime? tutup) async {
    await _db.from('materi').update({
      'latihan_tutup_pada': tutup?.toUtc().toIso8601String(),
    }).eq('id', materiId);
  }

  /// Dosen: semua hasil latihan pada satu materi.
  static Future<List<LatihanHasil>> fetchSemua(int materiId) async {
    final data = await _db
        .from('latihan_hasil')
        .select()
        .eq('materi_id', materiId)
        .order('mulai_pada');
    return data.map<LatihanHasil>((m) => LatihanHasil.fromMap(m)).toList();
  }

  /// Dosen: nama mahasiswa menurut id. Jika tidak bisa dibaca, hasilnya kosong.
  static Future<Map<String, String>> fetchNama(List<String> ids) async {
    if (ids.isEmpty) return {};
    try {
      final data =
          await _db.from('profiles').select('id, nama').inFilter('id', ids);
      return {
        for (final p in data)
          p['id'] as String: ((p['nama'] as String?) ?? '').trim(),
      };
    } catch (_) {
      return {};
    }
  }

  /// Dosen: mereset (menghapus) hasil latihan seorang mahasiswa.
  static Future<void> reset(int id) async {
    await _db.from('latihan_hasil').delete().eq('id', id);
  }
}
