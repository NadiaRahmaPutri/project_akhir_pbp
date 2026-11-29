import 'package:flutter_test/flutter_test.dart';
import 'package:project_akhir_pbp/utils/bobot.dart';

void main() {
  group('bobotOtomatis', () {
    test('pilihan terbaik bernilai penuh, lainnya persen tetap', () {
      expect(
        bobotOtomatis(jumlahPilihan: 4, terbaik: 2),
        [20, 20, 100, 20],
      );
    });

    test('persen pilihan lain bisa diatur dan tidak pernah nol', () {
      final b = bobotOtomatis(jumlahPilihan: 4, terbaik: 0, persenLain: 50);
      expect(b, [100, 50, 50, 50]);
      expect(b.every((x) => x > 0), isTrue);
    });
  });

  group('persenLainOtomatis', () {
    test('mengenali pola otomatis', () {
      expect(persenLainOtomatis([100, 20, 20, 20]), 20);
      expect(persenLainOtomatis([20, 20, 100, 20]), 20);
      expect(persenLainOtomatis([100, 50, 50, 50]), 50);
    });

    test('bobot manual dengan nilai berbeda-beda bukan pola otomatis', () {
      expect(persenLainOtomatis([4, 3, 2, 1]), isNull);
      expect(persenLainOtomatis([100, 20, 20, 25]), isNull);
    });

    test('semua pilihan sama tidak punya pilihan terbaik', () {
      expect(persenLainOtomatis([5, 5, 5, 5]), isNull);
    });

    test('soal lama (pilihan lain bernilai 0) memakai persen bawaan', () {
      expect(persenLainOtomatis([0, 0, 1, 0]), persenBawaan);
    });

    test('daftar terlalu pendek atau kosong tidak dikenali', () {
      expect(persenLainOtomatis([]), isNull);
      expect(persenLainOtomatis([100]), isNull);
    });
  });
}
