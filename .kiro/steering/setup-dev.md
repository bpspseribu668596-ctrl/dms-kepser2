# Panduan Menjalankan Proyek DMS Kepser (Dev Lokal)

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

Edit `.env`:

```env
DATABASE_URL=postgresql://username_kamu:password_kamu@localhost:5432/nama_database_kamu
DMS_LOCAL_STORAGE_ROOT=storage
DMS_FILE_TOKEN_SECRET=<string acak panjang, generate dengan perintah di bawah>
APP_URL=https://localhost:3000
DMS_SESSION_COOKIE_SECURE=false
```

Edit `.env.migration`:

```env
DATABASE_URL=postgresql://username_kamu:password_kamu@localhost:5432/nama_database_kamu
DMS_DEV_SEED_PASSWORD_HASH=<hash dari langkah 3>
DMS_FILE_TOKEN_SECRET=<sama dengan .env>
DMS_LOCAL_STORAGE_ROOT=./storage
APP_URL=https://localhost:3000
HOST=0.0.0.0
PORT=3000
```

Generate `DMS_FILE_TOKEN_SECRET`:

```powershell
node -e "console.log(require('crypto').randomBytes(48).toString('base64url'))"
```

### 3. Buat hash kata sandi untuk akun dev

```powershell
pnpm auth:hash-password kata-sandi-pilihan-kamu
```

Salin hash yang keluar ke `.env.migration` di baris `DMS_DEV_SEED_PASSWORD_HASH=`.

### 4. Siapkan database

Buat database di PostgreSQL lewat pgAdmin, lalu buat schema-nya (hanya sekali untuk database baru):

```powershell
node -e "import('pg').then(({ default: pg }) => { const c = new pg.Client({ connectionString: 'postgresql://username_kamu:password_kamu@localhost:5432/nama_database_kamu' }); c.connect().then(async () => { for (const s of ['auth','master','dokumen','arsip','audit','app']) { await c.query('CREATE SCHEMA IF NOT EXISTS ' + s); console.log('schema ' + s + ' OK'); } await c.end(); }); })"
```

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

Buka `https://localhost:3000`. Klik **Advanced → Proceed** saat browser memperingatkan sertifikat (normal, self-signed).

**Akun dev (username dan password sesuai seed):**

| Username | Role |
|---|---|
| `dev.admin` | ADMIN |
| `dev.multirole` | Pegawai, PPK, PPSPM, Kasubag, PJ Kinerja |

Password kedua akun adalah kata sandi yang kamu buat di langkah A.3.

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
- Untuk menjalankan via Docker, lihat `setup-docker.md`.
