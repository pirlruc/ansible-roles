#!/usr/bin/env bash
# Local parity for ci.yml (CI-008). The ops jobs run from the commit that ci.yml
# pins, on the committed state. RUN_MOLECULE=1 also runs the Molecule scenarios,
# three at a time. Set MOLECULE_JOBS to change that.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if [[ ! -d .venv ]]; then
  python3 -m venv .venv
fi
.venv/bin/pip install -q --disable-pip-version-check --require-hashes -r requirements.txt
export PATH="${PWD}/.venv/bin:${PATH}"
ansible-galaxy collection install -r requirements.yml >/dev/null

if [[ -n "$(git status --porcelain)" ]]; then
  echo "note: the ops jobs read HEAD. Uncommitted changes are not checked by them." >&2
fi

actionlint .github/workflows/*.yml
python scripts/check-ansible-guardrails.py
yamllint .
ansible-lint
ansible-playbook --syntax-check playbooks/orchestrate.yml
sh scripts/check-lint-thresholds.sh

# ansible runs below with Molecule in parallel, and thresholds ran above.
sh scripts/run-ops-local.sh .github/workflows/ci.yml --skip ansible thresholds

# These jobs use an image or a permission that this machine does not have. The
# scanners run here from their own images, and CI runs the jobs themselves.
gitleaks_image="ghcr.io/gitleaks/gitleaks:v8.30.1@sha256:b109bc5f8f76a38196a3e413704fc5b9e3c32360bce4e4b603bd6f45b3721dbb"
docker run --rm -v "${PWD}:/repo:ro" "${gitleaks_image}" detect --source /repo --redact --no-banner
echo "CI only: devcontainer, scorecard, supply-chain, semgrep, codeql"

if [[ "${RUN_MOLECULE:-0}" == "1" ]]; then
  if [[ -z "${DOCKER_HOST:-}" ]]; then
    DOCKER_HOST="$(docker context inspect --format '{{.Endpoints.docker.Host}}')"
    export DOCKER_HOST
  fi
  logs="$(mktemp -d)"
  trap 'rm -rf "${logs}"' EXIT
  run_scenario() {
    if molecule test -s "$1" >"${logs}/$1.log" 2>&1; then
      echo "molecule $1: passed"
    else
      tail -n 60 "${logs}/$1.log"
      echo "molecule $1: FAILED"
      return 1
    fi
  }
  pids=()
  for scenario in ubuntu-accounts ubuntu-docker ubuntu-docker-daemon sles-accounts sles-docker sles-docker-daemon; do
    while (($(jobs -rp | wc -l) >= ${MOLECULE_JOBS:-3})); do sleep 1; done
    run_scenario "${scenario}" &
    pids+=("$!")
  done
  fail=0
  for pid in "${pids[@]}"; do wait "${pid}" || fail=1; done
  [[ "${fail}" -eq 0 ]]
else
  echo "Molecule skipped. Set RUN_MOLECULE=1 to run it."
fi
