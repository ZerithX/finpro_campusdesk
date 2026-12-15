# Refleksi Individu & Log Kontribusi — Anggota B

| Field | Isi |
|---|---|
| Nama | *(Isi nama lengkap & NIM Anggota B)* |
| Peran | Platform & Delivery (M3, M4) · Reliability (M7) |

## 1. Kontribusi Utama (PR & Commit)
- **Platform & Kubernetes (`PD-2`, `PD-5`, `PD-6`):**
  - Menulis draf 6 ADR platform (`ADR-006`, `007`, `008`, `010`, `011`, `013`) di `docs-finpro` PR #4.
  - Menyusun bukti workload Kubernetes (`04-platform-kubernetes/PD-2_*.md`), menambahkan `.gitattributes` di `helpdesk-app` (`70ef050`) dan `helpdesk-gitops` (PR #3), serta merapikan overlay dev (PR #4 revert multi-env).
- **Pairing Reliability & Delivery:**
  - Terlibat dalam verifikasi `PD-3` (traceability), `PD-4` (rollback GitOps), `REL-1`–`REL-5`, dan scale 3 replica + rightsizing `CAP-2`.

## 2. Pembelajaran Teknis Utama
- *(Isi 2–3 kalimat pribadi: misalnya cara kerja Kustomize base/overlays, Argo CD `selfHeal`, perbedaan readiness vs liveness probe, dan pentingnya validasi restore PostgreSQL ke DB terpisah).*

## 3. Keputusan Desain / Trade-Off yang Dihadapi
- *(Isi 1–2 kalimat: misalnya keputusan memotong overlay `staging`/`prod` pada 23 Nov demi stabilitas `dev` sebelum defense, dicatat di `ADR-011`).*

## 4. Perbaikan Berikutnya
- *(Isi 1–2 kalimat: misalnya mengaktifkan kembali multi-environment `staging`/`prod` saat migrasi ke CloudStack dan menerapkan HPA).*
