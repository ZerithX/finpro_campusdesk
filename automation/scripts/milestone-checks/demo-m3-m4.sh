#!/usr/bin/env bash
# Demo M3 (Platform Kubernetes) dan M4 (Delivery Automation). Hanya membaca, jalankan dari Git Bash.
#
#   bash scripts/milestone-checks/demo-m3-m4.sh                # M3 lalu M4, Enter tiap langkah
#   bash scripts/milestone-checks/demo-m3-m4.sh m3             # M3 saja (atau m4)
#   bash scripts/milestone-checks/demo-m3-m4.sh --full         # output describe/yaml lengkap
#   bash scripts/milestone-checks/demo-m3-m4.sh --no-pause
#   bash scripts/milestone-checks/demo-m3-m4.sh --gitops "C:\path\helpdesk-gitops"
#   PF_PORT=18080 bash scripts/milestone-checks/demo-m3-m4.sh  # kalau port 8080 terpakai
REPO="${GITOPS_DIR:-}"   # dibaca sebelum _common.sh mengisi nilai bawaannya
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"
REPO="${REPO:-$GITOPS_DIR}"; PF_PORT="${PF_PORT:-8080}"
PAUSE=1; FULL=0; SEL=()
while [ $# -gt 0 ]; do
  case $1 in
    m3|m4) SEL+=("$1");;
    --full) FULL=1;;
    --no-pause) PAUSE=0;;
    --gitops) REPO=${2:-}; [ -n "$REPO" ] || { echo "--gitops butuh path"; exit 2; }; shift;;
    -h|--help) sed -n '2,9p' "$0"; exit 0;;
    *) echo "argumen tidak dikenal: $1"; exit 2;;
  esac; shift
done
[ ${#SEL[@]} -eq 0 ] && SEL=(m3 m4)
[ -t 0 ] || PAUSE=0
if ! kube_ready; then echo "Cluster belum siap: context harus $KUBE_CONTEXT dan namespace $NS harus ada."; exit 1; fi
if [[ " ${SEL[*]} " == *" m4 "* ]] && ! git -C "$REPO" rev-parse --git-dir >/dev/null 2>&1; then
  echo "Repo GitOps tidak ditemukan: $REPO"; echo 'Pakai: --gitops "C:\path\helpdesk-gitops"'; exit 1
fi

ERR=0; N=0; PF=""
PF_LOG="$(mktemp)"
stop_pf() { [ -n "$PF" ] && kill "$PF" 2>/dev/null && wait "$PF" 2>/dev/null; PF=""; return 0; }
trap 'stop_pf; rm -f "$PF_LOG"' EXIT
trap 'exit 130' INT TERM

fail()  { ERR=$((ERR+1)); echo "(GAGAL: $1)"; }
pause() { if [ "$PAUSE" = 1 ]; then echo; read -rp '-- Enter untuk lanjut --' _; fi; }
title() { N=$((N+1)); printf '\n[%s] %s\n' "$N" "$1"; }
step()  { # "judul" "perintah"
  title "$1"; printf '$ %s\n\n' "$2"
  bash -c "set -o pipefail; $2" </dev/null 2>&1 || fail "exit code $?"
  pause
}
# "judul" "perintah" "filter ringkas"; --full memakai perintah tanpa filter.
step_brief() { if [ "$FULL" = 1 ]; then step "$1" "$2"; else step "$1" "$2 | $3"; fi; }

IMG="kubectl -n $NS get pod -l app=capstone-app -o custom-columns=POD:.metadata.name,IMAGE:.spec.containers[0].image"
export REPO

health_via_port_forward() {
  title "Readiness + database lewat port-forward"
  printf '$ kubectl -n %s port-forward svc/capstone-app %s:80 &\n' "$NS" "$PF_PORT"
  kubectl -n "$NS" port-forward svc/capstone-app "$PF_PORT:80" >"$PF_LOG" 2>&1 & PF=$!
  local i up=0
  for i in $(seq 1 20); do
    # Tunggu konfirmasi kubectl sendiri: kalau port dipakai program lain, curl bisa mengenai program itu.
    if grep -q 'Forwarding from' "$PF_LOG"; then up=1; break; fi
    kill -0 "$PF" 2>/dev/null || break
    sleep 0.5
  done
  if [ "$up" = 1 ]; then
    printf '$ curl http://localhost:%s/q/health/ready\n\n' "$PF_PORT"
    curl -sS --max-time 10 -f "http://localhost:$PF_PORT/q/health/ready" && echo || fail "health tidak 200"
  else
    cat "$PF_LOG"; fail "port-forward tidak jalan; coba PF_PORT=18080"
  fi
  stop_pf
  pause
}

demo_m3() {
  section "M3 - PLATFORM KUBERNETES"
  step "Cluster" "kubectl get nodes"
  step "Seluruh workload" "kubectl -n $NS get deploy,rs,pod,svc,ingress$([ "$FULL" = 1 ] && echo ' -o wide')"
  step "Pod aplikasi" "kubectl -n $NS get pods -l app=capstone-app -o wide"
  step "Image yang digunakan" "$IMG"
  step_brief "Probe dan resources" "kubectl -n $NS describe deployment $DEPLOY" "grep -E 'Image:|Limits|Requests|cpu:|memory:|Liveness|Readiness'"
  health_via_port_forward
  step "ConfigMap" "kubectl -n $NS get configmap"
  step_brief "Isi ConfigMap (bukan rahasia)" "kubectl -n $NS get configmap capstone-app-config -o yaml" "sed -n '/^data:/,/^kind:/p'"
  step "Secret (hanya nama, tanpa nilai)" "kubectl -n $NS get secret"
  step_brief "Kondisi pod" "kubectl -n $NS describe pod -l app=capstone-app" "grep -E '^Name:|^Node:|^Status:|State:|Ready|Restart Count|QoS'"
}

demo_m4() {
  section "M4 - DELIVERY AUTOMATION"
  step "Deployment" "kubectl -n $NS get deployment $DEPLOY -o wide"
  step "Riwayat rollout" "kubectl -n $NS rollout history deployment/$DEPLOY"
  step "Image yang sedang running" "$IMG"
  step "Status repo GitOps lokal" 'git -C "$REPO" status -sb'
  step "Commit GitOps lokal terakhir" 'git -C "$REPO" log --oneline -5'
  step "Image tag di GitOps lokal" 'git -C "$REPO" grep -n newTag -- overlays || git -C "$REPO" grep -n capstone-app'
  step "Argo CD" "kubectl -n argocd get applications"
  step "Detail Argo CD ($ARGO_APP)" "kubectl -n argocd get application $ARGO_APP -o wide"

  # Argo CD membaca Gitea; clone lokal dari GitHub bisa tertinggal karena CI menulis tag ke Gitea.
  title "Traceability: tag yang dibaca Argo CD = image di cluster"
  local url path run tag
  url="$GITEA_URL/$GITEA_USER/capstone-gitops/raw/branch/main"
  path=$(kubectl -n argocd get application "$ARGO_APP" -o jsonpath='{.spec.source.path}' 2>/dev/null)
  run=$(k get deploy "$DEPLOY" -o jsonpath='{.spec.template.spec.containers[0].image}'); run=${run##*:}
  tag=$(curl -s -f --max-time 10 "$url/$path/kustomization.yaml" | tr -d '\r' | sed -n 's/^ *newTag: *//p' | head -1)
  printf '  GitOps (Gitea, %s): %s\n  Cluster              : %s\n' "${path:-?}" "${tag:-tidak terbaca}" "${run:-tidak terbaca}"
  if [ -n "$tag" ] && [ "$tag" = "$run" ]; then echo "  SAMA"; else fail "tag tidak sama atau tidak terbaca"; fi
}

echo "CampusDesk - demo ${SEL[*]}   $(date '+%Y-%m-%d %H:%M:%S')"
for m in "${SEL[@]}"; do "demo_$m"; done
echo
if [ "$ERR" -eq 0 ]; then echo "Selesai, semua perintah berhasil."; else echo "Selesai, perintah gagal: $ERR"; exit 1; fi
