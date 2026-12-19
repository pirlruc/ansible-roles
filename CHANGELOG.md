# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [2.0.0] - 2026-12-18

### Breaking Changes

- Decoupled `roles/docker` from `roles/docker_daemon` (`AR-ROLE-002`): `roles/docker` no longer implicitly calls `include_role: docker_daemon`. Callers that want the hardened `/etc/docker/daemon.json` must invoke `docker_daemon` explicitly (`playbooks/orchestrate.yml` now invokes both).

### Fixed

- Fixed multi-group member removal in `roles/group_membership` by querying the full `group` `getent` database once instead of overwriting `ansible_facts.getent_group` inside a loop.
- Made SLES `transactional-update` package installation idempotent in `roles/docker` by checking `rpm -q` before invoking `transactional-update`.
- Handled whitespace-only `/etc/docker/daemon.json` files cleanly in `roles/docker_daemon`.
- Refreshed Ubuntu 26.04 and SLES 16 pinned package versions in Molecule and devcontainer Dockerfiles.
- Removed hardcoded `/tmp/hadolint-failure-threshold` temp file from `scripts/check-lint-thresholds.sh` and expanded `scripts/check-ci-local.sh` with `shellcheck`, `hadolint`, doc-link, guardrail, and optional Docker Molecule parity.

### Changed

- Upgraded pinned Python toolchain (`ansible-core==2.22.0`, `ansible-lint==26.11.0`, `molecule==26.11.0`, `molecule-plugins[docker]==26.11.0`) with hash-locked `requirements.txt`.
- Bumped `commondevops` to `v6.20.1` and `containerdevops` to `6.17.1`; adopted `common-ansible-verify` `checkout_guardrails` + `packs_token` and `common-required-jobs`.

## [1.1.1] - 2026-11-25

### Added

- MIT `LICENSE`. The copyright holder is The ansible-roles authors.
- `SECURITY.md` sends vulnerability reports to GitHub private vulnerability reporting on this repository.

### Changed

- `scripts/check-ci-local.sh` installs Python dependencies with `pip install --require-hashes`.
- `codeql.yml` calls `common-codeql` for the actions language.
- Pins are guardrails 1.17.1, github-scaffold 1.14.3, commondevops v6.12.0, and containerdevops 6.10.0.

## [1.1.0] - 2026-11-15

### Added

- `docker_daemon` refuses any host that is not Ubuntu 26.04 or SLES 16.
  Molecule covers the merge on both, including a key the fragment does not mention.
- `release.yml` publishes a GitHub Release from an annotated `1.*` tag.
- Callers pin commondevops `v6.5.0`.

### Fixed

- The thresholds job pins `ubuntu-24.04`.
- Dependabot's docker update no longer sends the git registry token to registry.suse.com.

## [1.0.0] - 2026-11-15

### Added

- Role `git_core` installs the `git-core` package on Ubuntu 26.04 and SLES 16.
  The orchestrator runs it when `orchestrator_install_git` is true.

### Changed

- Pin `docs/guardrails` to 1.15.0 and `.github/scaffold` to 1.12.0.
- Call commondevops 6.5.0 and containerdevops 6.5.0. Molecule, yamllint, and
  ansible-lint run through `common-ansible-verify`. Requirements are hash-locked.
- Dependabot gives each ecosystem a 7-day cooldown and groups the updates.
- SLES Molecule package installs stay pinned to the SLE-BCI 16.0 versions for
  the current base digest.
