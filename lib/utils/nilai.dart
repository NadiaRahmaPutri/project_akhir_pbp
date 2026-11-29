/// Nilai 0 sampai 100 dari jumlah soal yang benar. Berapa pun jumlah soal,
/// nilai tertingginya 100.
int nilaiSeratus(int benar, int total) {
  if (total <= 0) return 0;
  final n = (benar * 100 / total).round();
  if (n < 0) return 0;
  if (n > 100) return 100;
  return n;
}
