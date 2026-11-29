import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/kelas_service.dart';
import 'kelola_screen.dart';
import 'mahasiswa_kelas_screen.dart';
import 'nilai_kelas_screen.dart';

/// Bagian beranda dosen: daftar kelas langsung tampil, lengkap dengan tombol
/// buat kelas. Ketuk kelas untuk mengelola materi, kuis, mahasiswa, dan nilai.
class KelasDosenPanel extends StatefulWidget {
  const KelasDosenPanel({super.key});

  @override
  State<KelasDosenPanel> createState() => _KelasDosenPanelState();
}

class _KelasDosenPanelState extends State<KelasDosenPanel> {
  late Future<List<Kelas>> _kelas = KelasService.fetchKelas();

  void _muatUlang() {
    setState(() {
      _kelas = KelasService.fetchKelas();
    });
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks), duration: const Duration(seconds: 8)),
    );
  }

  void _bukaKelas(Kelas k) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                k.nama,
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_note),
              title: const Text('Kelola materi dan kuis'),
              subtitle: const Text('Materi, video, latihan, dan kuis'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => KelolaScreen(kelas: k)),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.how_to_reg),
              title: const Text('Daftar mahasiswa'),
              subtitle: const Text('Tempel NIM dari Excel'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MahasiswaKelasScreen(kelas: k),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.groups),
              title: const Text('Nilai mahasiswa'),
              subtitle: const Text('Lihat nilai, reset, dan ekspor CSV'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NilaiKelasScreen(kelas: k),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _buatKelas() async {
    final ctrl = TextEditingController();
    final nama = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buat kelas baru'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nama kelas / mata kuliah',
            hintText: 'Contoh: Basis Data - A',
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Buat'),
          ),
        ],
      ),
    );
    if (nama == null || nama.isEmpty) return;

    try {
      await KelasService.buatKelas(nama);
      if (!mounted) return;
      _pesan('Kelas dibuat. Ketuk kelas lalu tempel daftar mahasiswa.');
      _muatUlang();
    } on PostgrestException catch (e) {
      if (!mounted) return;
      _pesan('Gagal membuat kelas: ${e.message}');
    } catch (_) {
      if (!mounted) return;
      _pesan('Gagal membuat kelas. Periksa koneksi internet.');
    }
  }

  Future<void> _hapus(Kelas k) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus kelas?'),
        content: Text(
          'Kelas "${k.nama}" akan dihapus beserta anggota, materi, kuis, '
          'dan nilainya.',
        ),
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
    if (yakin != true) return;

    try {
      await KelasService.hapusKelas(k.id);
      if (!mounted) return;
      _muatUlang();
    } on PostgrestException catch (e) {
      if (!mounted) return;
      _pesan('Gagal menghapus kelas: ${e.message}');
    } catch (_) {
      if (!mounted) return;
      _pesan('Gagal menghapus kelas. Periksa koneksi internet.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Kelas saya',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            FilledButton.icon(
              onPressed: _buatKelas,
              icon: const Icon(Icons.add),
              label: const Text('Buat kelas'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<Kelas>>(
          future: _kelas,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return Card(
                child: ListTile(
                  title: const Text('Gagal memuat kelas'),
                  subtitle: const Text('Periksa koneksi, lalu coba lagi.'),
                  trailing: TextButton(
                    onPressed: _muatUlang,
                    child: const Text('Coba lagi'),
                  ),
                ),
              );
            }
            final daftar = snapshot.data ?? [];
            if (daftar.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Belum ada kelas. Tekan "Buat kelas" untuk memulai.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            return Column(
              children: [
                for (final k in daftar)
                  Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE3EEFF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.class_,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      title: Text(
                        k.nama,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Materi, kuis, mahasiswa, dan nilai',
                      ),
                      onTap: () => _bukaKelas(k),
                      trailing: IconButton(
                        tooltip: 'Hapus kelas',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _hapus(k),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
