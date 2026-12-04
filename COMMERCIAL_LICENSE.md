# Snap-Oracle Commercial Licensing & Air-Gapped CI Deployment Guide

Snap-Oracle uses a **Closed Binary + Free Community Tier** licensing model (see [LICENSE](LICENSE) for full proprietary and authorized-use legal terms).

Official signed binaries are distributed free of charge for **Community** (personal, academic, non-profit, and local evaluation) use, while commercial production workflows, automated CI/CD gates, deep OCI/archive compliance gates, enterprise Linux presets, and EU CRA offline CVE/VEX workflows require a paid **Team / Pro** or **Organization / Enterprise** offline Ed25519 license key.

---

## 1. Licensing Tier Matrix

| Tier | Intended Use | License Requirement | Included Capabilities |
|---|---|---|---|
| **Community (Free Binary)** | Personal learning, academic/university research, non-profit defensive research, local non-production evaluation | Free on official compiled binaries under [LICENSE](LICENSE) (no key required) | `hwinfo`, `profiles`, `distros`, `inspect`, `audit`, `harden`, `pagesize`, `deps`, `perf-advise`, `portscan`, basic `sbom` (text / CycloneDX / SPDX without offline CVE/VEX), local `check` (`text` / `json` on community presets), local `archive-scan` (non-OCI `.apk`/`.aab`/`.jar`/`.whl`/`.asar` in `text`/`json`), single-worker local `fuzz` (`--jobs 1`), `replay`, `triage`, `sym`, `bench`, `cmin`, `cov`, `gen`, `crashdb`, local `baseline`, `ci init`, `report convert (--format text|json)` |
| **Team / Pro (Paid)** | Commercial product teams, startups, ARM64 porting & automated CI/CD compliance gates | Paid offline Ed25519 key (`tier: "team"`) | Everything in **Community**, plus:<br>• **CI/CD Gates & Exports:** SARIF 2.1.0, JUnit XML, and GitHub Actions (`gha`) outputs; automated CI pipelines (`check` in CI, `ci gate`, GitHub Action)<br>• **OCI Container & Commercial Archive Gates:** `archive-scan` on OCI `.tar` images/layers, plus CI exports and enterprise presets across `.apk`/`.aab`, `.jar`/`.war`/`.aar`, `.whl`, and `.asar`<br>• **Commercial Linux `--distro` Presets:** `rhel9-64k`, `rhel8-64k`, `ol9-64k`, `al2023-graviton`, `gcp-axion`, `azurelinux-cobalt`, `sles15-sp6`<br>• **Governance & Scale:** automated `ci gate` & CI `check` `.snap-oracle.json` policy/waiver enforcement, multi-worker fuzzing (`--jobs N`), commercial team rights |
| **Organization / Enterprise (Paid)** | Corporate fleets, ISVs, Silicon/OEM partners, air-gapped & regulated CI/CD | Paid offline Ed25519 key (`tier: "organization"`) | Everything in **Team / Pro**, plus:<br>• **EU CRA Offline CVE & VEX:** offline OSV/NVD CVE matching and CycloneDX VEX generation/policy enforcement (`sbom --vuln-db`, `--vex-out`, `--vex-policy`, `--format vex`)<br>• **Air-Gapped Enterprise Bundles:** multi-arch signed enterprise binary bundles and organization-wide CI runner entitlements<br>• **Custom Silicon & Support:** custom ARM64 SoC/silicon profiles, enterprise MSA/invoicing, priority support & SLA |

### Feature Entitlement Bitmask Reference

Commercial Ed25519 license keys encode feature entitlements in `features_mask` (verified offline against the canonical signed payload):

| Constant | Bitmask | Gated Capabilities |
|---|---|---|
| `FEATURE_SARIF_GATE` | `0x00000001` (`1 << 0`) | SARIF / JUnit / GHA exports, `ci gate`, automated CI `check` |
| `FEATURE_DEPS_PAGESIZE` | `0x00000002` (`1 << 1`) | Commercial mode (`--commercial` / `SNAP_ORACLE_COMMERCIAL=1`) enforcement on `deps` & `pagesize` |
| `FEATURE_SBOM_PORTSCAN` | `0x00000004` (`1 << 2`) | Commercial mode (`--commercial` / `SNAP_ORACLE_COMMERCIAL=1`) enforcement on `portscan` (and commercial policy workflows) |
| `FEATURE_FUZZ_CMIN_TRIAGE` | `0x00000008` (`1 << 3`) | Multi-worker `fuzz --jobs > 1` in closed-release builds, plus commercial mode (`--commercial` / `SNAP_ORACLE_COMMERCIAL=1`) on `fuzz`, `cmin`, and `triage` |
| `FEATURE_ARCHIVE_OCI` | `0x00000010` (`1 << 4`) | OCI container image scanning (`tar_oci` in `archive-scan` / `check` / `deps` / `pagesize`) |
| `FEATURE_CVE_VEX` | `0x00000020` (`1 << 5`) | EU CRA offline OSV/NVD CVE matching & CycloneDX VEX (`--vuln-db`, `--vex-out`, `--vex-policy`, `--format vex`) |
| `FEATURE_ENTERPRISE_DISTRO` | `0x00000040` (`1 << 6`) | Commercial Linux `--distro` presets (`rhel9-64k`, `rhel8-64k`, `ol9-64k`, `al2023-graviton`, `gcp-axion`, `azurelinux-cobalt`, `sles15-sp6`) |
| `FEATURE_ALL` | `0xFFFFFFFF` | Full enterprise entitlement across all commercial features |

---

## 2. Zero-Phone-Home Offline Ed25519 Verification

Snap-Oracle performs **zero network calls** and collects **zero telemetry** during license verification, making it safe for air-gapped, defense, financial, sovereign-cloud, and strict corporate CI environments:

1. **Compile-Time Pinned Issuer Key:** Official signed release binaries are compiled stripped with the vendor's Ed25519 issuer public key pinned directly inside the executable and closed-release commercial feature gating enabled by default.
   - Environment public-key fallbacks and untrusted `--pubkey` overrides are ignored in closed-release mode.
   - License expiration is validated against real UTC time (CLI `--today` cannot backdate expiry in closed-release mode).
   - Self-signed demo token generation (`license keygen-demo`) is disabled in official release binaries (exits with code `3`).
2. **License Discovery Precedence (Raw JSON or Base64):**
   Supply your signed offline Ed25519 license through any of the following (checked in order):
   1. `--license <path>` CLI flag
   2. `SNAP_ORACLE_LICENSE` environment variable (raw JSON or Base64-encoded JSON — recommended for CI/CD secret vaults)
   3. `SNAP_ORACLE_LICENSE_FILE` environment variable (filesystem path to license file)
   4. `./snap-oracle.license.json` in the current working directory
3. **Fail-Closed Exit Code `3`:**
   - Official closed-release binaries allow all **Community** commands to run locally without a license key.
   - Running `snap-oracle check` under CI environment variables (`CI`, `GITHUB_ACTIONS`, `GITLAB_CI`, `TF_BUILD`, `JENKINS_URL`) enforces a commercial license even for `text`/`json` unless `SNAP_ORACLE_COMMUNITY_CI=1` is set for non-commercial community use.
   - Invoking a paid commercial feature (or passing `--commercial` / `SNAP_ORACLE_COMMERCIAL=1`) without a valid, pinned, non-expired Ed25519 license fails closed with **exit code `3`**:
     - `0` — Pass (no findings at or above `--fail-on`)
     - `1` — Policy / audit findings met or exceeded `--fail-on`
     - `2` — CLI usage / input error
     - `3` — Commercial license missing, invalid, unpinned, lacking feature entitlement, or expired beyond grace period
4. **30-Day Renewal Notice & 14-Day Offline Grace Period:**
   - Starting **30 days before expiry**, Snap-Oracle prints an early renewal notice to stderr.
   - After the `expires` date (`YYYY-MM-DD`), commercial licenses remain operational with a prominent warning for a **14-day offline grace window** so teams never suffer sudden midnight CI outages before failing closed with exit code `3`.

---

## 3. Binary Integrity Verification (Cosign + SLSA + SHA-256)

Because Snap-Oracle is distributed as compiled closed binaries, every official release published to [Elephantpanda6/snap-oracle-public Releases](https://github.com/Elephantpanda6/snap-oracle-public/releases) includes full cryptographic supply-chain provenance so security teams can audit every binary before air-gapped deployment:

- **`SHA256SUMS.txt`** — SHA-256 checksums for every `.tar.gz`, `.zip`, `.deb`, `.rpm`, and `.apk` artifact
- **`SHA256SUMS.txt.sigstore.json`** — Keyless Sigstore Cosign signature bundle tied to the official release workflow OIDC identity
- **GitHub SLSA Build Provenance Attestation** — Verifiable build provenance via `gh attestation verify`
- **CycloneDX Release SBOM** — `snap-oracle-<version>-linux-aarch64.cdx.json`

```bash
# 1. Verify keyless Sigstore Cosign signature on SHA256SUMS.txt
cosign verify-blob \
  --bundle SHA256SUMS.txt.sigstore.json \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp '^https://github\.com/Elephantpanda6/' \
  SHA256SUMS.txt

# 2. Verify downloaded binary archive against SHA256SUMS.txt
sha256sum -c --ignore-missing SHA256SUMS.txt

# 3. Verify GitHub SLSA Build Provenance attestation
gh attestation verify snap-oracle-0.4.0-linux-aarch64-musl-static.tar.gz \
  --owner Elephantpanda6
```

---

## 4. Quick Commercial CI Gate Setup

### Local / Self-Hosted Runner CLI

```bash
# 1. Inspect licensing status and verify your offline Ed25519 license
snap-oracle license status
snap-oracle license verify snap-oracle.license.json --commercial

# 2. Generate a repository ARM64 policy file and CI template
snap-oracle ci init --config --out .snap-oracle.json
snap-oracle ci init --provider github --out .github/workflows/snap-oracle-gate.yml

# 3. Run Team / Pro CI Gate (SARIF export + commercial RHEL 9 64K preset)
export SNAP_ORACLE_LICENSE="<base64-or-json-license>"
snap-oracle check ./build/app.so ./src --distro rhel9-64k --format sarif --out arm64-gate.sarif --fail-on high

# 4. Run Team / Pro deep OCI container / APK archive scan
snap-oracle archive-scan ./service-image.tar --distro gcp-axion --format sarif --out container.sarif --fail-on high

# 5. Run Organization / Enterprise EU CRA offline CVE + CycloneDX VEX workflow
snap-oracle sbom ./build/app.so --format cyclonedx \
  --vuln-db ./osv-offline.json \
  --vex-policy ./vex-policy.json \
  --vex-out ./app.vex.json \
  --out ./app.cdx.json \
  --fail-on high
```

### GitHub Actions Drop-In Gate

```yaml
- name: Snap-Oracle ARM64 Commercial CI Gate
  uses: Elephantpanda6/snap-oracle-public@v0.4.0
  with:
    target: ./dist/service-image.tar ./src
    distro: rhel9-64k
    format: sarif
    out: snap-oracle.sarif
    fail-on: high
    upload-sarif: true
    license: ${{ secrets.SNAP_ORACLE_LICENSE }}
    commercial: true
```

---

## 5. Purchasing a Commercial License

To purchase a paid **Team / Pro** or **Organization / Enterprise** offline Ed25519 license key, request an evaluation key for CI/CD testing, or arrange an enterprise MSA / custom silicon profile, contact the maintainer via [https://github.com/Elephantpanda6/snap-oracle-public](https://github.com/Elephantpanda6/snap-oracle-public).
