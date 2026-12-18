-- Dijalankan otomatis oleh PostgreSQL saat container pertama kali menyala
-- (lewat /docker-entrypoint-initdb.d/)
-- Membuat schema yang dibutuhkan aplikasi DMS Kepser

CREATE SCHEMA IF NOT EXISTS auth;
CREATE SCHEMA IF NOT EXISTS master;
CREATE SCHEMA IF NOT EXISTS dokumen;
CREATE SCHEMA IF NOT EXISTS arsip;
CREATE SCHEMA IF NOT EXISTS audit;
CREATE SCHEMA IF NOT EXISTS app;
