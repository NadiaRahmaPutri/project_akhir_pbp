import 'package:flutter/material.dart';
import '../models/soal.dart';
import '../services/kelola_service.dart';
import '../utils/bobot.dart';

/// Form tambah soal (soal == null) atau ubah soal untuk sebuah kuis.
///
/// Dua cara mengisi bobot:
///  - Otomatis: dosen memilih jawaban terbaik. Jawaban itu bernilai penuh dan
///    pilihan lain mendapat persentase tetap (bawaan 20%).
///  - Manual: dosen mengisi bobot tiap pilihan sendiri (1 sampai 100).
/// Tidak ada pilihan yang bernilai 0; hanya soal yang tidak dijawab bernilai 0.
class SoalFormScreen extends StatefulWidget {
  final int kelasId;
  final int kuisId;
  final Soal? soal;

  /// Jumlah soal lain di kuis ini, untuk contoh perhitungan nilai.
  final int jumlahSoalLain;

  const SoalFormScreen({
    super.key,
    required this.kelasId,
    required this.kuisId,
    this.soal,
    this.jumlahSoalLain = 0,
  });

  @override
  State<SoalFormScreen> createState() => _SoalFormScreenState();
}

class _SoalFormScreenState extends State<SoalFormScreen> {
  static const _huruf = ['A', 'B', 'C', 'D'];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _pertanyaanC =
      TextEditingController(text: widget.soal?.pertanyaan ?? '');
  late final List<TextEditingController> _pilihanC = List.generate(4, (i) {
    final s = widget.soal;
    final teks = (s != null && i < s.pilihan.length) ? s.pilihan[i] : '';
    return TextEditingController(text: teks);
  });
  late final List<TextEditingController> _bobotC = List.generate(4, (i) {
    final s = widget.soal;
    final nilai = (s != null && i < s.bobot.length) ? s.bobot[i] : 1;
    return TextEditingController(text: '$nilai');
  });
  late final TextEditingController _persenC =
      TextEditingController(text: '$persenBawaan');
  late final TextEditingController _waktuC =
      TextEditingController(text: '${widget.soal?.waktuDetik ?? 30}');

  bool _otomatis = true;
  int _terbaik = 0;
  bool _menyimpan = false;

  bool get _edit => widget.soal != null;

  @override
  void initState() {
    super.initState();
    final s = widget.soal;
    if (s != null) {
      final persen = persenLainOtomatis(s.bobot);
      _otomatis = persen != null;
      _terbaik = s.jawabanBenar.clamp(0, 3).toInt();
      if (persen != null) _persenC.text = '$persen';
    }
  }

  @override
  void dispose() {
    _pertanyaanC.dispose();
    for (final c in _pilihanC) {
      c.dispose();
    }
    for (final c in _bobotC) {
      c.dispose();
    }
    _persenC.dispose();
    _waktuC.dispose();
    super.dispose();
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks), duration: const Duration(seconds: 8)),
    );
  }

  int get _persenSekarang {
    final p = int.tryParse(_persenC.text.trim()) ?? persenBawaan;
    if (p < 1) return 1;
    if (p > 99) return 99;
    return p;
  }

  List<int> _hitungBobot() {
    if (_otomatis) {
      final persen = int.parse(_persenC.text.trim());
      return bobotOtomatis(
        jumlahPilihan: 4,
        terbaik: _terbaik,
        persenLain: persen,
      );
    }
    return _bobotC.map((c) => int.parse(c.text.trim())).toList();
  }

  void _gantiMode(bool otomatis) {
    if (!otomatis) {
      // Isi kolom manual dari hasil otomatis agar dosen tinggal menyesuaikan.
      final b = bobotOtomatis(
        jumlahPilihan: 4,
        terbaik: _terbaik,
        persenLain: _persenSekarang,
      );
      for (var i = 0; i < 4; i++) {
        _bobotC[i].text = '${b[i]}';
      }
    }
    setState(() {
      _otomatis = otomatis;
    });
  }

  static String _fmt(double x) =>
      x == x.roundToDouble() ? x.toStringAsFixed(0) : x.toStringAsFixed(1);

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    final pertanyaan = _pertanyaanC.text.trim();
    final pilihan = _pilihanC.map((c) => c.text.trim()).toList();
    final bobot = _hitungBobot();
    final waktu = int.parse(_waktuC.text.trim());

    setState(() {
      _menyimpan = true;
    });
    try {
      if (_edit) {
        await KelolaService.ubahSoal(
          widget.soal!.id,
          pertanyaan,
          pilihan,
          bobot,
          waktu,
        );
      } else {
        await KelolaService.tambahSoal(
          kelasId: widget.kelasId,
          kuisId: widget.kuisId,
          pertanyaan: pertanyaan,
          pilihan: pilihan,
          bobot: bobot,
          waktuDetik: waktu,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      _pesan('Gagal menyimpan. Periksa koneksi internet.');
      setState(() {
        _menyimpan = false;
      });
    }
  }

  Widget _barisPilihan(int i) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextFormField(
            controller: _pilihanC[i],
            decoration: InputDecoration(
              labelText: 'Pilihan ${_huruf[i]}',
              border: const OutlineInputBorder(),
              suffixIcon: (_otomatis && i == _terbaik)
                  ? const Icon(Icons.check_circle)
                  : null,
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Pilihan ${_huruf[i]} wajib diisi'
                : null,
          ),
        ),
        if (!_otomatis) ...[
          const SizedBox(width: 12),
          SizedBox(
            width: 96,
            child: TextFormField(
              controller: _bobotC[i],
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Bobot',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final angka = int.tryParse((v ?? '').trim());
                if (angka == null) return 'Angka';
                if (angka < 1 || angka > 100) return '1-100';
                return null;
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _bagianOtomatis() {
    final persen = _persenSekarang;
    final n = widget.jumlahSoalLain + 1;
    final perSoal = 100 / n;
    final nilaiLain = perSoal * persen / 100;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Jawaban terbaik (bernilai penuh)'),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('A')),
            ButtonSegment(value: 1, label: Text('B')),
            ButtonSegment(value: 2, label: Text('C')),
            ButtonSegment(value: 3, label: Text('D')),
          ],
          selected: {_terbaik},
          onSelectionChanged: (s) {
            setState(() {
              _terbaik = s.first;
            });
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _persenC,
          keyboardType: TextInputType.number,
          onChanged: (_) {
            setState(() {});
          },
          decoration: const InputDecoration(
            labelText: 'Nilai pilihan lain (% dari jawaban terbaik)',
            helperText: '1 sampai 99. Bawaan 20.',
            border: OutlineInputBorder(),
          ),
          validator: (v) {
            final angka = int.tryParse((v ?? '').trim());
            if (angka == null) return 'Isi dengan angka';
            if (angka < 1 || angka > 99) return 'Harus 1 sampai 99';
            return null;
          },
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Contoh: kuis berisi $n soal, tiap soal bernilai '
              '${_fmt(perSoal)} poin dari 100.\n'
              'Jawaban terbaik ${_fmt(perSoal)} poin, pilihan lain '
              '${_fmt(nilaiLain)} poin, tidak menjawab 0 poin.',
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_edit ? 'Ubah soal' : 'Tambah soal')),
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
            const SizedBox(height: 16),
            for (var i = 0; i < 4; i++) ...[
              _barisPilihan(i),
              const SizedBox(height: 12),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Bobot otomatis'),
              subtitle: const Text(
                'Cukup pilih jawaban terbaik. Pilihan lain tetap mendapat '
                'sebagian nilai. Matikan untuk mengisi bobot sendiri.',
              ),
              value: _otomatis,
              onChanged: _gantiMode,
            ),
            const SizedBox(height: 8),
            if (_otomatis)
              _bagianOtomatis()
            else
              const Text(
                'Isi bobot tiap pilihan (1 sampai 100). Tidak ada pilihan '
                'yang bernilai 0. Soal yang tidak dijawab bernilai 0.',
              ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _waktuC,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Batas waktu soal ini (detik)',
                helperText: 'Antara 10 dan 600 detik',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final angka = int.tryParse((v ?? '').trim());
                if (angka == null) return 'Isi dengan angka';
                if (angka < 10 || angka > 600) {
                  return 'Batas waktu harus 10 sampai 600 detik';
                }
                return null;
              },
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
