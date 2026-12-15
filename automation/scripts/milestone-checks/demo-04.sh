#!/usr/bin/env bash
# Demo singkat M3 Platform Kubernetes: 4 perintah, jeda Enter di antaranya. Hanya membaca.
#
#   bash scripts/milestone-checks/demo-04.sh             # berhenti tiap langkah
#   bash scripts/milestone-checks/demo-04.sh --no-pause  # langsung semua
#
# Versi lengkap untuk bukti: show-commands.sh 04
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"
PAUSE=1
for a in "$@"; do
  case $a in
    --no-pause) PAUSE=0;;
    -h|--help) sed -n '2,7p' "$0"; exit 0;;
    *) echo "argumen tidak dikenal: $a"; exit 2;;
  esac
done
[ -t 0 ] || PAUSE=0   # tanpa terminal interaktif tidak ada yang bisa menekan Enter

if ! kube_ready; then echo "Cluster belum siap: context harus $KUBE_CONTEXT dan namespace $NS harus ada."; exit 1; fi

ERR=0; N=0; TOTAL=4
# Perintah ditulis utuh (tanpa variabel) supaya yang tampil di layar bisa disalin dan dijalankan.
step() { # "judul" "perintah"
  N=$((N+1))
  printf '\n[%s/%s] %s\n$ %s\n\n' "$N" "$TOTAL" "$1" "$2"
  bash -c "set -o pipefail; $2" </dev/null 2>&1; local rc=$?
  if [ $rc -ne 0 ]; then ERR=$((ERR+1)); echo "(exit code $rc)"; fi
  if [ "$PAUSE" = 1 ] && [ "$N" -lt "$TOTAL" ]; then echo; read -rp '-- Enter untuk lanjut --' _; fi
}

echo "CampusDesk - M3 Platform Kubernetes   $(date '+%Y-%m-%d %H:%M:%S')"
step "Node cluster"                 "kubectl get nodes"
step "Workload, Service, Ingress"   "kubectl -n $NS get deploy,pod,svc,ingress"
step "Image, resources, probe"      "kubectl -n $NS describe deploy $DEPLOY | grep -E 'Image:|Limits|Requests|cpu:|memory:|Liveness|Readiness'"
step "ConfigMap dan Secret (isi Secret tidak ditampilkan)" "kubectl -n $NS get configmap,secret"

echo
[ "$ERR" -eq 0 ] || echo "Perintah gagal: $ERR"
[ "$ERR" -eq 0 ]
