class Materi {
  final int id;
  final String judul;
  final String ringkasan;
  final String isi;
  final String? gambarUrl; // alamat gambar di Supabase Storage (boleh kosong)
  final String? videoUrl; // tautan YouTube (boleh kosong)
  final String? gdriveUrl; // tautan Google Drive (boleh kosong)

  const Materi({
    required this.id,
    required this.judul,
    required this.ringkasan,
    required this.isi,
    this.gambarUrl,
    this.videoUrl,
    this.gdriveUrl,
  });

  factory Materi.fromMap(Map<String, dynamic> map) {
    final video = (map['video_url'] as String?)?.trim();
    final gdrive = (map['gdrive_url'] as String?)?.trim();
    return Materi(
      id: map['id'] as int,
      judul: map['judul'] as String,
      ringkasan: (map['ringkasan'] ?? '') as String,
      isi: (map['isi'] ?? '') as String,
      gambarUrl: map['gambar_url'] as String?,
      videoUrl: (video == null || video.isEmpty) ? null : video,
      gdriveUrl: (gdrive == null || gdrive.isEmpty) ? null : gdrive,
    );
  }
}