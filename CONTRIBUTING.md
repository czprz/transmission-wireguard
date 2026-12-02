# Contributing to transmission-wireguard

Thank you for considering contributing! Here are some guidelines to help you get started:

## How to Contribute
- Fork the repository and create your branch from `main`.
- Make your changes with clear, descriptive commit messages.
- If adding a feature, update documentation and add tests if possible.
- Run `make lint` and `make test` (or see below for manual steps) before submitting a PR.
- Open a pull request and describe your changes.

## Development
- A dev container (`.devcontainer/`) ships Helm, ct, kubeconform, yq, helm-unittest and Docker at the versions CI uses, plus the Claude Code, Codex and GitHub Copilot CLIs (logins persist across rebuilds). Open the repo in VS Code and choose "Reopen in Container", or use GitHub Codespaces.
- What runs where: [docs/testing.md](docs/testing.md) has CI's test matrix and every test suite.
- Lint the chart: `helm lint . --strict -f ci/default-values.yaml` (the chart needs a WireGuard config to render)
- Run tests: `docker run --rm -v "${PWD}:/apps" helmunittest/helm-unittest:3.11.1-0.3.0@sha256:97f1d07dad520c9af52e090198469515b7b194622b5085302e40b11a8a930613 .` `tests/schema-test.sh`, `tests/metadata-test.sh` (`appVersion` must be the default Transmission version) and `tests/package-test.sh`
- Package: `tests/package-test.sh` checks the package against an allowlist and against git; a new top-level file must be listed in `.helmignore` or in that allowlist
- Validate manifests: `make validate` runs `ct lint --charts . --validate-maintainers=false` from the chart-testing image (the chart sits at the repo root, where `--all` finds nothing to lint)
- Leak tests: bats suites, installed with `npm ci --prefix tests/e2e` (the Makefile does it). `make e2e-docker` (Docker with kernel WireGuard; `SIDECAR=unprivileged` runs the sidecar with only `NET_ADMIN` and `NET_RAW`), `make e2e-kind CNI=kindnet|calico|cilium` (deletes and recreates the kind cluster; `SIDECAR=privileged` or `SIDECAR=unprivileged` there test the privileged sidecar and sysctls set for the pod instead of the default), or `make e2e-k3d` where kind is missing (a throwaway k3d cluster, IPv4). `FILTER='<test name>'` runs only the matching checks after a fresh setup. On Ubuntu hosts whose AppArmor profiles cover `wg`/`wg-quick`, run `sudo aa-teardown` first.
- Writing a check: one `@test` per check, named for what it proves; restore anything you break in the test's own teardown, so the next test starts healthy; wait on the condition (`wait_until`), not a fixed sleep; give every sensor a positive control. Add the threat to the table in ARCHITECTURE.md.
- Upgrades and mutants: `make e2e-upgrade [CLUSTER=k3d]` (the last release tag, upgraded to your chart) and `make mutation` (each firewall rule turned off must fail the Docker suite; slow, `LINES=` picks some). A new rule in `files/firewall.sh` needs a check that fails without it, or a line in `tests/e2e/mutation-baseline.txt` saying which rule already covers it.
- Image build: `image/wireguard`, the sidecar. `make e2e-*` builds it as `twg-wireguard:dev` and tests with it (`SIDECAR_IMAGE`).
- Images: Renovate proposes new third-party image builds (linuxserver's, the test's kubectl) once they are 14 days old; the linuxserver Transmission image and `appVersion` come in one PR. The chart's sidecar image (`twg-wireguard`) is built once per commit on amd64 and arm64 (`ci.yml`'s `build` job), scanned, and every leak test runs against that build; the release pushes that same image, tagged with its version, and `ci/pin-images.sh` pins its digest into the packaged chart. The chart in git names it by tag only.
- Releases: [release-please](https://github.com/googleapis/release-please) reads the Conventional Commits merged to main (`feat:` is a minor release, `fix:` a patch, `!` or `BREAKING CHANGE:` a major) and keeps a `chore(main): release X.Y.Z` pull request up to date with the version in `Chart.yaml` and `.release-please-manifest.json` and the CHANGELOG.md section. Merge that PR (squash) once its checks pass: `release.yml` runs CI on the release commit, release-please tags it and creates the GitHub release, and the `publish` job pushes the signed sidecar image and chart to GHCR and attaches the package to the release. Never set `version` in `Chart.yaml` by hand. Releases are alpha pre-releases of 1.0.0 for now (`1.0.0-alpha.1`, then `-alpha.2`, ...; `versioning: prerelease` in `release-please-config.json`), marked as pre-releases on GitHub, until the chart is verified in a real deployment; to release a stable version, remove `versioning`, `prerelease-type` and `prerelease` there and merge a commit with `Release-As: X.Y.Z` in its body. To publish a tag again (after a failed push), run "Release" by hand on main with that tag; it refuses an already-published version unless `overwrite` is set.
- Release credentials: release-please runs as a GitHub App, so its release pull request starts CI and no token expires. The App needs repository permissions Contents, Pull requests and Issues (read and write) and Metadata (read), installed on this repository only. Its client ID is the Actions variable `RELEASE_APP_CLIENT_ID` and its private key the secret `RELEASE_APP_PRIVATE_KEY`.
- Pins: every image, action and download is pinned, by digest or checksum where there is one.
  - Renovate tracks the images, the Helm and Go versions in CI, the QEMU builder image, and every line under a `# renovate: datasource=... depName=...` comment: the devcontainer's ct, kubeconform, yq and helm-unittest (checked against their releases' checksums, so a bump needs nothing else), Calico, Cilium and the Gateway API CRDs. Their checksums and image digests in `tests/e2e/kind-cluster.sh` and `ci.yml` are updated by hand, so those PRs fail until they are.
  - Bumped by hand, on purpose: each kind leg's `kind`, `kindest/node` digest and `kubectl` with its checksum together (a node digest belongs to one kind release, and every leg's Kubernetes version is chosen), and Helm 3.14.4, the oldest version the chart supports. Dependabot bumps the actions.
- Workflows: `tests/workflow-test.sh` checks that a reusable workflow's jobs ask for no more permissions than its callers grant (otherwise GitHub doesn't start the caller at all). A job in `ci.yml` that needs a new permission needs it in `release.yml`'s `ci` call too.
- CI: two workflows. `ci.yml` ("CI") runs on every pull request, weekly and on the release commit: lint, build the sidecar image, the leak tests on that build (Docker and kind), the mutation test, and `ci-passed`, which passes only when every test job passed; make it the required check (a skipped job counts as passed). `release.yml` ("Release") runs release-please on every push to main and publishes a release.

## Code of Conduct
Be respectful and constructive.

## Issues
If you find a bug or have a feature request, please open an issue with details and steps to reproduce.

---

Happy contributing!
