import 'package:flutter_test/flutter_test.dart';
import 'package:project_akhir_pbp/utils/nilai.dart';

void main() {
  test('nilai tertinggi selalu 100 berapa pun jumlah soal', () {
    expect(nilaiSeratus(1, 1), 100);
    expect(nilaiSeratus(10, 10), 100);
    expect(nilaiSeratus(37, 37), 100);
  });

  test('nilai dibulatkan ke bilangan bulat', () {
    expect(nilaiSeratus(7, 10), 70);
    expect(nilaiSeratus(1, 3), 33);
    expect(nilaiSeratus(2, 3), 67);
    expect(nilaiSeratus(0, 5), 0);
  });

  test('tanpa soal menghasilkan 0 dan nilai dibatasi 0 sampai 100', () {
    expect(nilaiSeratus(0, 0), 0);
    expect(nilaiSeratus(5, 4), 100);
    expect(nilaiSeratus(-1, 4), 0);
  });
}
