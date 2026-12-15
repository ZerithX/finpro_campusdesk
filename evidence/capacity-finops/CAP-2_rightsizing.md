# CAP-2: Evaluasi Rightsizing Resource Pod

| Field | Isi |
|---|---|
| Scope | Membandingkan `requests` dan `limits` CPU/memori pod `capstone-app` saat ini terhadap pemakaian puncak hasil uji beban `CAP-1` |
| Owner | Radya (dibantu Antigravity; area M8) |
| Source / versi | `capstone-gitops` `83d9176` (`base/deployment.yaml` & `overlays/dev/kustomization.yaml`), hasil `CAP-1_uji-beban.md` |
| Timestamp | 2026-12-03 17:33 WIB (analisis); **2026-12-04 15:56–16:00 WIB (diterapkan & diverifikasi di cluster)** |
| Method | Analisis selisih antara konfigurasi manifest aktif dan konsumsi puncak `kubectl top pod` selama beban 20 VU (210,31 RPS) |
| Decision supported | PRD 05 CAP-2 (menjawab "resource mana yang kelebihan atau kekurangan?") |

## 1. Tabel Perbandingan Resource

| Status | Request CPU | Limit CPU | Request Memori | Limit Memori |
|---|---|---|---|---|
| **Saat ini (manifest GitOps)** | `100m` | `500m` | `192Mi` | `512Mi` |
| **Terpakai (puncak CAP-1, 210 RPS)** | `502m` (mentok limit) | `502m` (throttled) | `51Mi` | `51Mi` |
| **Sesudah (diterapkan, `83d9176`)** | **`200m`** | **`1000m`** | **`96Mi`** | **`256Mi`** |

## 2. Analisis Kelebihan & Kekurangan

1. **Memori — Kelebihan (Over-provisioned):**
   - `request 192Mi` dan `limit 512Mi` masih warisan konfigurasi awal Java/Quarkus. Setelah migrasi ke Node.js + Hono (`ADR-014`), konsumsi puncak saat 20 pengguna bersamaan hanya **`51Mi`** (idle `38–39Mi`).
   - Menurunkan `request` ke `96Mi` dan `limit` ke `256Mi` menghemat **50% alokasi memori** tanpa risiko OOMKill (masih menyisakan ruang ~5× dari pemakaian puncak).
2. **CPU — Kekurangan saat beban puncak (CPU-throttled):**
   - Pada beban normal/demo, CPU hanya `7m–8m`. Namun saat uji beban `210 req/s`, CPU langsung mentok di `500m` (`499m–502m`).
   - Menaikkan `request` ke `200m` dan `limit` ke `1000m` (atau menambah replica lewat HPA di `CAP-5`) akan menghilangkan throttling saat lonjakan trafik.

## 3. Penerapan & Verifikasi di Cluster (`2026-12-04 15:56–16:01 WIB`)

Perubahan rightsizing (`200m/1000m` CPU, `96Mi/256Mi` memori) **diterapkan bersamaan dengan scale-out ke 3 replica** (atas arahan dosen) melalui GitOps di `capstone-gitops` commit **`83d9176`** (`ops(dev): scale to 3 replicas and rightsize cpu/memory (CAP-2)`):
- **Argo CD:** `Synced` / `Healthy` pada revisi `83d91768bf499b19fa6d635be8621e587dbd2347`.
- **RollingUpdate:** ReplicaSet baru `capstone-app-5f68986795` menggantikan ReplicaSet lama `64b8648bc9` secara bertahap tanpa downtime; tiap pod baru `1/1 Running` dalam **~7 detik** (`0` restart).
- **Konsumsi aktual 3 pod (`kubectl top pod -n capstone`, `16:00 WIB`):**
  - `capstone-app-5f68986795-f5lv8` (`server-0`): `9m` CPU, `32Mi` RAM
  - `capstone-app-5f68986795-mb5bx` (`server-0`): `9m` CPU, `29Mi` RAM
  - `capstone-app-5f68986795-qxcqn` (`agent-0`): `20m` CPU, `28Mi` RAM
- **Log & Health:** seluruh 3 pod start bersih tanpa error migrasi (membuktikan *PostgreSQL advisory lock* bekerja pada multi-replica) dan `/q/health/ready` mengembalikan `200 UP`.

## Limitation

- Angka puncak `51Mi` berasal dari `kubectl top pod` pada beban `GET` 2 menit; beban tulis + query laporan besar dalam jangka panjang dapat sedikit menaikkan heap V8 Node.js.
