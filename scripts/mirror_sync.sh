#!/usr/bin/env bash
set -Eeuo pipefail

# Sincronización bidireccional manual entre GitHub y GitLab.
# Requiere remotos 'github' y 'gitlab' configurados.
# Uso:
#   ./scripts/mirror_sync.sh --check
#   ./scripts/mirror_sync.sh --push-all
#   ./scripts/mirror_sync.sh --sync

MODE="${1:---check}"
BRANCH="${BRANCH:-$(git rev-parse --abbrev-ref HEAD)}"

have_remote() { git remote get-url "$1" >/dev/null 2>&1; }

check() {
  have_remote github || { echo "Falta remoto github"; exit 1; }
  have_remote gitlab || { echo "Falta remoto gitlab"; exit 1; }
  git fetch github --prune
  git fetch gitlab --prune
  echo "== github/$BRANCH =="
  git rev-parse "github/$BRANCH" 2>/dev/null || echo "(no existe)"
  echo "== gitlab/$BRANCH =="
  git rev-parse "gitlab/$BRANCH" 2>/dev/null || echo "(no existe)"
  echo "== local =="
  git rev-parse HEAD
  if git rev-parse "github/$BRANCH" >/dev/null 2>&1 && git rev-parse "gitlab/$BRANCH" >/dev/null 2>&1; then
    if [[ "$(git rev-parse github/$BRANCH)" == "$(git rev-parse gitlab/$BRANCH)" ]]; then
      echo "MIRROR_OK: github y gitlab están en el mismo commit para $BRANCH"
    else
      echo "MIRROR_DIVERGED: los remotos difieren en $BRANCH"
      exit 2
    fi
  fi
}

push_all() {
  git push github "$BRANCH"
  git push gitlab "$BRANCH"
  git push github --tags || true
  git push gitlab --tags || true
  check
}

sync() {
  # Sincronización simple: toma el remoto más adelantado y empuja al otro.
  # Para conflictos reales, resolver manualmente.
  check || true
  git fetch github "$BRANCH"
  git fetch gitlab "$BRANCH"
  local gh gl
  gh=$(git rev-parse "github/$BRANCH")
  gl=$(git rev-parse "gitlab/$BRANCH")
  if [[ "$gh" == "$gl" ]]; then
    echo "Ya sincronizados"
    exit 0
  fi
  if git merge-base --is-ancestor "$gh" "$gl"; then
    echo "GitLab está adelantado; empujando a GitHub"
    git push github "gitlab/$BRANCH:$BRANCH"
  elif git merge-base --is-ancestor "$gl" "$gh"; then
    echo "GitHub está adelantado; empujando a GitLab"
    git push gitlab "github/$BRANCH:$BRANCH"
  else
    echo "Divergencia real: requiere merge/rebase manual"
    exit 2
  fi
  check
}

case "$MODE" in
  --check) check ;;
  --push-all) push_all ;;
  --sync) sync ;;
  *) echo "Uso: $0 --check|--push-all|--sync"; exit 1 ;;
esac
