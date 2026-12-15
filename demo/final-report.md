# Laporan Teknis Final — CampusDesk (Multi-Tenant IT Service Desk)

**Mata Kuliah:** Modern Cloud Computing (Sistem Informasi, Semester V, 2026/2027)  
**Tim:** Radya (Application & Data / Koordinator) · Anggota B (Platform & Delivery / Reliability) · Anggota C (Security & Operations / Capacity)  
**Repositori Utama:** `docs-finpro` (Portofolio Evidence) · `helpdesk-app` (`v0.1.0`, commit `754ea29`) · `helpdesk-gitops` (`83d9176`+)  
**Tanggal Finalisasi:** Desember 2026

---

## 1. Executive Summary
**CampusDesk** adalah sistem layanan TI terpusat (*IT Service Desk*) multi-tenant untuk unit/fakultas di lingkungan kampus (studi kasus awal: `tenant-a` Fakultas A dan `tenant-b` Fakultas B). Proyek ini dibangun menggunakan arsitektur **modular monolith** berbasis Node.js 24, TypeScript, Hono, Drizzle ORM, PostgreSQL 17, dan Keycloak OIDC, lalu di-deploy pada cluster Kubernetes (`k3d`/`k3s`) dengan alur **CI → OCI Registry → GitOps (Argo CD)** dan dipantau melalui Prometheus serta Grafana.

Seluruh kontrol wajib dari **M1 s.d. M8** telah diuji langsung di cluster lab lokal dengan hasil terukur:
- **Fungsional & Keamanan:** `166/166` tes otomatis Vitest lulus di CI (termasuk `14/14` tes negatif authz `401`/`403`/`404`/`409`), isolasi lintas tenant mengembalikan `404`, `0` secret asli bocor di `84` commit (3 repo), dan scan Trivy `0 CRITICAL` (32 HIGH terprioritasi).
- **Reliabilitas & Pemulihan:** pemulihan pod dalam **8,3 detik**, self-heal Argo CD **~1–2 detik**, deteksi DB mati **13,92 detik** (pulih **5,41 detik**, `0` restart), serta backup–restore PostgreSQL tervalidasi **100% identik** pada 4 tabel dengan **RTO 2,08 detik** (`REL-4`).
- **Kapasitas & Efisiensi:** setelah rightsizing (`200m/1000m` CPU, `96Mi/256Mi` RAM) dan scale ke **3 replica** (`83d9176`), uji beban 20 pengguna bersamaan meningkat **3,7×** menjadi **783,19 req/s** dengan **p95 76,34 ms** (SLO ≤ 500 ms) dan ketersediaan **99,989%** meski 1 pod dihapus paksa di tengah beban, diikuti penambahan `preStop: sleep 5` untuk meminimalkan error *in-flight*.

---

## 2. Problem & Cloud Rationale
Layanan dukungan TI kampus yang masih tersebar lewat pesan/email menyulitkan pelacakan status tiket, pemisahan data antar fakultas, serta pengukuran kepatuhan SLA bagi Kepala Unit TI. Pendekatan *cloud-native* dipilih karena:
1. **Deploy deterministik & auditabilitas** melalui container OCI, CI/CD, dan GitOps (Argo CD).
2. **Pemulihan otomatis** saat pod gagal atau terjadi drift konfigurasi.
3. **Observabilitas terstandar** yang menyatukan metrik teknis (UP/DOWN, non-5xx, latensi p95) dengan metrik bisnis (tiket *breach* SLA per fakultas).
4. **Portabilitas** dari lingkungan lab `k3d` menuju VM IaaS kampus (CloudStack) tanpa mengubah kode aplikasi (`01-business/proposal.md`, `01-business/approval.md`).

---

## 3. Architecture
CampusDesk menerapkan arsitektur **modular monolith** (`ADR-001`) dengan pemisahan komponen aplikasi, database PostgreSQL 17 eksternal (`ADR-008`), Keycloak OIDC (`ADR-012`), serta observabilitas Prometheus/Grafana (`ADR-015`).

- **Batas Kepercayaan & Kegagalan:** 7 Trust Boundary (`B1–B7`) dan Failure Boundary (`F1–F7`) terdokumentasi dan ditautkan ke bukti nyata di `02-architecture/boundaries.md` serta `06-security/SEC-5_boundaries-kontrol.md`.
- **Keputusan Arsitektur (ADR):** seluruh **15 ADR** (`ADR-001` s.d. `ADR-015` di `10-decisions-adr/`) berstatus **Diterima**, termasuk substitusi stack ke TypeScript/Hono (`ADR-014`), penyimpanan tenggat SLA saat pembuatan tiket (`ADR-005`), SLA 24×7 (`ADR-009`), alamat `postgres:5432` di `capstone-net` (`ADR-010`), dan pemisahan `OIDC_ISSUER` vs `OIDC_TOKEN_ISSUER` (`ADR-012`).

---

## 4. Application & Data
- **Workflow & State Machine:** `OPEN → ASSIGNED → IN_PROGRESS → RESOLVED → CLOSED` dengan cek status lama pada SQL `UPDATE` (*optimistic concurrency*) dan penolakan `409 Conflict` untuk transisi ilegal (`BE-4`, `BE-5`).
- **Kebijakan SLA (`sla_policy`):** `KRITIS` (`30m`/`240m`), `TINGGI` (`60m`/`480m`), `SEDANG` (`240m`/`1440m`), `RENDAH` (`480m`/`4320m`) — dihitung & disimpan saat tiket dibuat (`ADR-005`), *breach* dihitung via query real-time (`BE-6`).
- **Multi-Tenancy (`ADR-002`, `ADR-003`):** *shared database, shared schema* dengan kolom `unit_id`. Semua query tiket wajib melalui satu fungsi repository terpusat (`selectTickets`) dengan `TenantScope` dari token JWT.
- **Migrasi & Seed:** migrasi Drizzle (`drizzle/0000`–`0002`) memakai *PostgreSQL advisory lock* (aman saat 3 pod start bersamaan). Seed demo `BE-9` (`db:seed:dev`, idempotent, berpengaman `SEED_CONFIRM`) mengisi 20 tiket demo (total 27 tiket di cluster: `usera` 15, `userb` 12, `appadmin` 27; bukti `03-application-data/BE-9_seed-cluster.md` & `M2_persistensi-hapus-pod.md`).

---

## 5. Platform & Deployment
Workload `capstone-app` berjalan di namespace `capstone` dengan **3 replica** tersebar di 2 node (`k3d-capstone-server-0` & `k3d-capstone-agent-0`):
- **Container & Probe:** image non-root `node:24-alpine` multi-stage (`754ea29d6a46`), `readinessProbe` (`/q/health/ready`, mengecek `SELECT 1` ke DB), `livenessProbe` (`/q/health/live`), serta `lifecycle.preStop: sleep 5` (`terminationGracePeriodSeconds: 30`) untuk *graceful pod termination*.
- **Resource (pasca-rightsizing `83d9176`):** `requests: 200m CPU / 96Mi RAM`, `limits: 1000m CPU / 256Mi RAM`.
- **Konfigurasi & Secret:** `capstone-app-config` (ConfigMap di GitOps) dan `capstone-app-secret` (Kubernetes Secret dibuat manual lewat `kubectl`, tanpa nilai asli di Git) (`04-platform-kubernetes/`).

---

## 6. Delivery Automation
Pipeline CI di Gitea Actions (`.gitea/workflows/ci.yml`) menjalankan `npm ci` → `typecheck` → `vitest` (`166` tes) → `docker build` bertag **short SHA** (`754ea29d6a46`) → scan Trivy → push ke registry lokal (`registry:5000`) → update `newTag` di repo `capstone-gitops`. Argo CD me-reconcile perubahan ke cluster tanpa `kubectl apply` manual.

- **Traceability (`PD-3`, `PD-7`):** rantai lengkap commit `754ea29` (`v0.1.0`) → CI run #13 → image `754ea29d6a46` + digest SHA-256 → GitOps → Argo CD → ReplicaSet tercatat di `05-ci-cd-gitops/PD-3_traceability-qs6.md` & `PD-7_tag-rilis.md` (QS6 < 15 menit).
- **Rollback GitOps (`PD-4`):** terbukti lewat commit rollback `f928574` (`754ea29d6a46 → 496d0a0f10f0`, selesai **217,38 detik**) lalu *roll-forward* `c7276dd` kembali ke `754ea29d6a46` (`05-ci-cd-gitops/PD-4_rollback-gitops.md`).
- **Pemotongan Scope:** overlay `staging` & `prod` dipotong per 23 Nov (`ADR-011`) dan dicatat sebagai desain.

---

## 7. Security
- **IAM & Realm Export (`SEC-1`):** verifikasi JWT RS256 (JWKS `keycloak:8080`, `iss`, `exp`, `azp`); realm `capstone` beserta mapper `groups` diekspor tanpa secret ke `06-security/keycloak/realm-capstone.json` (`06-security/SEC-1_isi-token.md`).
- **Matriks Otorisasi (`SEC-2`, `BE-7`):** `14/14` tes negatif Vitest lulus + `curl` manual di cluster membuktikan anonim → `401`, `usera` akses tiket `tenant-b` → **`404`** (`ADR-003`), `usera` assign → `403`, dan `operator` lintas tenant → `200` + `audit_log` atomik (`06-security/SEC-2_matriks-authz.md`).
- **Vulnerability Scan (`SEC-3`):** Trivy `0.76.0` pada image `754ea29d6a46` menemukan **0 CRITICAL** dan **32 HIGH** (7 Alpine OS, 25 Node/npm CLI) dengan 3 prioritas & keputusan terdokumentasi di `06-security/SEC-3_trivy-analisis.md`.
- **Secret Hygiene (`SEC-4`):** audit `git log -p --all` pada **84 commit** di 3 repo menemukan **0 secret asli** (`06-security/SEC-4_review-secret.md`).

---

## 8. Operations & Observability
Prometheus men-scrape `/q/metrics` melalui Service NodePort `30081` (`ADR-015`). Dasbor Grafana **`CampusDesk — Service Health` v2** (`07-observability-slo/grafana/campusdesk-service-health.json`, 12 panel, *dashboard as code*) menyajikan metrik teknis (`UP/DOWN`, `non-5xx %`, `p95`, RSS, event loop lag) sekaligus 2 panel bisnis (`Tiket breach SLA per unit` & `Tiket baru dibuat`, `OPS-3`).

| SLI | Target SLO | Pengukuran Aktual | Keterangan |
|---|---|---|---|
| Ketersediaan (`/api/*` non-5xx, 5m) | ≥ 99% | `100%` (normal) / `99,989%` (chaos hapus pod) | Mengecualikan `/q/*` & `4xx` |
| Latensi (`/api/*` p95, 5m) | ≤ 500 ms | `6,65 ms` (normal) / `76,34 ms` (beban 783 RPS) | Jauh di bawah batas SLO |
| Kepatuhan SLA Bisnis | ≥ 95% | Terukur via `/api/reports/sla` & gauge Prometheus | Seed demo sengaja berisi tiket *breach* |

Dokumen SLI/SLO + PromQL dan Runbook 2 skenario (layanan `DOWN` memakai contoh `REL-3` dan `% SLA` turun) tersedia di `07-observability-slo/OPS-1_sli-slo.md` dan `OPS-2_runbook.md`.

---

## 9. Reliability & Recovery
Seluruh skenario kegagalan dan pemulihan diuji langsung di cluster (`08-reliability-recovery/`):

| Uji | Hasil Terukur | Target | Bukti |
|---|---|---|---|
| **REL-1** (Hapus pod) | Pulih **8,3 detik**, 27 tiket utuh | ≤ 60 detik (QS3) | `REL-1_hapus-pod.md` |
| **REL-2** (Drift `kubectl scale`) | Argo CD self-heal **~1–2 detik** | Otomatis ke Git | `REL-2_drift-self-heal.md` |
| **REL-3** (DB mati → nyala) | Readiness turun **13,92s** (`503`), Prometheus `up=0` < 1m, pulih **5,41s** (**0 restart**) | Deteksi ≤ 1m (QS7) | `REL-3_db-mati.md` |
| **REL-4/5** (Backup → Restore → Validasi) | `pg_dump` `17.200 B` → restore ke `capstone_restore_validation` dalam **RTO 2,08s**; 4 tabel (`units`: 2, `sla_policy`: 4, `tickets`: 27, `audit_log`: 43) **identik 100%** | RTO ≤ 30m (QS5) | `REL-4_restore-validasi.md` |

---

## 10. Capacity & FinOps
- **Uji Beban & Rightsizing (`CAP-1`, `CAP-2`):**

| Metrik (20 VU bersamaan) | Sebelum (`1 replica`, `100m/500m`, `192Mi/512Mi`) | Sesudah (`3 replica`, `200m/1000m`, `96Mi/256Mi` + hapus 1 pod) |
|---|---|---|
| Throughput | `210,31 req/s` (`25.240` / 120s) | **`783,19 req/s`** (`46.997` / 60s, **+3,7×**) |
| Latensi `p50` / `p95` | `92,00 ms` / `192,07 ms` | **`15,32 ms`** / **`76,34 ms`** (**2,5× lebih cepat**) |
| Ketersediaan | `100%` (tanpa chaos) | **`99,989%`** (`5`×`502` saat 1 pod dihapus; diperkuat `preStop`) |
| CPU / Memori Puncak per Pod | `502m` (throttled) / `51Mi` (boros) | `637m–653m` (bebas throttling) / `41–45Mi` (hemat 50% alokasi) |

- **Model Biaya FinOps (`CAP-3`, sumber: DigitalOcean Basic Droplet, `2026-12-03`):** 3 VM setara lab (Control Plane 2 vCPU/4 GB `\$24`, Worker 2 vCPU/2 GB `\$18`, DB 1 vCPU/2 GB `\$12`) = **\$54/bulan** (~Rp 864.000) → **\$27/unit/bulan** (2 fakultas), turun menjadi **\$5,40/unit/bulan** di 10 fakultas, atau **\$0,108/tiket** (asumsi 500 tiket/bln). Pada **CloudStack kampus**, tagihan cloud publik = **\$0** (bergeser ke OpEx internal).

---

## 11. Limitations & Residual Risk
1. **Single Point of Failure & Backup Manual pada PostgreSQL (`REL-4`, `ADR-008`):** 1 container DB tanpa replika HA; backup masih dijalankan manual sehingga RPO bergantung pada kedisiplinan operator.
2. **Keamanan Jaringan Lab & User DB Superuser (`SEC-5`):** komunikasi HTTP tanpa TLS, Ingress ter-publish di `0.0.0.0:8088` (`T11`), aplikasi masih memakai user superuser DB (`T6` / `SEC-7` belum diterapkan), runner CI memakai Docker socket host, dan `GITOPS_PASSWORD` memberi akses penuh ke deployment.
3. **Observabilitas Multi-Replica:** scrape Prometheus lewat 1 Service NodePort mengenai 1 pod acak saat `replicas = 3` (`ADR-015`); belum ada log terpusat (Loki) maupun alerting otomatis.
4. **Scope Dipotong:** overlay `staging`/`prod`, komentar tiket, paginasi tiket, kalender jam kerja SLA, dan implementasi langsung HPA (`CAP-5`).

---

## 12. Improvement Roadmap
1. Terapkan role DB non-superuser (`SEC-7`) dan terminasi TLS di Load Balancer / Ingress produksi.
2. Otomatiskan jadwal backup PostgreSQL harian ke object storage terpisah + uji restore berkala.
3. Perbarui base image `node:24-alpine` (`apk upgrade` & hapus CLI `npm` di stage runtime untuk memangkas temuan Trivy `SEC-3`).
4. Migrasi ke **3 VM Linux CloudStack** (Guideline §17: ganti k3d → `k3s`, Load Balancer + TLS, Block Volume DB; pertahankan repo, CI, Argo CD, & manifest), aktifkan overlay `staging`/`prod`, **HPA (`CAP-5`)**, dan Prometheus Kubernetes Service Discovery (`ServiceMonitor`).
5. Lengkapi backlog fitur produk (komentar tiket, paginasi, kalender jam kerja SLA, serta alerting otomatis).
