import 'dart:async';
import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../services/notifikasi_service.dart';
import '../services/supabase_service.dart';
import '../widgets/error_view.dart';
import '../widgets/komponen_beranda.dart';
import 'beranda_dosen.dart';
import 'beranda_mahasiswa.dart';
import 'notifikasi_screen.dart';
import 'profil_screen.dart';

/// Kerangka beranda: bilah atas (logo, notifikasi, akun) dan isi
/// beranda sesuai peran (dosen atau mahasiswa).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late Future<Map<String, dynamic>?> _profil = SupabaseService.fetchProfil();

  int _belumDibaca = 0;
  bool _sudahCek = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cekNotifikasi();
    // Cek jumlah notifikasi baru tiap menit (tanpa membuat notifikasi tenggat).
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      _cekNotifikasi(sinkron: false);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _cekNotifikasi();
  }

  void _muatUlangProfil() {
    setState(() {
      _profil = SupabaseService.fetchProfil();
    });
  }

  Future<void> _cekNotifikasi({bool sinkron = true}) async {
    try {
      if (sinkron) await NotifikasiService.sinkron();
      final n = await NotifikasiService.jumlahBaru();
      if (!mounted) return;
      final tambah = n - _belumDibaca;
      final beritahu = _sudahCek && tambah > 0;
      setState(() {
        _belumDibaca = n;
        _sudahCek = true;
      });
      if (beritahu) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ada $tambah notifikasi baru'),
            action: SnackBarAction(
              label: 'Lihat',
              textColor: Colors.white,
              onPressed: _bukaNotifikasi,
            ),
          ),
        );
      }
    } catch (_) {
      // SQL Tahap 5 belum dijalankan atau koneksi putus: lonceng tetap
      // tampil, hanya tanpa angka.
    }
  }

  Future<void> _bukaNotifikasi() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotifikasiScreen()),
    );
    if (mounted) _cekNotifikasi();
  }

  Future<void> _bukaAkun() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfilScreen()),
    );
    if (!mounted) return;
    _muatUlangProfil();
    _cekNotifikasi();
  }

  PreferredSizeWidget _bilahAtas(String inisial) {
    return AppBar(
      titleSpacing: 16,
      title: const Row(
        children: [
          LogoAplikasi(),
          SizedBox(width: 12),
          Flexible(
            child: Text(
              'Media Pembelajaran & Kuis',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Notifikasi',
          onPressed: _bukaNotifikasi,
          icon: Badge(
            isLabelVisible: _belumDibaca > 0,
            label: Text(_belumDibaca > 99 ? '99+' : '$_belumDibaca'),
            child: const Icon(Icons.notifications_none),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Tooltip(
            message: 'Akun saya',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _bukaAkun,
              child: CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.biruMuda,
                foregroundColor: AppTheme.biru,
                child: Text(
                  inisial,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _profil,
      builder: (context, snapshot) {
        final profil = snapshot.data;
        final nama = ((profil?['nama'] as String?) ?? '').trim();
        final inisial = nama.isEmpty ? '?' : nama.substring(0, 1).toUpperCase();

        Widget isi;
        if (snapshot.connectionState != ConnectionState.done) {
          isi = const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          isi = ErrorView(onRetry: _muatUlangProfil);
        } else {
          final isDosen = (profil?['role'] as String?) == 'guru';
          final nimKosong =
              ((profil?['nim'] as String?) ?? '').trim().isEmpty;
          isi = Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: isDosen
                  ? BerandaDosen(nama: nama)
                  : BerandaMahasiswa(
                      nama: nama,
                      nimKosong: nimKosong,
                      onBukaAkun: _bukaAkun,
                    ),
            ),
          );
        }

        return Scaffold(appBar: _bilahAtas(inisial), body: isi);
      },
    );
  }
}
