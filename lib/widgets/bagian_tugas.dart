import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../services/beranda_service.dart';
import '../utils/format_waktu.dart';
import '../utils/tugas_filter.dart';

const Color _merah = Color(0xFFC62828);
const Color _merahMuda = Color(0xFFFDE8E8);

/// Bagian "Kuis dan latihan" di beranda mahasiswa: kotak pencarian, filter
/// Semua / Terlambat, dan daftar kartunya.
class BagianTugas extends StatefulWidget {
  final List<TugasAktif> tugas;
  final void Function(TugasAktif) onBuka;

  const BagianTugas({super.key, required this.tugas, required this.onBuka});

  @override
  State<BagianTugas> createState() => _BagianTugasState();
}

class _BagianTugasState extends State<BagianTugas> {
  final _kata = TextEditingController();
  FilterTugas _filter = FilterTugas.semua;

  @override
  void dispose() {
    _kata.dispose();
    super.dispose();
  }

  String _statusTeks(TugasAktif t, bool terlambat) {
    if (terlambat) return 'Terlambat';
    if (t.dimulai) return 'Belum selesai';
    final buka = t.bukaPada;
    if (t.adalahKuis && buka != null && buka.isAfter(DateTime.now())) {
      return 'Belum dibuka';
    }
    return 'Kerjakan';
  }

  String _waktuTeks(TugasAktif t) {
    final tutup = t.tutupPada;
    if (t.adalahKuis) {
      final buka = t.bukaPada;
      return 'Buka ${buka == null ? '-' : tglJam(buka)} • '
          'Tutup ${tutup == null ? '-' : tglJam(tutup)}';
    }
    return tutup == null ? 'Tanpa batas tanggal' : 'Tutup ${tglJam(tutup)}';
  }

  Widget _label(String teks) {
    Color latar = AppTheme.biruMuda;
    Color warna = AppTheme.teksGelap;
    if (teks == 'Kerjakan') {
      latar = AppTheme.biru;
      warna = Colors.white;
    } else if (teks == 'Terlambat') {
      latar = _merahMuda;
      warna = _merah;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        teks,
        style: TextStyle(
          color: warna,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _kartu(TugasAktif t, DateTime sekarang) {
    final terlambat = t.terlambatPada(sekarang);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        isThreeLine: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: terlambat ? _merahMuda : AppTheme.biruMuda,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            t.adalahKuis ? Icons.quiz_outlined : Icons.task_alt,
            color: terlambat ? _merah : AppTheme.biru,
          ),
        ),
        title: Text(
          t.judul,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${t.kelasNama} • ${t.adalahKuis ? 'Kuis' : 'Latihan'}\n'
          '${_waktuTeks(t)}',
        ),
        trailing: _label(_statusTeks(t, terlambat)),
        onTap: () => widget.onBuka(t),
      ),
    );
  }

  Widget _menuFilter(List<TugasAktif> daftar, DateTime sekarang) {
    int jumlah(FilterTugas f) =>
        TugasFilter.saring(daftar, filter: f, sekarang: sekarang).length;

    PopupMenuEntry<FilterTugas> pilihan(FilterTugas f) {
      return CheckedPopupMenuItem<FilterTugas>(
        value: f,
        checked: _filter == f,
        child: Text('${f.menu} (${jumlah(f)})'),
      );
    }

    return PopupMenuButton<FilterTugas>(
      tooltip: 'Filter',
      initialValue: _filter,
      onSelected: (f) => setState(() => _filter = f),
      itemBuilder: (_) => [
        pilihan(FilterTugas.semua),
        pilihan(FilterTugas.terlambat),
        const PopupMenuDivider(),
        const PopupMenuItem<FilterTugas>(
          enabled: false,
          height: 32,
          child: Text(
            'Batas waktu',
            style: TextStyle(fontSize: 12, color: AppTheme.teksRedup),
          ),
        ),
        pilihan(FilterTugas.hari3),
        pilihan(FilterTugas.hari5),
        pilihan(FilterTugas.hari7),
        pilihan(FilterTugas.hari30),
      ],
      child: Container(
        height: 48,
        padding: const EdgeInsets.only(left: 14, right: 6),
        decoration: BoxDecoration(
          color: AppTheme.biruMuda,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _filter.singkat,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppTheme.teksGelap,
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: AppTheme.teksGelap),
          ],
        ),
      ),
    );
  }

  String _kosongTeks() {
    if (_kata.text.trim().isNotEmpty) {
      return 'Tidak ada yang cocok dengan pencarianmu.';
    }
    if (_filter == FilterTugas.terlambat) {
      return 'Tidak ada kuis atau latihan yang terlambat.';
    }
    if (_filter.batasHari) {
      return 'Tidak ada kuis atau latihan dengan batas waktu '
          '${_filter.menu}.';
    }
    return 'Tidak ada kuis atau latihan yang perlu dikerjakan.';
  }

  @override
  Widget build(BuildContext context) {
    final sekarang = DateTime.now();
    final belumSelesai = widget.tugas.where((t) => !t.selesai).toList();
    final tampil = TugasFilter.saring(
      belumSelesai,
      filter: _filter,
      kata: _kata.text,
      sekarang: sekarang,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kuis dan latihan',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppTheme.teksGelap,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Hilang dari daftar ini setelah kamu menyelesaikannya.',
          style: TextStyle(color: AppTheme.teksRedup),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _menuFilter(belumSelesai, sekarang),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _kata,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari judul atau kelas',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _kata.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(_kata.clear),
                        ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (tampil.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                _kosongTeks(),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          for (final t in tampil) _kartu(t, sekarang),
      ],
    );
  }
}
