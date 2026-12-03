import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/latihan.dart';
import '../models/materi.dart';
import '../services/latihan_hasil_service.dart';
import '../services/latihan_service.dart';
import '../utils/format_waktu.dart';
import '../widgets/error_view.dart';
import 'latihan_hasil_screen.dart';

/// Dosen: soal latihan untuk satu materi, batas waktu, dan hasil mahasiswa.
class LatihanKelolaScreen extends StatefulWidget {
  final Materi materi;

  const LatihanKelolaScreen({super.key, required this.materi});

  @override
  State<LatihanKelolaScreen> createState() => _LatihanKelolaScreenState();
}

class _LatihanKelolaScreenState extends State<LatihanKelolaScreen> {
  late Future<List<Latihan>> _future =
      LatihanService.fetch(widget.materi.id);
  final _waktuC = TextEditingController();
  bool _menyimpanWaktu = false;
  DateTime? _tutup;
  bool _menyimpanTutup = false;

  @override
  void initState() {
    super.initState();
    _muatWaktu();
    _muatTutup();
  }

  @override
  void dispose() {
    _waktuC.dispose();
    super.dispose();
  }

  void _muat() {
    setState(() {
      _future = LatihanService.fetch(widget.materi.id);
    });
  }

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _muatWaktu() async {
    try {
      final detik = await LatihanHasilService.fetchWaktu(widget.materi.id);
      if (!mounted) return;
      _waktuC.text = detik == null ? '' : '${detik ~/ 60}';
    } catch (_) {
      // Dibiarkan kosong; dosen tetap bisa mengisi dan menyimpan.
    }
  }

  Future<void> _muatTutup() async {
    try {
      final w = await LatihanHasilService.fetchTutup(widget.materi.id);
      if (!mounted) return;
      setState(() {
        _tutup = w;
      });
    } catch (_) {
      // Dibiarkan kosong; dosen tetap bisa mengatur tanggalnya.
    }
  }

  Future<void> _pilihTutup() async {
    final awal = _tutup ?? DateTime.now().add(const Duration(days: 7));
    final tgl = await showDatePicker(
      context: context,
      initialDate: awal,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (tgl == null || !mounted) return;
    final jam = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(awal),
    );
    if (jam == null) return;
    await _simpanTutup(
      DateTime(tgl.year, tgl.month, tgl.day, jam.hour, jam.minute),
    );
  }

  Future<void> _simpanTutup(DateTime? w) async {
    setState(() {
      _menyimpanTutup = true;
    });
    try {
      await LatihanHasilService.simpanTutup(widget.materi.id, w);
      if (!mounted) return;
      setState(() {
        _tutup = w;
      });
      _pesan(w == null
          ? 'Latihan tanpa batas tanggal.'
          : 'Batas tanggal latihan disimpan.');
    } catch (e) {
      _pesan('Gagal menyimpan: ${e is PostgrestException ? e.message : e}');
    } finally {
      if (mounted) {
        setState(() {
          _menyimpanTutup = false;
        });
      }
    }
  }

  Future<void> _simpanWaktu() async {
    final teks = _waktuC.text.trim();
    int? detik;
    if (teks.isNotEmpty) {
      final menit = int.tryParse(teks);
      if (menit == null || menit < 1 || menit > 120) {
        _pesan('Isi menit dengan angka 1 sampai 120, atau kosongkan.');
        return;
      }
      detik = menit * 60;
    }

    setState(() {
      _menyimpanWaktu = true;
    });
    try {
      await LatihanHasilService.simpanWaktu(widget.materi.id, detik);
      _pesan(detik == null
          ? 'Latihan tanpa batas waktu.'
          : 'Batas waktu latihan disimpan.');
    } catch (e) {
      _pesan('Gagal menyimpan: ${e is PostgrestException ? e.message : e}');
    } finally {
      if (mounted) {
        setState(() {
          _menyimpanWaktu = false;
        });
      }
    }
  }

  Future<void> _buka([Latihan? latihan]) async {
    final berubah = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            LatihanFormScreen(materi: widget.materi, latihan: latihan),
      ),
    );
    if (berubah == true && mounted) _muat();
  }

  Future<void> _hapus(Latihan l) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus soal latihan?'),
        content: Text('"${l.pertanyaan}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    try {
      await LatihanService.hapus(l.id);
      _pesan('Soal latihan dihapus.');
      _muat();
    } catch (e) {
      _pesan('Gagal menghapus: ${e is PostgrestException ? e.message : e}');
    }
  }

  Widget _kartuWaktu() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Batas waktu latihan',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              const Text(
                'Berlaku untuk seluruh soal latihan pada materi ini. '
                'Opsional.',
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _waktuC,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Menit',
                        helperText: 'Kosongkan jika tanpa batas waktu',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _menyimpanWaktu ? null : _simpanWaktu,
                    child: const Text('Simpan'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kartuTutup() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Batas tanggal latihan',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              const Text(
                'Opsional. Setelah lewat, kamu mendapat notifikasi, dan '
                'latihan yang belum dikerjakan ditandai Terlambat di beranda '
                'mahasiswa. Latihan tetap bisa dikerjakan.',
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _tutup == null
                          ? 'Tanpa batas tanggal'
                          : 'Tutup ${tglJam(_tutup!)}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (_tutup != null)
                    TextButton(
                      onPressed:
                          _menyimpanTutup ? null : () => _simpanTutup(null),
                      child: const Text('Hapus'),
                    ),
                  FilledButton.tonal(
                    onPressed: _menyimpanTutup ? null : _pilihTutup,
                    child: const Text('Atur'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Latihan: ${widget.materi.judul}'),
        actions: [
          IconButton(
            tooltip: 'Hasil latihan mahasiswa',
            icon: const Icon(Icons.leaderboard_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => LatihanHasilScreen(materi: widget.materi),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah soal latihan',
        onPressed: () => _buka(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          _kartuWaktu(),
          _kartuTutup(),
          Expanded(
            child: FutureBuilder<List<Latihan>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return ErrorView(onRetry: _muat);
                }
                final daftar = snapshot.data ?? [];
                if (daftar.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Belum ada soal latihan. Tekan + untuk menambah.\n'
                        'Latihan tidak dinilai dan hanya bisa dikerjakan '
                        'mahasiswa sekali.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  itemCount: daftar.length,
                  itemBuilder: (context, i) {
                    final l = daftar[i];
                    final benar = (l.jawabanBenar >= 0 &&
                            l.jawabanBenar < l.pilihan.length)
                        ? l.pilihan[l.jawabanBenar]
                        : '-';
                    return Card(
                      child: ListTile(
                        title: Text(
                          l.pertanyaan,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          'Jawaban benar: $benar',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => _buka(l),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Ubah',
                              icon: const Icon(Icons.edit),
                              onPressed: () => _buka(l),
                            ),
                            IconButton(
                              tooltip: 'Hapus',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _hapus(l),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Form tambah atau ubah satu soal latihan (empat pilihan, satu benar).
class LatihanFormScreen extends StatefulWidget {
  final Materi materi;
  final Latihan? latihan;

  const LatihanFormScreen({super.key, required this.materi, this.latihan});

  @override
  State<LatihanFormScreen> createState() => _LatihanFormScreenState();
}

class _LatihanFormScreenState extends State<LatihanFormScreen> {
  static const _huruf = ['A', 'B', 'C', 'D'];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _pertanyaanC =
      TextEditingController(text: widget.latihan?.pertanyaan ?? '');
  late final List<TextEditingController> _pilihanC = List.generate(4, (i) {
    final l = widget.latihan;
    final teks = (l != null && i < l.pilihan.length) ? l.pilihan[i] : '';
    return TextEditingController(text: teks);
  });
  late final TextEditingController _pembahasanC =
      TextEditingController(text: widget.latihan?.pembahasan ?? '');
  late int _benar = _awalBenar();
  bool _menyimpan = false;

  bool get _edit => widget.latihan != null;

  int _awalBenar() {
    final b = widget.latihan?.jawabanBenar ?? 0;
    return (b >= 0 && b <= 3) ? b : 0;
  }

  @override
  void dispose() {
    _pertanyaanC.dispose();
    for (final c in _pilihanC) {
      c.dispose();
    }
    _pembahasanC.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _menyimpan = true;
    });

    final pertanyaan = _pertanyaanC.text.trim();
    final pilihan = _pilihanC.map((c) => c.text.trim()).toList();
    final bahas = _pembahasanC.text.trim();
    final pembahasan = bahas.isEmpty ? null : bahas;

    try {
      if (_edit) {
        await LatihanService.ubah(
          widget.latihan!.id,
          pertanyaan,
          pilihan,
          _benar,
          pembahasan,
        );
      } else {
        await LatihanService.tambah(
          widget.materi.id,
          pertanyaan,
          pilihan,
          _benar,
          pembahasan,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Gagal menyimpan: ${e is PostgrestException ? e.message : e}'),
        ),
      );
      setState(() {
        _menyimpan = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_edit ? 'Ubah soal latihan' : 'Tambah soal latihan'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _pertanyaanC,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Pertanyaan',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Pertanyaan wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < 4; i++) ...[
              TextFormField(
                controller: _pilihanC[i],
                decoration: InputDecoration(
                  labelText: 'Pilihan ${_huruf[i]}',
                  border: const OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Pilihan ${_huruf[i]} wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
            ],
            const Text('Jawaban yang benar'),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('A')),
                ButtonSegment(value: 1, label: Text('B')),
                ButtonSegment(value: 2, label: Text('C')),
                ButtonSegment(value: 3, label: Text('D')),
              ],
              selected: {_benar},
              onSelectionChanged: (s) {
                setState(() {
                  _benar = s.first;
                });
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _pembahasanC,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Pembahasan (opsional)',
                helperText: 'Tampil setelah mahasiswa menjawab',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _menyimpan ? null : _simpan,
              child: _menyimpan
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
