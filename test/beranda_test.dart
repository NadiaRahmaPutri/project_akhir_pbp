import 'package:flutter_test/flutter_test.dart';
import 'package:project_akhir_pbp/services/beranda_service.dart';
import 'package:project_akhir_pbp/services/notifikasi_service.dart';

Map<String, dynamic> _kelasMhs({
  int kuis = 3,
  int kuisSelesai = 0,
  int latihan = 1,
  int latihanSelesai = 0,
  int aktif = 0,
}) =>
    {
      'kelas_id': 1,
      'nama': 'Analisis',
      'jumlah_materi': 8,
      'jumlah_kuis': kuis,
      'kuis_selesai': kuisSelesai,
      'jumlah_latihan': latihan,
      'latihan_selesai': latihanSelesai,
      'kuis_aktif': aktif,
    };

Map<String, dynamic> _kelasDosen({
  int mahasiswa = 10,
  int dibuka = 2,
  int selesai = 0,
}) =>
    {
      'kelas_id': 1,
      'nama': 'Informatika A',
      'jumlah_materi': 12,
      'jumlah_kuis': 4,
      'jumlah_mahasiswa': mahasiswa,
      'kuis_selesai': selesai,
      'kuis_dibuka': dibuka,
    };

TugasAktif _tugas(
  String judul, {
  bool selesai = false,
  String? tutup,
}) =>
    TugasAktif.fromMap({
      'jenis': 'kuis',
      'kelas_id': 1,
      'kelas_nama': 'Analisis',
      'ref_id': 1,
      'judul': judul,
      'buka_pada': '2026-12-01T00:00:00+00:00',
      'tutup_pada': tutup,
      'dimulai': selesai,
      'selesai': selesai,
      'nilai': selesai ? 80 : null,
    });

void main() {
  group('Progres belajar mahasiswa', () {
    test('belum mengerjakan apa pun berarti 0', () {
      expect(RingkasanKelasMhs.fromMap(_kelasMhs()).progres, 0);
    });

    test('dihitung dari kuis dan latihan yang selesai', () {
      // 4 tugas (3 kuis + 1 latihan), 2 selesai (1 kuis + 1 latihan)
      final r = RingkasanKelasMhs.fromMap(
        _kelasMhs(kuisSelesai: 1, latihanSelesai: 1),
      );
      expect(r.total, 4);
      expect(r.selesai, 2);
      expect(r.progres, 0.5);
    });

    test('kelas tanpa kuis dan latihan tidak menghasilkan pembagian nol', () {
      final r = RingkasanKelasMhs.fromMap(_kelasMhs(kuis: 0, latihan: 0));
      expect(r.progres, 0);
    });

    test('jumlah selesai tidak melebihi jumlah yang ada', () {
      final r = RingkasanKelasMhs.fromMap(
        _kelasMhs(kuis: 2, kuisSelesai: 5, latihan: 0),
      );
      expect(r.progres, 1);
    });

    test('kuis aktif terbaca untuk penanda titik', () {
      expect(RingkasanKelasMhs.fromMap(_kelasMhs(aktif: 2)).kuisAktif, 2);
    });
  });

  group('Partisipasi kuis (dosen)', () {
    test('dihitung dari mahasiswa x kuis yang sudah dibuka', () {
      // target = 10 mahasiswa x 2 kuis = 20; selesai 10 -> 50%
      final r = RingkasanKelasDosen.fromMap(_kelasDosen(selesai: 10));
      expect(r.target, 20);
      expect(r.partisipasi, 0.5);
    });

    test('belum ada kuis yang dibuka berarti 0', () {
      expect(RingkasanKelasDosen.fromMap(_kelasDosen(dibuka: 0)).partisipasi, 0);
    });

    test('tidak melebihi 100 persen', () {
      final r = RingkasanKelasDosen.fromMap(_kelasDosen(selesai: 99));
      expect(r.partisipasi, 1);
    });
  });

  group('Urutan tugas aktif', () {
    test('yang belum selesai lebih dulu, lalu tenggat terdekat', () {
      final urut = BerandaService.urutkan([
        _tugas('Selesai', selesai: true, tutup: '2026-12-02T00:00:00+00:00'),
        _tugas('Lama', tutup: '2026-12-20T00:00:00+00:00'),
        _tugas('Dekat', tutup: '2026-12-05T00:00:00+00:00'),
        _tugas('Tanpa tenggat'),
      ]);
      expect(urut.map((t) => t.judul).toList(),
          ['Dekat', 'Lama', 'Tanpa tenggat', 'Selesai']);
    });

    test('daftar asli tidak diubah', () {
      final asli = [
        _tugas('B', tutup: '2026-12-20T00:00:00+00:00'),
        _tugas('A', tutup: '2026-12-05T00:00:00+00:00'),
      ];
      BerandaService.urutkan(asli);
      expect(asli.first.judul, 'B');
    });
  });

  group('Tugas yang sudah selesai', () {
    test('tidak ditampilkan di beranda', () {
      final tampil = BerandaService.tampilkan([
        _tugas('Sudah selesai', selesai: true, tutup: '2026-12-02T00:00:00+00:00'),
        _tugas('Belum', tutup: '2026-12-05T00:00:00+00:00'),
      ]);
      expect(tampil.map((t) => t.judul).toList(), ['Belum']);
    });

    test('daftar kosong bila semua sudah selesai', () {
      final tampil = BerandaService.tampilkan([
        _tugas('A', selesai: true),
        _tugas('B', selesai: true),
      ]);
      expect(tampil, isEmpty);
    });
  });

  group('Notifikasi', () {
    test('dibaca dari data database', () {
      final n = Notifikasi.fromMap({
        'id': 7,
        'kelas_id': 1,
        'jenis': 'kuis_baru',
        'judul': 'Kuis baru: Kuis Minggu 1',
        'isi': 'Analisis',
        'dibuat_pada': '2026-12-01T10:00:00+00:00',
        'dibaca': false,
      });
      expect(n.id, 7);
      expect(n.jenis, 'kuis_baru');
      expect(n.dibaca, isFalse);
    });

    test('isi dan kelas boleh kosong', () {
      final n = Notifikasi.fromMap({
        'id': 8,
        'jenis': 'kelas_baru',
        'judul': 'Kamu masuk kelas X',
        'dibuat_pada': '2026-12-01T10:00:00+00:00',
        'dibaca': true,
      });
      expect(n.kelasId, isNull);
      expect(n.isi, isNull);
    });
  });
}
