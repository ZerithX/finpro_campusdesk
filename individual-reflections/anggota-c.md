# Refleksi Individu & Log Kontribusi — Anggota C

| Field | Isi |
|---|---|
| Nama | *(Isi nama lengkap & NIM Anggota C)* |
| Peran | Security & Operations (M0, M5, M6) · Capacity & FinOps (M8) |

## 1. Kontribusi Utama (PR & Commit)
- **Proposal, Arsitektur, & Keamanan:**
  - Menyusun dokumen proposal kasus (`01-business/proposal.md`), draf batas kepercayaan (`02-architecture/boundaries.md`), dan verifikasi isi token Keycloak (`06-security/SEC-1_isi-token.md`, PR #5 `docs-finpro`).
- **Pairing Security, Observability, & FinOps:**
  - Terlibat dalam verifikasi matriks otorisasi `SEC-2`, analisis Trivy `SEC-3`, SLI/SLO `OPS-1`, Runbook `OPS-2`, serta model biaya FinOps `CAP-3` dan roadmap `CAP-4`.

## 2. Pembelajaran Teknis Utama
- *(Isi 2–3 kalimat pribadi: misalnya perbedaan autentikasi JWT vs isolasi multi-tenant, cara memprioritaskan temuan Trivy berdasarkan reachability runtime, dan cara menerjemahkan metrik Prometheus ke SLI/SLO untuk pimpinan TI).*

## 3. Keputusan Desain / Trade-Off yang Dihadapi
- *(Isi 1–2 kalimat: misalnya memilih `404` dibanding `403` untuk akses tiket lintas tenant guna mencegah *existence oracle* di `ADR-003`).*

## 4. Perbaikan Berikutnya
- *(Isi 1–2 kalimat: misalnya menerapkan TLS di Ingress, user DB non-superuser `SEC-7`, serta alerting otomatis pada Grafana/Prometheus).*
