# Set PRD CampusDesk per Area (23 Nov 2026 → Defense ±2 Des)

> Satu PRD = satu area kerja, berisi **semua** tugas area itu dari milestone mana pun.
> Set ini **menggantikan** `docs/TASKS_M2-M5.md` dan `docs/TASKS_M6-M8.md` (sekarang di `docs/archive/` sebagai riwayat).
> PRD tim `docs/PRD_CampusDesk.md` tetap menjadi acuan desain (peran, alur, kontrak API, quality scenario). Untuk **scope dan jadwal**, set ini yang terbaru.

## Daftar PRD

| File | Area | Owner | Milestone | Prefix | Selesai |
|---|---|---|---|---|---|
| [`01-backend.md`](01-backend.md) | Aplikasi: auth, tiket, alur status, SLA, metrik bisnis | **Radya** | M2 (+ M5, M6, M1) | BE- | Kam 26 (freeze), Sab 28 |
| [`02-platform-delivery.md`](02-platform-delivery.md) | Kubernetes, CI/CD, GitOps, rollback | **B** | M3, M4 (+ M1) | PD- | Jum 27 |
| [`03-security.md`](03-security.md) | Keycloak, matriks authz, Trivy, secret, B1–B7 | **C** | M6 (+ M1) | SEC- | Jum 27 |
| [`04-operations-reliability.md`](04-operations-reliability.md) | SLI/SLO, runbook, uji kegagalan, backup/restore | **B** (REL), **C** (OPS) | M5, M7 | REL-, OPS- | Kam 26 – Jum 27 |
| [`05-capacity-finops.md`](05-capacity-finops.md) | Uji beban, rightsizing, biaya, roadmap | **C** (+ B) | M8 | CAP- | Sab 28 |
| [`06-final-defense.md`](06-final-defense.md) | Approval M0, demo script, laporan, refleksi, gladi | **Semua** | M0, FINAL | FD- | Sel 1 Des |

## Status per ID (per 28 Nov 2026)

Dibuat dari isi repo (`docs-finpro` `origin/main` `ea8310c`, `helpdesk-campus` `754ea29`, `helpdesk-gitops` `d226e99`) dan `docs/PROGRESS.md`. **⬜ berarti belum ada bukti di repo**, bukan pasti belum dikerjakan: kalau sudah dikerjakan di luar repo, commit buktinya lalu ubah baris ini. Lab mati saat tabel ini dibuat, jadi kondisi cluster tidak dicek ulang.

Legenda: ✅ selesai dengan bukti · 🟡 sebagian / menunggu review · ⬜ belum ada bukti di repo · ✂️ dipotong

| ID | Tugas | Owner | Status | Bukti / catatan |
|---|---|---|---|---|
| BE-1 | Mapper grup Keycloak | Radya | ✅ | `06-security/BE-1_keycloak-groups-mapper.md`; hilang jika realm di-import ulang sampai SEC-1 ekspor realm |
| BE-2 | Auth + TenantContext | Radya | ✅ | app PR #5; `03-application-data/BE-2_auth-cluster.md`; ADR-012 Diterima |
| BE-3 | Migrasi `tickets` + `audit_log` | Radya | ✅ | app PR #6; `03-application-data/BE-3_BE-4_tiket-cluster.md` |
| BE-4 | Tiket + filter tenant | Radya | ✅ | app PR #7; file sama dengan BE-3 |
| BE-5 | Alur status + assign + audit | Radya | ✅ | app PR #8; `06-security/BE-5_BE-7_alur-authz.md`; ADR-004 Diterima |
| BE-6 | Laporan SLA | Radya | ✅ | app PR #10; `07-observability-slo/BE-8_BE-6_metrik-laporan-cluster.md` |
| BE-7 | Tes negatif authz | Radya | ✅ | app PR #9 (14/14 tes Vitest lulus); matriks lengkap di `06-security/SEC-2_matriks-authz.md` |
| BE-8 | Metrik bisnis | Radya | ✅ | app PR #10; file sama dengan BE-6 |
| BE-9 | Seed data demo | Radya | ✅ | `03-application-data/BE-9_seed-cluster.md` (20 tiket `[demo]` di DB cluster `capstone`, idempotent); persistensi hapus pod: `03-application-data/M2_persistensi-hapus-pod.md` |
| BE-10 | ADR backend | Radya | ✅ | ADR-001, 005, 009, 012, 014 semuanya *Diterima* (2 Des) |
| PD-1 | ConfigMap OIDC | Radya (ganti B) | ✅ | gitops Gitea PR #2 `da85b12` |
| PD-2 | Bukti M3 | B | 🟡 | `04-platform-kubernetes/PD-2_*.md` (7 file, 24 Nov); file menyebut lab lokal B, belum lab resmi |
| PD-3 | Traceability + QS6 | B | ✅ | `05-ci-cd-gitops/PD-3_traceability-qs6.md` (tabel commit→digest→GitOps→Argo CD→RS + QS6) |
| PD-4 | Latihan rollback | B + Radya | ✅ | `05-ci-cd-gitops/PD-4_rollback-gitops.md` (`f928574` rollback 217,38s → `c7276dd` roll-forward ~5m15s) |
| PD-5 | ADR platform | B | ✅ | ADR 006, 007, 008, 010, 011, 013 semuanya *Diterima* (3 Des) |
| PD-6 | `.gitattributes` | B | ✅ | app `70ef050`, gitops PR #3; sampai ke Gitea lewat gitops PR #5 `6ad1e4d` (28 Nov) |
| PD-7 | Tag rilis | B | ✅ | `05-ci-cd-gitops/PD-7_tag-rilis.md` (`v0.1.0` → `754ea29` → `754ea29d6a46`, pushed ke Gitea & GitHub) |
| SEC-1 | Export realm + bukti token | C | ✅ | `06-security/SEC-1_isi-token.md` + `06-security/keycloak/realm-capstone.json` (tanpa secret) |
| SEC-2 | Matriks authz | C + Radya | ✅ | `06-security/SEC-2_matriks-authz.md` (14/14 tes Vitest + `curl` 401/403/404/200 di cluster) |
| SEC-3 | Analisis Trivy | C | ✅ | `06-security/SEC-3_trivy-analisis.md` (0 CRITICAL, 32 HIGH: 7 Alpine + 25 Node, 3 prioritas & keputusan) |
| SEC-4 | Review secret | C | ✅ | `06-security/SEC-4_review-secret.md` (84 commit di 3 repo, 0 secret asli) |
| SEC-5 | Ancaman/kontrol B1–B7 | C | ✅ | `06-security/SEC-5_boundaries-kontrol.md` + `02-architecture/boundaries.md` (termasuk 5 risiko sisa wajib) |
| SEC-6 | ADR keamanan | C | ✅ | ADR 002, 003, 004, 015 semuanya *Diterima* (3 Des) |
| SEC-7 | User DB non-superuser | C + Radya | ✂️ | *sebaiknya* — tidak diterapkan di lab; dicatat sebagai risiko sisa T6 di SEC-5 |
| REL-1 | Hapus pod | B | ✅ | `08-reliability-recovery/REL-1_hapus-pod.md` (pulih 8,3 detik; data utuh) |
| REL-2 | Drift → self-heal | B | ✅ | `08-reliability-recovery/REL-2_drift-self-heal.md` (scale 3→1 oleh Argo CD ~1–2 detik) |
| REL-3 | Database mati | B (+ C) | ✅ | `08-reliability-recovery/REL-3_db-mati.md` (readiness turun 13,92s, Prometheus `up=0`, pulih 5,41s, 0 restart) |
| REL-4 | Backup → restore → validasi | B + Radya | ✅ | `08-reliability-recovery/REL-4_restore-validasi.md` (RTO 2,08s, 4 tabel identik 100%; temuan skrip `.ps1` dicatat) |
| REL-5 | Restore dengan data tiket | B | ✅ | Tercakup di `08-reliability-recovery/REL-4_restore-validasi.md` (27 tiket & 43 audit_log tervalidasi) |
| OPS-1 | Dokumen SLI/SLO | C | ✅ | `07-observability-slo/OPS-1_sli-slo.md` (tabel SLI/SLO + PromQL + observasi live) |
| OPS-2 | Runbook | C | ✅ | `07-observability-slo/OPS-2_runbook.md` (skenario DOWN/non-5xx pakai REL-3 + skenario SLA turun) |
| OPS-3 | Panel tiket per unit | C | ✅ | `07-observability-slo/OPS-3_panel-bisnis.md` + `campusdesk-service-health.json` v2 (12 panel) |
| CAP-1 | Uji beban | C | ✅ | `09-capacity-finops/CAP-1_uji-beban.md` (20 VU × 120s: 25.240 req, 210,31 RPS, 0% err, p95 192,07ms, CPU 502m, Mem 51Mi) |
| CAP-2 | Rightsizing | B | ✅ | `09-capacity-finops/CAP-2_rightsizing.md` (CPU mentok 500m, Mem 51Mi/512Mi; usulan 200m/1000m & 96Mi/256Mi) |
| CAP-3 | Model biaya | C | ✅ | `09-capacity-finops/CAP-3_model-biaya.md` (DigitalOcean $54/bln, $27/tenant, $0,108/tiket vs CloudStack) |
| CAP-4 | Roadmap | C | ✅ | `09-capacity-finops/CAP-4_CAP-5_roadmap-hpa.md` (2 risiko sisa, 5 prioritas, backlog, migrasi CloudStack) |
| CAP-5 | Evaluasi kemampuan lanjutan | C | ✅ | `09-capacity-finops/CAP-4_CAP-5_roadmap-hpa.md` §4 (evaluasi HPA & keputusan) |
| FD-1 | Tutup M0 | C | ✅ | `01-business/approval.md` diperbarui (DISETUJUI DENGAN CATATAN) |
| FD-2 | Koleksi API + demo script | B | ✅ | `11-demo-defense/api/campusdesk.http` & `11-demo-defense/demo-script.md` (13 langkah) |
| FD-3 | Rapikan evidence | pemilik folder | ✅ | `docs/` dirapikan (28 Nov); gambar `milestone_p13/` dipindah ke `03-`/`04-`/`05-`/`07-` (`p13/`) (3 Des) |
| FD-4 | Laporan final | semua | ✅ | `final-report.pdf` (di root) & `11-demo-defense/final-report.md` lengkap 12 bagian (§15.1) |
| FD-5 | Refleksi individu | masing-masing | 🟡 | `individual-reflections/radya.md` terisi; `anggota-b.md` & `anggota-c.md` tinggal dilengkapi B & C |
| FD-6 | Struktur submission | Radya | ✅ | Root `docs-finpro` dilengkapi `final-report.pdf`, `individual-reflections/`, & tabel pemetaan §15 di `README.md` |
| FD-7 | Gladi | semua | ⬜ | Siap gladi menggunakan `11-demo-defense/demo-script.md` |
| FD-8 | Checklist §16 | C | ✅ | `11-demo-defense/checklist.md` (18 butir Guideline §16 bertautan ke bukti nyata) |

## Ketergantungan utama

```
BE-1 mapper Keycloak (Radya, Sen 23)
 ├─► SEC-1 export realm + isi token (C)
 └─► BE-2 auth ◄── PD-1 ConfigMap OIDC (B, Sel 24)
      └─► BE-4 tiket ─► BE-5 alur status ─► BE-7 tes negatif ─► SEC-2 matriks authz (C)
           │                                                   └─► FD-2 demo #2, #7
           ├─► BE-8 metrik ─► OPS-3 panel tiket (C)
           └─► BE-9 seed data ─► CAP-1 uji beban (C), REL-5 restore ulang (B)

REL-1..4 (B) dan PD-2..4 (B): tidak bergantung pada backend, bisa mulai sekarang.
SEC-3..6 (C), OPS-1..2 (C), CAP-3..4 (C): tidak bergantung pada backend.
```

## Kalender gabungan

| Hari | Radya | B | C |
|---|---|---|---|
| **Sen 23** | BE-1, mulai BE-2 | Lab sendiri, mulai PD-5 | Lab sendiri, ambil log Trivy |
| **Sel 24** | BE-2, BE-3 | PD-1; **REL-1, REL-2** (pairing) | **FD-1**, SEC-1 |
| **Rab 25** | BE-4 | PD-2, PD-3, **PD-5 selesai**; REL-3 (pairing) | SEC-3, SEC-4, **SEC-6 selesai**; CAP-1 awal |
| **Kam 26** | BE-5, BE-7 → **freeze** | PD-4; **REL-4** (pairing); FD-2 koleksi API | SEC-5, OPS-1, OPS-2; CAP-1 |
| **Jum 27** | BE-6, BE-8, BE-9 | PD-6, PD-7, CAP-2 | SEC-2 verifikasi, SEC-7, OPS-3, CAP-3 |
| **Sab 28** | BE-10; laporan bag. 1, 3, 4 | REL-5; laporan bag. 5, 6, 9 | **CAP-4**, CAP-5; laporan bag. 2, 7, 8, 10, 12 |
| **Min 29** | FD-3; **gladi 1** | FD-2 demo script; FD-3; gladi 1 | FD-3; gladi 1 |
| **Sen 30** | Gabung laporan, bag. 11 | Perbaiki demo script | FD-8 checklist |
| **Sel 1 Des** | FD-6 kumpulkan; **gladi 2** | FD-5; gladi 2 | FD-5; gladi 2 |

**Pairing di laptop Radya:** Sel 24 (REL-1, REL-2), Rab 25 (REL-3, scale 1→2), Kam 26 (REL-4, rollback PD-4).

## Aturan bersama

1. Satu ID = satu branch = satu PR, atas nama yang mengerjakan, direview anggota lain.
2. Setiap evidence: scope, timestamp (WIB), versi commit, perintah, output, interpretasi, limitasi.
3. Tidak ada hasil yang dikarang. Yang belum terbukti ditulis sebagai limitasi.
4. Item yang selesai dicatat di `docs/PROGRESS.md` dengan ID-nya (misalnya "BE-2 selesai, PR #5").
5. Item yang dipotong tidak dihapus: pindahkan ke roadmap (CAP-4) dan laporan bagian 11.
6. **Nama file evidence diawali ID tugas**, misalnya `08-reliability-recovery/REL-4_restore-validasi.md` atau `06-security/SEC-3_trivy.md`. README folder bukan bukti.
7. Cek posisi tim kapan saja: `./scripts/milestone-checks/run-all.sh` (PASS / FAIL / SKIP per milestone, FAIL menyebut ID tugas). Lihat `scripts/milestone-checks/README.md`.
