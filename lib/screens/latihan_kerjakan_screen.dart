import 'dart:async';
import 'package:flutter/material.dart';
import '../models/latihan.dart';
import '../models/materi.dart';
import '../services/latihan_hasil_service.dart';
import '../utils/nilai.dart';

/// Mahasiswa mengerjakan latihan satu materi. Hanya bisa sekali,
/// dan memakai batas waktu jika dosen mengaturnya.
class LatihanKerjakanScreen extends StatefulWidget {
  final Materi materi;
  final List<Latihan> soal;
  final int? waktuDetik; // null = tanpa batas waktu

  const LatihanKerjakanScreen({
    super.key,
    required this.materi,
    required this.soal,
    this.waktuDetik,
  });

  @override
  State<LatihanKerjakanScreen> createState() => _LatihanKerjakanScreenState();
}

class _LatihanKerjakanScreenState extends State<LatihanKerjakanScreen> {
  int _indeks = 0;
  bool _menyimpan = false;
  bool _selesai = false;
  int _benar = 0;
  int _sisaDetik = 0;
  Timer? _timer;
  late final List<int?> _jawaban =
      List<int?>.filled(widget.soal.length, null);

  bool get _soalTerakhir => _indeks == widget.soal.length - 1;

  @override
  void initState() {
    super.initState();
    final batas = widget.waktuDetik;
    if (batas != null) {
      _sisaDetik = batas;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _menyimpan || _selesai) return;
        if (_sisaDetik <= 1) {
          _timer?.cancel();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Waktu habis. Latihan diselesaikan.')),
          );
          _selesaikan();
        } else {
          setState(() {
            _sisaDetik--;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _waktuTeks {
    final menit = (_sisaDetik ~/ 60).toString().padLeft(2, '0');
    final detik = (_sisaDetik % 60).toString().padLeft(2, '0');
    return '$menit:$detik';
  }

  Future<bool> _konfirmasiAkhiri() async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Akhiri latihan?'),
        content: const Text(
          'Soal yang belum dijawab dihitung salah, dan latihan '
          'tidak bisa diulang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Lanjutkan'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Akhiri'),
          ),
        ],
      ),
    );
    return hasil == true;
  }

  void _lanjut() {
    if (_soalTerakhir) {
      _selesaikan();
    } else {
      setState(() {
        _indeks++;
      });
    }
  }

  Future<void> _selesaikan() async {
    if (_selesai || _menyimpan) return;
    _timer?.cancel();
    setState(() {
      _menyimpan = true;
    });

    var benar = 0;
    for (var i = 0; i < widget.soal.length; i++) {
      if (_jawaban[i] == widget.soal[i].jawabanBenar) benar++;
    }

    try {
      await LatihanHasilService.selesai(widget.materi.id, benar);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hasil belum tersimpan. Periksa koneksi internet.'),
          ),
        );
      }
    }

    if (!mounted) return;
    setState(() {
      _benar = benar;
      _menyimpan = false;
      _selesai = true;
    });
  }

  Widget _tampilanHasil() {
    final tema = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.emoji_events_outlined,
                size: 56, color: tema.colorScheme.primary),
            const SizedBox(height: 12),
            Text('Latihan selesai', style: tema.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Nilai ${nilaiSeratus(_benar, widget.soal.length)} dari 100',
              style: tema.textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text('$_benar dari ${widget.soal.length} soal benar'),
            const SizedBox(height: 8),
            const Text('Latihan hanya bisa dikerjakan sekali.'),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Kembali ke materi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pilihan(Latihan l, int j) {
    final dipilih = _jawaban[_indeks];
    final sudah = dipilih != null;

    Color? warna;
    var ikon = Icons.radio_button_unchecked;
    if (sudah) {
      if (j == l.jawabanBenar) {
        warna = const Color(0xFFE6F4EA);
        ikon = Icons.check_circle;
      } else if (j == dipilih) {
        warna = const Color(0xFFFDE8E8);
        ikon = Icons.cancel;
      }
    }

    return Card(
      child: ListTile(
        tileColor: warna,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Icon(ikon),
        title: Text(l.pilihan[j]),
        onTap: (sudah || _menyimpan)
            ? null
            : () {
                setState(() {
                  _jawaban[_indeks] = j;
                });
              },
      ),
    );
  }

  Widget _tampilanSoal() {
    final l = widget.soal[_indeks];
    final sudah = _jawaban[_indeks] != null;
    final skema = Theme.of(context).colorScheme;
    final batas = widget.waktuDetik;
    final genting = batas != null && _sisaDetik <= batas * 0.2;
    final warnaWaktu = genting ? skema.error : skema.primary;
    final latarWaktu =
        genting ? const Color(0xFFFDE8E8) : const Color(0xFFE3EEFF);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinearProgressIndicator(
            value: (_indeks + 1) / widget.soal.length,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Soal ${_indeks + 1} dari ${widget.soal.length}'),
              if (batas != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: latarWaktu,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.timer_outlined, size: 18, color: warnaWaktu),
                      const SizedBox(width: 4),
                      Text(
                        _waktuTeks,
                        style: TextStyle(
                          color: warnaWaktu,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l.pertanyaan,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: [
                for (var j = 0; j < l.pilihan.length; j++) _pilihan(l, j),
                if (sudah && l.pembahasan != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3EEFF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text('Pembahasan: ${l.pembahasan}'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: (sudah && !_menyimpan) ? _lanjut : null,
              child: _menyimpan
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_soalTerakhir ? 'Selesai' : 'Lanjut'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _selesai,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final akhiri = await _konfirmasiAkhiri();
        if (akhiri && mounted) _selesaikan();
      },
      child: Scaffold(
        appBar: AppBar(title: Text('Latihan: ${widget.materi.judul}')),
        body: _selesai ? _tampilanHasil() : _tampilanSoal(),
      ),
    );
  }
}
