# Sistem Pengayaan Edukasi Sehat — NoPMO

Aplikasi **NoPMO** adalah sistem pelacakan streak dan penyaring situs berbasis blacklist. Sistem dijalankan menggunakan **tiga Virtual Machine (VM)** Ubuntu Server yang dipisahkan berdasarkan tanggung jawabnya: database, backend, dan frontend.

Selain web utama, project ini memiliki Chrome Extension yang mengambil daftar domain terlarang dari backend dan mengarahkan pengguna ke halaman intervensi saat domain tersebut dibuka.

---

## Daftar Isi

1. [Arsitektur Infrastruktur](#1-arsitektur-infrastruktur)
2. [Fungsi Sistem](#2-fungsi-sistem)
3. [Teknologi yang Digunakan](#3-teknologi-yang-digunakan)
4. [Struktur Database](#4-struktur-database)
5. [Persiapan VM dari Nol](#5-persiapan-vm-dari-nol)
6. [Instalasi Docker pada Setiap VM](#6-instalasi-docker-pada-setiap-vm)
7. [Menyiapkan Source Code](#7-menyiapkan-source-code)
8. [Menjalankan Aplikasi](#8-menjalankan-aplikasi)
9. [Pengujian Aplikasi](#9-pengujian-aplikasi)
10. [Memasang Chrome Extension](#10-memasang-chrome-extension)
11. [Mengelola Database Secara Manual](#11-mengelola-database-secara-manual)
12. [Mematikan dan Menyalakan Ulang Service](#12-mematikan-dan-menyalakan-ulang-service)
13. [Troubleshooting](#13-troubleshooting)
14. [Backup Database](#14-backup-database)
15. [Catatan Keamanan](#15-catatan-keamanan)

---

# 1. Arsitektur Infrastruktur

Project menggunakan tiga VM terpisah.

| VM | Hostname | IP Host-Only | Service Utama | Port |
|---|---|---:|---|---:|
| Database | `No-PMO-DB` | `192.168.56.102` | PostgreSQL via Docker | `5432` |
| Backend | `No-PMO-BE` | `192.168.56.103` | Flask, Gunicorn, dan Nginx via Docker Compose | `80` |
| Frontend | `No-PMO-FR` | `192.168.56.104` | Next.js via Docker | `3000` |

Alur komunikasi sistem:

```text
Browser / Chrome Extension
          |
          v
Frontend Next.js
http://192.168.56.104:3000
          |
          v
Backend API melalui Nginx
http://192.168.56.103/api
          |
          v
Flask + Gunicorn
internal port 5000
          |
          v
PostgreSQL
192.168.56.102:5432
```

Chrome Extension mengambil blacklist melalui endpoint:

```text
http://192.168.56.103/api/blacklist/
```

Saat pengguna membuka domain terlarang, extension mengarahkan browser ke:

```text
http://192.168.56.104:3000/hold-on
```

---

# 2. Fungsi Sistem

## 2.1 Autentikasi pengguna

Pengguna dapat membuat akun dan login. Backend menyediakan endpoint:

```text
POST /api/auth/register
POST /api/auth/login
```

Setelah login berhasil, backend memberikan JWT. Endpoint tracker yang bersifat privat memerlukan header:

```text
Authorization: Bearer TOKEN
```

## 2.2 Pelacakan streak

Sistem mencatat durasi pengguna sejak tanggal mulai terakhir. Fitur tracker terdiri dari:

```text
GET  /api/tracker/status
POST /api/tracker/relapse
```

Ketika pengguna menekan tombol relapse:

1. Streak aktif dihitung.
2. Riwayat relapse baru disimpan.
3. Nilai `start_date` pengguna diatur ulang ke waktu saat ini.
4. Nilai `longest_streak` diperbarui jika streak sebelumnya adalah rekor tertinggi.

## 2.3 Penyaringan domain terlarang

Chrome Extension mengambil blacklist domain dari backend:

```text
GET /api/blacklist/
```

Daftar tersebut diubah menjadi dynamic rules pada Chrome Extension Manifest V3. Domain yang cocok akan diarahkan ke halaman `/hold-on`.

## 2.4 Pengelolaan blacklist

Untuk versi saat ini, domain blacklist dikelola langsung melalui PostgreSQL. Pengembangan berikutnya dapat menambahkan dashboard admin agar perubahan blacklist tidak perlu dilakukan melalui terminal.

---

# 3. Teknologi yang Digunakan

| Bagian | Teknologi |
|---|---|
| Sistem operasi server | Ubuntu Server |
| Virtualisasi | Oracle VirtualBox |
| Containerization | Docker dan Docker Compose |
| Database | PostgreSQL 16 Alpine |
| Backend | Python, Flask, Gunicorn |
| Reverse proxy | Nginx |
| Frontend | Next.js |
| Browser extension | Chrome Extension Manifest V3 |
| Autentikasi API | JWT |
| Password | Hash password |
| Komunikasi API | HTTP dan JSON |

Struktur folder utama:

```text
Sistem-Pengayaan-Edukasi-Sehat/
├── backend/
├── database/
├── extension/
├── frontend/
├── vagrant/
├── README.md
└── PRD.md
```

---

# 4. Struktur Database

Database menggunakan PostgreSQL dengan nama:

```text
nopmo_db
```

User database:

```text
nopmo_user
```

Terdapat tiga tabel utama.

## 4.1 Tabel `users`

| Kolom | Tipe Data | Keterangan |
|---|---|---|
| `id` | `integer` | Primary key |
| `email` | `varchar(120)` | Email pengguna, unik |
| `password_hash` | `varchar(128)` | Password yang sudah di-hash |
| `start_date` | `timestamp` | Waktu dimulainya streak aktif |
| `longest_streak` | `integer` | Rekor streak terpanjang |

## 4.2 Tabel `relapse_logs`

| Kolom | Tipe Data | Keterangan |
|---|---|---|
| `id` | `integer` | Primary key |
| `user_id` | `integer` | Foreign key menuju `users.id` |
| `relapse_date` | `timestamp` | Waktu relapse dicatat |
| `streak_days` | `integer` | Jumlah hari streak sebelum relapse |

Relasi:

```text
relapse_logs.user_id -> users.id
```

## 4.3 Tabel `blacklist_domains`

| Kolom | Tipe Data | Keterangan |
|---|---|---|
| `id` | `integer` | Primary key |
| `domain_name` | `varchar(255)` | Domain terlarang, unik |

Simpan domain tanpa protokol dan tanpa path.

Benar:

```text
example.com
```

Salah:

```text
https://example.com
example.com/path
```

---

# 5. Persiapan VM dari Nol

## 5.1 Download aplikasi yang dibutuhkan

Download Oracle VirtualBox dari halaman resmi:

```text
https://www.virtualbox.org/wiki/Downloads
```

Download Ubuntu Server ISO dari halaman resmi:

```text
https://ubuntu.com/download/server
```

Project ini telah diuji pada Ubuntu Server **26.04 LTS**. Pada komputer x86-64 biasa, pilih image **64-bit PC (AMD64) server install image**.

Ubuntu Server tidak memasang antarmuka desktop secara default. Seluruh konfigurasi dilakukan melalui terminal.

## 5.2 Buat tiga VM

Buat tiga VM di VirtualBox dengan spesifikasi minimum berikut.

| Pengaturan | Nilai Minimum |
|---|---:|
| RAM | `2048 MB` |
| Penyimpanan virtual | `15 GB` |
| CPU | `1–2 core` |
| Sistem operasi | Ubuntu Server 64-bit |

Gunakan nama:

```text
No-PMO-DB
No-PMO-BE
No-PMO-FR
```

Untuk penggunaan yang lebih nyaman, alokasikan `2 core` dan penyimpanan `20–25 GB` jika resource laptop mencukupi.

## 5.3 Atur adapter jaringan

Pada setiap VM, buka:

```text
Settings > Network
```

Gunakan dua adapter:

### Adapter 1 — NAT

```text
Enable Network Adapter: aktif
Attached to: NAT
```

Fungsi NAT adalah memberikan akses internet kepada VM untuk download package.

### Adapter 2 — Host-Only Adapter

```text
Enable Network Adapter: aktif
Attached to: Host-Only Adapter
Name: VirtualBox Host-Only Ethernet Adapter
```

Fungsi Host-Only Adapter adalah membuat laptop Windows dapat berkomunikasi dengan semua VM.

## 5.4 Tambahkan port forwarding SSH

Pada setiap VM, buka:

```text
Settings > Network > Adapter 1 > Advanced > Port Forwarding
```

Tambahkan rule berikut.

| VM | Name | Protocol | Host IP | Host Port | Guest Port |
|---|---|---|---|---:|---:|
| DB | `ssh-db` | TCP | `127.0.0.1` | `2222` | `22` |
| BE | `ssh-be` | TCP | `127.0.0.1` | `2223` | `22` |
| FR | `ssh-fr` | TCP | `127.0.0.1` | `2224` | `22` |

Port dapat disesuaikan jika sudah dipakai aplikasi lain.

## 5.5 Install Ubuntu Server

Jalankan masing-masing VM menggunakan ISO Ubuntu Server.

Saat installer berjalan:

1. Pilih bahasa.
2. Pilih keyboard layout.
3. Gunakan konfigurasi jaringan default.
4. Pilih disk virtual yang sudah dibuat.
5. Buat user, misalnya:

```text
Username: syahh
```

6. Centang opsi:

```text
Install OpenSSH server
```

7. Selesaikan instalasi dan reboot VM.
8. Lepaskan ISO dari virtual optical drive jika VM kembali masuk ke installer.

## 5.6 Login dari PowerShell Windows

Buka PowerShell lalu jalankan:

```powershell
ssh -p 2222 syahh@127.0.0.1
```

Untuk backend:

```powershell
ssh -p 2223 syahh@127.0.0.1
```

Untuk frontend:

```powershell
ssh -p 2224 syahh@127.0.0.1
```

## 5.7 Cek IP Host-Only

Pada masing-masing VM jalankan:

```bash
hostname -I
```

Pastikan IP Host-Only sesuai mapping:

```text
DB : 192.168.56.102
BE : 192.168.56.103
FR : 192.168.56.104
```

Jika IP berbeda, sesuaikan konfigurasi project atau atur static IP terlebih dahulu.

---

# 6. Instalasi Docker pada Setiap VM

Lakukan langkah berikut pada **ketiga VM**.

## 6.1 Update package

```bash
sudo apt update
sudo apt upgrade -y
```

## 6.2 Install dependency repository Docker

```bash
sudo apt install ca-certificates curl -y
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
```

## 6.3 Tambahkan repository Docker

```bash
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
```

## 6.4 Install Docker Engine dan Compose plugin

```bash
sudo apt update

sudo apt install \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-buildx-plugin \
  docker-compose-plugin \
  -y
```

## 6.5 Izinkan user menjalankan Docker tanpa `sudo`

```bash
sudo usermod -aG docker $USER
```

Keluar dari SSH:

```bash
exit
```

Login kembali, lalu cek:

```bash
docker --version
docker compose version
```

---

# 7. Menyiapkan Source Code

## 7.1 Opsi A — Clone repository GitHub

Pada setiap VM:

```bash
cd ~
git clone URL_REPOSITORY_GITHUB
cd Sistem-Pengayaan-Edukasi-Sehat
```

Ganti `URL_REPOSITORY_GITHUB` dengan URL repository yang sebenarnya.

## 7.2 Opsi B — Kirim ZIP dari Windows

Contoh mengirim `database.zip` dari Windows ke VM Database:

```powershell
scp -O -P 2222 `
  "C:\PATH\database.zip" `
  syahh@127.0.0.1:/home/syahh/
```

Di VM Database:

```bash
cd ~
sudo apt install unzip -y
unzip database.zip
```

Untuk backend, gunakan port `2223`. Untuk frontend, gunakan port `2224`.

## 7.3 Siapkan file `.env`

File `.env` berisi konfigurasi sensitif dan **tidak boleh di-upload ke GitHub**.

Jika tersedia file contoh, salin:

```bash
cp .env.example .env
nano .env
```

Gunakan nilai yang sesuai deployment. Jangan menaruh password asli di dokumentasi publik.

Contoh informasi yang perlu tersedia pada konfigurasi database:

```text
Database host : 192.168.56.102
Database port : 5432
Database name : nopmo_db
Database user : nopmo_user
```

Pastikan backend mengarah ke database VM:

```text
192.168.56.102:5432
```

Pastikan frontend mengarah ke backend:

```text
http://192.168.56.103/api
```

Pastikan Chrome Extension menggunakan:

```javascript
const API_URL = "http://192.168.56.103/api/blacklist/";
const REDIRECT_URL = "http://192.168.56.104:3000/hold-on";
```

---

# 8. Menjalankan Aplikasi

Urutan menjalankan service harus mengikuti dependensi:

```text
Database -> Backend -> Frontend
```

## 8.1 Jalankan Database

Masuk ke VM Database:

```powershell
ssh -p 2222 syahh@127.0.0.1
```

Jalankan:

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat/database
docker compose up -d
```

Cek container:

```bash
docker ps
```

Pastikan container berikut aktif:

```text
nopmo_db
```

Cek kesiapan PostgreSQL:

```bash
docker exec nopmo_db pg_isready -U nopmo_user -d nopmo_db
```

Output yang diharapkan:

```text
accepting connections
```

## 8.2 Jalankan Backend

Masuk ke VM Backend:

```powershell
ssh -p 2223 syahh@127.0.0.1
```

Jalankan:

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat/backend
docker compose up -d --build
```

Cek container:

```bash
docker ps
```

Pastikan container berikut aktif:

```text
nopmo_flask
nopmo_nginx
```

Tes health endpoint:

```bash
curl -i http://localhost/health
```

Output yang diharapkan:

```text
HTTP/1.1 200 OK
```

```json
{"status":"ok"}
```

Jika tabel belum tersedia atau blacklist belum di-seed, jalankan:

```bash
docker exec nopmo_flask python init_db.py
```

> **Perhatian:** `init_db.py` melakukan cleaning dan seed ulang blacklist. Jangan menjalankannya sembarangan setelah menambahkan domain custom secara manual.

## 8.3 Jalankan Frontend

Masuk ke VM Frontend:

```powershell
ssh -p 2224 syahh@127.0.0.1
```

Jalankan:

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat/frontend
docker compose up -d --build
```

Cek:

```bash
docker ps
curl -i http://localhost:3000
```

Buka web dari browser Windows:

```text
http://192.168.56.104:3000
```

---

# 9. Pengujian Aplikasi

## 9.1 Tes backend dari VM Backend

```bash
curl -i http://localhost/health
```

Tes blacklist:

```bash
curl -i http://localhost/api/blacklist/
```

Contoh response:

```json
{
  "count": 3,
  "domains": [
    "pornhub.com",
    "nhentai.net",
    "xvideos.com"
  ]
}
```

Gunakan slash terakhir:

```text
/api/blacklist/
```

Tanpa slash terakhir, Flask dapat memberikan redirect `308 Permanent Redirect`.

## 9.2 Tes backend dari Windows

Buka PowerShell:

```powershell
curl.exe -i http://192.168.56.103/health
curl.exe -i http://192.168.56.103/api/blacklist/
```

## 9.3 Tes koneksi backend ke database

Dari VM Backend:

```bash
nc -vz 192.168.56.102 5432
```

Jika `nc` belum tersedia:

```bash
sudo apt install netcat-openbsd -y
```

---

# 10. Memasang Chrome Extension

## 10.1 Load unpacked extension

1. Buka Chrome.
2. Buka halaman:

```text
chrome://extensions
```

3. Aktifkan **Developer mode**.
4. Klik **Load unpacked**.
5. Pilih folder:

```text
extension
```

## 10.2 Reload extension

Setelah backend aktif atau setelah file extension diubah:

1. Buka:

```text
chrome://extensions
```

2. Cari extension **NoPMO Web Filter**.
3. Klik **Reload**.
4. Klik **Service worker** atau **Inspect views**.

## 10.3 Sinkronisasi blacklist manual

Pada console service worker jalankan:

```javascript
fetchAndSyncRules()
```

Cek dynamic rules:

```javascript
chrome.declarativeNetRequest.getDynamicRules(console.log)
```

Extension juga melakukan sinkronisasi otomatis secara berkala. Untuk testing, sinkronisasi manual lebih praktis karena perubahan langsung diterapkan.

---

# 11. Mengelola Database Secara Manual

## 11.1 Masuk ke PostgreSQL

Masuk ke VM Database lalu jalankan:

```bash
docker exec -it nopmo_db psql -U nopmo_user -d nopmo_db
```

Prompt akan berubah menjadi:

```text
nopmo_db=#
```

## 11.2 Lihat semua tabel

Di dalam PostgreSQL:

```sql
\dt
```

Target tabel:

```text
users
relapse_logs
blacklist_domains
```

## 11.3 Lihat struktur kolom tabel

```sql
\d users
```

```sql
\d relapse_logs
```

```sql
\d blacklist_domains
```

## 11.4 Lihat isi tabel

```sql
SELECT * FROM users;
```

```sql
SELECT * FROM relapse_logs;
```

```sql
SELECT * FROM blacklist_domains;
```

Untuk membatasi hasil:

```sql
SELECT * FROM users LIMIT 10;
```

## 11.5 Tambah domain blacklist

Contoh:

```sql
INSERT INTO blacklist_domains (domain_name)
VALUES ('example.com');
```

Agar tidak error jika domain sudah ada:

```sql
INSERT INTO blacklist_domains (domain_name)
VALUES ('example.com')
ON CONFLICT (domain_name) DO NOTHING;
```

Tambah beberapa domain sekaligus:

```sql
INSERT INTO blacklist_domains (domain_name)
VALUES
    ('example.com'),
    ('example2.com'),
    ('example3.com')
ON CONFLICT (domain_name) DO NOTHING;
```

Cek hasil:

```sql
SELECT * FROM blacklist_domains ORDER BY id;
```

## 11.6 Hapus domain blacklist

```sql
DELETE FROM blacklist_domains
WHERE domain_name = 'example.com';
```

Setelah mengubah blacklist, lakukan sinkronisasi ulang Chrome Extension:

```javascript
fetchAndSyncRules()
```

## 11.7 Simulasikan streak dummy

Untuk testing, tidak perlu menunggu beberapa hari secara nyata. Mundurkan `start_date` akun dummy.

Cari ID user:

```sql
SELECT id, email, start_date, longest_streak
FROM users;
```

Contoh simulasi streak 7 hari untuk user dengan `id = 2`:

```sql
UPDATE users
SET start_date = NOW() - INTERVAL '7 days'
WHERE id = 2;
```

Cek hasil:

```sql
SELECT id, email, start_date, longest_streak
FROM users
WHERE id = 2;
```

Simulasi 30 hari:

```sql
UPDATE users
SET start_date = NOW() - INTERVAL '30 days'
WHERE id = 2;
```

Kembalikan ke hari pertama:

```sql
UPDATE users
SET start_date = NOW()
WHERE id = 2;
```

> Menjalankan query interval 7 hari sebanyak dua kali tidak menghasilkan streak 14 hari. Query kedua hanya mengatur ulang `start_date` menjadi tujuh hari sebelum waktu eksekusi terbaru.

## 11.8 Cek riwayat relapse

```sql
SELECT *
FROM relapse_logs
ORDER BY id DESC;
```

Setelah menekan tombol relapse dari frontend, cek apakah:

1. Record baru masuk ke `relapse_logs`.
2. `streak_days` menyimpan jumlah hari sebelum relapse.
3. `start_date` pengguna kembali ke waktu saat ini.
4. `longest_streak` diperbarui jika diperlukan.

## 11.9 Keluar dari PostgreSQL

```sql
\q
```

---

# 12. Mematikan dan Menyalakan Ulang Service

## 12.1 Mematikan container

### VM Database

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat/database
docker compose down
```

### VM Backend

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat/backend
docker compose down
```

### VM Frontend

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat/frontend
docker compose down
```

## 12.2 Menyalakan ulang container

Gunakan urutan berikut:

```text
Database -> Backend -> Frontend
```

### VM Database

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat/database
docker compose up -d
```

### VM Backend

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat/backend
docker compose up -d
```

### VM Frontend

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat/frontend
docker compose up -d
```

## 12.3 Mematikan VM

Setelah container dimatikan, jalankan pada masing-masing VM:

```bash
sudo poweroff
```

---

# 13. Troubleshooting

## 13.1 Cek container aktif

```bash
docker ps
```

Cek semua container termasuk yang berhenti:

```bash
docker ps -a
```

## 13.2 Cek log backend Flask

Pada VM Backend:

```bash
docker logs nopmo_flask --tail=150
```

## 13.3 Cek log Nginx

Pada VM Backend:

```bash
docker logs nopmo_nginx --tail=100
```

## 13.4 Cek PostgreSQL

Pada VM Database:

```bash
docker exec nopmo_db pg_isready -U nopmo_user -d nopmo_db
```

## 13.5 Tes endpoint backend

```bash
curl -i http://192.168.56.103/health
curl -i http://192.168.56.103/api/blacklist/
```

## 13.6 Cari IP lama yang masih tertinggal

Pada root project:

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat

grep -R \
  "192.168.56\|100.116.57.50\|100.111.166.88\|localhost\|127.0.0.1" \
  -n .
```

## 13.7 Backend error `ModuleNotFoundError: No module named 'psycopg2'`

Tambahkan dependency:

```text
psycopg2-binary
```

ke file:

```text
backend/requirements.txt
```

Lalu rebuild:

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat/backend
docker compose down
docker compose up -d --build
```

## 13.8 Frontend gagal build karena timeout NPM

Jika muncul:

```text
npm error code EIDLETIMEOUT
npm error Idle timeout reached for host registry.npmjs.org:443
```

gunakan retry dan timeout yang lebih panjang pada Dockerfile:

```dockerfile
RUN npm config set registry https://registry.npmjs.org/ \
    && npm config set fetch-timeout 600000 \
    && npm config set fetch-retries 5 \
    && npm config set fetch-retry-mintimeout 20000 \
    && npm config set fetch-retry-maxtimeout 120000 \
    && npm ci --no-audit --progress=false
```

Jika tetap gagal, pertimbangkan registry alternatif:

```text
https://registry.npmmirror.com
```

## 13.9 `apt` terkunci saat install package

Jika muncul:

```text
Could not get lock /var/lib/dpkg/lock-frontend
```

cek:

```bash
sudo fuser /var/lib/dpkg/lock-frontend
```

Jika tidak ada output, lock sudah bebas dan instalasi dapat diulang.

Jangan langsung menghapus file lock. Cek proses update otomatis terlebih dahulu:

```bash
ps aux | grep unattended
```

---

# 14. Backup Database

Folder `database/` hanya berisi file konfigurasi project. Isi tabel PostgreSQL tersimpan dalam Docker volume dan tidak otomatis ikut masuk ketika folder di-zip.

## 14.1 Export database

Pada VM Database:

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat

docker exec nopmo_db \
  pg_dump -U nopmo_user -d nopmo_db \
  > nopmo_db_backup.sql
```

Cek file:

```bash
ls -lh nopmo_db_backup.sql
```

## 14.2 Ambil backup ke Windows

Dari PowerShell Windows:

```powershell
scp -O -P 2222 `
  syahh@127.0.0.1:/home/syahh/Sistem-Pengayaan-Edukasi-Sehat/nopmo_db_backup.sql `
  "C:\Users\ukasy\belajarCloud\tugasBesarCC\Fix\"
```

## 14.3 Restore database pada komputer lain

Backup dibuat dalam format **plain SQL** menggunakan `pg_dump`. Karena itu, proses restore menggunakan `psql`, bukan `pg_restore`.

Skenario ini digunakan ketika project dipindahkan ke komputer lain dan isi database lama ingin diterapkan kembali.

### A. Kirim file backup dari Windows ke VM Database

Pastikan file berikut tersedia di Windows:

```text
C:\Users\ukasy\belajarCloud\tugasBesarCC\Fix\nopmo_db_backup.sql
```

Buka PowerShell Windows, lalu kirim file ke VM Database:

```powershell
scp -O -P 2222 `
  "C:\Users\ukasy\belajarCloud\tugasBesarCC\Fix\nopmo_db_backup.sql" `
  syahh@127.0.0.1:/home/syahh/Sistem-Pengayaan-Edukasi-Sehat/
```

Keterangan:

```text
-O      : menggunakan mode SCP lama jika subsystem SFTP VM tidak aktif
-P 2222 : port SSH VM Database
```

### B. Jalankan container PostgreSQL

Masuk ke VM Database:

```powershell
ssh -p 2222 syahh@127.0.0.1
```

Lalu jalankan:

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat/database
docker compose up -d
```

Pastikan PostgreSQL siap:

```bash
docker exec nopmo_db \
  pg_isready -U nopmo_user -d nopmo_db
```

Output yang diharapkan:

```text
accepting connections
```

### C. Restore ke database kosong

Jika database pada komputer baru masih kosong, jalankan:

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat

docker exec -i nopmo_db \
  psql -U nopmo_user -d nopmo_db \
  < nopmo_db_backup.sql
```

Alternatif command yang setara:

```bash
cat nopmo_db_backup.sql | \
docker exec -i nopmo_db \
psql -U nopmo_user -d nopmo_db
```

### D. Restore jika tabel sudah terlanjur dibuat

Jika sebelumnya pernah menjalankan:

```bash
docker exec nopmo_flask python init_db.py
```

atau database sudah berisi tabel lama, restore langsung dapat memunculkan error seperti:

```text
relation already exists
duplicate key value violates unique constraint
```

Solusi paling aman adalah membersihkan schema lama terlebih dahulu.

Masuk ke PostgreSQL:

```bash
docker exec -it nopmo_db \
  psql -U nopmo_user -d nopmo_db
```

Di dalam PostgreSQL, jalankan:

```sql
DROP SCHEMA public CASCADE;
CREATE SCHEMA public;
GRANT ALL ON SCHEMA public TO nopmo_user;
GRANT ALL ON SCHEMA public TO public;
\q
```

Lalu restore ulang:

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat

docker exec -i nopmo_db \
  psql -U nopmo_user -d nopmo_db \
  < nopmo_db_backup.sql
```

### E. Verifikasi hasil restore

Masuk kembali ke PostgreSQL:

```bash
docker exec -it nopmo_db \
  psql -U nopmo_user -d nopmo_db
```

Cek tabel:

```sql
\dt
```

Cek isi data:

```sql
SELECT * FROM users;
SELECT * FROM relapse_logs;
SELECT * FROM blacklist_domains;
```

Keluar:

```sql
\q
```

Jika tabel, akun dummy, relapse log, dan domain blacklist tambahan muncul, restore berhasil.

### F. Urutan restore ringkas pada komputer baru

```bash
cd ~/Sistem-Pengayaan-Edukasi-Sehat/database
docker compose up -d

docker exec nopmo_db \
  pg_isready -U nopmo_user -d nopmo_db

cd ~/Sistem-Pengayaan-Edukasi-Sehat

docker exec -i nopmo_db \
  psql -U nopmo_user -d nopmo_db \
  < nopmo_db_backup.sql
```

> **Perhatian:** setelah restore berhasil, jangan langsung menjalankan `docker exec nopmo_flask python init_db.py`. Script tersebut dapat membersihkan dan seed ulang blacklist sehingga domain custom dari backup berpotensi hilang.

---

# 15. Catatan Keamanan

Jangan upload file sensitif ke GitHub:

```text
.env
password database
JWT secret key
API key
credential lainnya
```

Tambahkan `.gitignore` pada root project:

```gitignore
.env
**/.env
node_modules/
.next/
dist/
build/
__pycache__/
*.pyc
.DS_Store
```

File contoh konfigurasi boleh di-upload:

```text
.env.example
```

Gunakan placeholder, bukan credential asli.

---

## Ringkasan Command Harian

### Start service

Urutan: DB, backend, lalu frontend.

```bash
docker compose up -d
```

### Stop service

```bash
docker compose down
```

### Masuk ke PostgreSQL

```bash
docker exec -it nopmo_db psql -U nopmo_user -d nopmo_db
```

### Tes backend

```bash
curl -i http://192.168.56.103/health
curl -i http://192.168.56.103/api/blacklist/
```

### Buka frontend

```text
http://192.168.56.104:3000
```

### Sinkronisasi ulang extension

```javascript
fetchAndSyncRules()
```
