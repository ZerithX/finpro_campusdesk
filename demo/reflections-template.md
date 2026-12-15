# Refleksi Individu & Log Kontribusi (FD-5, Guideline §12-H)

> Setiap anggota mengisi bagiannya masing-masing (atau mengekspor ke file terpisah di `individual-reflections/` pada paket submission §15).

---

## 1. Radya (Application & Data / Koordinator)
- **Kontribusi utama (PR/commit):**
  - Migrasi aplikasi ke TypeScript (Hono + Drizzle) & kontrak platform (`capstone-app`, `ADR-014`).
  - Implementasi backend `BE-1` s.d. `BE-9` (OIDC + `TenantContext`, migrasi `tickets`/`audit_log`, filter tenant terpusat, alur status, 14 tes negatif `authz-matrix`, laporan SLA, metrik Prometheus, seed demo) hingga tag rilis `v0.1.0` (`754ea29`).
  - Pairing & verifikasi cluster untuk `PD-1`, `PD-3`/`PD-4`/`PD-7`, `REL-1`–`REL-5`, `OPS-1`–`OPS-3`, `SEC-1`–`SEC-6`, dan `CAP-1`–`CAP-5`.
- **Pembelajaran teknis:** *(isi sendiri dalam 2–3 kalimat: misalnya perbedaan issuer OIDC di dalam vs luar cluster, pentingnya advisory lock & `pool.on('error')`, serta mengapa rollback GitOps menjaga sumber kebenaran di Git).*
- **Keputusan desain / trade-off:** *(isi sendiri: misalnya pertukaran peran 10 Nov & substitusi TypeScript agar seluruh kode bisa dipertanggungjawabkan saat defense).*
- **Perbaikan berikutnya:** *(isi sendiri: misalnya penerapan user DB non-superuser `SEC-7` dan otomatisasi backup).*

---

## 2. Anggota B (Platform & Delivery / Reliability)
- **Kontribusi utama (PR/commit):** *(tautkan PR di `docs-finpro` dan `capstone-gitops`: `PD-2` bukti M3, `PD-5` draf ADR 006/007/008/010/011/013, `PD-6` `.gitattributes`).*
- **Pembelajaran teknis:** *(isi sendiri: cara kerja Argo CD `selfHeal`, Kustomize overlays, probe readiness vs liveness, serta backup/restore PostgreSQL).*
- **Keputusan desain / trade-off:** *(isi sendiri: pemotongan overlay `staging`/`prod` pada 23 Nov demi stabilitas `dev` sebelum defense).*
- **Perbaikan berikutnya:** *(isi sendiri).*

---

## 3. Anggota C (Security & Operations / Capacity)
- **Kontribusi utama (PR/commit):** *(tautkan PR di `docs-finpro`: `01-business/proposal.md`, `02-architecture/boundaries.md`, `SEC-1_isi-token.md`).*
- **Pembelajaran teknis:** *(isi sendiri: validasi klaim JWT vs isolasi tenant, prioritisasi temuan Trivy, serta hubungan SLI/SLO dengan perilaku readiness saat DB mati).*
- **Keputusan desain / trade-off:** *(isi sendiri: mengembalikan `404` alih-alih `403` pada akses tiket lintas tenant untuk mencegah bocornya ID tiket).*
- **Perbaikan berikutnya:** *(isi sendiri).*
