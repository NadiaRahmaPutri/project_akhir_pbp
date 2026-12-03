import 'package:flutter_test/flutter_test.dart';
import 'package:project_akhir_pbp/services/analisis_service.dart';

AnalisisSoal _s({
  int kuis = 1,
  int nomor = 1,
  int jumlah = 10,
  int terbaik = 5,
  int kosong = 0,
  List<int> dipilih = const [5, 3, 2],
  List<int> bobot = const [1, 0, 0],
}) =>
    AnalisisSoal.fromMap({
      'kuis_id': kuis,
      'kuis_judul': 'Kuis $kuis',
      'soal_id': kuis * 100 + nomor,
      'nomor': nomor,
      'pertanyaan': 'Soal $nomor?',
      'pilihan': ['A', 'B', 'C'],
      'bobot': bobot,
      'jumlah': jumlah,
      'terbaik': terbaik,
      'kosong': kosong,
      'dipilih': dipilih,
    });

List<int> _nomor(List<AnalisisSoal> d) => d.map((s) => s.nomor).toList();

void main() {
  group('Persentase jawaban terbaik', () {
    test('dihitung dari pengerjaan yang dianalisis', () {
      expect(_s(jumlah: 10, terbaik: 3).persenTerbaik, 0.3);
    });

    test('belum ada pengerjaan berarti null', () {
      expect(_s(jumlah: 0, terbaik: 0, dipilih: [0, 0, 0]).persenTerbaik, isNull);
    });

    test('perlu dibahas bila kurang dari separuh memilih yang terbaik', () {
      expect(_s(jumlah: 10, terbaik: 4).perluDibahas, isTrue);
      expect(_s(jumlah: 10, terbaik: 5).perluDibahas, isFalse);
    });

    test('tanpa data tidak dianggap perlu dibahas', () {
      expect(_s(jumlah: 0, terbaik: 0).perluDibahas, isFalse);
    });
  });

  group('Pilihan', () {
    test('pilihan terbanyak', () {
      expect(_s(dipilih: [1, 6, 3]).pilihanTerbanyak, 1);
    });

    test('belum ada yang memilih berarti null', () {
      expect(_s(dipilih: [0, 0, 0]).pilihanTerbanyak, isNull);
    });

    test('jawaban terbaik dari bobot tertinggi', () {
      expect(_s(bobot: [0, 2, 1]).pilihanTerbaik, [1]);
    });

    test('bobot sama tertinggi semuanya terbaik', () {
      expect(_s(bobot: [2, 2, 0]).pilihanTerbaik, [0, 1]);
    });
  });

  group('Membaca data dari database', () {
    test('kolom kosong tidak membuat error', () {
      final s = AnalisisSoal.fromMap({
        'kuis_id': 1,
        'soal_id': 2,
        'pilihan': null,
        'bobot': null,
        'dipilih': null,
      });
      expect(s.pilihan, isEmpty);
      expect(s.bobot, isEmpty);
      expect(s.jumlah, 0);
      expect(s.pilihanTerbaik, isEmpty);
    });
  });

  group('Urutan', () {
    test('yang paling banyak meleset dulu, tanpa data paling akhir', () {
      final urut = AnalisisService.urutkan([
        _s(nomor: 1, jumlah: 10, terbaik: 9),
        _s(nomor: 2, jumlah: 0, terbaik: 0, dipilih: [0, 0, 0]),
        _s(nomor: 3, jumlah: 10, terbaik: 2),
        _s(nomor: 4, jumlah: 10, terbaik: 5),
      ]);
      expect(_nomor(urut), [3, 4, 1, 2]);
    });

    test('persentase sama: pengerja lebih banyak dulu', () {
      final urut = AnalisisService.urutkan([
        _s(nomor: 1, jumlah: 4, terbaik: 2),
        _s(nomor: 2, jumlah: 10, terbaik: 5),
      ]);
      expect(_nomor(urut), [2, 1]);
    });

    test('daftar asli tidak diubah', () {
      final asli = [
        _s(nomor: 1, jumlah: 10, terbaik: 9),
        _s(nomor: 2, jumlah: 10, terbaik: 1),
      ];
      AnalisisService.urutkan(asli);
      expect(_nomor(asli), [1, 2]);
    });
  });
}
