#!/usr/bin/env bash
set -Eeuo pipefail

# Configura remotos para mirror GitHub <-> GitLab.
# Edita estas variables o expórtalas antes de ejecutar.
GITHUB_REPO="${GITHUB_REPO:-git@github.com:BENDER35/sc_autoinst_chromeos_C20.git}"
GITLAB_REPO="${GITLAB_REPO:-git@gitlab.com:BENDER_5000/sc_autoinst_chromeos_C20.git}"

git remote remove github 2>/dev/null || true
git remote remove gitlab 2>/dev/null || true
git remote remove origin 2>/dev/null || true

git remote add origin "$GITHUB_REPO"
git remote add github "$GITHUB_REPO"
git remote add gitlab "$GITLAB_REPO"

# Push a ambos remotos con un solo comando: git push all
git remote remove all 2>/dev/null || true
git remote add all "$GITHUB_REPO"
git remote set-url --add --push all "$GITHUB_REPO"
git remote set-url --add --push all "$GITLAB_REPO"

git remote -v
echo "Remotos configurados. Usa: git push all --all && git push all --tags"
