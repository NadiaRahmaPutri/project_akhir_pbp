import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../services/analisis_service.dart';
import '../services/kelas_service.dart';
import '../widgets/error_view.dart';

const Color _merah = Color(0xFFC62828);
const Color _merahMuda = Color(0xFFFDE8E8);

/// Dosen: soal kuis yang paling banyak meleset di satu kelas, sebagai bahan
/// pembahasan di pertemuan. Datanya agregat, tanpa nama mahasiswa.
class AnalisisSoalScreen extends StatefulWidget {
  final Kelas kelas;

  const AnalisisSoalScreen({super.key, required this.kelas});

  @override
  State<AnalisisSoalScreen> createState() => _AnalisisSoalScreenState();
}

class _AnalisisSoalScreenState extends State<AnalisisSoalScreen> {
  late Future<List<AnalisisSoal>> _data = AnalisisService.kelas(widget.kelas.id);
  int? _kuisId; // null = semua kuis

  void _muatUlang() {
    setState(() {
      _data = AnalisisService.kelas(widget.kelas.id);
    });
  }

  static String _huruf(int i) => String.fromCharCode(65 + i);

  static String _persen(int bagian, int total) =>
      total == 0 ? '0%' : '${(bagian * 100 / total).round()}%';

  Widget _pilihanBaris(AnalisisSoal s, int i) {
    final terbaik = s.pilihanTerbaik.contains(i);
    final n = i < s.dipilih.length ? s.dipilih[i] : 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 22,
            child: Text(
              _huruf(i),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: Text(
              s.pilihan[i],
              style: TextStyle(
                fontWeight: terbaik ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text('$n • ${_persen(n, s.jumlah)}'),
          SizedBox(
            width: 24,
            child: terbaik
                ? const Icon(Icons.check_circle, size: 18, color: AppTheme.hijau)
                : null,
          ),
        ],
      ),
    );
  }

  Widget _kartu(AnalisisSoal s) {
    final p = s.persenTerbaik;
    final warna = s.perluDibahas ? _merah : AppTheme.biru;
    final terbanyak = s.pilihanTerbanyak;

    final ringkas = p == null
        ? const Text('Belum ada yang mengerjakan.')
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: p,
                  minHeight: 8,
                  color: warna,
                  backgroundColor: AppTheme.biruMuda,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${_persen(s.terbaik, s.jumlah)} memilih jawaban terbaik '
                '(${s.terbaik} dari ${s.jumlah})',
              ),
              if (terbanyak != null && terbanyak < s.pilihan.length)
                Text(
                  'Paling banyak dipilih: ${_huruf(terbanyak)}. '
                  '${s.pilihan[terbanyak]}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppTheme.teksRedup),
                ),
            ],
          );

    return Card(
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Row(
          children: [
            Expanded(
              child: Text(
                'Soal ${s.nomor} • ${s.kuisJudul}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (s.perluDibahas)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _merahMuda,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Perlu dibahas',
                  style: TextStyle(
                    color: _merah,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(s.pertanyaan, maxLines: 3, overflow: TextOverflow.ellipsis),
            ringkas,
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(),
          for (var i = 0; i < s.pilihan.length; i++) _pilihanBaris(s, i),
          if (s.kosong > 0) ...[
            const SizedBox(height: 4),
            Text(
              'Tidak menjawab: ${s.kosong} (${_persen(s.kosong, s.jumlah)})',
              style: const TextStyle(color: AppTheme.teksRedup),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Analisis soal: ${widget.kelas.nama}')),
      body: FutureBuilder<List<AnalisisSoal>>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorView(onRetry: _muatUlang);
          }
          final semua = snapshot.data ?? [];
          if (semua.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada soal kuis di kelas ini.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final kuis = <int, String>{};
          for (final s in semua) {
            kuis.putIfAbsent(s.kuisId, () => s.kuisJudul);
          }
          final tampil = _kuisId == null
              ? semua
              : semua.where((s) => s.kuisId == _kuisId).toList();
          final adaData = semua.any((s) => s.jumlah > 0);

          return RefreshIndicator(
            onRefresh: () async {
              _muatUlang();
              await _data;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<int?>(
                  initialValue: _kuisId,
                  decoration: const InputDecoration(
                    labelText: 'Kuis',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Semua kuis'),
                    ),
                    for (final e in kuis.entries)
                      DropdownMenuItem<int?>(
                        value: e.key,
                        child: Text(e.value, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setState(() => _kuisId = v),
                ),
                const SizedBox(height: 8),
                Text(
                  adaData
                      ? 'Diurutkan dari soal yang paling banyak meleset. '
                          'Yang dihitung: pengerjaan yang selesai, tidak '
                          'direset, dan tidak dihentikan paksa.'
                      : 'Belum ada data. Jawaban tercatat dari kuis yang '
                          'dikerjakan mahasiswa setelah fitur ini dipasang.',
                  style: const TextStyle(color: AppTheme.teksRedup),
                ),
                const SizedBox(height: 8),
                for (final s in tampil) _kartu(s),
              ],
            ),
          );
        },
      ),
    );
  }
}
