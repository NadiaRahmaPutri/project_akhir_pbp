import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Memilih gambar dari galeri dan mengunggahnya ke Supabase Storage.
class GambarService {
  static const String _bucket = 'materi-gambar';

  /// Ukuran maksimal gambar (2 MB), sama dengan batas di bucket.
  static const int batasUkuran = 2 * 1024 * 1024;

  static SupabaseClient get _db => Supabase.instance.client;

  /// Membuka galeri. Hasilnya null jika pengguna membatalkan.
  ///
  /// Di web, pemilih gambar mengodekan ulang gambar bila diberi batas
  /// lebar/kualitas, dan hasilnya (terutama PNG) bisa lebih besar dari
  /// aslinya. Karena itu di web gambar dipakai apa adanya; di HP gambar
  /// dikecilkan dulu.
  static Future<XFile?> pilihGambar() {
    final picker = ImagePicker();
    if (kIsWeb) {
      return picker.pickImage(source: ImageSource.gallery);
    }
    return picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
  }

  /// Contoh: 1,6 MB
  static String formatUkuran(int bytes) {
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1).replaceAll('.', ',')} MB';
  }

  static String _tipe(String ekstensi) {
    switch (ekstensi) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  /// Mengunggah gambar dan mengembalikan alamat publiknya.
  /// Hanya berhasil untuk akun guru (dibatasi policy di database).
  static Future<String> unggah(XFile file) async {
    final bytes = await file.readAsBytes();
    final nama = file.name.toLowerCase();
    final ekstensi = nama.contains('.') ? nama.split('.').last : 'jpg';
    final path = 'materi/${DateTime.now().millisecondsSinceEpoch}.$ekstensi';

    await _db.storage.from(_bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: _tipe(ekstensi)),
        );
    return _db.storage.from(_bucket).getPublicUrl(path);
  }
}
