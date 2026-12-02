# Images

Default images are pinned by digest: the chart's own sidecar image (`twg-wireguard`) is built and published with each release, tagged with the chart's version, and the released chart pins the digest it was published with. Overriding `images.*.repository` or `tag` drops the default digest; set `images.*.digest` to keep pulls immutable. Verify signatures with cosign 2.6 or later.

## The WireGuard sidecar image

`image/wireguard` builds the sidecar's image: Alpine with `wg-quick`, iptables and nftables, iproute2, `resolvconf` and `natpmpc`, and nothing else. It has no init system, no package manager and no busybox network clients. Its `/init` brings `wg0` up and takes it down on stop; the kill switch, installed before that, stays either way.

Every change builds it once per architecture, scans it with Trivy (fixable HIGH and CRITICAL fail the build) and runs the Docker and cluster leak tests against that build; a weekly run does the same for Alpine's fixes. Each release publishes the build its commit was tested with to `ghcr.io/czprz/twg-wireguard:<chart version>` for amd64 and arm64, signed with cosign and with a build provenance attestation; the release notes give its digest:

```bash
cosign verify ghcr.io/czprz/twg-wireguard@sha256:<digest> \
  --certificate-identity-regexp '^https://github\.com/czprz/transmission-wireguard/\.github/workflows/(helm-release|release)\.yml@refs/heads/main$' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

### Keeping the linuxserver sidecar

It is the chart's default sidecar image, pinned by digest in each release. To keep the linuxserver image instead (it works with the kill switch, but has no `natpmpc` and brings s6, a package manager and busybox's network clients into the privileged container):

```yaml
images:
  wireguard:
    repository: ghcr.io/linuxserver/wireguard
    tag: 1.0.20260223-r0-ls126
    digest: sha256:6bcf5d2f5a265c7e9835eaadd989938e681aabe8bf8bcd4556b61d463da6555c
```
