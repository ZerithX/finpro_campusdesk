# Refleksi Individu & Log Kontribusi — Anggota C

| Field | Isi |
|---|---|
| Nama | Nasywa Sasikirana 2410512122 |
| Peran | Security & Operations (M0, M5, M6) · Capacity & FinOps (M8) |

## 1. Kontribusi Utama (PR & Commit)
- **Proposal, Arsitektur, & Keamanan:**
  - Menyusun dokumen proposal kasus (`01-business/proposal.md`), draf batas kepercayaan (`02-architecture/boundaries.md`), dan verifikasi isi token Keycloak (`06-security/SEC-1_isi-token.md`, PR #5 `docs-finpro`).
- **Pairing Security, Observability, & FinOps:**
  - Terlibat dalam verifikasi matriks otorisasi `SEC-2`, analisis Trivy `SEC-3`, SLI/SLO `OPS-1`, Runbook `OPS-2`, serta model biaya FinOps `CAP-3` dan roadmap `CAP-4`.

## 2. Pembelajaran Teknis Utama
- *melakukan pembelajaran terkait perancangan arsitektur aplikasi cloud-native secara menyeluruh, mulai dari isolasi data antar-tenant agar setiap organisasi hanya bisa mengakses datanya sendiri hingga pengelolaan container dan cluster Kubernetes (k3d). Dari sisi keamanan dan CI/CD, memprioritaskan temuan kerentanan berdasarkan dampaknya saat aplikasi berjalan (runtime). Selain itu, proses menghubungkan Prometheus dan Grafana untuk menerjemahkan metrik teknis seperti latency dan availability menjadi indikator kesehatan layanan yang mudah dipahami.*

## 3. Keputusan Desain / Trade-Off yang Dihadapi
- *Pada aspek keamanan API, kami memilih mengembalikan respons 404 Not Found dibanding 403 Forbidden ketika pengguna mencoba mengakses tiket milik tenant lain untuk mencegah kebocoran informasi mengenai keberadaan ID tiket tersebut (existence oracle), meskipun dari sisi debugging pengembang hal ini membuat perbedaan antara tiket yang memang tidak ada dan tiket yang dilarang diakses menjadi tidak langsung terlihat.*

## 4. Perbaikan Berikutnya
- *Ke depannya, sistem perlu dilengkapi dengan enkripsi TLS pada Ingress serta penerapan hak akses database berbasis least privilege (user non-superuser) agar lebih siap untuk lingkungan produksi. Dari sisi operasional, alur deployment ke namespace utama dan konfigurasi alerting otomatis pada Grafana/Prometheus juga perlu distandardisasi supaya pemantauan layanan berjalan konsisten tanpa intervensi manual seperti port-forward..*
