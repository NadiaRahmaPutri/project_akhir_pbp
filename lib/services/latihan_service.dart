import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/latihan.dart';

/// Soal latihan di bawah materi, plus penyimpanan tautan video materi.
/// Tulis hanya berhasil untuk dosen pemilik kelas (dibatasi RLS).
class LatihanService {
  static SupabaseClient get _db => Supabase.instance.client;

  static Future<List<Latihan>> fetch(int materiId) async {
    final data = await _db
        .from('latihan')
        .select()
        .eq('materi_id', materiId)
        .order('id');
    return data.map<Latihan>((m) => Latihan.fromMap(m)).toList();
  }

  static Future<void> tambah(
    int materiId,
    String pertanyaan,
    List<String> pilihan,
    int jawabanBenar,
    String? pembahasan,
  ) async {
    // Latihan ikut kelas milik materinya.
    final materi =
        await _db.from('materi').select('kelas_id').eq('id', materiId).single();
    await _db.from('latihan').insert({
      'materi_id': materiId,
      'kelas_id': materi['kelas_id'],
      'pertanyaan': pertanyaan,
      'pilihan': pilihan,
      'jawaban_benar': jawabanBenar,
      'pembahasan': pembahasan,
    });
  }

  static Future<void> ubah(
    int id,
    String pertanyaan,
    List<String> pilihan,
    int jawabanBenar,
    String? pembahasan,
  ) async {
    await _db.from('latihan').update({
      'pertanyaan': pertanyaan,
      'pilihan': pilihan,
      'jawaban_benar': jawabanBenar,
      'pembahasan': pembahasan,
    }).eq('id', id);
  }

  static Future<void> hapus(int id) async {
    await _db.from('latihan').delete().eq('id', id);
  }

  /// Menyimpan (atau menghapus, jika url null) tautan video sebuah materi.
  static Future<void> simpanVideo(int materiId, String? url) async {
    await _db.from('materi').update({'video_url': url}).eq('id', materiId);
  }

  /// Untuk materi yang baru ditambahkan: cari materi terbaru dengan judul itu.
  static Future<void> simpanVideoTerbaru(String judul, String url) async {
    final baris = await _db
        .from('materi')
        .select('id')
        .eq('judul', judul)
        .order('id', ascending: false)
        .limit(1)
        .maybeSingle();
    if (baris == null) return;
    await simpanVideo(baris['id'] as int, url);
  }
}