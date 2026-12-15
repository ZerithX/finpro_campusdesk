# Refleksi Individu & Log Kontribusi — Radya Muhammad Ikmal

| Field | Isi |
|---|---|
| Nama | Radya Muhammad Ikmal |
| NIM | 2410512046 |
| Peran | Application & Data (termasuk Auth/OIDC) · Koordinator Teknis |

---

## 1. Kontribusi Utama

Selama pengerjaan CampusDesk, kontribusi saya berfokus pada pengembangan backend, integrasi keamanan identitas, serta koordinasi dan verifikasi *end-to-end* di klaster lab:

- **Migrasi Stack & Pengembangan Backend MVP (rilis `v0.1.0` / commit `754ea29`):**
  - Melakukan migrasi dari *walking skeleton* Java/Quarkus ke **Node.js 24 + TypeScript (Hono, Drizzle ORM, Vitest, `prom-client`)** dengan mempertahankan seluruh kontrak platform (`/q/health/*`, `/q/metrics`, `/q/swagger-ui`, `DB_URL`) sesuai `ADR-014`.
  - Mengerjakan `BE-1` s.d. `BE-9`: konfigurasi *Group Membership mapper* Keycloak, verifikasi JWT OIDC (`jose`) + `TenantContext`, migrasi skema `tickets` & `audit_log` dengan *PostgreSQL advisory lock*, filter multi-tenant terpusat (`selectTickets`), *state machine* tiket + `audit_log` atomik, `14` tes negatif `authz-matrix` (total **`166` tes otomatis lulus di CI**), laporan SLA per unit, metrik Prometheus, dan skrip *seed* idempotent `db:seed:dev`.
- **Operasional Lab, GitOps, & Verifikasi Bukti:**
  - Menyiapkan dan melakukan debugging paket lab dosen (`T2`, `T8`, `T9`, `T10`), sinkronisasi GitOps (`PR #5`), serta menerapkan penskalaan **3 replica**, *rightsizing* `CAP-2` (`83d9176`), dan *lifecycle hook* `preStop: sleep 5`.
  - Melakukan verifikasi langsung di klaster serta menyusun dokumentasi bukti untuk `BE-9`/`BE-10`, `PD-3`/`PD-4`/`PD-7`, `OPS-1`–`OPS-3`, `SEC-1`–`SEC-6`, `REL-1`–`REL-5`, dan `CAP-1`–`CAP-5`.

---

## 2. Pembelajaran Teknis Utama

1. **Perbedaan jaringan internal klaster vs host pada OIDC (`ADR-012`):** Awalnya verifikasi token gagal karena Keycloak diakses dari laptop lewat `localhost:8081` (sehingga klaim `iss` di token bernilai `localhost:8081`), sementara pod di dalam klaster hanya bisa mengambil JWKS lewat `keycloak:8080` di `capstone-net`. Dari sini saya belajar memisahkan konfigurasi `OIDC_ISSUER` (untuk discovery/JWKS) dan `OIDC_TOKEN_ISSUER` (untuk validasi klaim `iss`).
2. **Dampak nyata pengujian *chaos* dan uji beban terhadap kode aplikasi:** Pengujian langsung membuka celah yang tidak terlihat saat tes fungsional biasa. Saat PostgreSQL dimatikan (`REL-3`), saya melihat pentingnya `pool.on('error')` dan pemisahan `readinessProbe` vs `livenessProbe` agar pod tidak crash/restart berulang. Saat uji beban 20 VU (`CAP-1`/`CAP-2`), baru terlihat CPU mengalami *throttling* di `500m` padahal memori hanya terpakai `51Mi`, dan saat satu pod dihapus di tengah beban 783 req/s muncul 5 error `502` *in-flight* yang mendorong penambahan `preStop: sleep 5`.
3. **Disiplin GitOps sebagai *single source of truth*:** Menguji *drift self-heal* (`REL-2`) dan *rollback* lewat `git revert` (`PD-4`) membuat saya paham mengapa perubahan di Kubernetes seharusnya tidak dilakukan lewat `kubectl` manual — seluruh riwayat *scale*, *rightsizing*, maupun pemulihan rilis menjadi terlacak rapi di Git.

---

## 3. Keputusan Desain & Trade-Off yang Dihadapi

- **Pertukaran peran & substitusi stack (10 November — `ADR-014`):** Setelah peran ditukar dan saya memegang Application & Data, kami dihadapkan pada pilihan tetap memakai Java/Quarkus (sesuai template referensi) atau berpindah ke TypeScript. Saya mengusulkan pindah ke TypeScript karena jauh lebih saya kuasai, sehingga tidak ada kode "kotak hitam" yang gagal saya jelaskan saat defense. *Trade-off*-nya adalah waktu satu hari kerja untuk migrasi, tetapi terbayar lunas karena pengembangan fitur dan `166` tes berjalan jauh lebih cepat tanpa mengubah konfigurasi GitOps maupun Prometheus.
- **Pemotongan scope (23 November — `ADR-011`):** Menjelang akhir semester, kami memutuskan memotong overlay `staging`/`prod`, fitur komentar tiket, paginasi, dan kalender jam kerja SLA. Keputusan ini sulit karena secara fitur terlihat lebih sederhana, tetapi sangat tepat agar seluruh kontrol wajib *cloud computing* (backup–restore tervalidasi `REL-4`, matriks otorisasi `SEC-2`, dan uji beban + *rightsizing* `CAP-1`/`CAP-2`) benar-benar terbukti secara empiris, bukan sekadar klaim di dokumen.

---

## 4. Perbaikan Berikutnya

Jika proyek ini dilanjutkan ke tahap produksi atau saya mengerjakan proyek serupa ke depan, ada dua hal utama yang ingin saya perbaiki:

1. **Keamanan & Operasional Produksi:** Menerapkan pengguna PostgreSQL *non-superuser* (`SEC-7`), mengaktifkan terminasi TLS di Ingress/Load Balancer, mengotomatisasi *backup* terjadwal dengan uji *restore* rutin, serta mengganti *scrape* Prometheus berbasis NodePort menjadi `ServiceMonitor` agar seluruh replika terpantau merata (bukan sampel satu pod acak).
2. **Ritme Kolaborasi & Pembagian PR:** Menetapkan *branch* dan jadwal PR kecil per anggota sejak minggu pertama agar distribusi kontribusi di riwayat Git lebih merata sejak awal dan tidak menumpuk di fase verifikasi akhir.
