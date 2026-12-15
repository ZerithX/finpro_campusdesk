#!/usr/bin/env bash
# Tampilkan perintah yang dipakai per milestone BESERTA output aslinya (bahan bukti dan demo).
# Beda dengan run-all.sh: skrip ini tidak menilai PASS/FAIL, hanya menunjukkan output mentah.
# Hanya membaca: tidak ada create/delete/scale, dan isi Secret/token tidak dicetak.
#
#   bash scripts/milestone-checks/show-commands.sh             # semua
#   bash scripts/milestone-checks/show-commands.sh 04 05       # folder tertentu (03 s.d. 09)
#   bash scripts/milestone-checks/show-commands.sh 04 --pause  # jeda tiap perintah (untuk demo)
#   bash scripts/milestone-checks/show-commands.sh --list      # cetak perintah saja, tidak dijalankan
#   bash scripts/milestone-checks/show-commands.sh --no-log
#
# Hasil: 11-demo-defense/checks/commands-<waktu>.txt. Ini bukti MENTAH: Guideline §9 tetap meminta
# interpretasi, limitasi, dan keputusan yang didukung, ditulis manual di file evidence.
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"
SEL=(); LOG=1; PAUSE=0; LIST=0
for a in "$@"; do
  case $a in
    03|04|05|06|07|08|09) SEL+=("$a");;
    --pause) PAUSE=1;; --list) LIST=1; LOG=0;; --no-log) LOG=0;;
    -h|--help) sed -n '2,13p' "$0"; exit 0;;
    *) echo "argumen tidak dikenal: $a"; exit 2;;
  esac
done
[ ${#SEL[@]} -eq 0 ] && SEL=(03 04 05 06 07 08 09)
if [ "$LOG" = 1 ]; then
  mkdir -p "$ROOT/11-demo-defense/checks"
  OUT="$ROOT/11-demo-defense/checks/commands-$(date '+%Y%m%d-%H%M%S').txt"
  exec > >(tee "$OUT") 2>&1
fi

ERR=0
run() { # "penjelasan" "perintah"
  printf '\n# %s\n$ %s\n' "$1" "$2"
  [ "$LIST" = 1 ] && return
  # 2>&1: pesan error ikut tercatat. Perintah gagal ditampilkan apa adanya, skrip lanjut.
  # stdin ditutup supaya perintah tidak memakan jawaban Enter dari --pause.
  bash -c "set -o pipefail; $2" </dev/null 2>&1; local rc=$?
  if [ $rc -ne 0 ]; then ERR=$((ERR+1)); echo "(exit code $rc)"; fi
  if [ "$PAUSE" = 1 ] && [ -t 0 ]; then read -rp '-- Enter untuk lanjut --' _ </dev/tty; fi
}

# Dipakai perintah di bawah lewat environment; nilai token tidak pernah muncul di output.
export APP_URL PROM_URL GRAFANA_URL GITEA_URL GITEA_USER NS DEPLOY ARGO_APP APP_DIR PG_CONTAINER PG_USER PG_DB
if [ "$LIST" = 0 ]; then
  if ! kube_ready; then echo "PERINGATAN: context kubectl bukan $KUBE_CONTEXT atau cluster mati; output kubectl di bawah bukan bukti yang sah."; fi
  load_tokens
  export USERA="$TOK_USERA" USERB="$TOK_USERB" OPERATOR="$TOK_OPERATOR" ADMIN="$TOK_ADMIN"
fi

m03() { section "03 Application & Data (M2)"
  run "Aplikasi dan database sehat" 'curl -sS --max-time 15 $APP_URL/q/health/ready && echo'
  run "usera hanya melihat unitnya" 'curl -sS --max-time 15 -H "Authorization: Bearer $USERA" $APP_URL/api/units && echo'
  run "Daftar tiket usera" 'curl -sS --max-time 15 -H "Authorization: Bearer $USERA" $APP_URL/api/tickets | head -c 800 && echo'
  run "Target SLA per prioritas" 'curl -sS --max-time 15 -H "Authorization: Bearer $USERA" $APP_URL/api/sla-policies && echo'
  run "Laporan SLA per unit (admin)" 'curl -sS --max-time 15 -H "Authorization: Bearer $ADMIN" $APP_URL/api/reports/sla && echo'
  run "Data tersimpan di PostgreSQL" 'docker exec $PG_CONTAINER psql -U $PG_USER -d $PG_DB -c "select u.code, t.status, t.priority, count(*) from tickets t join units u on u.id=t.unit_id group by 1,2,3 order by 1,2,3"'
  run "Tabel yang ada" 'docker exec $PG_CONTAINER psql -U $PG_USER -d $PG_DB -c "\dt"'
}
m04() { section "04 Platform Kubernetes (M3)"
  run "Context dan node cluster" 'kubectl config current-context; kubectl get nodes -o wide'
  run "Namespace" 'kubectl get ns'
  run "Workload, Service, Ingress" 'kubectl -n $NS get deploy,rs,pod,svc,ingress -o wide'
  run "ConfigMap (konfigurasi tidak rahasia)" 'kubectl -n $NS get configmap capstone-app-config -o yaml'
  run "Secret: hanya nama dan jumlah kunci" 'kubectl -n $NS get secret'
  run "Probe, resources, image" 'kubectl -n $NS describe deploy $DEPLOY'
  run "Riwayat rollout" 'kubectl -n $NS rollout history deploy/$DEPLOY; kubectl -n $NS rollout status deploy/$DEPLOY --timeout=10s'
  run "Event terakhir" 'kubectl -n $NS get events --sort-by=.lastTimestamp | tail -15'
  run "Log aplikasi" 'kubectl -n $NS logs deploy/$DEPLOY --tail=15'
}
m05() { section "05 CI/CD & GitOps (M4)"
  run "Commit aplikasi di Gitea (pemicu CI)" 'curl -sS --max-time 15 $GITEA_URL/api/v1/repos/$GITEA_USER/capstone-app/commits?limit=1\&stat=false | grep -oE "\"sha\":\"[0-9a-f]{40}\"" | head -1'
  run "Run CI terakhir" 'curl -sS --max-time 15 $GITEA_URL/api/v1/repos/$GITEA_USER/capstone-app/actions/tasks?limit=3 | grep -oE "\"(run_number|head_sha|status|display_title|created_at|updated_at)\":(\"[^\"]*\"|[0-9]+)"'
  run "Tag image di GitOps (Gitea)" 'curl -sS --max-time 15 $GITEA_URL/$GITEA_USER/capstone-gitops/raw/branch/main/overlays/dev/kustomization.yaml | grep -A2 "name: registry"'
  run "Image yang berjalan di cluster" 'kubectl -n $NS get deploy $DEPLOY -o jsonpath="{.spec.template.spec.containers[0].image}" && echo'
  run "Digest image yang berjalan" 'kubectl -n $NS get pod -l app=capstone-app -o jsonpath="{.items[0].status.containerStatuses[0].imageID}" && echo'
  run "Tag di registry" 'curl -sS --max-time 15 http://127.0.0.1:5001/v2/student/capstone-app/tags/list && echo'
  run "Argo CD Application" 'kubectl -n argocd get application $ARGO_APP -o wide'
  run "Kebijakan sinkronisasi Argo CD" 'kubectl -n argocd get application $ARGO_APP -o jsonpath="{.spec.source}{\"\n\"}{.spec.syncPolicy}{\"\n\"}"'
  run "Riwayat deploy Argo CD" 'kubectl -n argocd get application $ARGO_APP -o jsonpath="{range .status.history[*]}{.deployedAt}{\"  \"}{.revision}{\"\n\"}{end}" | tail -5'
  run "Commit aplikasi di balik tag" 'git -C "$APP_DIR" log --oneline -5'
}
m06() { section "06 Security (M6)"
  code='curl -sS --max-time 15 -o /dev/null -w "%{http_code}\n"'
  run "Tanpa token: harapan 401" "$code \$APP_URL/api/tickets"
  run "Token palsu: harapan 401" "$code -H 'Authorization: Bearer palsu' \$APP_URL/api/tickets"
  run "usera membuka tiket unit lain: harapan 404" 'ID=$(curl -sS --max-time 15 -H "Authorization: Bearer $USERB" $APP_URL/api/tickets | grep -oE "\"id\":[0-9]+" | head -1 | cut -d: -f2); [ -n "$ID" ] || { echo "tidak ada tiket tenant-b"; exit 1; }; echo "tiket tenant-b id=$ID"; '"$code"' -H "Authorization: Bearer $USERA" $APP_URL/api/tickets/$ID'
  # id 999999999 tidak ada: kalau pemeriksaan role rusak, hasilnya 404 dan tidak ada tiket yang berubah.
  run "usera mencoba assign: harapan 403" "$code -X POST -H \"Authorization: Bearer \$USERA\" \$APP_URL/api/tickets/999999999/assign"
  run "operator membuka laporan: harapan 403" "$code -H \"Authorization: Bearer \$OPERATOR\" \$APP_URL/api/reports/sla"
  run "Audit log aksi operator" 'docker exec $PG_CONTAINER psql -U $PG_USER -d $PG_DB -c "select at, actor, role, action, ticket_id, unit_id from audit_log order by id desc limit 8"'
  run "File .env yang ter-commit (kosong = baik)" 'git -C "$APP_DIR" ls-files | grep -E "(^|/)\.env$" || echo "(tidak ada)"'
  run "Port yang dibuka container" 'docker ps --format "table {{.Names}}\t{{.Ports}}"'
}
m07() { section "07 Observability & SLO (M5)"
  run "Target Prometheus" 'curl -sS --max-time 15 "$PROM_URL/api/v1/targets?state=active" | grep -oE "\"(scrapeUrl|health|lastScrape|lastError)\":\"[^\"]*\""'
  run "up" 'curl -sS --max-time 15 -G $PROM_URL/api/v1/query --data-urlencode "query=up" && echo'
  run "Metrik bisnis di aplikasi" 'curl -sS --max-time 15 $APP_URL/q/metrics | grep "^campusdesk"'
  run "Breach SLA di Prometheus" 'curl -sS --max-time 15 -G $PROM_URL/api/v1/query --data-urlencode "query=campusdesk_sla_breached_tickets" && echo'
  run "Request per route dan status (counter)" 'curl -sS --max-time 15 $APP_URL/q/metrics | grep "^http_server_requests_seconds_count"'
  run "Grafana hidup" 'curl -sS --max-time 15 $GRAFANA_URL/api/health'
}
m08() { section "08 Reliability & Recovery (M7): kondisi awal, tanpa merusak apa pun"
  run "Pod dan jumlah restart" 'kubectl -n $NS get pod -o wide'
  run "Liveness dan readiness" 'curl -sS --max-time 15 $APP_URL/q/health/live && echo && curl -sS --max-time 15 $APP_URL/q/health/ready && echo'
  run "Database yang ada (restore = *_restore_validation)" 'docker exec $PG_CONTAINER psql -U $PG_USER -d $PG_DB -tAc "select datname, pg_size_pretty(pg_database_size(datname)) from pg_database where not datistemplate order by 1"'
  run "Jumlah baris (pembanding sebelum/sesudah restore)" 'docker exec $PG_CONTAINER psql -U $PG_USER -d $PG_DB -c "select (select count(*) from units) units, (select count(*) from sla_policy) sla_policy, (select count(*) from tickets) tickets, (select count(*) from audit_log) audit_log"'
}
m09() { section "09 Capacity & FinOps (M8)"
  run "Pemakaian node" 'kubectl top nodes'
  run "Pemakaian pod" 'kubectl -n $NS top pod'
  run "Requests dan limits" 'kubectl -n $NS get deploy $DEPLOY -o jsonpath="{.spec.template.spec.containers[0].resources}" && echo'
  run "Kapasitas node yang sudah dialokasikan" 'kubectl describe nodes | grep -A8 "Allocated resources"'
  run "Pemakaian container lab" 'docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}"'
}

ver() { git -C "$1" log -1 --format=%h 2>/dev/null || echo -; }
echo "CampusDesk - perintah dan output per milestone"
echo "Waktu          : $(date '+%Y-%m-%d %H:%M:%S %Z')"
echo "capstone-app   : $(ver "$APP_DIR")   portofolio: $(ver "$ROOT")"
for m in "${SEL[@]}"; do "m$m"; done
echo
[ "$LIST" = 0 ] && echo "Selesai $(date '+%Y-%m-%d %H:%M:%S %Z'); perintah gagal: $ERR"
[ "$LOG" = 1 ] && echo "Hasil tersimpan: ${OUT#"$ROOT"/}"
[ "$ERR" -eq 0 ]
