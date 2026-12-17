# Panduan Menjalankan Proyek DMS Kepser (Dev)

## Prasyarat

- Node.js 22 atau 24
- pnpm 10.x (`npm install -g pnpm`)
- PostgreSQL 16 sudah berjalan di `localhost:5432`

---

## A. Setup Awal (hanya sekali)

### 1. Install dependensi

```powershell
pnpm install --frozen-lockfile
pnpm approve-builds
pnpm install
```

> Peringatan `Ignored build scripts: argon2` normal sebelum `approve-builds`.

### 2. Buat file env

```powershell
Copy-Item .env.example .env
Copy-Item .env.migration.example .env.migration
```

Edit `.env` — sesuaikan `DATABASE_URL` dan pastikan `DMS_FILE_TOKEN_SECRET` sudah diisi:

```env
DATABASE_URL=postgresql://postgres:kaadk14@localhost:5432/dms_kepser
DMS_LOCAL_STORAGE_ROOT=storage
DMS_FILE_TOKEN_SECRET=cjurZX42j2fAWa8tSlr12-9lad0WIdREAvQnFS8LsbFFHTQQldLHj-q467ishrvu
APP_URL=https://localhost:3000
DMS_SESSION_COOKIE_SECURE=false
```

Edit `.env.migration` — sesuaikan `DATABASE_URL`, `DMS_FILE_TOKEN_SECRET` (sama dengan `.env`), dan `DMS_DEV_SEED_PASSWORD_HASH`:

```env
DATABASE_URL=postgresql://postgres:kaadk14@localhost:5432/dms_kepser
DMS_DEV_SEED_PASSWORD_HASH=<hash dari langkah 3>
DMS_FILE_TOKEN_SECRET=cjurZX42j2fAWa8tSlr12-9lad0WIdREAvQnFS8LsbFFHTQQldLHj-q467ishrvu
DMS_LOCAL_STORAGE_ROOT=./storage
APP_URL=https://localhost:3000
HOST=0.0.0.0
PORT=3000
```

### 3. Buat hash kata sandi untuk akun dev

```powershell
pnpm auth:hash-password kata-sandi-pilihan-kamu
```

Salin hash yang keluar ke `.env.migration` di baris `DMS_DEV_SEED_PASSWORD_HASH=`.

### 4. Siapkan database

Pastikan database `dms_kepser` sudah dibuat di PostgreSQL (lewat pgAdmin atau psql).

Karena database fresh, schema harus dibuat manual sebelum migrasi pertama bisa jalan:

```powershell
node -e "
import('pg').then(({ default: pg }) => {
  const client = new pg.Client({ connectionString: 'postgresql://postgres:kaadk14@localhost:5432/dms_kepser' });
  client.connect().then(async () => {
    for (const s of ['auth','master','dokumen','arsip','audit','app']) {
      await client.query('CREATE SCHEMA IF NOT EXISTS ' + s);
      console.log('schema ' + s + ' OK');
    }
    await client.end();
  });
})
"
```

> Langkah ini **hanya perlu satu kali** untuk database baru. Kalau schema sudah ada, perintah ini aman dijalankan ulang (IF NOT EXISTS).

### 5. Migrasi dan seed

```powershell
pnpm db:local:migrate
pnpm db:local:seed
```

---

## B. Setiap Kali Develop

```powershell
pnpm dev
```

Buka `https://localhost:3000` di browser. Klik **Advanced → Proceed** saat browser memperingatkan sertifikat (normal, karena dev server pakai HTTPS self-signed).

**Akun dev:**

| Username | Password | Role |
|---|---|---|
| `dev.admin` | `@bps3101_!!!` | ADMIN |
| `dev.multirole` | `@bps3101_!!!` | Pegawai, PPK, PPSPM, Kasubag, PJ Kinerja |

---

## C. Ganti Kata Sandi Akun Dev

```powershell
pnpm auth:hash-password kata-sandi-baru
```

Salin hash ke `.env.migration` → `DMS_DEV_SEED_PASSWORD_HASH=`, lalu:

```powershell
pnpm db:local:seed
```

---

## D. Perintah Harian

| Tujuan | Perintah |
|---|---|
| Dev server | `pnpm dev` |
| Unit test | `pnpm test` |
| Test FSM saja | `pnpm test tests/fsm.test.ts` |
| Integration test | `pnpm test:integration` |
| Type check | `pnpm typecheck` |
| Drizzle Studio (lihat DB) | `pnpm db:local:studio` |
| Migrasi setelah ubah skema | `pnpm db:local:migrate` |
| Seed ulang akun dev | `pnpm db:local:seed` |

---

## E. Catatan Penting

- **`pnpm` saja** — jangan pakai `npm` atau `yarn`.
- **`src/routeTree.gen.ts`** diregenerasi otomatis saat `pnpm dev` — jangan diedit manual.
- **Migrasi skema baru** ditulis tangan di `drizzle/` (bukan lewat `drizzle-kit push`) dengan pola idempoten (`IF NOT EXISTS`, blok `DO $$`), lalu didaftarkan manual di `drizzle/meta/_journal.json`.
- **Google Drive** sepenuhnya opsional — tanpa variabel `GOOGLE_OAUTH_CLIENT_ID` dll., fitur Drive nonaktif dan dev tetap berjalan normal.
- **Jangan** ubah `.env`, `.env.migration`, atau `src/routeTree.gen.ts`.
