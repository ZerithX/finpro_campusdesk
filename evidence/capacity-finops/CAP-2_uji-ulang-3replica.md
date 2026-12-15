# CAP-2 Uji Ulang + Chaos Reliability: Load Test 20 VU pada 3 Replica (Setelah Rightsizing)

| Field | Isi |
|---|---|
| Scope | Uji beban ulang (`20 VU × 60 detik`) setelah penerapan rightsizing (`200m/1000m` CPU, `96Mi/256Mi` RAM) dan scale-out ke **3 replica**, sekaligus **menghapus 1 pod secara paksa pada detik ke-20** untuk menguji ketahanan (*reliability under load*) |
| Owner | Radya (dibantu Antigravity; area M7/M8) |
| Source / versi | `capstone-gitops` `83d9176` (`3` replica, ReplicaSet `5f68986795`), `capstone-app` `v0.1.0` (`754ea29`), `09-capacity-finops/load-test.mjs` |
| Timestamp | 2026-12-04 16:03:27 – 16:04:28 WIB |
| Method | Jalankan `load-test.mjs` (`VUS=20`, `DURATION_SEC=60`, token `usera`) → pada T+20s jalankan `kubectl -n capstone delete pod capstone-app-5f68986795-f5lv8 --wait=false` → pantau `rollout status` dan `kubectl top pod -n capstone` |
| Decision supported | PRD 05 CAP-2 (verifikasi pasca-rightsizing), PRD 04 REL-1 (ketahanan pod failure pada multi-replica), Quality Scenario QS3 & QS4 |

## 1. Perbandingan Sebelum vs Sesudah Rightsizing + 3 Replica

| Metrik | Sebelum (`CAP-1`: 1 replica, `100m/500m`, `192Mi/512Mi`) | Sesudah (`83d9176`: 3 replica, `200m/1000m`, `96Mi/256Mi` + hapus 1 pod) | Target SLO / QS4 |
|---|---|---|---|
| **Total Request** | `25.240` (120s) | **`46.997`** (60s) | — |
| **Throughput (RPS)** | `210,31 req/s` | **`783,19 req/s`** (**3,7× lipat**) | — |
| **Latensi p50** | `92,00 ms` | **`15,32 ms`** (**6× lebih cepat**) | — |
| **Latensi p95** | `192,07 ms` | **`76,34 ms`** (**2,5× lebih cepat**) | ≤ 500 ms (**PASS**) |
| **Latensi p99** | `282,38 ms` | **`163,89 ms`** | — |
| **Success / Error Rate** | `100%` / `0%` (tanpa chaos) | **`99,989%`** / **`0,011%`** (`5`×`502` dari `46.997` saat 1 pod dihapus) | ≥ 99% / < 1% (**PASS**) |
| **CPU Puncak per Pod** | `502m` (throttled di `500m`) | `637m` – `653m` (limit `1000m`, **tanpa throttling**) | — |
| **Memori Puncak per Pod** | `51Mi` (limit `512Mi`) | `41Mi` – `45Mi` (limit `256Mi`) | — |

## 2. Observasi Chaos Reliability di Tengah Beban (`16:03:48 WIB`)

- **Pod korban:** `capstone-app-5f68986795-f5lv8` dihapus pada `16:03:48.694 WIB` ketika beban 20 VU (~783 RPS) sedang berjalan.
- **Pemulihan pod:** `deployment "capstone-app" successfully rolled out` — pod pengganti **`capstone-app-5f68986795-pcqjr`** (`1/1 Running`, `0` restart) siap dalam **`8,71 detik`**.
- **Distribusi beban pasca-pulih (`T+45s`, `kubectl top pod -n capstone`):**
  - `capstone-app-5f68986795-mb5bx` (`server-0`): `637m` CPU, `41Mi` RAM
  - `capstone-app-5f68986795-pcqjr` (`server-0`): `653m` CPU, `44Mi` RAM
  - `capstone-app-5f68986795-qxcqn` (`agent-0`): `637m` CPU, `45Mi` RAM
- **Dampak ke pengguna:** dari `46.997` request selama 60 detik, **`46.992` sukses (`200 OK`)** dan hanya **`5` request mengembalikan `502`** (`0,011%`), karena 2 pod lain tetap melayani trafik tanpa jeda total.

## Interpretation

1. **Rightsizing + 3 replica terbukti sangat efektif:** menaikkan `limits.cpu` ke `1000m` menghilangkan bottleneck throttling sebelumnya (`637m–653m` terpakai merata di ketiga pod), mendorong throughput naik **3,7×** (`210 → 783 RPS`) dan memangkas `p95` dari `192 ms` menjadi **`76,34 ms`**.
2. **Ketahanan multi-replica terbukti nyata:** penghapusan 1 pod di tengah beban penuh tetap menjaga ketersediaan di **`99,989%`** (jauh di atas SLO `99%`).

## Limitation

- Terdapat `5` respons `502` (`0,011%`) saat pod korban dimatikan karena request *in-flight* yang kebetulan sedang diproses pada detik terminasi sebelum endpoint Service diperbarui. Untuk mencapai `0` error penuh di produksi, diperlukan `lifecycle.preStop` (`sleep 5`) dan *graceful shutdown* HTTP server.
