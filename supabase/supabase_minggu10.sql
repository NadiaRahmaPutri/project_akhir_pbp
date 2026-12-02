-- =====================================================================
-- Minggu 10: skema database Media Pembelajaran & Kuis
-- Jalankan di Supabase: SQL Editor -> New query -> tempel semua -> Run
-- =====================================================================

-- 1. TABEL ------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nama text not null default '',
  role text not null default 'siswa' check (role in ('guru', 'siswa'))
);

create table public.materi (
  id bigint generated always as identity primary key,
  judul text not null,
  ringkasan text not null default '',
  isi text not null default '',
  created_at timestamptz not null default now()
);

create table public.soal (
  id bigint generated always as identity primary key,
  pertanyaan text not null,
  pilihan jsonb not null,          -- contoh: ["Dart","Kotlin","Swift","Java"]
  jawaban_benar int not null,      -- indeks pilihan yang benar (mulai 0)
  created_at timestamptz not null default now()
);

create table public.hasil_kuis (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  benar int not null,
  total int not null,
  created_at timestamptz not null default now()
);

-- 2. PROFIL OTOMATIS SAAT DAFTAR -------------------------------------
-- Semua akun baru otomatis berperan 'siswa'.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, nama)
  values (new.id, coalesce(new.raw_user_meta_data->>'nama', ''));
  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- 3. FUNGSI PENGECEK ROLE GURU ---------------------------------------
create or replace function public.is_guru()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'guru'
  );
$$;

-- 4. ROW LEVEL SECURITY (hak akses) ----------------------------------
alter table public.profiles   enable row level security;
alter table public.materi     enable row level security;
alter table public.soal       enable row level security;
alter table public.hasil_kuis enable row level security;

-- profiles: pengguna hanya bisa membaca profilnya sendiri
-- (tidak ada policy update, jadi role tidak bisa diubah dari aplikasi)
create policy "baca profil sendiri" on public.profiles
  for select to authenticated using (id = auth.uid());

-- materi: semua pengguna yang login boleh membaca, hanya guru boleh mengelola
create policy "login baca materi" on public.materi
  for select to authenticated using (true);
create policy "guru kelola materi" on public.materi
  for all to authenticated
  using (public.is_guru()) with check (public.is_guru());

-- soal: sama seperti materi
create policy "login baca soal" on public.soal
  for select to authenticated using (true);
create policy "guru kelola soal" on public.soal
  for all to authenticated
  using (public.is_guru()) with check (public.is_guru());

-- hasil_kuis: setiap pengguna hanya melihat dan menyimpan hasilnya sendiri
create policy "lihat hasil sendiri" on public.hasil_kuis
  for select to authenticated using (user_id = auth.uid());
create policy "simpan hasil sendiri" on public.hasil_kuis
  for insert to authenticated with check (user_id = auth.uid());

-- Jaga-jaga jika muncul error "permission denied for table"
grant select, insert, update, delete on all tables in schema public to authenticated;

-- 5. DATA CONTOH (ganti dengan materi dan soal tema kelompokmu) ------
insert into public.materi (judul, ringkasan, isi) values
('Pengenalan Flutter dan Dart',
 'Apa itu Flutter, Dart, dan cara kerjanya.',
 E'Flutter adalah framework untuk membuat aplikasi mobile lintas platform dari satu kode program. Bahasa pemrogramannya adalah Dart.\n\nTampilan aplikasi Flutter disusun dari widget. Widget bisa berupa teks, tombol, gambar, atau tata letak seperti Column dan Row.'),
('StatelessWidget dan StatefulWidget',
 'Perbedaan widget yang tetap dan widget yang bisa berubah.',
 E'StatelessWidget dipakai untuk tampilan yang tidak berubah setelah dibuat.\n\nStatefulWidget dipakai untuk tampilan yang bisa berubah ketika data (state) berubah. Perubahan state dipicu dengan setState().'),
('Navigasi Antar Halaman',
 'Berpindah halaman dengan Navigator.',
 E'Navigator.push digunakan untuk membuka halaman baru, dan Navigator.pop untuk kembali ke halaman sebelumnya.\n\nSetiap halaman biasanya dibuat sebagai widget terpisah di folder screens agar kode rapi.');

insert into public.soal (pertanyaan, pilihan, jawaban_benar) values
('Bahasa pemrograman apa yang dipakai pada Flutter?',
 '["Dart","Kotlin","Swift","Java"]', 0),
('Widget mana yang tampilannya bisa berubah saat state berubah?',
 '["StatelessWidget","StatefulWidget","Container","Text"]', 1),
('File apa yang berisi daftar dependency/package proyek Flutter?',
 '["main.dart","README.md","pubspec.yaml","AndroidManifest.xml"]', 2),
('Perintah apa untuk mengecek kesiapan lingkungan Flutter?',
 '["flutter run","flutter doctor","flutter build","flutter clean"]', 1),
('Widget mana yang menyusun anak-anaknya secara vertikal?',
 '["Row","Stack","Column","Center"]', 2);

-- 6. JADIKAN SEORANG PENGGUNA SEBAGAI GURU ---------------------------
-- Daftar dulu lewat aplikasi, lalu jalankan baris ini (ganti emailnya):
-- update public.profiles set role = 'guru'
-- where id = (select id from auth.users where email = 'emailkamu@contoh.com');
