/// Nilai penuh untuk pilihan terbaik pada pembobotan otomatis.
const int bobotPenuh = 100;

/// Nilai bawaan pilihan lain (persen dari nilai pilihan terbaik).
const int persenBawaan = 20;

/// Bobot otomatis: pilihan terbaik bernilai [bobotPenuh], semua pilihan lain
/// mendapat [persenLain] persen darinya. Tidak ada pilihan yang bernilai 0.
List<int> bobotOtomatis({
  required int jumlahPilihan,
  required int terbaik,
  int persenLain = persenBawaan,
}) {
  return List<int>.generate(
    jumlahPilihan,
    (i) => i == terbaik ? bobotPenuh : persenLain,
  );
}

/// Mengenali bobot yang memakai pola otomatis (satu pilihan terbaik, semua
/// pilihan lain sama dan lebih kecil). Mengembalikan persen pilihan lain, atau
/// null bila bobotnya disusun manual oleh dosen.
///
/// Soal lama (pilihan lain berbobot 0) dikenali sebagai pola otomatis dengan
/// [persenBawaan], supaya langsung bisa dipakai tanpa nilai nol.
int? persenLainOtomatis(List<int> bobot) {
  if (bobot.length < 2) return null;

  var terbaik = 0;
  for (var i = 1; i < bobot.length; i++) {
    if (bobot[i] > bobot[terbaik]) terbaik = i;
  }
  final maks = bobot[terbaik];
  if (maks <= 0) return null;

  final lain = <int>[
    for (var i = 0; i < bobot.length; i++)
      if (i != terbaik) bobot[i],
  ];
  if (lain.any((b) => b != lain.first)) return null;
  if (lain.first >= maks) return null;
  if (lain.first <= 0) return persenBawaan;

  final persen = (lain.first * 100 / maks).round();
  if (persen < 1) return 1;
  if (persen > 99) return 99;
  return persen;
}
