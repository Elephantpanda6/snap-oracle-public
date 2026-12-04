# Snap-Oracle

**ARM64-First Cross-OS Migration Gate, Binary Security Auditor, Differential Verification Engine & Snapshot Fuzzer** (`v0.4.0-arm64`).

`snap-oracle` is a single, dependency-free compiled binary built natively for the full modern ARM64 ecosystem — **Windows on ARM64 (`0xAA64` / `ARM64EC` / `ARM64X`)**, **Multi-Distribution Linux AArch64 (`ELF64`, glibc 2.28+ & static musl)**, **Apple Silicon macOS (`Mach-O arm64` / `arm64e` / Universal2 Fat)**, and **Android 15/16+ (16 KB ELF)** — with full x86_64 host compatibility for cross-auditing and CI/CD migration pipelines.

---

## Why Snap-Oracle

Most x86-64 → ARM64 migration advisors stop at source-code greps. Real enterprise migrations break inside **compiled binaries, vendor DLLs/SOs, container layers, page-size boundaries, and microarchitectural ISA differences**. `snap-oracle` bridges both worlds in one native binary:

- **Static x86-64 → ARM64 Migration & Compliance Gates**: Audits PE32+/ARM64EC, ELF64, and Mach-O/Fat binaries, **nested containers & archives** (OCI `.tar`, Android `.apk`/`.aab`, JVM `.jar`/`.war`/`.aar`, Python `.whl`, Electron `.asar`, `.zip`, `.tar.gz`), **Dockerfiles & build manifests** (`CMakeLists.txt`, `.vcxproj`, `Makefile`, `Cargo.toml`, `requirements.txt`, `package.json`), and C/C++/Rust/Zig source trees for architecture mismatches, 4K/16K/64K page readiness, glibc/musl ABI drift, PAC/BTI/CFG/RELRO/Annobin/MTE hardening, SVE2 vs. SME2 silicon traps, AVX/SSE vectorization gaps, and **EU CRA-ready CycloneDX/SPDX SBOM + offline OSV/NVD CVE & VEX**.
- **Zero-Source Binary Snapshot Fuzzing & Differential Testing**: Parses binaries directly, recovers recursive-descent AArch64/x64 basic-block CFGs, arms OS-native one-shot coverage traps (`brk #0xF000` on Windows ARM64, `brk #0` on Linux/macOS ARM64, `int3` on x64), resets both input arenas (`MEM_WRITE_WATCH` / dirty-page restore) and writable `.data`/`.bss` sections, and extracts magic constants straight from AArch64 `MOVZ`/`MOVK`/`CMP` instructions.

---

## Installation (Official Signed Binaries)

Official releases are distributed as stripped, SHA-256 verified, Cosign-signed, and SLSA-attested binaries via [GitHub Releases](https://github.com/Elephantpanda6/snap-oracle-public/releases).

### 1. One-Line Installers (Recommended — SHA-256 Verified)

**Linux (glibc 2.28 / static musl, `arm64` & `x86_64`) & macOS (Universal2)** — [packaging/dist-repo/install.sh](packaging/dist-repo/install.sh):
```bash
curl -fsSL https://raw.githubusercontent.com/Elephantpanda6/snap-oracle-public/main/packaging/dist-repo/install.sh | sh
```

**Windows (`ARM64` & `x64`, PowerShell)** — [packaging/dist-repo/install.ps1](packaging/dist-repo/install.ps1):
```powershell
irm https://raw.githubusercontent.com/Elephantpanda6/snap-oracle-public/main/packaging/dist-repo/install.ps1 | iex
```

Pin a specific version with `SNAP_ORACLE_VERSION=v0.4.0`. Both installers verify the downloaded archive against `SHA256SUMS.txt` before installing.

### 2. Package Managers & Native Linux Packages

- **Homebrew (macOS Universal2 & Linux ARM64/x64)** — [packaging/homebrew/snap-oracle.rb](packaging/homebrew/snap-oracle.rb) *(release-stamped SHA-256 checksums are attached to each GitHub Release and copied into the tagged public distribution repo)*:
  ```bash
  curl -fsSLO https://raw.githubusercontent.com/Elephantpanda6/snap-oracle-public/main/packaging/homebrew/snap-oracle.rb
  HOMEBREW_NO_INSTALL_FROM_API=1 brew install --formula ./snap-oracle.rb
  ```
- **WinGet (Windows ARM64 & x64)** — [packaging/winget/Elephantpanda6.SnapOracle.yaml](packaging/winget/Elephantpanda6.SnapOracle.yaml) *(once accepted into `microsoft/winget-pkgs`; for local testing with the release-stamped manifests, use `winget install --manifest <dir>`)*:
  ```powershell
  winget install Elephantpanda6.SnapOracle
  ```
- **Native `.deb`, `.rpm`, and `.apk` Packages** (from [GitHub Releases](https://github.com/Elephantpanda6/snap-oracle-public/releases)):
  ```bash
  # Debian / Ubuntu (arm64 or amd64)
  sudo dpkg -i snap-oracle_0.4.0_arm64.deb

  # RHEL / Rocky / Fedora / Amazon Linux 2023 / SLES (aarch64 or x86_64)
  sudo rpm -i snap-oracle-0.4.0-1.aarch64.rpm

  # Alpine Linux (aarch64 or x86_64)
  sudo apk add --allow-untrusted snap-oracle_0.4.0_aarch64.apk
  ```

### 3. Multi-Arch Container Image (GHCR)

Published for both `linux/arm64` and `linux/amd64` with keyless Cosign digest signatures:
```bash
# Free Community local hardware/binary inspection
docker run --rm -v "$PWD:/work" ghcr.io/elephantpanda6/snap-oracle-public:v0.4.0 hwinfo

# Commercial CI/CD gate with offline Ed25519 license (match host UID/GID when writing to a bind mount)
docker run --rm -u "$(id -u):$(id -g)" -e SNAP_ORACLE_LICENSE="$SNAP_ORACLE_LICENSE" -v "$PWD:/work" \
  ghcr.io/elephantpanda6/snap-oracle-public:v0.4.0 check /work --distro rhel9-64k --format sarif --out /work/gate.sarif
```

### 4. Drop-in GitHub Action

Runs the official verified release binary with mandatory `SHA256SUMS.txt` verification ([action.yml](action.yml)):
```yaml
- uses: Elephantpanda6/snap-oracle-public@v0.4.0
  with:
    target: ./dist/app.apk ./src
    distro: android-15-16k
    format: sarif
    out: snap-oracle.sarif
    fail-on: high
    upload-sarif: true
    license: ${{ secrets.SNAP_ORACLE_LICENSE }}
```

### 5. Supply-Chain Integrity Verification (Cosign + SLSA)

Every release ships `SHA256SUMS.txt`, keyless Sigstore Cosign signature bundle (`SHA256SUMS.txt.sigstore.json`), GitHub SLSA Build Provenance attestations, and a CycloneDX release SBOM:
```bash
cosign verify-blob --bundle SHA256SUMS.txt.sigstore.json \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp '^https://github\.com/Elephantpanda6/' \
  SHA256SUMS.txt
sha256sum -c --ignore-missing SHA256SUMS.txt
gh attestation verify snap-oracle-0.4.0-linux-aarch64-musl-static.tar.gz --owner Elephantpanda6
```

---

## Free Community Tier vs. Paid Commercial Features

Snap-Oracle uses a **Closed Binary + Free Community Tier** licensing model with **zero-phone-home offline Ed25519 license verification** (`SNAP_ORACLE_LICENSE`, `--license <file>`, 14-day offline grace period, fail-closed exit code `3`). Running `snap-oracle check` inside CI (`CI`, `GITHUB_ACTIONS`, `GITLAB_CI`, `TF_BUILD`, `JENKINS_URL`) enforces a commercial license by default unless `SNAP_ORACLE_COMMUNITY_CI=1` is set for non-commercial `text`/`json` runs on community presets. See [LICENSE](LICENSE) and [COMMERCIAL_LICENSE.md](COMMERCIAL_LICENSE.md) for complete terms.

| Feature Area | Community (Free Binary) | Team / Pro (Paid Key) | Organization / Enterprise (Paid Key) |
|---|---|---|---|
| **Intended Use** | Personal, academic, non-profit & local evaluation | Commercial teams, product QA & automated CI/CD | Corporate fleets, air-gapped & regulated CI/CD |
| **Hardware & Discovery** (`hwinfo`, `profiles`, `distros`) | Included | Included | Included |
| **Local Binary & Source Audits** (`inspect`, `audit`, `harden`, `pagesize`, `deps`, `perf-advise`, `portscan`) | Included (local) | Included (commercial + CI) | Included (commercial + CI) |
| **Basic SBOM** (`sbom` text / CycloneDX / SPDX) | Included | Included | Included |
| **Local `check` (`text` / `json`) & Single-Worker Fuzzing** (`fuzz --jobs 1`, `replay`, `triage`, `sym`, `bench`) | Included (local) | Included (+ multi-worker `--jobs N`) | Included (+ multi-worker `--jobs N`) |
| **Automated CI/CD Gates & Exports** (`sarif`, `junit`, `gha`, `check` in CI without `SNAP_ORACLE_COMMUNITY_CI=1`, `ci gate`) | — | Included | Included |
| **OCI Container & Commercial Archive Gates** (`archive-scan` on OCI `.tar` images/layers, CI exports, or enterprise presets) | Local `.apk`/`.whl`/`.asar` (`text`/`json`) | Included (all OCI + CI gates) | Included (all OCI + CI gates) |
| **Commercial Linux `--distro` Presets** (`rhel9-64k`, `rhel8-64k`, `ol9-64k`, `al2023-graviton`, `gcp-axion`, `azurelinux-cobalt`, `sles15-sp6`) | — | Included | Included |
| **Policy Enforcement & Governance** (`ci gate`, CI `check`, enterprise preset policy checks) | Local `baseline` & local `check` (`text`/`json`) | Included (automated CI gates) | Included (automated CI gates) |
| **EU CRA Offline CVE & CycloneDX VEX** (`sbom --vuln-db`, `--vex-out`, `--vex-policy`, `--format vex`) | — | — | Included |
| **Air-Gapped Multi-Arch Bundles, Custom Silicon Profiles & SLA** | — | — | Included |

---

## Key Capabilities

### 1. Native Multi-OS & Multi-Distribution Linux Coverage
- **Windows on ARM64 (`aarch64-windows-gnu`)**: PE32+ `0xAA64`, `ARM64EC` (`0xA641`), and `ARM64X` CHPE metadata; 8-byte `.pdata`/`.xdata`; `brk #0xF000` (`0xD43E0000`); `_ARM64_NT_CONTEXT::Pc` rewind; `FlushInstructionCache` (Hyper-V VM safe); `MEM_WRITE_WATCH`; live `IsProcessorFeaturePresent` (`PF_ARM_SVE2`, `SME`, `SME2`, `I8MM`, `BF16`, `FP16`, `LSE2`) + CPU brand detection; P-core `SetProcessAffinityMask`.
- **Multi-Distribution Linux AArch64 (`glibc 2.28+` & static `musl`)**:
  - Verified across **9 open & commercial Linux distributions** (Debian 11/12, Ubuntu 24.04, Fedora 41, Rocky Linux 8, Red Hat UBI 9, Amazon Linux 2023, Microsoft Azure Linux 3.0, SUSE BCI 15.6, and Alpine 3.21 musl).
  - Dual release builds: portable `glibc 2.28` PIE binary + fully static `musl` CI-gate binary.
  - **12 Built-in `--distro` Compliance Presets** (`snap-oracle distros`): community presets (`ubuntu-24.04-lts`, `debian-12`, `fedora-asahi-16k`, `alpine-musl`, `android-15-16k`) and commercial enterprise presets (`rhel9-64k`, `rhel8-64k`, `ol9-64k`, `al2023-graviton`, `gcp-axion`, `azurelinux-cobalt`, `sles15-sp6`).
  - Deep Linux ELF telemetry: `PT_INTERP` + `SHT_GNU_verneed` max `GLIBC_X.Y` / `ld-musl-*` checks (`SO-DEP-005`), `/proc/self/maps` Full-RELRO-safe snapshotting, W^X-clean `RX -> RW -> RX` patching with SELinux diagnostics, FDO `.note.package` PURLs (`pkg:rpm/...`, `pkg:deb/...`), Red Hat/Fedora Annobin `.gnu.build.attributes`, ARMv9 MTE `SEGV_MTESERR` triage (`SO-CRASH-008`), live `getauxval(AT_HWCAP/AT_HWCAP2)` (including `HWCAP2_SME2`), `/etc/os-release`, SELinux/AppArmor/FIPS detection, and `sched_setaffinity` P-core pinning.
- **Apple Silicon macOS (`Universal2 arm64 + x86_64`)**: Mach-O 64-bit `arm64`/`arm64e` & Universal Fat unwrapping, `LC_FUNCTION_STARTS` ULEB128 decoding, 16 KB page alignment auditing, `sys_icache_invalidate`, live `sysctlbyname` (`machdep.cpu.brand_string` + `hw.optional.arm.FEAT_*`), and `QOS_CLASS_USER_INTERACTIVE` P/Super-core scheduling.

### 2. Complete 2023–2026 ARM64 Laptop, Workstation & Cloud Fleet (18 Profiles)
Live `hwinfo` probing, `--laptop` worker pinning, `audit` cross-silicon compatibility matrix, and `perf-advise` / `check` **`SO-PERF-006`** target-ISA gating across:
- **Qualcomm Snapdragon X2 (3nm Oryon Gen 3, SVE2 + SME2, 80 TOPS)**: `snapdragon-x2-elite-extreme` (`X2E-96-100`, 18c 5.0 GHz), `snapdragon-x2-elite` (`X2E-88-100`), `snapdragon-x2-elite-12c` (`X2E-80-100`), `snapdragon-x2-plus` (`X2P-64-100` / `X2P-42-100`).
- **Qualcomm Snapdragon X1 & Legacy WoA**: `snapdragon-x-elite`, `snapdragon-x-plus`, `snapdragon-x` (`X1-26-100`), `snapdragon-8cx-gen3` (`SC8280XP` / `SQ3`).
- **Apple Silicon (16 KB Mach-O / Asahi Linux)**: `apple-m5-pro-max` (18c, 460 GB/s, SME2), `apple-m5` (10c, SME2), `apple-m3-m4` (M4 SME2), `apple-m1-m2`.
- **NVIDIA N1 / N1X Grace-Blackwell Laptops**: `nvidia-n1x-spark` (20c Cortex-X925/A725 + Blackwell 48-SM, SVE2 without SME), `nvidia-n1-laptop` (18c, 45–80W TDP).
- **MediaTek, Huawei & Cloud/CI ARM64**: `mediatek-kompanio-ultra` (`MT8196`, 50 TOPS, SVE2 + MTE), `huawei-kirin-x90` (`Hi9600`), `google-axion-c4a` (Google Cloud Axion C4A Neoverse V2), `ampere-neoverse-cloud` (AWS Graviton3/4, Azure Cobalt 100, AmpereOne, GitHub ARM64 runners).

### 3. Unified ARM64 Migration, Security & Fuzzing Commands

| Subcommand | Tier | Purpose |
|---|---|---|
| `hwinfo` / `profiles` / `distros` | Community (Free) | Live OS silicon/distro/LSM/FIPS capability probe, 18 ARM64 hardware profiles (`profiles <query>`), and 12 Linux/mobile compliance presets |
| `inspect` / `audit` / `sym` | Community (Free) | PE32+/ELF64/Mach-O header/CFG parser, AArch64 ISA telemetry (PAC/BTI/LSE/RCPC/NEON/SVE/SME/DotProd/I8MM/BF16), 9-tier laptop matrix, C++ demangler & DWARF lines |
| `deps` / `pagesize` / `harden` | Community (Free) | PE/ARM64EC/ELF (`SHT_GNU_verneed` `SO-DEP-005`)/Mach-O dependency closure, 4K/16K/64K kernel readiness, PE CFG/PAC/BTI & ELF PIE/RELRO/MTE/Annobin hardening |
| `perf-advise` / `portscan` | Community (Free) | Scalar FP loops (`SO-PERF-001`), LL/SC vs. LSE (`SO-PERF-002`), SVE2/SME2/target-profile ISA gaps (`SO-PERF-006`); preprocessor-aware C/C++/Rust/Zig, Dockerfile (`SO-PORT-010`), CMake/MSBuild/Cargo (`SO-PORT-009`), & `requirements.txt`/`package.json` (`SO-PORT-011`) scan |
| `check` | Community (local `text`/`json`) / Team (CI, SARIF/JUnit/GHA, enterprise presets) | Unified migration & compliance gate for binaries, archives/containers, and source/build trees driven by `.snap-oracle.json`, `--distro` / `--profile` presets, baselines & expiring waivers |
| `archive-scan` | Community (local `.apk`/`.whl`/`.asar` `text`/`json`) / Team (OCI `.tar`, CI exports, enterprise presets) | Zero-dependency deep container & package scanner: OCI `.tar`/layers, Android `.apk`/`.aab` (16 KB + multi-ABI), JVM `.jar`/`.war`/`.aar`, Python `.whl`, and Electron `.asar` (`SO-ARC-001`/`002`) |
| `sbom` | Community (basic SBOM) / Enterprise (`--vuln-db`, VEX) | CycloneDX 1.5, SPDX 2.3 & **CycloneDX VEX** JSON; PE `VS_VERSION_INFO`, Go `runtime/debug`, Rust `.dep-v0`, Mach-O `LC_BUILD_VERSION`, FDO `.note.package`, archive aggregation & **EU CRA offline OSV/NVD CVE/VEX** |
| `fuzz` / `replay` / `diff` / `triage` / `bench` | Community (local `--jobs 1`) / Team (multi-worker & commercial) | One-shot trap coverage fuzzing, deterministic `.data`/`.bss` snapshot restore, `--bti-safe`, `--jobs N` pool, defensive CWE/MTE crash triage, DrCov/LCOV/HTML coverage (`cov`), set-cover `cmin`, reproducers (`gen`), hardware MAD `bench` |
| `ci` / `baseline` / `license` | Team (`ci gate`) / Community (local `baseline`, `ci init`, `license status`, `terms`) | GitHub/GitLab/AzDO/Jenkins CI gate templates, baseline diffing, and zero-phone-home offline Ed25519 license verification |

---

## Quick Usage

### Free Community Tier (No License Key Required)

```bash
# Probe live host ARM64 silicon, page-size, Linux distro/LSM/FIPS, and matched hardware profile
snap-oracle hwinfo

# List all 18 supported ARM64 laptop/cloud profiles (or inspect a specific SKU / alias)
snap-oracle profiles
snap-oracle profiles x2e-96-100
snap-oracle profiles c4a

# List all 12 built-in Linux & Android ARM64 compliance presets
snap-oracle distros

# Local ARM64 binary audit, dependency/page-size/hardening checks, performance advisor & portscan
snap-oracle audit ./build/app.so
snap-oracle deps ./build/app.so --glibc-max 2.34 --recursive
snap-oracle pagesize ./build/app.so --targets 16k --fix-hints
snap-oracle harden ./build/app.so --level strict
snap-oracle perf-advise ./build/kernel.dll --profile nvidia-n1x-spark
snap-oracle portscan ./src

# Local community compliance check (text/json) & basic CycloneDX/SPDX SBOM
snap-oracle check ./build/ --profile snapdragon-x2-elite-extreme --format text
snap-oracle sbom ./build/app.so --format cyclonedx --out bom.cdx.json

# Local single-worker snapshot fuzzing, replay, triage & coverage
mkdir -p corp
snap-oracle fuzz --target ./build/parser.dll --entry parse_packet --iters 100000 --corpus corp --laptop x2e-96-100 --bti-safe
snap-oracle replay --target ./build/parser.dll --entry parse_packet --input crash_xxx.bin --minimize
snap-oracle triage --target ./build/parser.dll --entry parse_packet --input crash_xxx.bin
snap-oracle gen repro --target ./build/parser.dll --entry parse_packet --input crash_xxx.bin --lang c --out repro.c
snap-oracle cov --target ./build/parser.dll --corpus corp --format drcov --out coverage.drcov
```

### Commercial Team / Pro & Organization / Enterprise (Offline Ed25519 Key)

```bash
# Verify your offline commercial license (zero network calls)
export SNAP_ORACLE_LICENSE="<base64-or-json-license>"
snap-oracle license status

# Team / Pro: Unified CI gate with commercial RHEL 9 64K preset & SARIF 2.1.0 export
snap-oracle check ./build/ ./src --distro rhel9-64k --format sarif --out rhel9-gate.sarif --fail-on high

# Team / Pro: Deep OCI container & Android APK/AAB archive scanning
snap-oracle archive-scan ./service-image.tar --distro gcp-axion --format sarif --out container.sarif --fail-on high
snap-oracle archive-scan ./app-release.apk --distro android-15-16k --format sarif --out apk.sarif --fail-on high

# Organization / Enterprise: EU CRA offline OSV/NVD CVE matching & CycloneDX VEX
snap-oracle sbom ./build/app.so --format cyclonedx \
  --vuln-db ./osv.json --vex-policy ./vex.json --vex-out ./app.vex.json \
  --out bom.cdx.json --fail-on high
```

---

## Documentation & Strategy

- [docs/ARM64_ARCHITECTURE_AND_LAPTOPS.md](docs/ARM64_ARCHITECTURE_AND_LAPTOPS.md) — 18-profile ARM64 laptop & cloud hardware matrix, OS capability probing, and real-world use cases.
- [docs/LINUX_DISTRIBUTION_EXPANSION_PLAN.md](docs/LINUX_DISTRIBUTION_EXPANSION_PLAN.md) — Multi-distribution open & commercial Linux architecture, ABI floors, packaging, and container verification matrix.
- [docs/ARM64_ECOSYSTEM_MIGRATION_REPORT.md](docs/ARM64_ECOSYSTEM_MIGRATION_REPORT.md) — 2026–2028 x86-64 → ARM64 ecosystem demand report, market white-space analysis, and integrated Snap-Oracle development roadmap.

---

## License

**Snap-Oracle Proprietary Software & Free Community Binary License** — Free Community Tier for personal, academic, non-profit, and local evaluation use on official compiled binaries; paid **Team / Pro** and **Organization / Enterprise** offline Ed25519 licenses required for commercial production, automated CI/CD gates, commercial Linux presets, deep OCI/archive gates, and EU CRA offline CVE/VEX workflows.

See [LICENSE](LICENSE) and [COMMERCIAL_LICENSE.md](COMMERCIAL_LICENSE.md) for full proprietary terms, reverse-engineering prohibitions, offline Ed25519 verification details, authorized defensive-use requirements, and liability/indemnification disclaimers.
