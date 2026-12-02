import 'package:flutter_test/flutter_test.dart';
import 'package:project_akhir_pbp/services/latihan_hasil_service.dart';

void main() {
  test('hasil latihan yang sudah selesai terbaca', () {
    final h = LatihanHasil.fromMap({
      'id': 1,
      'materi_id': 2,
      'user_id': 'abc123',
      'benar': 3,
      'total': 4,
      'mulai_pada': '2026-11-28T10:00:00+00:00',
      'selesai_pada': '2026-11-28T10:05:00+00:00',
    });
    expect(h.selesaiDikerjakan, isTrue);
    expect(h.benar, 3);
    expect(h.total, 4);
  });

  test('latihan yang baru dimulai belum dianggap selesai', () {
    final h = LatihanHasil.fromMap({
      'id': 2,
      'materi_id': 2,
      'user_id': 'abc123',
      'benar': null,
      'total': 4,
      'mulai_pada': '2026-11-28T10:00:00+00:00',
      'selesai_pada': null,
    });
    expect(h.selesaiDikerjakan, isFalse);
    expect(h.benar, isNull);
  });
}
