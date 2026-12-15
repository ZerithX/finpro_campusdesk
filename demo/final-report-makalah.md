# LAPORAN TEKNIS FINAL
## Perancangan, Implementasi, dan Evaluasi Operasional CampusDesk: Sistem *IT Service Desk* Multi-Tenant Berbasis *Cloud-Native*

---

| Keterangan | Detail |
|---|---|
| **Mata Kuliah** | Modern Cloud Computing (Sistem Informasi, Semester V, 2026/2027) |
| **Trek Proyek** | IT Service: Multi-Tenant Service Desk (*Ticket → Assignment → Resolution → SLA Summary*) |
| **Tim Penyusun** | **Radya** *(Application & Data / Koordinator)* · **Anggota B** *(Platform & Delivery / Reliability)* · **Anggota C** *(Security & Operations / Capacity)* *(catatan: tambahkan NIM & nama lengkap sebelum ekspor PDF)* |
| **Repositori Utama** | `docs-finpro` (Portofolio Evidence) · `helpdesk-app` (`v0.1.0`, commit `754ea29`) · `helpdesk-gitops` (`83d9176`+) |
| **Tanggal Finalisasi** | Desember 2026 |

---

## Daftar Isi

1. [Executive Summary](#1-executive-summary)
2. [Problem & Cloud Rationale](#2-problem--cloud-rationale)
3. [Architecture](#3-architecture)
4. [Application & Data](#4-application--data)
5. [Platform & Deployment](#5-platform--deployment)
6. [Delivery Automation](#6-delivery-automation)
7. [Security](#7-security)
8. [Operations & Observability](#8-operations--observability)
9. [Reliability & Recovery](#9-reliability--recovery)
10. [Capacity & FinOps](#10-capacity--finops)
11. [Limitations & Residual Risk](#11-limitations--residual-risk)
12. [Improvement Roadmap](#12-improvement-roadmap)
- [Indeks Referensi & Bukti](#indeks-referensi--bukti)

---

## 1. Executive Summary

**CampusDesk** merupakan sistem layanan dukungan teknologi informasi terpusat (*IT Service Desk*) berarsitektur *multi-tenant* yang dirancang untuk melayani berbagai unit atau fakultas di lingkungan kampus (dengan studi kasus awal `tenant-a` untuk Fakultas A dan `tenant-b` untuk Fakultas B). Proyek ini dibangun dengan pendekatan **modular monolith** menggunakan Node.js 24, TypeScript, Hono, Drizzle ORM, PostgreSQL 17, dan Keycloak OIDC, kemudian dioperasikan pada klaster Kubernetes (`k3d`/`k3s`) melalui alur pengiriman otomatis **CI → OCI Registry → GitOps (Argo CD)** serta dipantau menggunakan Prometheus dan Grafana. Fokus utama pengembangan ini bukan pada kompleksitas antarmuka pengguna, melainkan pada pembuktian praktik rekayasa *cloud-native* secara menyeluruh dan terukur.

Seluruh kontrol wajib dari milestone **M1 sampai dengan M8** telah diuji secara langsung pada klaster lab lokal dengan hasil empiris yang terdokumentasi. Pada aspek **fungsional dan keamanan**, seluruh `166/166` pengujian otomatis Vitest lulus di pipeline CI (termasuk `14/14` uji negatif otorisasi `401`/`403`/`404`/`409`), isolasi lintas tenant secara konsisten mengembalikan `404 Not Found`, audit pada `84` commit di tiga repositori memastikan `0` *secret* asli yang bocor, serta pemindaian Trivy menunjukkan `0 CRITICAL` (dengan `32 HIGH` yang telah dianalisis dan diprioritaskan).

Pada aspek **reliabilitas dan pemulihan**, klaster mampu memulihkan pod yang dihapus dalam **8,3 detik**, Argo CD melakukan *self-heal* terhadap *configuration drift* dalam **~1–2 detik**, kegagalan basis data terdeteksi oleh *readiness probe* dalam **13,92 detik** dan pulih dalam **5,41 detik** tanpa *restart* container (`0` restart), serta prosedur *backup–restore* PostgreSQL tervalidasi **100% identik** pada keempat tabel inti dengan *Recovery Time Objective* (**RTO**) sebesar **2,08 detik** (`evidence/reliability-recovery/REL-4_restore-validasi.md`). Sementara itu, pada aspek **kapasitas dan efisiensi**, penyesuaian sumber daya (*rightsizing* ke `200m/1000m` CPU dan `96Mi/256Mi` RAM) serta penskalaan menjadi **3 replica** (`83d9176`) meningkatkan *throughput* uji beban 20 pengguna bersamaan sebesar **3,7×** menjadi **783,19 req/s** dengan latensi **p95 76,34 ms** (jauh di bawah batas SLO ≤ 500 ms) dan tingkat ketersediaan **99,989%** meski satu pod dihapus paksa di tengah beban, yang kemudian diperkuat dengan `preStop: sleep 5` untuk meminimalkan kegagalan permintaan *in-flight*.

**Kata kunci:** *Multi-Tenant, IT Service Desk, Cloud-Native, Kubernetes, GitOps, Observability, FinOps.*

---

## 2. Problem & Cloud Rationale

### 2.1 Latar Belakang Masalah

Layanan dukungan TI di lingkungan perguruan tinggi sering kali masih berjalan secara terfragmentasi melalui pesan instan, surat elektronik, atau laporan lisan. Pola operasional seperti ini menimbulkan empat persoalan utama bagi unit akademik maupun pengelola TI pusat. Pertama, permintaan bantuan mudah hilang karena tidak memiliki nomor tiket dan riwayat status yang dapat ditelusuri. Kedua, waktu respon pertama (*first response*) maupun waktu penyelesaian (*resolution*) tidak tercatat secara sistematis, sehingga kualitas layanan sulit dievaluasi secara objektif. Ketiga, tidak adanya pemisahan data yang tegas berisiko menyebabkan permintaan dari satu fakultas dapat dilihat oleh pihak fakultas lain. Keempat, Kepala Unit TI tidak memiliki ringkasan kepatuhan *Service Level Agreement* (SLA) per fakultas sebagai dasar evaluasi kinerja dan perencanaan kapasitas tim teknisi (`evidence/business/proposal.md`).

### 2.2 Rasionalitas Pendekatan *Cloud-Native*

Penerapan aplikasi pada *hosting* konvensional (misalnya satu mesin virtual tunggal dengan instalasi manual) memang cukup untuk menjalankan kode aplikasi, namun tidak menjawab kebutuhan isolasi multi-tenant yang teruji, pengiriman perubahan yang dapat diaudit, serta pemulihan yang terukur. Oleh karena itu, pendekatan *cloud-native* dipilih atas empat pertimbangan utama:

1. **Pengiriman Deterministik dan Auditabilitas (*Delivery Automation*):** Pengemasan aplikasi sebagai *immutable OCI container image* yang dibangun melalui pipeline CI dan diterapkan oleh Argo CD memastikan setiap perubahan di klaster selalu terlacak hingga ke commit Git tertentu.
2. **Pemulihan Otomatis (*Self-Healing*):** Orkestrasi Kubernetes bersama rekonsiliasi deklaratif GitOps memungkinkan layanan pulih secara otomatis apabila terjadi kegagalan pod maupun penyimpangan konfigurasi (*drift*).
3. **Observabilitas Terstandar (*Measured Service*):** Pengumpulan metrik terpadu melalui Prometheus dan Grafana menyatukan indikator kesehatan teknis (`UP/DOWN`, persentase non-5xx, latensi p95) dengan indikator bisnis (jumlah tiket yang melanggar SLA per fakultas).
4. **Portabilitas Infrastruktur:** Pemisahan kontrak aplikasi dari infrastruktur lokal memungkinkan beban kerja dipindahkan dari klaster lab `k3d` menuju infrastruktur VM IaaS kampus (Apache CloudStack) tanpa mengubah kode sumber aplikasi (`evidence/business/proposal.md`, `evidence/business/approval.md`).

### 2.3 Batasan Ruang Lingkup

Agar waktu pengerjaan difokuskan pada pembuktian praktik rekayasa *cloud* secara mendalam, domain aplikasi sengaja dibatasi pada layanan inti berbasis REST API dan Swagger UI tanpa pengembangan antarmuka *frontend* terpisah. Fitur di luar ruang lingkup mencakup sistem notifikasi eksternal, integrasi SSO kampus, kalender jam kerja SLA, aplikasi *mobile*, serta penggunaan *message broker* (`docs/PRD_CampusDesk.md`).

---

## 3. Architecture

### 3.1 Gaya Arsitektur dan Topologi Sistem

CampusDesk mengadopsi gaya arsitektur **modular monolith** (`ADR-001`), yakni satu unit *deployable* yang diorganisasi secara internal ke dalam modul domain terpisah (`units`, `tickets`, `sla`, `reports`, dan `audit`). Keputusan ini diambil karena ukuran domain yang relatif kecil (lima entitas inti) tidak membutuhkan kompleksitas jaringan dan transaksi terdistribusi ala *microservices*. Dengan demikian, tim dapat memusatkan upaya pada ketangguhan operasi *cloud*, observabilitas, dan keamanan.

Pada lingkungan lab lokal, beban kerja aplikasi berjalan di dalam klaster Kubernetes `k3d` beranggotakan dua node (`k3d-capstone-server-0` dan `k3d-capstone-agent-0`), sementara layanan pendukung—PostgreSQL 17 (`ADR-008`), Keycloak OIDC (`ADR-012`), Gitea, OCI Registry, Prometheus, dan Grafana (`ADR-015`)—dijalankan pada jaringan Docker bersama `capstone-net`. Penempatan PostgreSQL di luar klaster dipilih agar data persisten tidak ikut terhapus apabila klaster lab perlu dibangun ulang.

![Gambar 1. Arsitektur Runtime Lingkungan Lab CampusDesk](../architecture/diagrams/02a-lab-runtime.png)

*Gambar 1. Arsitektur runtime CampusDesk pada lingkungan lab lokal (`architecture/diagrams/02a-lab-runtime.png`), memperlihatkan jalur lalu lintas dari Ingress Traefik ke klaster Kubernetes serta koneksi ke layanan eksternal pada jaringan `capstone-net`.*

Alur pemrosesan permintaan inti, mulai dari validasi token OIDC hingga penegakan ruang lingkup tenant di lapisan repositori, digambarkan pada Gambar 2. Validasi autentikasi dan otorisasi dilakukan sepenuhnya di sisi *backend*, sehingga permintaan langsung melalui klien HTTP seperti `curl` tetap tunduk pada kebijakan keamanan yang sama.

![Gambar 2. Alur Pemrosesan Permintaan Pembuatan Tiket](../architecture/diagrams/03-request-flow.png)

*Gambar 2. Alur permintaan pembuatan tiket dan isolasi multi-tenant pada CampusDesk (`architecture/diagrams/03-request-flow.png`).*

### 3.2 Batas Kepercayaan, Batas Kegagalan, dan Keputusan Arsitektur (ADR)

Untuk memetakan permukaan serangan serta dampak kegagalan antar komponen, arsitektur CampusDesk mendefinisikan **7 Trust Boundary (`B1–B7`)** dan **7 Failure Boundary (`F1–F7`)** yang seluruhnya ditautkan ke bukti pengendalian aktual pada `architecture/boundaries.md` serta `evidence/security/SEC-5_boundaries-kontrol.md`. Seluruh **15 Architecture Decision Records (`ADR-001` s.d. `ADR-015`)** pada direktori `decisions/` berstatus **Diterima**. Tabel 1 merangkum keputusan-keputusan arsitektur yang paling berpengaruh terhadap desain dan operasional sistem.

**Tabel 1. Ringkasan Keputusan Arsitektur Kunci (ADR)**

| ID | Keputusan Arsitektur | Alasan Utama | Status |
|---|---|---|---|
| `ADR-001` | Modular monolith (bukan microservices) | Domain kecil (5 entitas); fokus pada rekayasa operasi cloud tanpa overhead distribusi | Diterima |
| `ADR-002` | *Shared database, shared schema* + `unit_id` | Efisien untuk banyak unit kampus; isolasi ditegakkan terpusat di kode & diuji negatif | Diterima |
| `ADR-003` | Tenant dari klaim `groups` OIDC; akses lintas tenant → `404` | Mencegah pemalsuan tenant dari input user dan mencegah kebocoran eksistensi ID tiket | Diterima |
| `ADR-005` | Tenggat SLA dihitung & disimpan saat tiket dibuat | Perubahan kebijakan SLA tidak mengubah kontrak tiket lama; aman untuk multi-replica | Diterima |
| `ADR-008` | PostgreSQL 17 di luar klaster Kubernetes | Menjaga persistensi data saat klaster lab dibangun ulang dan sesuai paket lab dosen | Diterima |
| `ADR-011` | Desain 3 environment dalam 1 klaster (lab hanya `dev`) | Overlay `staging` & `prod` dipotong per 23 Nov demi kedalaman pembuktian di `dev` | Diterima |
| `ADR-012` | Pemisahan `OIDC_ISSUER` dan `OIDC_TOKEN_ISSUER` | Menjembatani perbedaan hostname internal klaster (`keycloak:8080`) vs host (`localhost:8081`) | Diterima |
| `ADR-014` | Substitusi stack ke Node.js 24 + TypeScript (Hono + Drizzle) | Mempercepat iterasi backend & pengujian otomatis tanpa mengurangi kapabilitas wajib | Diterima |
| `ADR-015` | Scrape Prometheus via Service NodePort `30081` | Memungkinkan Prometheus eksternal di `capstone-net` men-scrape metrik `/q/metrics` | Diterima |

---

## 4. Application & Data

### 4.1 Alur Kerja Tiket dan Konkurensi Optimistik

Proses penanganan insiden TI diimplementasikan sebagai *state machine* deterministik dengan urutan status `OPEN → ASSIGNED → IN_PROGRESS → RESOLVED → CLOSED` (ditambah jalur *reopen* dari `RESOLVED` ke `IN_PROGRESS` oleh pelapor). Untuk mencegah *race condition* ketika beberapa permintaan mencoba mengubah status tiket yang sama secara bersamaan, setiap operasi pembaruan status menyertakan pemeriksaan status lama langsung pada pernyataan SQL `UPDATE` (*optimistic concurrency control*). Apabila transisi yang diminta tidak valid atau status telah berubah oleh permintaan lain, sistem secara tegas menolak permintaan dengan kode `409 Conflict` (`evidence/application-data/BE-3_BE-4_tiket-cluster.md`).

### 4.2 Kebijakan dan Perhitungan SLA

Setiap tiket yang dibuat secara otomatis memperoleh tenggat respon pertama (`response_due_at`) dan tenggat penyelesaian (`resolve_due_at`) berdasarkan tabel `sla_policy` yang berlaku secara 24×7 (`ADR-009`). Penyimpanan kedua nilai tenggat pada saat pembuatan tiket (`ADR-005`) menjamin bahwa pembaruan kebijakan SLA di masa depan tidak merusak perhitungan historis tiket yang sudah terbit. Sementara itu, status pelanggaran (*breach*) dan laporan kepatuhan SLA dihitung secara *real-time* melalui kueri basis data tanpa bergantung pada *background scheduler*, sehingga logika tetap konsisten saat aplikasi dijalankan dalam banyak replika.

**Tabel 2. Kebijakan SLA CampusDesk (`sla_policy`, Berlaku 24×7)**

| Prioritas | Target Respon Pertama | Target Penyelesaian | Contoh Kasus Penggunaan |
|---|---|---|---|
| `KRITIS` | 30 menit | 240 menit (4 jam) | Gangguan jaringan satu gedung saat ujian berlangsung |
| `TINGGI` | 60 menit (1 jam) | 480 menit (8 jam) | Laboratorium komputer tidak dapat melakukan proses login |
| `SEDANG` | 240 menit (4 jam) | 1.440 menit (24 jam) | Kerusakan perangkat printer pada unit administrasi |
| `RENDAH` | 480 menit (8 jam) | 4.320 menit (72 jam) | Permintaan instalasi perangkat lunak standar |

### 4.3 Isolasi Multi-Tenant, Migrasi, dan Seed Data

Sesuai `ADR-002` dan `ADR-003`, seluruh data tiket antar fakultas disimpan dalam skema bersama dengan kolom kunci `unit_id`. Untuk mencegah kelalaian pengembang yang lupa menambahkan klausa filter tenant, seluruh akses baca tiket diarahkan melalui satu fungsi repositori terpusat (`selectTickets`) yang mewajibkan parameter `TenantScope` hasil ekstraksi token JWT.

Pengelolaan skema basis data menggunakan migrasi Drizzle (`drizzle/0000`–`0002`) yang dilengkapi *PostgreSQL advisory lock*. Penggunaan *advisory lock* ini sangat krusial pada skenario penskalaan multi-replica agar tiga pod yang menyala bersamaan tidak saling bertabrakan saat menjalankan migrasi. Untuk kebutuhan demonstrasi dan pengujian, skrip *seed* `db:seed:dev` (`BE-9`) yang bersifat *idempotent* dan dilindungi pagar pengaman `SEED_CONFIRM` mengisi 20 tiket demo ke klaster (menghasilkan total 27 tiket terverifikasi: 15 milik `usera`, 12 milik `userb`, dan seluruh 27 tiket dapat dilihat `appadmin`; bukti di `evidence/application-data/BE-9_seed-cluster.md` dan `M2_persistensi-hapus-pod.md`). Seluruh kontrak endpoint didokumentasikan secara interaktif melalui Swagger UI seperti terlihat pada Gambar 3.

![Gambar 3. Antarmuka Dokumentasi OpenAPI / Swagger UI pada Klaster](../evidence/application-data/p13/cluster-swagger.png)

*Gambar 3. Dokumentasi REST API CampusDesk melalui Swagger UI yang berjalan langsung pada klaster Kubernetes (`evidence/application-data/p13/cluster-swagger.png`).*

---

## 5. Platform & Deployment

### 5.1 Pengemasan Container dan Topologi Workload

Aplikasi CampusDesk dikemas menggunakan *multi-stage Dockerfile* berbasis `node:24-alpine` untuk memisahkan dependensi *build* dari lingkungan *runtime* serta dijalankan sebagai pengguna non-root demi membatasi dampak jika terjadi kompromi proses di dalam container. Pada klaster Kubernetes, beban kerja `capstone-app` dijalankan di namespace `capstone` dengan **3 replica** yang tersebar pada dua node (`k3d-capstone-server-0` dan `k3d-capstone-agent-0`) menggunakan *immutable image tag* `754ea29d6a46` (`evidence/platform/PD-2_workload.md`).

### 5.2 Health Probes, Graceful Shutdown, dan Alokasi Sumber Daya

Untuk memastikan lalu lintas pengguna hanya diarahkan ke instans yang benar-benar siap melayani transaksi, Deployment dilengkapi dua *probe* kesehatan: `readinessProbe` pada endpoint `/q/health/ready` yang secara aktif memverifikasi konektivitas basis data melalui kueri `SELECT 1`, serta `livenessProbe` pada `/q/health/live` untuk mendeteksi kebuntuan proses aplikasi. Selain itu, pasca pengujian beban dengan simulasi penghapusan pod, ditambahkan *lifecycle hook* `preStop: sleep 5` (dengan `terminationGracePeriodSeconds: 30`) guna memberi jeda bagi Traefik Ingress memperbarui daftar *endpoint* sebelum container berhenti, sehingga error permintaan *in-flight* dapat ditekan.

Setelah melalui proses *rightsizing* (`83d9176`), setiap pod dikonfigurasi dengan `requests: 200m CPU / 96Mi RAM` dan `limits: 1000m CPU / 256Mi RAM` (`evidence/platform/PD-2_probes-resources.md`). Pemisahan konfigurasi non-sensitif dan kredensial diterapkan secara ketat sesuai `ADR-006`: parameter lingkungan disimpan pada `ConfigMap` (`capstone-app-config`) di repositori GitOps, sedangkan kredensial basis data dan rahasia aplikasi disimpan pada `Secret` (`capstone-app-secret`) yang dibuat langsung di klaster melalui `kubectl` tanpa pernah menyertakan nilai asli di Git (`evidence/platform/PD-2_configmap.md`).

---

## 6. Delivery Automation

### 6.1 Pemisahan Repositori dan Pipeline CI

Otomasi pengiriman dibangun di atas pemisahan tegas antara repositori kode sumber (`capstone-app`) dan repositori deklaratif klaster (`capstone-gitops`). Setiap *push* ke cabang utama memicu pipeline CI pada Gitea Actions (`.gitea/workflows/ci.yml`) yang menjalankan rangkaian tahapan terverifikasi: instalasi deterministik (`npm ci`), pemeriksaan tipe statis (`typecheck`), eksekusi `166` pengujian otomatis Vitest, pembangunan *container image* bertag **short SHA** (`754ea29d6a46`), pemindaian kerentanan menggunakan Trivy, pengunggahan *image* ke *registry* lokal (`registry:5000`), serta pembaruan otomatis `newTag` pada repositori `capstone-gitops`. Pipeline CI sengaja tidak diberi akses `kubectl apply` ke klaster; seluruh penerapan konfigurasi dilakukan secara *pull-based* oleh Argo CD.

![Gambar 4. Eksekusi Pipeline CI pada Gitea Actions](../evidence/delivery/Ci_ijo.png)

*Gambar 4. Status eksekusi pipeline CI Gitea Actions yang menuntaskan pengujian otomatis, pembangunan image, pemindaian Trivy, dan pembaruan repositori GitOps (`evidence/delivery/Ci_ijo.png`).*

![Gambar 5. Status Sinkronisasi dan Kesehatan Aplikasi pada Argo CD](../evidence/delivery/p13/07_argoCD(#4).png)

*Gambar 5. Tampilan Argo CD menunjukkan status rekonsiliasi `Synced` dan `Healthy` terhadap manifest di repositori GitOps (`evidence/delivery/p13/07_argoCD(#4).png`).*

### 6.2 Traceability, Uji Rollback, dan Penyesuaian Ruang Lingkup

Keterlacakan penuh (*end-to-end traceability*) telah dibuktikan dari commit `754ea29` (`v0.1.0`) → CI run #13 → image `754ea29d6a46` beserta *digest* SHA-256 → commit GitOps → sinkronisasi Argo CD → objek ReplicaSet di klaster dalam waktu di bawah target 15 menit (`QS6`; bukti di `evidence/delivery/PD-3_traceability-qs6.md` dan `PD-7_tag-rilis.md`). Kemampuan pemulihan rilis melalui GitOps juga dibuktikan melalui commit *rollback* `f928574` yang mengembalikan image dari `754ea29d6a46` ke `496d0a0f10f0` dalam waktu **217,38 detik**, dilanjutkan dengan *roll-forward* `c7276dd` kembali ke `754ea29d6a46` (`evidence/delivery/PD-4_rollback-gitops.md`). Adapun overlay `staging` dan `prod` telah dipotong dari implementasi lab per 23 November sesuai `ADR-011` dan dipertahankan sebagai dokumentasi desain.

---

## 7. Security

### 7.1 Manajemen Identitas (IAM) dan Validasi Token

Autentikasi pengguna dikelola secara terpusat oleh Keycloak menggunakan protokol OpenID Connect (OIDC). Aplikasi memvalidasi tanda tangan kriptografis JWT RS256 terhadap JWKS `keycloak:8080`, sekaligus memeriksa klaim `iss`, masa berlaku `exp`, dan *authorized party* `azp`. Konfigurasi realm `capstone` beserta *Group Membership mapper* untuk menyematkan klaim `groups` telah diekspor tanpa nilai rahasia ke `evidence/security/keycloak/realm-capstone.json` (`evidence/security/SEC-1_isi-token.md`).

### 7.2 Matriks Otorisasi dan Pengujian Negatif

Penegakan kontrol akses berbasis peran (*role*) dan ruang lingkup tenant diuji pada dua lapisan sekaligus: suite pengujian otomatis Vitest (`14/14` tes negatif lulus) dan pengujian `curl` manual terhadap klaster menggunakan token Keycloak asli (`evidence/security/SEC-2_matriks-authz.md`). Seluruh kasus akses tidak sah ditolak secara konsisten sebagaimana dirangkum pada Tabel 3. Khusus akses lintas tenant oleh peran `user`, sistem mengembalikan `404 Not Found` alih-alih `403 Forbidden` agar tidak membocorkan informasi apakah suatu ID tiket eksis di fakultas lain (`ADR-003`). Sementara itu, akses lintas tenant oleh `operator` diizinkan dengan pencatatan atomik ke tabel `audit_log` (`ADR-004`).

**Tabel 3. Ringkasan Matriks Otorisasi dan Hasil Verifikasi (`SEC-2` / `BE-7`)**

| Aktor | Skenario Permintaan | Kode Harapan | Hasil Vitest | Hasil `curl` Klaster |
|---|---|---|---|---|
| Anonim (tanpa token) | Akses seluruh endpoint `/api/*` | `401 Unauthorized` | Lulus (8/8 kasus) | `HTTP 401` |
| `usera` (`tenant-a`) | `GET /api/tickets/{id}` milik `tenant-b` | `404 Not Found` | Lulus | `HTTP 404` |
| `userb` (`tenant-b`) | `GET /api/tickets/{id}` milik `tenant-a` | `404 Not Found` | Lulus | Terverifikasi di suite |
| `usera` / `userb` | `POST /api/tickets/{id}/assign` | `403 Forbidden` | Lulus (2/2 kasus) | `HTTP 403` |
| `operator` | `GET` & `POST .../assign` tiket `tenant-a` / `tenant-b` | `200 OK` (+ `audit_log`) | Lulus (2/2 kasus) | `HTTP 200` |

### 7.3 Pemindaian Kerentanan dan Kebersihan Secret

Pemindaian container image `754ea29d6a46` menggunakan Trivy `0.76.0` menghasilkan **0 temuan CRITICAL** dan **32 temuan HIGH** yang terdiri atas 7 paket sistem operasi Alpine dan 25 dependensi CLI `npm`/Node (`evidence/security/SEC-3_trivy-analisis.md`). Temuan tersebut telah diprioritaskan menjadi tiga kelompok mitigasi (termasuk penghapusan CLI `npm` pada *stage runtime* dan pembaruan *base image*). Selain itu, audit riwayat Git (`git log -p --all`) terhadap seluruh **84 commit** di tiga repositori memastikan **0 secret asli** yang pernah tersimpan di sistem kontrol versi (`evidence/security/SEC-4_review-secret.md`).

---

## 8. Operations & Observability

Observabilitas CampusDesk dibangun dengan pola *dashboard as code*. Prometheus men-scrape endpoint `/q/metrics` milik aplikasi melalui Service NodePort `30081` (`ADR-015`). Seluruh metrik divisualisasikan pada dasbor Grafana **`CampusDesk — Service Health` v2** (`evidence/observability/grafana/campusdesk-service-health.json`) yang memuat 12 panel, menggabungkan indikator teknis (`UP/DOWN`, persentase non-5xx, latensi p95, penggunaan memori RSS, dan *event loop lag*) bersama dua panel bisnis (*Tiket breach SLA per unit* dan *Tiket baru dibuat*, `evidence/observability/OPS-3_panel-bisnis.md`) seperti ditunjukkan pada Gambar 6.

![Gambar 6. Dasbor Observabilitas Grafana CampusDesk](../evidence/observability/p13/grafana-observability-metrics.png)

*Gambar 6. Dasbor Grafana `CampusDesk — Service Health` yang menampilkan metrik ketersediaan, latensi, sumber daya runtime, dan indikator bisnis SLA (`evidence/observability/p13/grafana-observability-metrics.png`).*

Untuk menghubungkan pemantauan dengan target kualitas operasional, tim menetapkan tiga *Service Level Indicator* (SLI) dan *Service Level Objective* (SLO) beserta kueri PromQL-nya (`evidence/observability/OPS-1_sli-slo.md`). Perbandingan antara target dan hasil pengukuran aktual disajikan pada Tabel 4.

**Tabel 4. Definisi SLI, Target SLO, dan Hasil Pengukuran Aktual (`OPS-1`)**

| SLI | Target SLO | Pengukuran Aktual | Keterangan |
|---|---|---|---|
| Ketersediaan (`/api/*` non-5xx, jendela 5m) | ≥ 99% | `100%` (normal) / `99,989%` (chaos hapus pod) | Mengecualikan `/q/*` dan respons `4xx` |
| Latensi (`/api/*` p95, jendela 5m) | ≤ 500 ms | `6,65 ms` (normal) / `76,34 ms` (beban 783 RPS) | Jauh di bawah ambang batas SLO |
| Kepatuhan SLA Bisnis | ≥ 95% | Terukur via `/api/reports/sla` & gauge Prometheus | Seed demo sengaja memuat tiket *breach* |

Sebagai panduan respons insiden bagi operator, telah disusun dokumen *runbook* (`evidence/observability/OPS-2_runbook.md`) yang mencakup dua skenario utama: prosedur triase dan pemulihan saat layanan berstatus `DOWN` (divalidasi memakai studi kasus `REL-3`) serta langkah investigasi ketika persentase kepatuhan SLA bisnis mengalami penurunan.

---

## 9. Reliability & Recovery

Ketahanan layanan tidak diklaim secara teoretis, melainkan diuji melalui empat skenario injeksi kegagalan dan pemulihan langsung pada klaster lab (`evidence/reliability-recovery/`). Pengujian dirancang untuk memvalidasi *Quality Scenarios* terkait ketersediaan (`QS3`), deteksi kegagalan (`QS7`), dan pemulihan data (`QS5`). Tabel 5 merangkum seluruh hasil eksperimen tersebut.

**Tabel 5. Hasil Eksperimen Reliabilitas dan Pemulihan pada Klaster Lab**

| Kode Uji | Skenario Eksperimen | Hasil Terukur | Target | Bukti |
|---|---|---|---|---|
| **REL-1** | Penghapusan paksa pod aplikasi | Pod pengganti siap dalam **8,3 detik**; seluruh 27 tiket tetap utuh | ≤ 60 detik (`QS3`) | `REL-1_hapus-pod.md` |
| **REL-2** | Simulasi *drift* manual (`kubectl scale`) | Argo CD melakukan *self-heal* kembali ke konfigurasi Git dalam **~1–2 detik** | Otomatis ke Git | `REL-2_drift-self-heal.md` |
| **REL-3** | Penghentian dan penyalaan ulang PostgreSQL | *Readiness* turun dalam **13,92 detik** (`503`), Prometheus `up=0` < 1m, pulih **5,41 detik** (**0 restart**) | Deteksi ≤ 1m (`QS7`) | `REL-3_db-mati.md` |
| **REL-4/5** | *Backup* (`pg_dump`) → *Restore* → Validasi | Berkas `17.200 B` dipulihkan ke `capstone_restore_validation` dalam **RTO 2,08 detik**; 4 tabel (`units`: 2, `sla_policy`: 4, `tickets`: 27, `audit_log`: 43) **identik 100%** | RTO ≤ 30m (`QS5`) | `REL-4_restore-validasi.md` |

Hasil uji `REL-3` menunjukkan nilai penting dari pemisahan `readinessProbe` dan `livenessProbe`: ketika basis data berhenti, Kubernetes hanya mengeluarkan pod dari daftar tujuan lalu lintas tanpa melakukan siklus *restart* yang tidak perlu (`0 restart`), sehingga layanan langsung kembali sehat dalam 5,41 detik begitu basis data aktif kembali. Sementara itu, `REL-4/5` membuktikan bahwa prosedur pemulihan data benar-benar dapat dijalankan dan diverifikasi keutuhan barisnya, bukan sekadar menyimpan berkas cadangan.

---

## 10. Capacity & FinOps

### 10.1 Uji Beban dan *Rightsizing* Sumber Daya

Evaluasi kapasitas dilakukan dengan menyimulasikan 20 pengguna virtual bersamaan (*concurrent virtual users*) terhadap klaster lab (`evidence/capacity-finops/CAP-1_uji-beban.md`). Pada konfigurasi awal (`1 replica`, `requests/limits` CPU `100m/500m`, RAM `192Mi/512Mi`), pengujian memperlihatkan dua ketidakseimbangan: penggunaan CPU menyentuh batas atas `502m` sehingga mengalami *CPU throttling*, sementara alokasi memori justru berlebihan karena pemakaian puncak hanya `51Mi`.

Berdasarkan temuan tersebut, dilakukan *rightsizing* menjadi `200m/1000m` CPU dan `96Mi/256Mi` RAM disertai penskalaan horizontal menjadi **3 replica** (`83d9176`), lalu diuji ulang sambil menghapus paksa satu pod di tengah beban (`evidence/capacity-finops/CAP-2_rightsizing.md`, `CAP-2_uji-ulang-3replica.md`). Perbandingan hasil keduanya ditampilkan pada Tabel 6.

**Tabel 6. Perbandingan Kinerja Uji Beban (20 Pengguna Bersamaan) Sebelum dan Sesudah *Rightsizing***

| Metrik Kinerja | Sebelum (`1 replica`, `100m/500m`, `192Mi/512Mi`) | Sesudah (`3 replica`, `200m/1000m`, `96Mi/256Mi` + hapus 1 pod) |
|---|---|---|
| *Throughput* | `210,31 req/s` (`25.240` req / 120s) | **`783,19 req/s`** (`46.997` req / 60s, naik **3,7×**) |
| Latensi `p50` / `p95` | `92,00 ms` / `192,07 ms` | **`15,32 ms`** / **`76,34 ms`** (**2,5× lebih cepat**) |
| Ketersediaan | `100%` (tanpa injeksi kegagalan) | **`99,989%`** (`5`×`502` saat 1 pod dihapus; diperkuat `preStop`) |
| CPU / Memori Puncak per Pod | `502m` (*throttled*) / `51Mi` (boros) | `637m–653m` (bebas *throttling*) / `41–45Mi` (hemat 50% alokasi) |

### 10.2 Model Biaya FinOps

Untuk mengukur efisiensi ekonomi layanan, disusun model estimasi biaya berbasis spesifikasi setara klaster lab menggunakan harga referensi *DigitalOcean Basic Droplet* per 3 Desember 2026 (`evidence/capacity-finops/CAP-3_model-biaya.md`). Tiga mesin virtual yang dibutuhkan—Control Plane (`2 vCPU / 4 GB`, \$24), Worker (`2 vCPU / 2 GB`, \$18), dan Basis Data (`1 vCPU / 2 GB`, \$12)—menghasilkan total biaya infrastruktur sebesar **\$54/bulan** (~Rp 864.000). Dengan arsitektur *multi-tenant*, biaya per fakultas adalah **\$27/unit/bulan** untuk 2 fakultas, dan turun secara proporsional menjadi **\$5,40/unit/bulan** apabila melayani 10 fakultas, atau setara **\$0,108/tiket** (dengan asumsi 500 tiket/bulan). Apabila dideploy pada infrastruktur *private cloud* **CloudStack kampus**, tagihan *cloud* publik menjadi **\$0** karena biaya bergeser menjadi pengeluaran operasional (OpEx) internal universitas.

---

## 11. Limitations & Residual Risk

Sesuai prinsip transparansi rekayasa dan gerbang kualitas proyek, terdapat empat keterbatasan dan risiko sisa yang secara sadar dicatat tanpa klaim berlebihan (*overclaim*):

1. **Single Point of Failure dan Backup Manual pada PostgreSQL (`REL-4`, `ADR-008`):** Basis data masih berjalan sebagai satu container tunggal tanpa replikasi *High Availability* (HA). Selain itu, proses *backup* masih dieksekusi secara manual, sehingga *Recovery Point Objective* (RPO) sangat bergantung pada kedisiplinan operator.
2. **Keamanan Jaringan Lab dan Hak Akses Superuser DB (`SEC-5`):** Lalu lintas HTTP pada lingkungan lab belum dilindungi TLS dan Ingress ter-publish pada `0.0.0.0:8088` (`T11`). Aplikasi juga masih terhubung ke PostgreSQL menggunakan pengguna *superuser* (`T6`/`SEC-7` belum diterapkan), runner CI memiliki akses ke *Docker socket* host, dan kredensial `GITOPS_PASSWORD` memberikan hak ubah penuh terhadap konfigurasi deployment.
3. **Keterbatasan Observabilitas Multi-Replica (`ADR-015`):** Mekanisme *scrape* Prometheus melalui satu Service NodePort hanya mengambil sampel dari satu pod secara acak ketika jumlah replika lebih dari satu (`replicas = 3`). Selain itu, sistem belum dilengkapi agregasi log terpusat (seperti Loki) maupun mekanisme *alerting* otomatis.
4. **Ruang Lingkup yang Dipotong:** Overlay lingkungan `staging` dan `prod`, fitur komentar tiket, paginasi daftar tiket, kalender jam kerja SLA, serta implementasi langsung *Horizontal Pod Autoscaler* (HPA, `CAP-5`) berada di luar implementasi klaster lab saat ini.

---

## 12. Improvement Roadmap

Untuk membawa CampusDesk dari lingkungan lab lokal menuju kesiapan produksi kampus, pengembangan lanjutan dibagi ke dalam dua tahap prioritas (`evidence/capacity-finops/CAP-4_CAP-5_roadmap-hpa.md`):

### 12.1 Jangka Pendek (Penguatan Keamanan dan Operasional)
1. **Hardening Basis Data dan Transportasi:** Menerapkan peran basis data *non-superuser* berhak akses minimal (`SEC-7`) serta mengaktifkan terminasi TLS pada *Load Balancer* / Ingress produksi.
2. **Otomasi Pencadangan:** Menjadwalkan *backup* harian PostgreSQL otomatis menuju *object storage* terpisah disertai rutinitas uji *restore* berkala agar RPO dapat ditetapkan secara terukur.
3. **Pengurangan Permukaan Kerentanan Image:** Memperbarui *base image* `node:24-alpine` (`apk upgrade`) dan menghapus CLI `npm` pada tahap *runtime* untuk memangkas temuan HIGH pada pemindaian Trivy (`SEC-3`).

### 12.2 Jangka Menengah (Migrasi CloudStack dan Skala Produksi)
4. **Migrasi ke 3 VM Linux Apache CloudStack:** Mengganti `k3d` dengan klaster `k3s` pada mesin virtual terpisah, menggunakan *Load Balancer* dengan TLS, serta memindahkan PostgreSQL ke *Block Volume* terisolasi—dengan tetap mempertahankan *image*, repositori, pipeline CI, Argo CD, dan manifest Kustomize yang sama (Gambar 7). Pada tahap ini juga diaktifkan overlay `staging`/`prod`, penskalaan otomatis **HPA (`CAP-5`)**, dan Prometheus *Kubernetes Service Discovery* (`ServiceMonitor`) untuk mengatasi keterbatasan *scrape* multi-replica.
5. **Kelengkapan Fitur Produk:** Menambahkan komentar tiket, paginasi daftar tiket, dukungan kalender jam kerja pada perhitungan SLA, agregasi log terpusat, serta *alerting* otomatis.

![Gambar 7. Rancangan Target Migrasi ke Private Cloud Apache CloudStack](../architecture/diagrams/04-cloudstack-target.png)

*Gambar 7. Rancangan arsitektur target migrasi CampusDesk pada 3 VM Linux Apache CloudStack (`architecture/diagrams/04-cloudstack-target.png`).*

---

## Indeks Referensi & Bukti

Seluruh klaim dan metrik pada laporan ini merujuk langsung pada artefak terverifikasi di dalam repositori submission:
- **Bisnis & Proposal:** `evidence/business/proposal.md`, `evidence/business/approval.md`
- **Arsitektur & ADR:** `architecture/architecture.md`, `architecture/boundaries.md`, `architecture/quality-scenarios.md`, `decisions/ADR-001` s.d. `ADR-015`
- **Aplikasi & Data:** `evidence/application-data/BE-2_auth-cluster.md`, `BE-3_BE-4_tiket-cluster.md`, `BE-9_seed-cluster.md`, `M2_persistensi-hapus-pod.md`
- **Platform & Delivery:** `evidence/platform/PD-2_*.md`, `evidence/delivery/PD-3_traceability-qs6.md`, `PD-4_rollback-gitops.md`, `PD-7_tag-rilis.md`
- **Keamanan:** `evidence/security/SEC-1_isi-token.md` s.d. `SEC-5_boundaries-kontrol.md`
- **Observabilitas & Reliabilitas:** `evidence/observability/OPS-1_sli-slo.md` s.d. `OPS-3_panel-bisnis.md`, `evidence/reliability-recovery/REL-1_hapus-pod.md` s.d. `REL-4_restore-validasi.md`
- **Kapasitas & FinOps:** `evidence/capacity-finops/CAP-1_uji-beban.md` s.d. `CAP-4_CAP-5_roadmap-hpa.md`
- **Demo & Checklist Akhir:** `demo/demo-script.md`, `demo/checklist.md`
