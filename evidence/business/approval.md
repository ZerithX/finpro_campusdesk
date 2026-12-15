# M0 — Catatan Persetujuan Proposal

| Field | Isi |
|---|---|
| Scope | Persetujuan case CampusDesk (`01-business/proposal.md`) & arahan teknis dosen selama proyek |
| Owner | Radya, B, C |
| Versi proposal yang diajukan | `01-business/proposal.md` v0.1 |
| Media | Tatap muka / presentasi progres kelas & bimbingan |
| Status | **DISETUJUI DENGAN CATATAN** |

## Ringkasan Arahan & Konfirmasi Dosen

| # | Topik | Arahan / Konfirmasi | Dampak ke Rencana |
|---|---|---|---|
| 1 | Fokus penilaian mata kuliah | Fokus utama pada **aspek Cloud Computing** (Kubernetes, CI/CD GitOps, Security, Observability, Reliability, Capacity/FinOps) | Detail domain & aturan SLA 24×7 dibebaskan (`ADR-009` Diterima) |
| 2 | Substitusi bahasa pemrograman | Bahasa pemrograman dibebaskan (tidak wajib Java/Quarkus) | Migrasi ke Node.js 24 + TypeScript (Hono + Drizzle) disetujui (`ADR-014` Diterima) |
| 3 | API-only + Swagger UI | Diterima agar fokus pada kontrol cloud dan bukti | Tidak membuat frontend terpisah; verifikasi lewat REST API + `/q/swagger-ui` |
| 4 | Jumlah replica workload | Dosen meminta jumlah replica dinaikkan dari `1` menjadi **`3` replica** | Diterapkan lewat GitOps (`capstone-gitops` `83d9176`) bersamaan dengan rightsizing `CAP-2` |
| 5 | Defense & pengumpulan akhir | Defense dilaksanakan secara lisan (6 pilar: Effective, Secure, Reliable, Efficient, Accountable/Observable, Flexible/Adaptable) dan pengumpulan via GitHub | Seluruh bukti, `final-report.pdf`, dan `individual-reflections/` dikumpulkan di repo GitHub |

## Keputusan yang Didukung

Implementasi M1 s.d. M8 diselesaikan penuh dengan stack TypeScript/Hono, 3 replica hasil rightsizing (`83d9176`), dan dikumpulkan melalui repository GitHub sesuai outline Guideline §15.
