# Checklist Penerimaan Final — Guideline §16 (FD-8)

| # | Butir Guideline §16 | Status | Tautan Bukti |
|---|---|---|---|
| 1 | Case proposal is approved. | ✅ | [`evidence/business/proposal.md`](../evidence/business/proposal.md), [`approval.md`](../evidence/business/approval.md) |
| 2 | Core business workflow is usable. | ✅ | [`BE-3_BE-4_tiket-cluster.md`](../evidence/application-data/BE-3_BE-4_tiket-cluster.md), [`BE-5_BE-7_alur-authz.md`](../evidence/security/BE-5_BE-7_alur-authz.md), [`BE-9_seed-cluster.md`](../evidence/application-data/BE-9_seed-cluster.md) |
| 3 | Persistent data survives application restart as designed. | ✅ | [`M2_persistensi-hapus-pod.md`](../evidence/application-data/M2_persistensi-hapus-pod.md), [`REL-1_hapus-pod.md`](../evidence/reliability-recovery/REL-1_hapus-pod.md) |
| 4 | Container image is reproducible and versioned. | ✅ | [`PD-3_traceability-qs6.md`](../evidence/delivery/PD-3_traceability-qs6.md), [`PD-7_tag-rilis.md`](../evidence/delivery/PD-7_tag-rilis.md) (`v0.1.0` → `754ea29d6a46`) |
| 5 | Kubernetes manifests are declarative and stored with the project. | ✅ | [`deployment/`](../deployment/), [`PD-2_workload.md`](../evidence/platform/PD-2_workload.md) |
| 6 | Configuration and secret decisions are documented. | ✅ | [`ADR-006`](../decisions/ADR-006-configmap-secret.md), [`ADR-010`](../decisions/ADR-010-db-url-service-postgres.md), [`ADR-012`](../decisions/ADR-012-issuer-oidc.md), [`SEC-4_review-secret.md`](../evidence/security/SEC-4_review-secret.md) |
| 7 | CI evidence exists. | ✅ | [`PD-3_traceability-qs6.md`](../evidence/delivery/PD-3_traceability-qs6.md), [`automation/ci/ci.yml`](../automation/ci/ci.yml) |
| 8 | Deployment/CD or GitOps evidence exists. | ✅ | [`PD-4_rollback-gitops.md`](../evidence/delivery/PD-4_rollback-gitops.md), [`REL-2_drift-self-heal.md`](../evidence/reliability-recovery/REL-2_drift-self-heal.md) |
| 9 | Positive and negative authorization tests exist. | ✅ | [`SEC-2_matriks-authz.md`](../evidence/security/SEC-2_matriks-authz.md) (14/14 tes Vitest + `curl` 401/403/404/200) |
| 10 | Security scan is interpreted and prioritized. | ✅ | [`SEC-3_trivy-analisis.md`](../evidence/security/SEC-3_trivy-analisis.md) (0 CRITICAL, 32 HIGH + 3 keputusan) |
| 11 | Operational telemetry is meaningful and not only a default dashboard screenshot. | ✅ | [`OPS-1_sli-slo.md`](../evidence/observability/OPS-1_sli-slo.md), [`OPS-3_panel-bisnis.md`](../evidence/observability/OPS-3_panel-bisnis.md), [`campusdesk-service-health.json`](../evidence/observability/grafana/campusdesk-service-health.json) |
| 12 | At least one service objective/acceptance target is stated. | ✅ | [`OPS-1_sli-slo.md`](../evidence/observability/OPS-1_sli-slo.md) (non-5xx ≥ 99%, p95 ≤ 500 ms, SLA ≥ 95%) |
| 13 | Controlled failure and recovery evidence exists. | ✅ | [`REL-1_hapus-pod.md`](../evidence/reliability-recovery/REL-1_hapus-pod.md), [`REL-2_drift-self-heal.md`](../evidence/reliability-recovery/REL-2_drift-self-heal.md), [`REL-3_db-mati.md`](../evidence/reliability-recovery/REL-3_db-mati.md) |
| 14 | Backup has been restored and validated. | ✅ | [`REL-4_restore-validasi.md`](../evidence/reliability-recovery/REL-4_restore-validasi.md) (RTO 2,08s, 4 tabel identik 100%) |
| 15 | Capacity/cost assumptions are transparent. | ✅ | [`CAP-1_uji-beban.md`](../evidence/capacity-finops/CAP-1_uji-beban.md), [`CAP-2_uji-ulang-3replica.md`](../evidence/capacity-finops/CAP-2_uji-ulang-3replica.md), [`CAP-3_model-biaya.md`](../evidence/capacity-finops/CAP-3_model-biaya.md) |
| 16 | Residual risks and limitations are explicit. | ✅ | [`SEC-5_boundaries-kontrol.md`](../evidence/security/SEC-5_boundaries-kontrol.md), [`CAP-4_CAP-5_roadmap-hpa.md`](../evidence/capacity-finops/CAP-4_CAP-5_roadmap-hpa.md) |
| 17 | Every member can explain the architecture and mandatory controls. | ✅ | Defense lisan & [`demo-script.md`](demo-script.md) |
| 18 | Final report, source, evidence, and reflections are complete. | ✅ | [`final-report.pdf`](../final-report.pdf), [`source/`](../source/), [`evidence/`](../evidence/), [`individual-reflections/`](../individual-reflections/) |
