# Refleksi Individu & Log Kontribusi — Anggota B

| Field | Isi |
|---|---|
| Nama | Lubna Marliana |
| NIM | 2410512076 |
| Peran | Platform & Delivery (M3, M4) · Reliability (M7) |

## 1. Kontribusi Utama (PR & Commit)
- **Platform & Kubernetes (`PD-2`, `PD-5`, `PD-6`):**
  - Menulis draf 6 ADR platform (`ADR-006`, `007`, `008`, `010`, `011`, `013`) di `docs-finpro` PR #4.
  - Menyusun bukti workload Kubernetes (`04-platform-kubernetes/PD-2_*.md`), menambahkan `.gitattributes` di `helpdesk-app` (`70ef050`) dan `helpdesk-gitops` (PR #3), serta merapikan overlay dev (PR #4 revert multi-env).
- **Pairing Reliability & Delivery:**
  - Terlibat dalam verifikasi `PD-3` (traceability), `PD-4` (rollback GitOps), `REL-1`–`REL-5`, dan scale 3 replica + rightsizing `CAP-2`.

## 2. Pembelajaran Teknis Utama
- Memahami bagaimana Kustomize memisahkan konfigurasi dasar (`base`) dengan penyesuaian lingkungan (`overlays/dev`), serta cara Argo CD menjaga sinkronisasi otomatis lewat `selfHeal` agar state cluster selalu identik dengan commit di Git.
- Mempelajari perbedaan fungsi antara `readinessProbe` (memastikan aplikasi dan koneksi database benar-benar siap menerima trafik sebelum masuk ke Service) dengan `livenessProbe` (me-restart container secara otomatis ketika proses internal mengalami *hang*).
- Memahami pentingnya melakukan uji validasi *restore* cadangan database PostgreSQL ke database terpisah sebelum menimpa database produksi agar integritas data tetap terjamin saat pemulihan bencana.

## 3. Keputusan Desain / Trade-Off yang Dihadapi
- Memutuskan untuk memangkas overlay `staging` dan `prod` serta memfokuskan seluruh pipeline delivery pada satu environment `dev` (dicatat di `ADR-011`) demi menjaga stabilitas rilis dan keterbatasan resource cluster lokal menjelang tahap *defense*.
- Memilih menggunakan tag *image* berbasis SHA commit yang *immutable* dibandingkan tag `latest` untuk menjamin keterlacakan rilis (`PD-3`), meskipun konsekuensinya membutuhkan otomatisasi pembaruan manifest di repositori GitOps setiap kali ada *build* baru.

## 4. Perbaikan Berikutnya
- Mengaktifkan kembali struktur multi-environment (`staging` dan `prod`) secara penuh saat infrastruktur bermigrasi ke lingkungan CloudStack yang memiliki kapasitas resource lebih memadai.
- Mengimplementasikan Horizontal Pod Autoscaler (HPA) berbasis metrik CPU/memori untuk menggantikan *scaling* manual 3 replika agar alokasi pod dapat menyesuaikan lonjakan beban secara otomatis.