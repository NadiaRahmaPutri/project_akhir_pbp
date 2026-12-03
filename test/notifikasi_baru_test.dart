import 'package:flutter_test/flutter_test.dart';
import 'package:project_akhir_pbp/services/notifikasi_service.dart';

Notifikasi _n(String jenis, {int? kelasId = 1, int? refId = 7}) =>
    Notifikasi.fromMap({
      'id': 1,
      'kelas_id': kelasId,
      'ref_id': refId,
      'jenis': jenis,
      'judul': 'Judul',
      'isi': null,
      'dibuat_pada': '2026-12-03T00:00:00+00:00',
      'dibaca': false,
    });

void main() {
  group('Notifikasi dosen', () {
    test('ref_id terbaca', () {
      expect(_n('latihan_berakhir').refId, 7);
      expect(_n('latihan_berakhir', refId: null).refId, isNull);
    });

    test('kuis berakhir bisa dibuka', () {
      expect(_n('kuis_berakhir').bisaDibuka, isTrue);
    });

    test('latihan berakhir bisa dibuka', () {
      expect(_n('latihan_berakhir').bisaDibuka, isTrue);
    });

    test('jenis lain tidak bisa dibuka', () {
      expect(_n('kuis_baru').bisaDibuka, isFalse);
      expect(_n('kuis_terlewat').bisaDibuka, isFalse);
    });

    test('tanpa kelas tidak bisa dibuka', () {
      expect(_n('kuis_berakhir', kelasId: null).bisaDibuka, isFalse);
    });
  });
}
