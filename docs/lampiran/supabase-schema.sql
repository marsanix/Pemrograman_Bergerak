-- ============================================================================
-- HadirKuliah — Skema Supabase (PostgreSQL) untuk sinkronisasi cadangan opsional
-- ----------------------------------------------------------------------------
-- Cara pakai:
--   1. Buat proyek gratis di https://supabase.com (pilih region terdekat, mis. Singapore).
--   2. Buka Supabase Dashboard -> SQL Editor -> New query.
--   3. Salin seluruh isi berkas ini, klik "Run".
--   4. Buka Project Settings -> API: salin "Project URL" dan "Publishable Key"
--      (dulu disebut anon key).
--   5. Isi keduanya di hadir_kuliah/lib/core/app_config.dart (atau lewat
--      --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...),
--      lalu build ulang aplikasi dan tekan Sinkronkan Sekarang di tab Pengaturan.
--
-- Desain keamanan:
--   * Aplikasi TIDAK memakai akun/login. Setiap pemasangan aplikasi membuat
--     "device_id" acak (96-bit) yang disimpan lokal dan dikirim di header
--     `x-device-id` pada setiap permintaan.
--   * Row Level Security (RLS) membatasi Publishable Key hanya untuk membaca/menulis
--     baris yang device_id-nya sama dengan header tersebut.
--   * Ini adalah isolasi tingkat demo/akademik (bukan autentikasi penuh).
--     Untuk produksi: gunakan Supabase Auth + kebijakan per pengguna.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. Tabel
-- ---------------------------------------------------------------------------

create table if not exists public.hk_courses (
  id                      text primary key,
  device_id               text not null,
  name                    text not null,
  code                    text not null,
  lecturer                text not null default '',
  credits                 integer not null default 2,
  day                     integer not null,              -- 1 = Senin ... 7 = Minggu
  start_time              text not null,                -- "HH:mm"
  end_time                text not null,                -- "HH:mm"
  mode                    text not null default 'hybrid',
  location                text not null default '',
  total_meetings          integer not null default 14,
  min_attendance_percent  integer not null default 75,
  created_at              text not null,
  updated_at              timestamptz not null default now()
);

create table if not exists public.hk_attendance (
  id          text primary key,
  device_id   text not null,
  course_id   text not null,
  date        text not null,                            -- "YYYY-MM-DD"
  status      text not null,                            -- hadir_offline | hadir_online | izin | sakit | alpha
  note        text not null default '',
  updated_at  text not null
);

create table if not exists public.hk_tasks (
  id                 text primary key,
  device_id          text not null,
  course_id          text,                              -- null = tugas umum
  title              text not null,
  notes              text not null default '',
  deadline           text not null,                     -- ISO-8601
  estimated_minutes  integer not null default 60,
  priority           text not null default 'medium',    -- low | medium | high
  status             text not null default 'todo',      -- todo | doing | done
  updated_at         text not null
);

create index if not exists hk_courses_device_idx    on public.hk_courses (device_id);
create index if not exists hk_attendance_device_idx on public.hk_attendance (device_id);
create index if not exists hk_tasks_device_idx      on public.hk_tasks (device_id);

-- ---------------------------------------------------------------------------
-- 2. Hak akses minimum untuk role `anon`
-- ---------------------------------------------------------------------------

grant usage on schema public to anon;
grant select, insert, update on public.hk_courses    to anon;
grant select, insert, update on public.hk_attendance to anon;
grant select, insert, update on public.hk_tasks      to anon;
-- Sengaja tidak memberi DELETE: penghapusan dilakukan di perangkat masing-masing.

-- ---------------------------------------------------------------------------
-- 3. Row Level Security: isolasi per device_id (header `x-device-id`)
-- ---------------------------------------------------------------------------

alter table public.hk_courses    enable row level security;
alter table public.hk_attendance enable row level security;
alter table public.hk_tasks      enable row level security;

drop policy if exists "hk_courses_device_all" on public.hk_courses;
create policy "hk_courses_device_all"
  on public.hk_courses
  for all
  to anon
  using (
    device_id = coalesce(current_setting('request.headers', true)::json ->> 'x-device-id', '')
  )
  with check (
    device_id = coalesce(current_setting('request.headers', true)::json ->> 'x-device-id', '')
  );

drop policy if exists "hk_attendance_device_all" on public.hk_attendance;
create policy "hk_attendance_device_all"
  on public.hk_attendance
  for all
  to anon
  using (
    device_id = coalesce(current_setting('request.headers', true)::json ->> 'x-device-id', '')
  )
  with check (
    device_id = coalesce(current_setting('request.headers', true)::json ->> 'x-device-id', '')
  );

drop policy if exists "hk_tasks_device_all" on public.hk_tasks;
create policy "hk_tasks_device_all"
  on public.hk_tasks
  for all
  to anon
  using (
    device_id = coalesce(current_setting('request.headers', true)::json ->> 'x-device-id', '')
  )
  with check (
    device_id = coalesce(current_setting('request.headers', true)::json ->> 'x-device-id', '')
  );

-- ---------------------------------------------------------------------------
-- 4. Verifikasi cepat (opsional)
-- ---------------------------------------------------------------------------
-- select tablename, rowsecurity from pg_tables
--   where schemaname = 'public' and tablename like 'hk_%';
-- select policyname, tablename from pg_policies where tablename like 'hk_%';
