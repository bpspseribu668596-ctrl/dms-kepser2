# Panduan Menjalankan Proyek DMS Kepser via Docker (port 3103)

Menjalankan aplikasi di dalam container Docker, berguna untuk mencoba build production atau deploy.
Database tetap di host (PostgreSQL lokal), tidak perlu dipindahkan.

---

## File yang Dipakai

| File | Keterangan |
|---|---|
| `infra/docker/app/Dockerfile` | Multi-stage build: stage `builder` (Node 24 Alpine + argon2 native) → stage `runner` |
| `infra/docker/app/docker-compose.app.yml` | Compose untuk container aplikasi, port `3103` |
| `.dockerignore` | Mencegah `node_modules` Windows ikut ter-copy ke image — **wajib ada** |
| `.env.docker` | Env runtime container — tidak di-commit, dibuat manual |

---

## A. Setup Awal (hanya sekali)

### 1. Pastikan `.env.docker` sudah ada di root proyek

```env
DATABASE_URL=postgresql://postgres:kaadk14@host.docker.internal:5432/dms_kepser
DMS_LOCAL_STORAGE_ROOT=/data/storage
DMS_FILE_TOKEN_SECRET=cjurZX42j2fAWa8tSlr12-9lad0WIdREAvQnFS8LsbFFHTQQldLHj-q467ishrvu
HOST=0.0.0.0
PORT=3103
APP_URL=http://localhost:3103
DMS_SESSION_COOKIE_SECURE=false
```

> `host.docker.internal` = cara container mengakses PostgreSQL di host Windows. Otomatis tersedia di Docker Desktop.

### 2. Pastikan `.dockerignore` ada di root proyek

File ini wajib ada. Tanpanya, `node_modules` Windows (binary tidak kompatibel Alpine Linux) akan menimpa `node_modules` yang di-build di dalam container dan menyebabkan error `Cannot find module '.../vite/bin/vite.js'`.

### 3. Build image (pertama kali)

```powershell
docker compose -f infra/docker/app/docker-compose.app.yml --env-file .env.docker build --no-cache
```

Build pertama ~5-10 menit: download Alpine, install Python/gcc untuk argon2 native, download 493 paket, build aplikasi.

> **Exit code 1 dari PowerShell adalah normal** — Docker CLI menulis progress ke stderr sehingga PowerShell menganggapnya error. Build berhasil bila ada baris `✓ built in ...s` di output.

### 4. Jalankan container

```powershell
docker compose -f infra/docker/app/docker-compose.app.yml --env-file .env.docker up -d
```

### 5. Verifikasi berjalan

```powershell
docker logs kepser-app --tail 10
```

Harus muncul: `Listening on: http://localhost:3103/`

---

## B. Setiap Kali Jalankan

```powershell
docker compose -f infra/docker/app/docker-compose.app.yml --env-file .env.docker up -d
```

Buka `http://localhost:3103`.

**Akun dev:**

| Username | Password | Role |
|---|---|---|
| `dev.admin` | `@bps3101_!!!` | ADMIN |
| `dev.multirole` | `@bps3101_!!!` | Pegawai, PPK, PPSPM, Kasubag, PJ Kinerja |

---

## C. Hentikan Container

```powershell
docker compose -f infra/docker/app/docker-compose.app.yml down
```

---

## D. Build Ulang setelah Ada Perubahan Kode

```powershell
docker compose -f infra/docker/app/docker-compose.app.yml --env-file .env.docker up -d --build
```

Tidak perlu `--no-cache` untuk build ulang biasa — Docker memakai cache layer install dependensi bila `package.json` tidak berubah.

---

## E. Log dan Debugging

```powershell
# Log real-time
docker logs kepser-app -f

# 30 baris terakhir
docker logs kepser-app --tail 30

# Status container
docker ps --filter "name=kepser-app"

# Masuk ke shell container
docker exec -it kepser-app sh
```

---

## F. Catatan Penting

- **Migrasi** tetap dijalankan dari host (`pnpm db:local:migrate`), bukan dari dalam container.
- **Storage** (file lampiran) tersimpan di Docker volume `dms_kepser_storage` (`/data/storage` di dalam container), terpisah dari folder `storage/` host.
- **Dev server** (`pnpm dev`, port 3000) dan container Docker (port 3103) bisa jalan bersamaan.
- Untuk setup dev lokal, lihat `setup-dev.md`.
