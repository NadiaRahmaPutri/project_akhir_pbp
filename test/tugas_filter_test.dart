import 'package:flutter_test/flutter_test.dart';
import 'package:project_akhir_pbp/services/beranda_service.dart';
import 'package:project_akhir_pbp/utils/tugas_filter.dart';

final _sekarang = DateTime.utc(2026, 12, 10, 12);

TugasAktif _t(
  String judul, {
  String jenis = 'kuis',
  String kelas = 'Analisis',
  int id = 1,
  String? tutup,
  bool selesai = false,
}) =>
    TugasAktif.fromMap({
      'jenis': jenis,
      'kelas_id': 1,
      'kelas_nama': kelas,
      'ref_id': id,
      'judul': judul,
      'buka_pada': '2026-12-01T00:00:00+00:00',
      'tutup_pada': tutup,
      'dimulai': false,
      'selesai': selesai,
      'nilai': null,
    });

List<String> _judul(List<TugasAktif> d) => d.map((t) => t.judul).toList();

void main() {
  final lewatLama = _t('Lewat lama', id: 1, tutup: '2026-12-02T00:00:00+00:00');
  final lewatBaru = _t('Lewat baru', id: 2, tutup: '2026-12-09T00:00:00+00:00');
  final dekat = _t('Dekat', id: 3, tutup: '2026-12-12T00:00:00+00:00');
  final jauh = _t('Jauh', id: 4, tutup: '2026-12-30T00:00:00+00:00');
  final tanpa = _t('Tanpa tenggat', id: 5, jenis: 'latihan');
  final semua = [lewatLama, jauh, tanpa, lewatBaru, dekat];

  group('Tugas terlambat', () {
    test('lewat tenggat dan belum selesai berarti terlambat', () {
      expect(lewatBaru.terlambatPada(_sekarang), isTrue);
      expect(dekat.terlambatPada(_sekarang), isFalse);
    });

    test('tanpa tenggat tidak pernah terlambat', () {
      expect(tanpa.terlambatPada(_sekarang), isFalse);
    });

    test('yang sudah selesai tidak dianggap terlambat', () {
      final t = _t('X', tutup: '2026-12-01T00:00:00+00:00', selesai: true);
      expect(t.terlambatPada(_sekarang), isFalse);
    });
  });

  group('Filter Semua', () {
    test('yang berjalan dulu, lalu yang terlambat', () {
      final h = TugasFilter.saring(semua, sekarang: _sekarang);
      expect(_judul(h),
          ['Dekat', 'Jauh', 'Tanpa tenggat', 'Lewat baru', 'Lewat lama']);
    });

    test('yang sudah selesai tidak tampil', () {
      final selesai = _t('Selesai', tutup: '2026-12-01T00:00:00+00:00', selesai: true);
      final h = TugasFilter.saring([selesai, dekat], sekarang: _sekarang);
      expect(_judul(h), ['Dekat']);
    });
  });

  group('Filter Terlambat', () {
    test('hanya yang terlambat, yang paling baru dulu', () {
      final h = TugasFilter.saring(semua,
          filter: FilterTugas.terlambat, sekarang: _sekarang);
      expect(_judul(h), ['Lewat baru', 'Lewat lama']);
    });

    test('kosong bila tidak ada yang terlambat', () {
      final h = TugasFilter.saring([dekat, jauh],
          filter: FilterTugas.terlambat, sekarang: _sekarang);
      expect(h, isEmpty);
    });

    test('jumlah terlambat dihitung', () {
      expect(TugasFilter.jumlahTerlambat(semua, sekarang: _sekarang), 2);
    });
  });

  group('Filter batas waktu ke depan', () {
    // sekarang = 10 Des 12:00 UTC; Besok = 18 jam lagi, Empat hari = 4 hari,
    // Enam hari = 5,5 hari.
    final besok = _t('Besok', id: 10, tutup: '2026-12-11T06:00:00+00:00');
    final empatHari = _t('Empat hari', id: 11, tutup: '2026-12-14T12:00:00+00:00');
    final enamHari = _t('Enam hari', id: 12, tutup: '2026-12-16T00:00:00+00:00');
    final dua = [besok, empatHari, enamHari, lewatBaru, tanpa];

    test('3 hari hanya yang tenggatnya dalam 3 hari', () {
      final h = TugasFilter.saring(dua,
          filter: FilterTugas.hari3, sekarang: _sekarang);
      expect(_judul(h), ['Besok']);
    });

    test('5 hari ikut yang tenggatnya 4 hari lagi, bukan 5,5 hari', () {
      final h = TugasFilter.saring(dua,
          filter: FilterTugas.hari5, sekarang: _sekarang);
      expect(_judul(h), ['Besok', 'Empat hari']);
    });

    test('7 hari ikut yang lebih jauh, urut tenggat terdekat', () {
      final h = TugasFilter.saring(dua,
          filter: FilterTugas.hari7, sekarang: _sekarang);
      expect(_judul(h), ['Besok', 'Empat hari', 'Enam hari']);
    });

    test('yang terlambat dan tanpa tenggat tidak ikut', () {
      final h = TugasFilter.saring(dua,
          filter: FilterTugas.hari30, sekarang: _sekarang);
      expect(_judul(h).contains('Lewat baru'), isFalse);
      expect(_judul(h).contains('Tanpa tenggat'), isFalse);
    });

    test('tenggat tepat pada batas ikut ditampilkan', () {
      final pas = _t('Pas', id: 13, tutup: '2026-12-13T12:00:00+00:00');
      final h = TugasFilter.saring([pas],
          filter: FilterTugas.hari3, sekarang: _sekarang);
      expect(_judul(h), ['Pas']);
    });

    test('digabung dengan pencarian', () {
      final h = TugasFilter.saring(dua,
          filter: FilterTugas.hari7, kata: 'enam', sekarang: _sekarang);
      expect(_judul(h), ['Enam hari']);
    });

    test('tulisan dan jumlah hari tiap pilihan', () {
      expect(FilterTugas.hari3.hari, 3);
      expect(FilterTugas.hari3.singkat, '3 hari');
      expect(FilterTugas.semua.batasHari, isFalse);
    });
  });

  group('Pencarian', () {
    test('cocok dengan judul tanpa membedakan huruf besar kecil', () {
      final h = TugasFilter.saring(semua, kata: 'DEKAT', sekarang: _sekarang);
      expect(_judul(h), ['Dekat']);
    });

    test('cocok dengan nama kelas', () {
      final lain = _t('Soal', kelas: 'Basis Data', id: 9);
      final h = TugasFilter.saring([lain, dekat],
          kata: 'basis', sekarang: _sekarang);
      expect(_judul(h), ['Soal']);
    });

    test('cocok dengan jenis', () {
      final h =
          TugasFilter.saring(semua, kata: 'latihan', sekarang: _sekarang);
      expect(_judul(h), ['Tanpa tenggat']);
    });

    test('beberapa kata harus cocok semuanya', () {
      final h = TugasFilter.saring(semua,
          kata: 'lewat baru', sekarang: _sekarang);
      expect(_judul(h), ['Lewat baru']);
    });

    test('spasi kosong dianggap tanpa pencarian', () {
      final h = TugasFilter.saring(semua, kata: '   ', sekarang: _sekarang);
      expect(h.length, 5);
    });

    test('pencarian digabung dengan filter terlambat', () {
      final h = TugasFilter.saring(semua,
          filter: FilterTugas.terlambat, kata: 'lama', sekarang: _sekarang);
      expect(_judul(h), ['Lewat lama']);
    });
  });

  group('Menggabung tugas berjalan dan terlambat', () {
    test('tidak ada duplikat dan yang selesai dibuang', () {
      final selesai = _t('Selesai', id: 7, selesai: true);
      final h = BerandaService.gabung(
        [dekat, selesai],
        [dekat, lewatBaru],
      );
      expect(_judul(h), ['Dekat', 'Lewat baru']);
    });
  });
}
