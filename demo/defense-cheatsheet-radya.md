# Cheatsheet Defense Lisan — Radya (Effective & Efficient)

> Catatan cepat siap baca untuk ujian defense lisan **CampusDesk** (Multi-Tenant IT Service Desk).

---

## Ringkasan Angka Sakti (Wajib Nempel di Kepala)
- **Tes otomatis:** `166/166` tes Vitest lulus di CI (`14` tes negatif authz; lolos *mutation testing*: `6` isolasi tenant, `9/9` workflow, `11/11` SLA).
- **Data cluster:** `27` tiket (`20` demo seed `BE-9` + `7` uji) → `usera` `15`, `userb` `12`, `appadmin` `27`; `43` baris `audit_log`.
- **Runtime & Recovery:** memori idle `28–32 MiB`/pod; start/recovery pod `7–8 detik`; DB mati pulih `5,41 detik` (`0` restart); DB restore **RTO `2,08 detik`** (4 tabel identik 100%).
- **Rightsizing & Uji Beban (20 VU):**
  - **Sebelum** (`1 replica`, `100m/500m`, `192Mi/512Mi`): `210,31 req/s`, `p50 92 ms`, `p95 192,07 ms`, CPU mentok `502m`, Mem `51 MiB`.
  - **Sesudah** (`3 replica`, `200m/1000m`, `96Mi/256Mi`, `83d9176` + hapus 1 pod): **`783,19 req/s`** (+3,7×), `p50 15,32 ms`, **`p95 76,34 ms`**, **`99,989%`** sukses (`5`×`502` dari `46.997` req, diperkuat `preStop: sleep 5`), Mem `41–45 MiB`/pod.
- **Biaya FinOps (DigitalOcean 3 VM, 2026-12-03):** **`$54/bulan`** → **`$27/unit`** (2 fakultas), **`$5,40/unit`** (10 fakultas), **`$0,108/tiket`** (500 tiket/bln), atau **`$0`** tagihan publik di CloudStack kampus.

---

## BAGIAN 1: EFFECTIVE *(5 Bukti Produk Menyelesaikan Masalah Bisnis Secara Nyata)*

### 1. Workflow Bisnis Tiket End-to-End, State Machine, & Anti *Race Condition* (`BE-4`, `BE-5`)
- **Masalah yang diselesaikan:** Di layanan TI kampus manual (chat/email), tiket sering tidak jelas statusnya, langsung ditutup tanpa pernah dikerjakan, atau dua teknisi berebut mengambil tiket yang sama.
- **Cara kerja di CampusDesk:**
  - Tiket wajib melewati alur transisi tegas: **`OPEN → ASSIGNED → IN_PROGRESS → RESOLVED → CLOSED`**.
  - Endpoint dipisah berdasarkan peran: `user` membuat tiket (`POST /api/tickets`), `operator` mengambil tiket (`POST /api/tickets/{id}/assign`) lalu mengubah status (`POST /api/tickets/{id}/status`), dan penutupan (`CLOSED`) hanya oleh pelapor atau operator.
  - Di level database, query `UPDATE` memeriksa status lama (`WHERE id = ... AND status = ...`) sehingga jika 2 operator klik *assign* bersamaan, hanya 1 yang menang (*optimistic concurrency*).
  - Validasi skema Zod menolak input tidak valid dan membuang field asing di body JSON.
- **Bukti nyata yang disebut ke dosen:**
  - Transisi ilegal (mis. `OPEN` langsung ke `RESOLVED`) ditolak **`409 Conflict`**; prioritas tidak dikenal (mis. `"SUPER"`) ditolak **`400 Bad Request`**.
  - Terbukti berjalan penuh di cluster dengan token Keycloak asli (`22` skenario uji alur & otorisasi sesuai) serta di tes otomatis CI.
- **Kalau dosen tanya:** *"Kenapa tidak ada fitur reopen atau komentar?"* → *"Sengaja kami potong di scope MVP (`PRD 01 §3.3`) agar alur inti SLA dan keamanan bisa 100% teruji sebelum defense; fitur komentar & reopen masuk backlog roadmap."*

### 2. Perhitungan & Penyimpanan Tenggat SLA Otomatis per Prioritas (`BE-3`, `BE-4`, `ADR-005`)
- **Masalah yang diselesaikan:** Kepala Unit TI butuh jaminan waktu respons dan penyelesaian yang jelas sesuai urgensi gangguan, bukan disamaratakan.
- **Cara kerja di CampusDesk:**
  - Tabel `sla_policy` menyimpan 4 prioritas (24×7, `ADR-009`):
    - **KRITIS:** respons `30 menit`, selesai `240 menit` (4 jam)
    - **TINGGI:** respons `60 menit`, selesai `480 menit` (8 jam)
    - **SEDANG:** respons `240 menit`, selesai `1440 menit` (24 jam)
    - **RENDAH:** respons `480 menit`, selesai `4320 menit` (72 jam)
  - Saat tiket dibuat (`POST /api/tickets`), sistem langsung menghitung dan **menyimpan `response_due_at` & `resolve_due_at`** di baris tiket tersebut.
  - Saat operator pertama kali `assign` (`OPEN → ASSIGNED`), kolom `first_response_at` otomatis diisi (dan hanya sekali).
- **Bukti nyata yang disebut ke dosen:**
  - Saat `usera` membuat tiket `KRITIS`, respons `201 Created` langsung mengembalikan tenggat `+30 menit` dan `+240 menit`.
  - Migrasi tabel `sla_policy` & `tickets` (`drizzle/0001`–`0002`) berjalan otomatis di CI dan cluster lengkap dengan `CHECK constraint` urutan tenggat.
- **Kalau dosen tanya:** *"Kenapa tenggat SLA disimpan saat create, bukan dihitung ulang tiap dibaca?"* → *"Supaya kalau bulan depan kebijakan SLA diubah, riwayat audit tiket bulan lalu tidak ikut berubah secara diam-diam (`ADR-005`)."*

### 3. Isolasi Multi-Tenant Aktif & Persistensi Data di PostgreSQL (`BE-2`, `BE-4`, `BE-9`, `REL-1`)
- **Masalah yang diselesaikan:** Setiap fakultas hanya boleh melihat dan melaporkan tiket unitnya sendiri, sementara Teknisi TI (`operator`) dan Kepala TI (`appadmin`) butuh melihat semua unit dari satu sistem terpusat—dan data tidak boleh hilang saat container di-restart.
- **Cara kerja di CampusDesk:**
  - Semua query pembacaan tiket wajib lewat **satu fungsi repository terpusat (`selectTickets`)** yang mewajibkan `TenantScope` dari klaim `groups` token JWT (tidak pernah dari input user).
  - Data demo diisi lewat skrip terpisah `db:seed:dev` (di luar `src/`, idempotent, dan butuh pengaman `SEED_CONFIRM=capstone` agar tidak salah menimpa DB).
  - Aplikasi bersifat *stateless* di Kubernetes sementara seluruh state disimpan di PostgreSQL 17 eksternal (`capstone-postgres`).
- **Bukti nyata yang disebut ke dosen:**
  - Dari **27 tiket** di cluster (`20` tiket demo + `7` tiket uji): `usera` hanya mendapat **15 tiket** (`0` tiket tenant-b), `userb` mendapat **12 tiket**, dan `appadmin` mendapat **27 tiket**.
  - Saat pod dihapus (`REL-1`), pod baru naik dalam **8,3 detik** dan seluruh 27 tiket tetap utuh tanpa hilang satu pun.
- **Kalau dosen tanya:** *"Apa jaminannya developer tidak lupa memfilter tenant di query baru?"* → *"Semua query tiket dikunci lewat satu fungsi `selectTickets` yang mewajibkan `TenantScope` di level TypeScript, ditambah 14 tes negatif otomatis di CI (`BE-7`)."*

### 4. Laporan SLA & Deteksi *Breach* Akurat di 3 Lapisan (`BE-6`, `BE-8`)
- **Masalah yang diselesaikan:** Kepala Unit TI perlu mengetahui secara akurat fakultas mana yang sering terlambat direspons dan berapa persentase kepatuhan SLA-nya.
- **Cara kerja di CampusDesk:**
  - *Breach* dihitung **lewat query saat dibaca** (`now > response_due_at` dan belum direspons, atau `first_response_at > response_due_at`), tanpa cron job per-pod sehingga akurat di 3 replica.
  - Endpoint `GET /api/reports/sla` mengembalikan per unit: total tiket, rata-rata waktu respons pertama (menit), jumlah *breach*, dan `% within SLA`.
  - Metrik yang sama diekspos ke Prometheus (`campusdesk_sla_breached_tickets{tenant}`) dan tampil di dasbor Grafana.
- **Bukti nyata yang disebut ke dosen:**
  - Di cluster setelah seed `BE-9`: `tenant-a` (`15` tiket, `8` *breach*, `42,9%` sesuai SLA) dan `tenant-b` (`12` tiket, `5` *breach*, `54,5%` sesuai SLA) — angka *breach* **cocok 100%** di PostgreSQL, REST API, dan `/q/metrics`.
  - Di tes otomatis dengan jam tetap (*fixed clock*), tiket `KRITIS` pada menit ke-30 belum *breach*, lalu pada **menit ke-31** langsung terdeteksi *breach* (memenuhi Quality Scenario **QS2**).
- **Kalau dosen tanya:** *"Kenapa `operator` mendapat `403` saat membuka `/api/reports/sla`?"* → *"Sesuai kontrak `PRD 01 §6`, laporan SLA adalah laporan manajerial untuk pimpinan unit (`user` untuk unitnya sendiri) dan Kepala TI (`appadmin` untuk semua unit), bukan untuk teknisi lapangan."*

### 5. Siap Pakai Lewat Web & Terverifikasi *Mutation Testing* (`BE-7`, `PD-7`)
- **Masalah yang diselesaikan:** Produk harus benar-benar bisa diakses pengguna lewat endpoint web resmi dan punya jaminan bahwa tes otomatisnya bukan sekadar "tes formalitas yang selalu hijau".
- **Cara kerja di CampusDesk:**
  - Aplikasi diekspos lewat Traefik Ingress (`http://capstone.localhost:8088`), dilengkapi dokumentasi interaktif **OpenAPI + Swagger UI** (`/q/swagger-ui` dengan tombol *Authorize* Bearer), dan dirilis otomatis lewat CI/CD + Argo CD.
  - Selama pengembangan, tim melakukan **uji mutasi (*mutation testing*)**: sengaja merusak filter tenant, transisi status, dan logika SLA di kode untuk memastikan suite Vitest benar-benar menangkap bug tersebut.
- **Bukti nyata yang disebut ke dosen:**
  - **166/166 tes otomatis Vitest** lulus di CI (rilis tag **`v0.1.0`**, commit `754ea29`).
  - Hasil uji mutasi: **`6` tes gagal** saat filter tenant dibuang, **`9/9` mutasi** tertangkap di workflow (`BE-5`), dan **`11/11` mutasi** tertangkap di laporan SLA (`BE-6`).
- **Kalau dosen tanya:** *"Kenapa tidak membuat frontend web UI?"* → *"Sesuai proposal M0, proyek difokuskan ke API-only + Swagger UI agar tenaga tim 3 orang tercurah ke kualitas kontrol cloud (CI/CD, security, observability, reliability, FinOps), bukan ke styling UI."*

---

## BAGIAN 2: EFFICIENT *(5 Bukti Hemat CPU/RAM, Biaya, & Waktu Operasional)*

### 1. Stack Runtime Ringan & Tahan *Crash-Loop* (`ADR-014`, `REL-3`)
- **Masalah yang diselesaikan:** Stack yang berat memakan banyak RAM saat *idle*, lambat saat *cold start* (memperlama pemulihan pod), dan bug koneksi DB yang tidak tertangani menyebabkan *crash-loop* yang memboroskan CPU.
- **Cara kerja di CampusDesk:**
  - Migrasi dari template Java/Quarkus ke **Node.js 24 + TypeScript (Hono + Drizzle)** dengan *multi-stage Dockerfile* berbasis **`node:24-alpine`**, sambil mempertahankan kontrak platform (`/q/health/*`, `/q/metrics`, port `8080`, format `DB_URL` JDBC).
  - Menambahkan handler `pool.on('error')` pada pool PostgreSQL agar koneksi *idle* yang terputus tidak mematikan proses Node.js.
- **Bukti nyata yang disebut ke dosen:**
  - Pemakaian memori *idle* hanya **`28–32 MiB`/pod**, waktu start/recovery pod hanya **`7–8 detik`**, dan 166 tes di CI selesai dalam `~1–2,5 menit`.
  - Saat `capstone-postgres` dimatikan lalu dinyalakan lagi (`REL-3`), pod pulih dalam **`5,41 detik`** dengan **`0` restart** (tidak terjadi *crash-loop*).
- **Kalau dosen tanya:** *"Kenapa tidak pakai Bun yang katanya lebih cepat?"* → *"Ditolak (`ADR-014`) karena runner CI bawaan paket dosen hanya menyediakan Node.js 24 + npm; memakai Bun berarti harus mengubah Dockerfile runner milik dosen."*

### 2. Rightsizing CPU & Memori Berbasis Data Uji Beban (`CAP-1`, `CAP-2`, `83d9176`)
- **Masalah yang diselesaikan:** Menebak-nebak `requests`/`limits` menyebabkan *over-provisioning* (memori terbuang percuma) atau *under-provisioning* (CPU *throttled* sehingga aplikasi melambat saat ramai).
- **Cara kerja di CampusDesk:**
  - Kami menguji setting awal (`100m/500m` CPU, `192Mi/512Mi` RAM) dengan skrip beban **20 pengguna bersamaan selama 120 detik** (`CAP-1`) sambil memantau `kubectl top pod` setiap 15 detik.
  - Berdasarkan data puncak tersebut, kami menerapkan rightsizing lewat GitOps (`capstone-gitops` commit **`83d9176`**) menjadi **`200m/1000m` CPU** dan **`96Mi/256Mi` RAM**.
- **Bukti nyata yang disebut ke dosen:**
  - Saat beban `210 req/s` (`CAP-1`), puncak memori hanya **`51 MiB`** (10% dari limit `512 MiB` — *over-provisioned*), sementara CPU mentok di **`502m`** (*throttled* di limit `500m`).
  - Rightsizing memangkas alokasi memori **50%** (`512Mi → 256Mi`, `192Mi → 96Mi`) sambil tetap memberi ruang cadangan ~5× dari puncak (`51 MiB`), dan membuka batas CPU ke `1000m`.
- **Kalau dosen tanya:** *"Kenapa limit memori tidak langsung dipress ke 64Mi?"* → *"V8 Node.js butuh ruang untuk garbage collection dan lonjakan query laporan; `256Mi` adalah titik seimbang antara hemat 50% dan aman dari `OOMKilled`."*

### 3. Lonjakan Performa 3,7× Pasca-Optimalisasi & `preStop` Anti *Retry* (`CAP-2` Uji Ulang)
- **Masalah yang diselesaikan:** Perubahan rightsizing dan penambahan replica harus dibuktikan dampaknya pada efisiensi pemrosesan trafik, sekaligus mencegah pemborosan *retry* klien saat pod diganti.
- **Cara kerja di CampusDesk:**
  - Menjalankan uji ulang **20 VU × 60 detik** pada **3 replica** hasil rightsizing (`83d9176`), sambil menghapus 1 pod secara paksa di detik ke-20.
  - Menambahkan `lifecycle.preStop: sleep 5` dan `terminationGracePeriodSeconds: 30` di `base/deployment.yaml` agar container menunggu propagasi pencabutan endpoint Service/Traefik selesai sebelum menerima `SIGTERM`.
- **Bukti nyata yang disebut ke dosen:**
  - **Sebelum** (`1 replica`, `500m`): `210,31 req/s`, `p50 = 92 ms`, `p95 = 192,07 ms`.
  - **Sesudah** (`3 replica`, `200m/1000m`, `96Mi/256Mi`): throughput melonjak ke **`783,19 req/s`** (**+3,7×**), `p50` turun ke **`15,32 ms`** (**6× lebih cepat**), **`p95 = 76,34 ms`** (**2,5× lebih cepat**), CPU merata `637m–653m` (bebas throttling), dan memori cuma **`41–45 MiB`/pod**.
  - Bahkan saat 1 pod dihapus di tengah `783 RPS`, ketersediaan tetap **`99,989%`** (hanya `5`×`502` dari `46.997` request), dan `preStop: sleep 5` ditambahkan untuk menekan 5 error *in-flight* itu menuju `0`.
- **Kalau dosen tanya:** *"Kalau lagi sepi, 3 replica itu bukannya boros?"* → *"Pemakaian idle 3 pod cuma ~90 MiB RAM total (~1% kapasitas node). Untuk produksi agar otomatis turun saat jam sepi dan naik saat sibuk, kami sudah menyiapkan evaluasi **HPA (`CAP-5`)**."*

### 4. Arsitektur Hemat & Model Biaya FinOps Transparan (`ADR-001`, `ADR-002`, `CAP-3`)
- **Masalah yang diselesaikan:** Memecah sistem kampus menjadi banyak microservices atau membuat 1 server/DB per fakultas memboroskan biaya VM dan jam kerja perawatan.
- **Cara kerja di CampusDesk:**
  - Memilih **Modular Monolith** (`ADR-001`) + **shared database, shared schema (`unit_id`)** (`ADR-002`) dalam 1 cluster sehingga banyak fakultas berbagi kapasitas compute & DB yang sama.
  - Menyusun worksheet FinOps (`CAP-3`) berbasis harga publik yang transparan (**DigitalOcean Basic Droplet**, diakses `2026-12-03`) untuk 3 VM setara lab (Control Plane 2 vCPU/4 GB `$24`, Worker 2 vCPU/2 GB `$18`, DB 1 vCPU/2 GB `$12`).
- **Bukti nyata yang disebut ke dosen:**
  - Total biaya cloud publik: **`$54/bulan`** (~Rp 864.000).
  - **Biaya per tenant:** **`$27/unit/bulan`** untuk 2 fakultas — jika melayani **10 fakultas** di infrastruktur yang sama, biaya turun jadi **`$5,40/unit/bulan`**.
  - **Biaya per tiket:** dengan asumsi 500 tiket/bulan = **`$0,108/tiket`** (~Rp 1.728/tiket).
  - Jika di-deploy di **CloudStack kampus**, tagihan bulanan cloud publik = **`$0`** (bergeser menjadi OpEx internal server/listrik kampus).
- **Kalau dosen tanya:** *"Apa yang belum masuk di hitungan $54/bulan itu?"* → *"Biaya High Availability (multi-master & replika DB akan menggandakan biaya ~2×) dan object storage backup eksternal; keduanya sudah kami catat jujur di limitasi `CAP-3`."*

### 5. Efisiensi Operasional: *Build-Once* CI/CD & Query Tanpa *Background Job* (`ADR-005`, `ADR-007`, `PD-3`, `PD-4`)
- **Masalah yang diselesaikan:** Build image berulang-ulang, deploy/rollback manual, dan *background cron job* di tiap pod membuang CPU, waktu engineer, dan rawan kesalahan.
- **Cara kerja di CampusDesk:**
  - Pipeline CI/CD menerapkan ***build once, deploy many***: image dibangun satu kali bertag **short SHA** (`754ea29d6a46`), lalu image yang sama dipakai untuk deploy maupun rollback (`PD-4`) cukup lewat `git revert` di GitOps tanpa rebuild.
  - Deteksi *breach* SLA dihitung **lewat query saat dibaca** (`ADR-005`), bukan *scheduled job* di latar belakang yang memakan CPU saat *idle* dan butuh *leader election* di 3 replica.
  - Validasi kesehatan cluster & metrik diotomasi lewat skrip (`automation/scripts/milestone-checks/observe-07.sh`, `demo-04.sh`).
- **Bukti nyata yang disebut ke dosen:**
  - Waktu delivery otomatis merge → Running memenuhi target **QS6 (`≤ 15 menit`)** tanpa `kubectl apply` manual.
  - Latihan rollback (`PD-4`) mengaktifkan kembali ReplicaSet lama (`496d0a0f10f0`) tanpa build ulang dalam **217,38 detik** lalu *roll-forward* bersih ke `754ea29d6a46`.
- **Kalau dosen tanya:** *"Kalau query breach dihitung tiap kali dibaca, apakah tidak membebani DB saat data tiket membesar?"* → *"Untuk skala ribuan tiket kampus, kami sudah pasang composite index `(unit_id, status)` di tabel `tickets` (`BE-3`) sehingga query tetap cepat (`p95 76 ms` di 783 RPS); jika nanti data jutaan baris, baru perlu paginasi atau materialized view di roadmap."*

---

## BAGIAN 3: VERSI NARASI LISAN *(Siap Ucap Saat Ditanya Dosen)*

### Narasi Soal 1 — EFFECTIVE
> **"Baik Pak/Bu. Untuk membuktikan CampusDesk benar-benar efektif menyelesaikan masalah IT Service Desk lintas fakultas—bukan cuma pod-nya menyala—ada lima bukti utama:**
>
> **Pertama, alur bisnis tiketnya berjalan utuh, ketat, dan aman dari *race condition*.** Tiket wajib lewat `OPEN → ASSIGNED → IN_PROGRESS → RESOLVED → CLOSED`. Kalau ada yang coba lompat status, sistem menolak `409 Conflict`. Di level SQL, query `UPDATE` juga mengecek status lama (`WHERE id = ... AND status = ...`), jadi kalau dua operator klik *assign* bersamaan, hanya satu yang menang. Input salah seperti prioritas tidak valid pun langsung ditolak `400` oleh skema Zod.
>
> **Kedua, perhitungan tenggat SLA berjalan otomatis dan riwayatnya stabil.** Saat tiket dibuat—misalnya prioritas `KRITIS`—sistem langsung menghitung dan menyimpan tenggat respons 30 menit dan penyelesaian 4 jam di baris tiket. Sengaja disimpan saat dibuat supaya kalau kebijakan SLA berubah di masa depan, riwayat audit tiket lama tidak ikut berubah.
>
> **Ketiga, isolasi multi-tenant dan persistensi datanya terbukti nyata di PostgreSQL.** Dari 27 tiket di cluster (20 tiket demo dari skrip seed yang idempotent & berpengaman `SEED_CONFIRM` + 7 tiket uji), `usera` (Fakultas A) cuma bisa melihat 15 tiket miliknya, `userb` (Fakultas B) 12 tiket, sedangkan `appadmin` melihat semua 27 tiket. Saat pod dihapus, seluruh 27 tiket tetap aman di PostgreSQL.
>
> **Keempat, laporan SLA dan deteksi keterlambatan (*breach*) cocok 100% di semua lapisan.** Endpoint `/api/reports/sla` memberi Kepala Unit TI data total tiket, rata-rata waktu respons, jumlah *breach*, dan persentase SLA per fakultas. Angka *breach* di database, di respons API, dan di metrik Prometheus persis sama—dan di tes otomatis dengan jam tetap (*fixed clock*), menit ke-30 belum *breach*, menit ke-31 langsung terdeteksi *breach*.
>
> **Kelima, produknya terverifikasi mendalam dan siap dipakai lewat web.** Aplikasi bisa diakses lewat Ingress `capstone.localhost` lengkap dengan Swagger UI, lulus **166 tes otomatis** di CI, dan rilis resmi `v0.1.0` lewat Argo CD. Bahkan kami menguji kualitas tesnya pakai **uji mutasi**: saat filter tenant atau aturan workflow sengaja kami rusak di kode, tesnya langsung gagal (`6` tes gagal di isolasi tenant, `9/9` di workflow, `11/11` di laporan SLA)—membuktikan tesnya benar-benar menjaga logika bisnis."

---

### Narasi Soal 2 — EFFICIENT
> **"Untuk sisi efisiensi—baik CPU/RAM, biaya, maupun waktu kerja tim—ada lima bukti terukur Pak/Bu:**
>
> **Pertama, kami memakai stack runtime yang ringan dan tahan banting.** Dari template awal Java/Quarkus, kami migrasi ke **Node.js 24 + TypeScript (Hono + Drizzle)** di image `node:24-alpine` dengan tetap menjaga kontrak platform (`/q/health`, `/q/metrics`, `DB_URL`). Hasilnya memori *idle* per pod cuma **`~30 MiB`**, start pod hanya **7 detik**, dan setelah kami perbaiki bug koneksi idle dengan `pool.on('error')`, saat DB mati dan nyala lagi pod pulih dalam `5,41 detik` dengan **`0` restart** (tidak membuang resource untuk *crash-loop*).
>
> **Kedua, kami melakukan rightsizing berbasis data uji beban nyata.** Awalnya pod memakai setting default `100m/500m` CPU dan `192Mi/512Mi` RAM. Setelah uji beban 20 pengguna bersamaan, ketahuan memori *over-provisioned*—puncaknya cuma **`51 MiB`** dari 512 MiB—sementara CPU malah mentok dan *throttled* di **`500m`**. Jadi lewat GitOps (`83d9176`) kami pangkas alokasi memori **50%** ke `96Mi/256Mi` dan naikkan CPU ke `200m/1000m`.
>
> **Ketiga, dampak efisiensinya langsung terbukti melonjak 3,7× pada uji ulang 3 replica.** Sebelumnya dengan 1 replica throughput kami `210 req/s` dengan `p95 192 ms`. Setelah rightsizing + 3 replica, throughput naik ke **`783 req/s`**, latensi `p95` turun drastis jadi **`76 ms`**, dan tiap pod cuma memakai **`41–45 MiB`** RAM. Kami juga menambahkan **`preStop: sleep 5`** di manifest agar pergantian pod saat *RollingUpdate* tidak memicu error `502` dan *retry* sia-sia dari klien.
>
> **Keempat, arsitekturnya hemat infrastruktur dan jelas hitungan FinOps-nya.** Kami memilih **Modular Monolith** dengan **shared schema** di satu cluster (bukan microservices atau 1 DB per fakultas yang boros). Dari model biaya FinOps (referensi DigitalOcean 3 VM), totalnya sekitar **$54/bulan**—untuk 2 fakultas berarti **$27/fakultas**, dan kalau berkembang ke 10 fakultas di kapasitas yang sama turun jadi **$5,40/fakultas** atau **$0,108/tiket**; kalau nanti dipindah ke CloudStack kampus, tagihan cloud publiknya jadi nol.
>
> **Kelima, hemat waktu operasional lewat otomasi *build-once* dan query ringan.** Pipeline CI/CD membangun image **sekali** bertag *short SHA* lalu dipakai ulang untuk deploy maupun rollback tanpa rebuild. Deteksi *breach* SLA juga dihitung lewat query saat dibaca—tanpa *background cron job* di tiap pod yang memakan CPU—dan kami punya skrip pengecekan otomatis (`observe-07.sh`, `demo-04.sh`) untuk memvalidasi kesehatan cluster dalam hitungan detik."
