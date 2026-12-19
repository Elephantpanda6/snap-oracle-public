# Snap-Oracle (`v0.9.0-rc1` — Release Candidate)

**Cross-OS ARM64 Binary, Container, Bundle & Cross-Arch Parity Gate** *(Release Candidate)*.

`snap-oracle` is a single, dependency-free compiled binary built natively for **Windows (`ARM64` & `x64`)**, **Linux (`AArch64` & `x86_64`, glibc 2.28+ & static musl)**, and **macOS (`Universal2 arm64 + x86_64`)**. It audits compiled binaries (PE32+/ELF64/Mach-O/Fat + legacy 32-bit detection), streaming multi-GB OCI containers (`.tar`/`.tar.gz`/`.tar.zst`/`.tar.xz` with whiteouts & layer attribution), macOS Post-Rosetta 2 bundles (`.app`/`.pkg`/`.dmg`), Windows `.msix`/`.msi` & ARM64EC/ARM64X/drivers/`.NET` P/Invoke, Electron `.asar` + `app.asar.unpacked/`, Android `.apk`/`.aab` (`zipalign -P 16`), Dockerfiles, build configs, source trees, and cross-arch (`x86_64` vs `ARM64`) behavioral parity in one fast CLI.

> **Pre-1.0 Honesty & Scope Notice:** Snap-Oracle `v0.9.0-rc1` is a Release Candidate heading toward `v1.0.0`. Core static checks, **SARIF 2.1.0, JUnit XML, GitHub Actions annotations (`gha`), CI runs on community presets, and CycloneDX 1.6 / SPDX 2.3 SBOM exports are FREE in the Community Tier** with no license key required. See [Known Limitations (Pre-1.0 RC)](#known-limitations-pre-10-rc) and [SECURITY.md](SECURITY.md) before deploying in production pipelines.

---

## Installation

Release archives are published via [GitHub Releases](https://github.com/Elephantpanda6/snap-oracle-public/releases) with `SHA256SUMS.txt` and keyless Sigstore Cosign checksum bundles (`SHA256SUMS.txt.sigstore.json`).

### 1. Install Scripts (SHA-256 Verified)

**Linux (`arm64` & `x86_64`, glibc 2.28 / static musl) & macOS (`Universal2`):**
```bash
curl -fsSL https://raw.githubusercontent.com/Elephantpanda6/snap-oracle-public/main/install.sh | sh
```

**Windows (`ARM64` & `x64`, PowerShell):**
```powershell
irm https://raw.githubusercontent.com/Elephantpanda6/snap-oracle-public/main/install.ps1 | iex
```

Pin a specific release tag with `SNAP_ORACLE_VERSION=v0.9.0-rc1`. Always verify Cosign checksum signatures in security-sensitive pipelines (see [SECURITY.md](SECURITY.md)).

### 2. Multi-Arch Container Image (GHCR)

Published for `linux/arm64` and `linux/amd64` with keyless Cosign digest signatures:
```bash
# Free Community readiness gate with SARIF export
docker run --rm -u "$(id -u):$(id -g)" -v "$PWD:/work" \
  ghcr.io/elephantpanda6/snap-oracle-public:v0.9.0-rc1 \
  check /work/dist /work/src --distro ubuntu-24.04-lts --format sarif --out /work/gate.sarif
```

### 3. Drop-In GitHub Action

```yaml
permissions:
  contents: read
  security-events: write

steps:
  - uses: actions/checkout@v4
  - uses: Elephantpanda6/snap-oracle-public@v0.9.0-rc1
    with:
      target: |
        ./dist
        ./src
      distro: android-15-16k
      format: sarif
      out: snap-oracle.sarif
      fail-on: high
      upload-sarif: true
```

### 4. Native Linux Packages (Preview Release Assets)

`.deb`, `.rpm`, and `.apk` assets are attached to [GitHub Releases](https://github.com/Elephantpanda6/snap-oracle-public/releases). Verify `SHA256SUMS.txt` and `SHA256SUMS.txt.sigstore.json` before installing (hosted GPG-signed APT/DNF/APK repositories and official Homebrew Tap / WinGet publishing are planned for `v1.0.0` GA).

---

## Free Community Tier vs. Paid Commercial Features

Snap-Oracle uses a **Closed-Binary + Free Community Tier** model with **zero-phone-home offline Ed25519 license verification** (see [LICENSE](LICENSE) and [COMMERCIAL_LICENSE.md](COMMERCIAL_LICENSE.md)):

| Feature Area | Community (Free Binary — No Key Required) | Commercial Pro / Enterprise (Offline Ed25519 Key) |
|---|---|---|
| **Local & CI Static Audits** (`check`, `inspect`, `audit`, `harden`, `pagesize`, `deps`, `perf-advise`, `portscan`) | Included (local & CI on community presets) | Included (+ enterprise Linux compliance presets) |
| **CI Export Formats** (`text`, `json`, **SARIF 2.1.0**, **JUnit XML**, **GitHub Actions `gha`**) | **Included FREE** | Included |
| **Package & Archive Auditing** (`.apk`, `.aab`, `.jar`/`.war`/`.aar`, `.whl`, `.asar`, `.zip`, `.tar.gz`) | Included (all formats incl. SARIF/JUnit) | Included |
| **Binary SBOM Export** (`sbom` CycloneDX 1.6 / SPDX 2.3 / text with real UTC timestamps, FDO `.note.package`, Go stdlib/`replace`, OCI `dpkg`/`apk`) | Included *(pipe into Grype / Trivy / osv-scanner for CVE feeds)* | Included |
| **Streaming Multi-GB OCI Container Gates** (`archive-scan` / `check` on `tar`/`gz`/`zst`/`xz` OCI images with whiteouts & layer attribution) | — | Included (`FEATURE_ARCHIVE_OCI`) |
| **Enterprise Linux `--distro` Presets** (`rhel9-4k`, `rhel9-64k`, `rhel8-64k`, `ol9-64k`, `al2023-graviton`, `gcp-axion`, `azurelinux-cobalt`, `sles15-sp6`) | — | Included (`FEATURE_ENTERPRISE_DISTRO`) |
| **Cross-Arch Differential Parity (`diff` ↔ `worker`)** | Local CLI/lib diff (`--mode cli\|lib`) | Remote Docker multi-arch (`--a-docker`/`--b-docker`) & SSH (`--b-ssh`) parity gates (`FEATURE_CROSS_ARCH_DIFF`) |
| **Experimental Local Dynamic Tools** (`fuzz --jobs 1`, `replay`, `triage`, `cmin`, `cov`, `gen`, `bench`) | Included locally (`--jobs 1`) | Multi-worker `--jobs > 1` (`FEATURE_FUZZ_CMIN_TRIAGE`) |

---

## Core Commands

| Subcommand | Status | Purpose |
|---|---|---|
| `check <bin\|arc\|dir>...` | Core | Unified readiness gate recursively scanning compiled binaries (64-bit & 32-bit), archives, and source/build files with auto-discovered `.snap-oracle.json` policies, context-stable baselines, and glob-scoped expiring waivers |
| `archive-scan <archive\|bundle>...` | Core | Streams multi-GB `.tar`/`.tar.gz`/`.tar.zst`/`.tar.xz`/OCI containers (whiteouts + layer attribution), macOS `.app`/`.pkg` (XAR+`pbzx`+CPIO)/`.dmg` (`--rosetta-free`), Windows `.msix`/`.msi`, Electron `.asar` + `.asar.unpacked/`, Android `.apk`/`.aab`, `.jar`/`.whl` (fails closed with `SO-ARC-005`) |
| `audit` / `inspect` / `sym` | Core | PE32+/ELF64/Mach-O/Fat headers (incl. stripped ELF `.eh_frame`, Mach-O `LC_MAIN`/`LC_DYLD_EXPORTS_TRIE`, real MSVC ARM64EC CHPE & ARM64X DVRT), AArch64 ISA telemetry, DWARF v2–v5 `file:line` resolution, and C++/Rust v0 demangling |
| `pagesize` / `harden` / `deps` | Core | 4K/16K/64K page alignment (`PT_GNU_RELRO` + Android `.apk` `zipalign -P 16`), binary hardening (`PACIASP` implicit `BTI C`, Annobin, Mach-O codesign/entitlements, PE Authenticode/XFG/CET), and Windows ARM64EC/`.sys`/`.NET` P/Invoke/MSIX (`SO-WOA-001..004`), macOS Post-Rosetta (`SO-ROSETTA-001..002`), & ELF `DT_VERNEED` / `GLIBC_X.Y` / `GLIBC_PRIVATE` checks |
| `perf-advise` / `portscan` | Core | Dispatch-aware AArch64 ISA checks (`IFUNC`/`getauxval`/`sysctlbyname`), accurate x86-64 packed SIMD classification, `--profile-file <custom.json>`; C/C++/Rust/Zig/`.s`/`.asm`, `Dockerfile`, CMake/MSBuild/Cargo/Bazel/Meson/Makefile, and `requirements.txt`/`package.json` porting scan |
| `sbom` | Core | Spec-valid CycloneDX 1.6 & SPDX 2.3 binary + container provenance (real UTC timestamps, PE `VS_VERSION_INFO`, Go stdlib/`replace`, Rust `.dep-v0`, FDO `.note.package`, OCI `dpkg`/`apk`, Mach-O `LC_BUILD_VERSION`, 90+ C/C++ signatures) |
| `diff` / `worker` | Core | Cross-architecture (`x86_64` vs `ARM64`) differential parity gate over local CLI/lib, Docker multi-arch (`--a-docker`/`--b-docker`), or SSH (`--b-ssh`) with BLAKE3 output diffing, IEEE-754 `--ulp-tolerance`, `ddmin` auto-minimization, and `SO-DIFF-001` SARIF output |
| `hwinfo` / `profiles` / `distros` / `rules` | Core | Live host capability probe, split Apple M1–M5 & cloud silicon profiles, Linux/mobile compliance presets, and built-in `snap-oracle rules [rule_id]` documentation catalog |
| `report` / `baseline` / `ci` / `license` | Core | Format conversion (`sarif`/`junit`/`gha`/`json`/`text`), content-stable baselines, CI template init, and offline Ed25519 v1/v2 license verification (`kid`/`jti`/`nbf`/clock-rollback floor) |
| `fuzz` / `replay` / `triage` / `cmin` / `cov` / `gen` / `bench` | **Experimental** | Experimental local dynamic fuzzing, Linux/macOS/Windows crash triage (incl. `REG_ERR`/`ESR_EL1` write/exec/BTI/MTE), coverage reporting, and corpus minimization |

### Quick Examples

```bash
# Unified readiness gate on a build directory + source tree (SARIF output is FREE)
snap-oracle check ./build ./src --distro ubuntu-24.04-lts --format sarif --out gate.sarif --fail-on high

# Deep Android APK / Python wheel / Electron archive check
snap-oracle archive-scan ./app-release.apk --distro android-15-16k --format text

# Binary ISA telemetry & hardening audit as JSON
snap-oracle audit ./build/libapp.so --format json

# Generate CycloneDX SBOM and pipe into Grype or Trivy for full CVE feeds
snap-oracle sbom ./build/libapp.so --format cyclonedx --out bom.cdx.json
grype sbom:./bom.cdx.json

# Commercial: OCI container image gate with RHEL 9 64K preset
export SNAP_ORACLE_LICENSE="<offline-ed25519-license>"
snap-oracle archive-scan ./service-image.tar --distro rhel9-64k --format sarif --out container.sarif
```

---

## Known Limitations (Pre-1.0 RC)

We believe in transparent engineering documentation over marketing hype. In `v0.9.0-rc1`, be aware of these remaining pre-GA limitations:

1. **OS Code Signing Certificates Pending GA:** Release checksums and `FROM scratch` GHCR images are Cosign-signed (`SHA256SUMS.txt.sigstore.json`), but Windows `.exe` binaries do not yet carry commercial Authenticode certificates and macOS Universal2 binaries are not yet Apple-notarized (planned for `v1.0.0` GA). See [SECURITY.md](SECURITY.md).
2. **`.dmg` & `.msi` Require OS Extraction:** Streaming `.tar`/`.tar.gz`/`.tar.zst`/`.tar.xz`/OCI containers, macOS `.app` & `.pkg` (XAR+`pbzx`+CPIO), Windows `.msix`, Android `.apk`/`.aab`, and Electron `.asar` + `.asar.unpacked/` unpack natively offline. All Apple UDIF `.dmg` disk images (uncompressed, compressed, or encrypted) and Windows OLE2 `.msi` installers fail closed with an actionable `SO-ARC-005` diagnostic rather than unpacking offline (mount with `hdiutil attach` or extract with `msiexec /a` / `lessmsi` / `7z` first).
3. **SBOM CVE Matching Is Experimental:** `sbom --vuln-db` only matches a local OSV JSON subset and does **not** parse NVD 2.0 feeds or distro backport epochs. Pipe `snap-oracle sbom --format cyclonedx` (CycloneDX 1.6) into **Grype**, **Trivy**, or **Google `osv-scanner`** for production CVE triage.
4. **Windows PDB / macOS dSYM Debug Files:** DWARF v2–v5 `.debug_line` `file:line` resolution and C++/Rust v0 demangling work natively on embedded DWARF sections; external `.pdb` (MSF) and `.dSYM` bundle lookup is planned post-`1.0`.
5. **Local `fuzz` Remains Experimental:** Local `fuzz` targets stateless `fn(ptr, len) -> u64` C entry points only (for complex stateful fuzzing, use **AFL++ Frida**, **LibAFL**, or **libFuzzer**). For cross-architecture behavioral parity on any CLI binary or container, use **`snap-oracle diff --mode cli`** or **`--a-docker` / `--b-docker`**.

---

## Documentation & Security

- [SECURITY.md](SECURITY.md) — Vulnerability disclosure, zero-telemetry verification commands, and exact signing/Cosign status.
- [COMMERCIAL_LICENSE.md](COMMERCIAL_LICENSE.md) — Community vs. Commercial tier matrix and offline Ed25519 license deployment.
- [docs/ARM64_ARCHITECTURE_AND_LAPTOPS.md](docs/ARM64_ARCHITECTURE_AND_LAPTOPS.md) — ARM64 hardware profile reference and OS capability probing.
- [LICENSE](LICENSE) — Proprietary Closed-Binary & Free Community License.
