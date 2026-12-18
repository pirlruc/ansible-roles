#!/usr/bin/env bash
# Host-first local parity for CI. Set RUN_MOLECULE=1 to execute all 6 Docker
# Molecule scenarios locally.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if [[ ! -d .venv ]]; then
  python3 -m venv .venv
fi
.venv/bin/pip install -q --require-hashes -r requirements.txt
export PATH="${PWD}/.venv/bin:${PATH}"
ansible-galaxy collection install -r requirements.yml

sh scripts/check-submodule-pins.sh
sh scripts/check-threshold-drift.sh
.venv/bin/python scripts/lint-doc-links.py
.venv/bin/python scripts/check-ansible-guardrails.py
.venv/bin/yamllint .
.venv/bin/ansible-lint
.venv/bin/ansible-playbook --syntax-check playbooks/orchestrate.yml
bash -n scripts/check-ci-local.sh

if command -v shellcheck >/dev/null 2>&1; then
  shellcheck .cursor/install.sh scripts/*.sh
elif command -v docker >/dev/null 2>&1; then
  docker run --rm -v "${PWD}:/work:ro" -w /work \
    ghcr.io/pirlruc/ci-lint:6.20.0 shellcheck .cursor/install.sh scripts/*.sh
fi

if command -v hadolint >/dev/null 2>&1; then
  sh scripts/check-lint-thresholds.sh
elif command -v docker >/dev/null 2>&1; then
  docker run --rm -v "${PWD}:/work:ro" -w /work \
    ghcr.io/pirlruc/ci-container:6.17.0 \
    hadolint --failure-threshold info \
      .devcontainer/Dockerfile \
      molecule/ubuntu-accounts/Dockerfile \
      molecule/ubuntu-docker/Dockerfile \
      molecule/sles-accounts/Dockerfile \
      molecule/sles-docker/Dockerfile \
      molecule/ubuntu-docker-daemon/Dockerfile \
      molecule/sles-docker-daemon/Dockerfile
fi

if [[ "${RUN_MOLECULE:-0}" == "1" ]]; then
  if [[ -z "${DOCKER_HOST:-}" ]] && command -v docker >/dev/null 2>&1; then
    DOCKER_HOST="$(docker context inspect --format '{{.Endpoints.docker.Host}}' 2>/dev/null || true)"
    export DOCKER_HOST
  fi
  for scenario in \
    ubuntu-accounts \
    sles-accounts \
    ubuntu-docker \
    sles-docker \
    ubuntu-docker-daemon \
    sles-docker-daemon; do
    echo "==> molecule test -s ${scenario}"
    .venv/bin/molecule test -s "${scenario}"
  done
fi
