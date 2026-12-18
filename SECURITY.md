# Security Policy & Verification Guide

## 1. Reporting a Vulnerability

If you discover a security vulnerability, parser crash/DoS, or licensing flaw in Snap-Oracle, please report it privately via **GitHub Security Advisories** on [Elephantpanda6/snap-oracle-public](https://github.com/Elephantpanda6/snap-oracle-public/security/advisories/new).

Please include:
- Snap-Oracle version (`snap-oracle --version`) and OS/architecture
- Minimal reproduction input or command line
- Observed impact (e.g., crash, OOM, false-green gate bypass)

We aim to acknowledge reports within **48 hours** and coordinate remediation within a standard **90-day Coordinated Vulnerability Disclosure (CVD)** window.

---

## 2. Zero-Telemetry & Air-Gap Verification

Snap-Oracle static analysis, archive scanning, SBOM export, and offline Ed25519 license verification perform **zero outbound network calls** and collect **zero telemetry**.

You can verify this independently before deploying in air-gapped or regulated environments:

```bash
# Linux: run with network namespace disabled
docker run --rm --network=none -v "$PWD:/work:ro" \
  ghcr.io/elephantpanda6/snap-oracle-public:v0.9.0-rc1 check /work --format sarif

# Linux: verify zero socket/connect syscalls via strace
strace -f -e trace=network ./snap-oracle check ./dist --format json
```

---

## 3. Honest Current Release Signing & Provenance Status (`v0.9.0-rc1`)

Because Snap-Oracle is distributed as closed-source compiled binaries, we document our **exact** current verification coverage alongside what is not yet implemented:

| Artifact / Mechanism | Current Status (`v0.9.0-rc1`) | Verification Command / Roadmap |
|---|---|---|
| **Release Checksums (`SHA256SUMS.txt`)** | **Active** | `sha256sum -c --ignore-missing SHA256SUMS.txt` |
| **Sigstore Cosign Checksum Signature (`SHA256SUMS.txt.sigstore.json`)** | **Active** | Pin exact release workflow & tag (see command below) |
| **Multi-Arch `FROM scratch` GHCR Container Cosign Signature** | **Active** | `cosign verify ghcr.io/elephantpanda6/snap-oracle-public:v0.9.0-rc1 ...` |
| **Windows Authenticode Code Signing** | **Pending GA (`v1.0.0`)** | Unsigned `.exe` in RC; verify `SHA256SUMS.txt` + Cosign before running |
| **macOS Developer ID & Apple Notarization** | **Pending GA (`v1.0.0`)** | Unsigned Universal2 binary in RC; macOS Gatekeeper may require explicit approval |
| **GPG-Signed APT / RPM / APK Repositories** | **Pending GA (`v1.0.0`)** | Raw `.deb`/`.rpm`/`.apk` release assets only; verify `SHA256SUMS.txt` + Cosign before install |

### Recommended Strict Cosign Checksum Verification

Always pin the exact release workflow and tag rather than a broad account prefix:

```bash
VERSION="v0.9.0-rc1"
VERSION_RE="${VERSION//./\\.}"
cosign verify-blob \
  --bundle SHA256SUMS.txt.sigstore.json \
  --certificate-oidc-issuer "https://token.actions.githubusercontent.com" \
  --certificate-identity-regexp "^https://github\.com/Elephantpanda6/snap-oracle(-private)?/\.github/workflows/release\.yml@refs/tags/${VERSION_RE}$" \
  SHA256SUMS.txt

sha256sum -c --ignore-missing SHA256SUMS.txt
```
