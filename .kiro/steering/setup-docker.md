# Panduan Menjalankan Proyek DMS Kepser via Docker (port 3103)

Menjalankan aplikasi dan PostgreSQL sepenuhnya di dalam Docker — tidak perlu PostgreSQL terpasang di host.

---

## File yang Dipakai

| File | Keterangan |
|---|---|
| `infra/docker/app/Dockerfile` | Multi-stage build: stage `builder` (Node 24 Alpine + argon2 native) → stage `runner` |
| `infra/docker/full/docker-compose.yml` | Compose dengan service `db` (PostgreSQL 16) + `app` |
| `infra/docker/full/init-schemas.sql` | Dijalankan otomatis saat container DB pertama menyala — membuat schema yang dibutuhkan |
| `.dockerignore` | Mencegah `node_modules` Windows ikut ter-copy ke image — **wajib ada** |
| `.env.docker` | Env runtime untuk kedua container — tidak di-commit, dibuat manual |

---

## A. Setup Awal (hanya sekali)

### 1. Pastikan `.env.docker` sudah ada di root proyek

```env
DB_USER=username_kamu
DB_PASSWORD=password_kamu
DB_NAME=nama_database_kamu

DATABASE_URL=postgresql://username_kamu:password_kamu@db:5432/nama_database_kamu
DMS_LOCAL_STORAGE_ROOT=/data/storage
DMS_FILE_TOKEN_SECRET=<sama dengan .env>

HOST=0.0.0.0
PORT=3103
APP_URL=http://localhost:3103
DMS_SESSION_COOKIE_SECURE=false
```

> `DB_USER`, `DB_PASSWORD`, `DB_NAME` dipakai service `db` untuk membuat PostgreSQL.
> `DATABASE_URL` pakai `@db:5432` — `db` adalah nama service Docker Compose, bukan `localhost`.

### 2. Pastikan `.dockerignore` ada di root proyek

Wajib ada agar `node_modules` Windows (binary tidak kompatibel Alpine Linux) tidak menimpa `node_modules` yang di-build di dalam container dan menyebabkan error `Cannot find module '.../vite/bin/vite.js'`.

### 3. Build image (pertama kali)

```powershell
docker compose -f infra/docker/full/docker-compose.yml --env-file .env.docker build --no-cache
```

Build pertama ~5-10 menit: download Alpine, install Python/gcc untuk argon2 native, download 493 paket, build aplikasi.

> **Exit code 1 dari PowerShell adalah normal** — Docker CLI menulis progress ke stderr sehingga PowerShell menganggapnya error. Build berhasil bila ada baris `✓ built in ...s` di output.

### 4. Jalankan seluruh stack

```powershell
docker compose -f infra/docker/full/docker-compose.yml --env-file .env.docker up -d
```

Docker menjalankan `db` dulu, menunggu sampai PostgreSQL healthy, baru menjalankan `app`.

### 5. Jalankan migrasi

Database baru dan kosong — migrasi dijalankan dari host dengan mengarahkan ke port `5433` yang di-expose container DB:

Buat file `.env.migration.docker` di root proyek:

```env
DATABASE_URL=postgresql://username_kamu:password_kamu@localhost:5433/nama_database_kamu
DMS_DEV_SEED_PASSWORD_HASH=<hash dari pnpm auth:hash-password>
DMS_FILE_TOKEN_SECRET=<sama dengan .env>
DMS_LOCAL_STORAGE_ROOT=./storage
APP_URL=http://localhost:3103
HOST=0.0.0.0
PORT=3103
```

Kemudian jalankan:

```powershell
pnpm dotenv -e .env.migration.docker -- drizzle-kit migrate
pnpm dotenv -e .env.migration.docker -- tsx src/db/seed/index.ts
```

### 6. Verifikasi berjalan

```powershell
docker logs kepser-app --tail 10
```

Harus muncul: `Listening on: http://localhost:3103/`

---

## B. Setiap Kali Jalankan

```powershell
docker compose -f infra/docker/full/docker-compose.yml --env-file .env.docker up -d
```

Buka `http://localhost:3103`.

**Akun dev:**

| Username | Role |
|---|---|
| `dev.admin` | ADMIN |
| `dev.multirole` | Pegawai, PPK, PPSPM, Kasubag, PJ Kinerja |

Password sesuai yang dibuat saat `pnpm auth:hash-password` di setup dev lokal.

---

## C. Hentikan Stack

```powershell
# Hentikan container, data tetap tersimpan di volume
docker compose -f infra/docker/full/docker-compose.yml down

# Hentikan DAN hapus semua data (volume ikut dihapus) — HATI-HATI
docker compose -f infra/docker/full/docker-compose.yml down -v
```

---

## D. Build Ulang setelah Ada Perubahan Kode

```powershell
docker compose -f infra/docker/full/docker-compose.yml --env-file .env.docker up -d --build
```

Tidak perlu `--no-cache` untuk build ulang biasa — Docker memakai cache layer install dependensi bila `package.json` tidak berubah.

---

## E. Kelola Database lewat pgAdmin

PostgreSQL container di-expose ke host di port `5433`. Tambahkan koneksi baru di pgAdmin:

| Field | Nilai |
|---|---|
| Host | `localhost` |
| Port | `5433` |
| Username | sesuai `DB_USER` di `.env.docker` |
| Password | sesuai `DB_PASSWORD` di `.env.docker` |
| Database | sesuai `DB_NAME` di `.env.docker` |

---

## F. Log dan Debugging

```powershell
# Log aplikasi
docker logs kepser-app -f

# Log database
docker logs kepser-db -f

# Status semua container
docker compose -f infra/docker/full/docker-compose.yml ps

# Masuk ke shell container app
docker exec -it kepser-app sh

# Masuk ke psql di container DB
docker exec -it kepser-db psql -U username_kamu -d nama_database_kamu
```

---

## G. Catatan Penting

- **`down -v`** menghapus data permanen — gunakan hanya bila memang ingin reset database.
- **Migrasi** dijalankan dari host dengan mengarahkan `DATABASE_URL` ke `localhost:5433`.
- **Data** tersimpan di Docker volume `dms_kepser_pgdata` — aman selama tidak pakai `down -v`.
- **Dev server** (`pnpm dev`) dan Docker stack memakai database berbeda — tidak bisa dipakai bersamaan untuk testing yang sama.
- Untuk setup dev lokal, lihat `setup-dev.md`.
