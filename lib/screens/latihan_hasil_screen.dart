import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/materi.dart';
import '../services/latihan_hasil_service.dart';
import '../utils/nilai.dart';
import '../widgets/error_view.dart';

class _Data {
  final List<LatihanHasil> hasil;
  final Map<String, String> nama;

  const _Data(this.hasil, this.nama);
}

/// Dosen: melihat siapa saja yang sudah mengerjakan latihan, dan mereset.
class LatihanHasilScreen extends StatefulWidget {
  final Materi materi;

  const LatihanHasilScreen({super.key, required this.materi});

  @override
  State<LatihanHasilScreen> createState() => _LatihanHasilScreenState();
}

class _LatihanHasilScreenState extends State<LatihanHasilScreen> {
  late Future<_Data> _future = _muatData();

  Future<_Data> _muatData() async {
    final daftar = await LatihanHasilService.fetchSemua(widget.materi.id);
    final nama = await LatihanHasilService.fetchNama(
      daftar.map((h) => h.userId).toList(),
    );
    return _Data(daftar, nama);
  }

  void _muat() {
    setState(() {
      _future = _muatData();
    });
  }

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  String _format(DateTime w) {
    final menit = w.minute.toString().padLeft(2, '0');
    return '${w.day}/${w.month}/${w.year} ${w.hour}:$menit';
  }

  Future<void> _reset(LatihanHasil h, String nama) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset hasil latihan?'),
        content: Text(
          'Hasil latihan $nama akan dihapus dan ia bisa mengerjakan '
          'latihan ini sekali lagi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    try {
      await LatihanHasilService.reset(h.id);
      _pesan('Hasil latihan direset.');
      _muat();
    } catch (e) {
      _pesan('Gagal mereset: ${e is PostgrestException ? e.message : e}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Hasil latihan: ${widget.materi.judul}')),
      body: FutureBuilder<_Data>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || snapshot.data == null) {
            return ErrorView(onRetry: _muat);
          }
          final data = snapshot.data!;
          if (data.hasil.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada mahasiswa yang mengerjakan latihan ini.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: data.hasil.length,
            itemBuilder: (context, i) {
              final h = data.hasil[i];
              final namaAsli = data.nama[h.userId] ?? '';
              final nama = namaAsli.isEmpty
                  ? 'Mahasiswa ${h.userId.substring(0, 6)}'
                  : namaAsli;
              final subjudul = h.selesaiDikerjakan
                  ? 'Nilai ${nilaiSeratus(h.benar ?? 0, h.total)} dari 100 '
                      '(${h.benar ?? 0} dari ${h.total} benar) • ${_format(h.selesai!)}'
                  : 'Belum selesai (dimulai ${_format(h.mulai)})';
              return Card(
                child: ListTile(
                  title: Text(nama),
                  subtitle: Text(subjudul),
                  trailing: IconButton(
                    tooltip: 'Reset',
                    icon: const Icon(Icons.restart_alt),
                    onPressed: () => _reset(h, nama),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
