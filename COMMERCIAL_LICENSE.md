# Snap-Oracle Commercial Licensing & Offline CI Deployment Guide

> **Release Candidate Notice (`v0.9.0-rc1`):** Core static readiness checks, macOS Post-Rosetta `.app`/`.pkg` scanning, SARIF 2.1.0, JUnit XML, GitHub Actions annotations (`gha`), standard CI runs on community presets, local `diff --mode cli`, and CycloneDX 1.6 / SPDX 2.3 SBOM exports are **free in the Community Tier** with no license key required.

Snap-Oracle uses a **Closed-Binary + Free Community Tier** model with **zero-phone-home offline Ed25519 license verification** (see [LICENSE](LICENSE) and [SECURITY.md](SECURITY.md)).

---

## 1. Licensing Tier Matrix

| Tier | Intended Use | License Requirement | Included Capabilities |
|---|---|---|---|
| **Community (Free Binary)** | Personal, academic, open-source CI/CD, and local/CI evaluation on community presets | Free on official compiled binaries under [LICENSE](LICENSE) (no key required) | `hwinfo`, `profiles`, `distros`, `rules`, `inspect`, `audit`, `harden`, `pagesize`, `deps`, `perf-advise`, `portscan`, `sbom` (CycloneDX / SPDX / text + experimental `--vuln-db`), `check` & `ci gate` on community presets (`ubuntu-24.04-lts`, `debian-12`, `fedora-asahi-16k`, `alpine-musl`, `android-15-16k`), **SARIF 2.1.0, JUnit XML, GitHub Actions (`gha`), JSON, and text exports**, `report convert`, local non-OCI `archive-scan` (`.apk`/`.aab`/`.jar`/`.whl`/`.asar`/`.zip`), `baseline`, `ci init`, and experimental local single-worker dynamic tools (`fuzz --jobs 1`, `diff`, `replay`, `triage`, `sym`, `bench`, `cmin`, `cov`, `gen`, `crashdb`) |
| **Commercial Pro / Team (Paid Key)** | Commercial ARM64 migration CI/CD gates on OCI containers & enterprise Linux targets | Paid offline Ed25519 key (`tier: "team"`) | Everything in **Community**, plus:<br>• **OCI Container Image Gates:** `archive-scan`, `check`, `deps`, and `pagesize` on OCI/Docker `.tar` container images & layers (`FEATURE_ARCHIVE_OCI`)<br>• **Enterprise Linux `--distro` Presets:** `rhel9-4k`, `rhel9-64k`, `rhel8-64k`, `ol9-64k`, `al2023-graviton`, `gcp-axion`, `azurelinux-cobalt`, `sles15-sp6` (`FEATURE_ENTERPRISE_DISTRO`)<br>• **Multi-Worker Local Fuzzing:** `fuzz --jobs > 1` (`FEATURE_FUZZ_CMIN_TRIAGE`)<br>• **Upcoming Commercial Roadmap:** streaming multi-GB OCI/registry scanner, macOS Post-Rosetta 2 `.app`/`.pkg`/`.dmg` gate, and live cross-arch `diff` ↔ `worker` parity engine |
| **Enterprise (Paid Key)** | Regulated, air-gapped, and fleet-scale organizations | Paid offline Ed25519 key (`tier: "organization"`) | Everything in **Pro / Team**, plus custom silicon/policy packs, air-gapped multi-arch deployment bundles, written MSA/SLA, and priority support |

### Feature Entitlement Bitmask Reference

| Constant | Bitmask | Gated Capabilities (Closed-Release Builds) |
|---|---|---|
| `FEATURE_SARIF_GATE` | `0x00000001` (`1 << 0`) | Explicit commercial mode (`--commercial` / `SNAP_ORACLE_COMMERCIAL=1`) on `check`, `ci gate`, and `report` |
| `FEATURE_DEPS_PAGESIZE` | `0x00000002` (`1 << 1`) | Explicit commercial mode (`--commercial` / `SNAP_ORACLE_COMMERCIAL=1`) on `deps` & `pagesize` |
| `FEATURE_SBOM_PORTSCAN` | `0x00000004` (`1 << 2`) | Explicit commercial mode (`--commercial` / `SNAP_ORACLE_COMMERCIAL=1`) on `sbom` & `portscan` |
| `FEATURE_FUZZ_CMIN_TRIAGE` | `0x00000008` (`1 << 3`) | Multi-worker `fuzz --jobs > 1`, plus explicit `--commercial` mode on `fuzz`, `cmin`, and `triage` |
| `FEATURE_ARCHIVE_OCI` | `0x00000010` (`1 << 4`) | OCI/Docker container image scanning (`tar_oci` in `archive-scan`, `check`, `deps`, `pagesize`) |
| `FEATURE_ENTERPRISE_DISTRO` | `0x00000040` (`1 << 6`) | Enterprise Linux `--distro` presets (`rhel9-4k`, `rhel9-64k`, `rhel8-64k`, `ol9-64k`, `al2023-graviton`, `gcp-axion`, `azurelinux-cobalt`, `sles15-sp6`) |
| `FEATURE_CROSS_ARCH_DIFF` | `0x00000080` (`1 << 7`) | Remote cross-arch differential parity (`diff --a-docker`/`--b-docker` & `--b-ssh`) |
| `FEATURE_ALL` | `0xFFFFFFFF` | Full commercial entitlement |

*(Note: `FEATURE_CVE_VEX` `0x00000020` is deprecated/un-paywalled; for production CVE/VEX scanning, pipe `snap-oracle sbom --format cyclonedx` into Grype, Trivy, or Google `osv-scanner`.)*

---

## 2. Zero-Phone-Home Offline Ed25519 Verification

Snap-Oracle performs **zero network calls** and collects **zero telemetry** during license verification:

1. **Compile-Time Pinned Issuer Key:** Official release binaries are compiled stripped with the issuer's Ed25519 public key pinned directly inside the executable. Environment key fallbacks, untrusted `--pubkey` overrides, `--today` expiry backdating, and `license keygen-demo` are disabled in closed-release builds.
2. **License Discovery Precedence (Raw JSON or Base64):**
   1. `--license <path>` CLI flag
   2. `SNAP_ORACLE_LICENSE` environment variable (raw JSON or Base64-encoded JSON)
   3. `SNAP_ORACLE_LICENSE_FILE` environment variable (path to license file)
   4. `./snap-oracle.license.json` in the current working directory
3. **Exit Code Contract:**
   - `0` — Pass (no findings at or above `--fail-on`)
   - `1` — Findings met or exceeded `--fail-on`
   - `2` — CLI usage / invalid flag / input error
   - `3` — Commercial license missing, invalid, unpinned, lacking required entitlement, or expired past the 14-day offline grace period
4. **30-Day Renewal Notice & 14-Day Offline Grace Period:** Starting 30 days prior to `expires`, Snap-Oracle prints a renewal notice to stderr; after `expires`, valid keys remain usable for 14 days with a prominent warning before failing closed with exit code `3`.

---

## 3. Release Verification & Quick CI Gate Setup

Verify checksums and Cosign bundles as documented in [SECURITY.md](SECURITY.md) before air-gapped deployment.

```yaml
permissions:
  contents: read
  security-events: write

steps:
  - uses: actions/checkout@v4
  - name: Snap-Oracle ARM64 Readiness Gate
    uses: Elephantpanda6/snap-oracle-public@v0.9.0-rc1
    with:
      target: |
        ./dist
        ./src
      distro: ubuntu-24.04-lts   # Free Community preset (SARIF included free!)
      format: sarif
      out: snap-oracle.sarif
      fail-on: high
      upload-sarif: true
      # Only required when using OCI container tarballs or enterprise --distro presets:
      license: ${{ secrets.SNAP_ORACLE_LICENSE }}
```

---

## 4. Commercial Evaluation & Contact

Snap-Oracle is currently at **Release Candidate (`v0.9.0-rc1`)** while commercial Authenticode / Apple Notarization signing certificates and GA packaging channels are finalized for `v1.0.0`. To report issues or inquire about commercial pilots, open a discussion or issue at [https://github.com/Elephantpanda6/snap-oracle-public](https://github.com/Elephantpanda6/snap-oracle-public).
