# CampusDesk — Cloud Capstone Final Submission

**CampusDesk** adalah *Multi-Tenant IT Service Desk* untuk kampus: setiap unit/fakultas adalah tenant. Alur intinya tiket → penugasan → penyelesaian → ringkasan SLA, dengan workflow `OPEN → ASSIGNED → IN_PROGRESS → RESOLVED → CLOSED` dan SLA berdasarkan prioritas.

Proyek final mata kuliah Modern Cloud Computing (Sistem Informasi, Semester V, 2026/2027). Struktur repository ini menyatukan seluruh artefak (**source code, manifest Kubernetes, CI/CD, 9 domain evidence, 15 ADR, refleksi individu, dan laporan akhir PDF**) mengikuti **Guideline §15 (*Final Submission Structure*)**.

## Ringkasan Stack & Status Terverifikasi

| Komponen | Spesifikasi / Hasil Terukur |
|---|---|
| **Backend & Data** | Node.js 24 + TypeScript (Hono + Drizzle ORM, `node:24-alpine` non-root), PostgreSQL 17, Swagger UI (`/q/swagger-ui`), **`166/166` tes Vitest PASS** (`v0.1.0`, `754ea29`) |
| **Auth & Security** | Keycloak 26 OIDC RS256 (`jose`), isolasi multi-tenant `404` (`14/14` tes negatif + `curl` cluster), Trivy **`0 CRITICAL`** / `32 HIGH` terprioritasi, **`0` secret bocor** di `84` commit |
| **Cluster & Delivery** | `k3d-capstone`, Traefik Ingress (`:8088`), **3 replica** pasca-rightsizing (`200m/1000m` CPU, `96Mi/256Mi` RAM, `preStop: sleep 5`, `83d9176`), Argo CD `selfHeal: true`, rollback terbukti (`217,38s`) |
| **Observability & SLO** | Prometheus NodePort `:30081` + Grafana **12 panel** (*dashboard as code*, termasuk 2 panel bisnis *breach* & tiket per unit), SLO `non-5xx ≥ 99%` (`100%`), `p95 ≤ 500 ms` |
| **Reliability & Recovery** | Pod self-healing **`8,3s`**, drift self-heal **`~1–2s`**, DB mati deteksi **`13,92s`** / pulih **`5,41s`** (**`0` restart**), DB Restore validasi **100% identik** 4 tabel (**RTO `2,08s`**) |
| **Capacity & FinOps** | Uji beban 20 VU: **`783,19 req/s`** (`46.997` req / 60s), **`p95 76,34 ms`**, **`99,989%`** sukses saat 1 pod dihapus di tengah beban; estimasi 3 VM cloud publik **\$54/bulan** (**\$27/unit** atau **\$0,108/tiket**) |

## Deliverable Utama (§15)

| Deliverable | Lokasi | Keterangan |
|---|---|---|
| **Laporan Teknis Final (12 Bagian, §15.1)** | [`final-report.pdf`](final-report.pdf) · ([markdown](demo/final-report.md)) | Seluruh hasil terukur M0–M8 |
| **Refleksi Individu & Log Kontribusi (§12-H)** | [`individual-reflections/`](individual-reflections/) | `radya.md`, `anggota-b.md`, `anggota-c.md` |
| **Checklist Penerimaan Final (18 Butir, §16)** | [`demo/checklist.md`](demo/checklist.md) | Setiap butir bertautan ke bukti nyata |
| **Demo Script & Koleksi API (§13)** | [`demo/demo-script.md`](demo/demo-script.md) · [`demo/api/campusdesk.http`](demo/api/campusdesk.http) | 13 langkah demo & request REST Client |
| **Source Code Aplikasi (`v0.1.0`)** | [`source/`](source/) · ([repo kerja](https://github.com/ZerithX/helpdesk-campus)) | `src/`, `drizzle/`, `test/`, `Dockerfile` |
| **Deployment & GitOps Manifests** | [`deployment/`](deployment/) · ([repo kerja](https://github.com/ZerithX/helpdesk-gitops)) | 3 replica, rightsizing CAP-2, `preStop` |
| **CI/CD, Argo CD, & Skrip Otomasi** | [`automation/`](automation/) | `argocd/application.yaml`, `ci/ci.yml`, `scripts/` |
| **Video Demo** | *(tempel tautan video demo di sini)* | Pembagian 3 anggota (M0–M8) |

## Tim

| Anggota | Peran |
|---|---|
| Radya | Application & Data (termasuk auth/OIDC) |
| Lubna | Platform & Delivery · Reliability |
| Nasywa | Security & Operations · Capacity & FinOps |

## Stack

Node.js 24 + TypeScript · Hono · Drizzle ORM · PostgreSQL 17 · Keycloak (OIDC) · REST API + Swagger UI · Docker · k3d/k3s · Gitea Actions · Argo CD · Prometheus/Grafana · Trivy. Arsitektur: modular monolith.

## Peta Struktur Folder (§15)

| Folder | Isi | Milestone |
|---|---|---|
| [`architecture/`](architecture/) | Diagram & dokumen arsitektur, `boundaries.md` (B1–B7, F1–F7) | M1 |
| [`source/`](source/) | Tautan ke repo kode aplikasi & versi rilis `v0.1.0` (`754ea29`) | M2 |
| [`deployment/`](deployment/) | Snapshot manifest Kustomize (`base/`, `overlays/dev/`, tanpa secret asli) | M3, M4 |
| [`automation/`](automation/) | Workflow CI (`ci.yml`), `Dockerfile`, & skrip pengecekan milestone | M4 |
| [`evidence/business/`](evidence/business/) | Proposal kasus & catatan persetujuan (`proposal.md`, `approval.md`) | M0 |
| [`evidence/architecture/`](evidence/architecture/) | Bukti batas kepercayaan & arsitektur | M1 |
| [`evidence/application-data/`](evidence/application-data/) | Bukti auth, tiket, seed demo (`BE-9`), persistensi hapus pod | M2 |
| [`evidence/platform/`](evidence/platform/) | Bukti workload, probe, resources, rollout, logs Kubernetes (`PD-2`) | M3 |
| [`evidence/delivery/`](evidence/delivery/) | Tabel traceability + digest (`PD-3`), rollback (`PD-4`), tag `v0.1.0` (`PD-7`) | M4 |
| [`evidence/security/`](evidence/security/) | Export realm Keycloak (`SEC-1`), matriks authz (`SEC-2`), Trivy (`SEC-3`), review secret (`SEC-4`), B1–B7 (`SEC-5`) | M6 |
| [`evidence/observability/`](evidence/observability/) | SLI/SLO (`OPS-1`), Runbook (`OPS-2`), Grafana JSON v2 12 panel (`OPS-3`) | M5 |
| [`evidence/reliability-recovery/`](evidence/reliability-recovery/) | Hapus pod (`REL-1`), drift (`REL-2`), DB mati (`REL-3`), backup–restore validasi (`REL-4`/`REL-5`) | M7 |
| [`evidence/capacity-finops/`](evidence/capacity-finops/) | Uji beban 20 VU (`CAP-1`), rightsizing + uji ulang 783 RPS (`CAP-2`), FinOps (`CAP-3`), roadmap & HPA (`CAP-4`/`CAP-5`) | M8 |
| [`decisions/`](decisions/) | 15 Architecture Decision Records (`ADR-001` s.d. `ADR-015`, semua *Diterima*) | M1–M8 |
| [`demo/`](demo/) | Demo script 13 langkah, koleksi API, checklist §16, sumber `final-report.md` | FINAL |
| [`individual-reflections/`](individual-reflections/) | Refleksi individu & log kontribusi masing-masing anggota | FINAL |

*(Folder [`docs/`](docs/) menyimpan dokumen kerja tim & log progres historis [`docs/PROGRESS.md`](docs/PROGRESS.md).)*
