# Snap-Oracle Multi-Distribution Linux Expansion Plan (Open-Source & Commercial Enterprise)

> **Scope:** Architectural, engineering, security, packaging, CI verification, and commercial certification roadmap for expanding **Snap-Oracle** (`v0.4.0-arm64` → `v1.0.0`) beyond Ubuntu 24.04 ARM64 to all major **open-source/community** and **commercial/enterprise/cloud** Linux distributions on `aarch64` and `x86_64`.

---

## 1. Executive Summary & Strategic Rationale

Today, Snap-Oracle builds and runs natively on `ubuntu-24.04-arm` (4 KB pages, glibc 2.39, x64/ARM64 ELF64). While Ubuntu 24.04 is a strong developer baseline, enterprise ARM64 migration and compliance buyers run heterogeneous Linux fleets:

- **Cloud & Datacenter ARM64:** Red Hat Enterprise Linux (RHEL 8/9/10), Amazon Linux 2023 (AWS Graviton2/3/4), Microsoft Azure Linux (Azure Cobalt 100), Oracle Linux (OCI Ampere A1/A2), SUSE Linux Enterprise Server (SLES 15/16), and Rocky/AlmaLinux.
- **Container & Supply-Chain Linux:** Alpine Linux (`musl`), Chainguard/Wolfi, Debian Slim, and Red Hat UBI Minimal.
- **ARM64 Workstations, Laptops & Edge:** Fedora & Fedora Asahi Remix (16 KB Apple Silicon), Debian, Arch Linux ARM, openSUSE, NixOS, and Yocto/Android 15+ (16 KB) cross-build sysroots.

Extending Snap-Oracle cleanly across these distributions requires solving six concrete Linux-level engineering dimensions already visible in the current Zig codebase:
1. **libc & ABI portability** (`glibc` version floors vs. static `musl` binaries).
2. **Kernel page-size heterogeneity** (`4 KB`, `16 KB`, and **RHEL/Oracle `64 KB`** ARM64 kernels).
3. **LSM / W^X runtime constraints** (SELinux enforcing `deny_execmem`, AppArmor, `PT_GNU_RELRO` read-only pages, Yama `ptrace_scope`).
4. **Dynamic linker & loader diversity** (`ld-linux-aarch64.so.1`, `ld-musl-aarch64.so.1`, `$ORIGIN`/`DT_RUNPATH`, NixOS `/nix/store`, multiarch `/lib/aarch64-linux-gnu` vs. `/lib64`).
5. **Distro-native binary metadata** (FDO `.note.package` ELF SBOM notes, Red Hat/Fedora Annobin `.gnu.build.attributes`, GNU/FIPS hardening baselines).
6. **Signed distro-native packaging & commercial ecosystem certification** (`.deb`, `.rpm`, `.apk`, Nix Flake, AUR, Red Hat UBI / SUSE BCI / AWS / Azure OCI images, GPG/Cosign/SLSA).

---

## 2. Target Linux Distribution Matrix

### 2.1 Open-Source & Community Linux Distributions

| Distribution | Versions / Channel | Libc & Loader | Default ARM64 Page Size | MAC / Hardening Baseline | Packaging Format | Priority | Key Snap-Oracle Use Cases |
|---|---|---|---|---|---|---|---|
| **Debian** | 11 (Bullseye), 12 (Bookworm), 13 (Trixie) | `glibc` (2.31–2.41), `ld-linux-aarch64.so.1` | 4 KB (16K/64K optional) | AppArmor, PIE, Full RELRO, FDO `.note.package` (12+) | `.deb` (APT) | **P0** | Broadest OSS/cloud container base (`debian:slim`), conservative glibc ABI floor |
| **Fedora Linux & Fedora Asahi Remix** | Fedora 40 / 41 / 42 | `glibc` (2.39+), `ld-linux-aarch64.so.1` | 4 KB (Fedora), **16 KB (Asahi M1–M4)** | **SELinux Enforcing**, PAC+BTI (`-mbranch-protection=standard`), Annobin, `.note.package` | `.rpm` (DNF / COPR) | **P0** | Upstream RHEL proving ground + Apple Silicon 16 KB Asahi Linux verification |
| **Alpine Linux** | 3.19 / 3.20 / 3.21 / Edge | **`musl`**, `ld-musl-aarch64.so.1` | 4 KB | PIE, Full RELRO, `-fstack-protector-strong`, minimal container surface | `.apk` (APK) | **P0** | Lightweight CI runners, Kubernetes sidecars, zero-glibc static CI gate execution |
| **Rocky Linux / AlmaLinux / CentOS Stream** | 8, 9, 10 | `glibc` (2.28 / 2.34 / 2.39) | **64 KB** (default on 8/9) & **4 KB** (9/10) | **SELinux Enforcing**, Annobin, PAC/BTI, FIPS mode | `.rpm` (DNF / EPEL) | **P0** | Community RHEL-compatible datacenter & CI fleets |
| **Arch Linux & Arch Linux ARM** | Rolling | `glibc` (latest) | 4 KB (16K on Asahi) | PIE, Full RELRO, `-D_FORTIFY_SOURCE=3`, `.note.package` | `PKGBUILD` / AUR | **P1** | Security researchers, bleeding-edge toolchain/compiler regression testing |
| **openSUSE Leap & Tumbleweed** | Leap 15.6 / 16, Tumbleweed | `glibc` (2.38+) | 4 KB | AppArmor / SELinux, OBS reproducible builds | `.rpm` (Zypper / OBS) | **P1** | Upstream SLES ecosystem & European enterprise developer workstations |
| **NixOS** | 24.05 / 24.11 / Unstable | `glibc` or `musl` (pinned in `/nix/store`) | 4 KB (16K optional) | Heavy `DT_RUNPATH` `/nix/store/...` isolation, no `/lib64` FHS | `flake.nix` / `nixpkgs` | **P1** | Reproducible CI/CD pipelines & declarative security engineering |
| **Void / Gentoo / Chimera Linux** | Rolling | `glibc` or `musl` (Chimera: musl + LLVM/LLD) | 4 KB | Hardened LLVM/Clang, CFI/BTI, musl | `xbps` / `ebuild` / `apk` | **P2** | LLVM/musl edge-case & hardened-toolchain validation |

### 2.2 Commercial, Enterprise & Cloud Linux Distributions

| Commercial Distribution | Vendor & Versions | Libc & ABI Floor | Default ARM64 Page Size | Enterprise Compliance & Security | Packaging & Registry | Priority | Commercial Buyer Wedge |
|---|---|---|---|---|---|---|---|
| **Red Hat Enterprise Linux (RHEL)** | Red Hat — RHEL 8, 9, 10 | `glibc 2.28` (RHEL 8), `2.34` (RHEL 9), `2.39` (RHEL 10) | **64 KB** & **4 KB** (`kernel-64k` / `kernel`) | **SELinux Enforcing**, FIPS 140-3, Annobin, CIS/STIG, `.note.package`, UBI 8/9/10 | `.rpm`, **Red Hat UBI Certified Container**, RHCC | **P0** | Regulated enterprises, telco, defense, finance migrating x64 workloads to ARM64 |
| **Ubuntu Pro / Ubuntu LTS** | Canonical — 20.04, 22.04, 24.04, 26.04 | `glibc 2.31` / `2.35` / `2.39` | 4 KB & **64 KB** (`linux-generic-64k`) | AppArmor, FIPS 140-3, CIS/DISA-STIG, ESM, `.note.package` (24.04+) | `.deb` (APT / PPA), OCI, Snap (optional) | **P0** | Largest enterprise & Copilot+/cloud ARM64 developer footprint |
| **Amazon Linux 2023 (AL2023)** | AWS — AL2023 (Graviton2/3/4) | `glibc 2.34` | 4 KB | SELinux (permissive/enforcing), deterministic versioned repos, Graviton Neoverse V1/V2 | `.rpm` (DNF), **AWS ECR Public / Marketplace OCI** | **P0** | High-volume AWS Graviton migration & cost-optimization CI gates |
| **SUSE Linux Enterprise Server (SLES)** | SUSE — SLES 15 SP5/SP6, SLES 16, SLE Micro | `glibc 2.31` / `2.38` | 4 KB (64K optional) | AppArmor/SELinux, FIPS 140-3, EAL4+, SUSE BCI | `.rpm` (Zypper), **SUSE BCI Certified Container**, Partner Hub | **P1** | Enterprise SAP/industrial/European ARM64 deployments |
| **Oracle Linux (OL)** | Oracle — OL 8, OL 9 (UEK R7/R8) | `glibc 2.28` / `2.34` | **64 KB** (UEK ARM64) & 4 KB | SELinux Enforcing, FIPS, OCI Ampere Altra / AmpereOne | `.rpm` (DNF), OCI Container Registry | **P1** | OCI Ampere ARM64 cloud migrations & 64 KB page-size validation |
| **Microsoft Azure Linux** | Microsoft — 2.0 (Mariner), 3.0 (Cobalt 100) | `glibc 2.35` / `2.38` | 4 KB | SELinux/hardened minimal OS, AKS ARM64 node pools, signed RPMs | `.rpm` (TDNF), **MCR / AKS CI Container** | **P1** | Azure Cobalt 100 & AKS ARM64 enterprise migration pipelines |
| **Chainguard OS / Wolfi** | Chainguard — Rolling | `glibc` / `musl` (apko) | 4 KB | Zero-CVE distroless, mandatory SLSA/SBOM/Cosign | `melange` / `.apk`, Chainguard Registry | **P1** | Cloud-native supply-chain security teams requiring minimal attack-surface CI images |
| **Commercial Embedded / Yocto / Wind River / Android 15+ Bionic** | Yocto Scarthgap+, Wind River, OEM Android | `glibc` / `musl` / **Bionic** | 4 KB & **16 KB** (Android 15+) | Read-only rootfs, MTE (ARMv9), strict 16K ELF congruence | Static cross-audit binary + SDK sysroot (`--root`) | **P2** | Automotive, telecom, IoT, and Android 15+ 16 KB compliance teams |

---

## 3. Dual-Binary Build & Distribution Architecture

A single build strategy cannot optimally serve both **universal zero-dependency CI gates** (Alpine, Scratch, RHEL 8, NixOS) and **in-process `dlopen()` fuzzing of glibc-linked target `.so` libraries**. Snap-Oracle will adopt a **Dual Linux Artifact Strategy** built cleanly from the same Zig codebase:

```mermaid
flowchart LR
    Src["Snap-Oracle Zig Source (build.zig)"] --> StaticMusl["Static CI-Gate Binary (aarch64/x86_64-linux-musl, fully static)"]
    Src --> DynGlibc["Full Native Binary (aarch64/x86_64-linux-gnu.2.28, dynamic glibc)"]

    StaticMusl --> DistrosStatic["Alpine / Wolfi / Chainguard / NixOS / Scratch Containers / Any Kernel 4.18+"]
    StaticMusl --> StaticScope["All Static CI Gates: check, audit, harden, pagesize, deps, sbom, perf-advise, portscan, ci, report, license"]

    DynGlibc --> DistrosGlibc["RHEL 8-10 / Ubuntu 20.04-26.04 / Debian 11-13 / Fedora / SLES 15-16 / AL2023 / Azure Linux / Arch"]
    DynGlibc --> FullScope["Full Suite: All Static Gates + Live dlopen() Fuzzing, Replay, cmin, cov, triage, worker"]

    StaticMusl --> Pkg["Signed Packages: .deb, .rpm, .apk, AUR, flake.nix, Multi-Arch OCI + Cosign/SLSA/SBOM"]
    DynGlibc --> Pkg
```

### Why This Dual-Binary Split Matters
- **Pinned `glibc 2.28` floor (`-Dtarget=aarch64-linux-gnu.2.28` / `x86_64-linux-gnu.2.28`):** Zig natively targets historical `glibc` symbol versions without needing an old container! Pinning `.2.28` guarantees one dynamic binary runs seamlessly on **RHEL 8/9/10, Rocky/Alma 8/9/10, Oracle Linux 8/9, Debian 10–13, Ubuntu 20.04–26.04, SLES 15/16, AL2023, Azure Linux, Fedora, and Arch** without `GLIBC_2.38 not found` errors.
- **Static `musl` edition (`-Dtarget=aarch64-linux-musl` / `x86_64-linux-musl`):** Zero runtime `.so` dependencies (`ldd` reports `statically linked`), ~1.5 MB footprint, ideal for Alpine/Wolfi/Distroless CI containers and air-gapped enterprise runners executing `snap-oracle check`, `harden`, `pagesize`, `deps`, `sbom`, `portscan`, and `ci gate`. (On musl-linked targets, dynamic musl builds also support `dlopen` fuzzing of Alpine `.so` libraries.)

---

## 4. Codebase Architecture & Linux Engineering Roadmap

Below is the mapping from Linux distribution requirements to what is already implemented in **`v0.4.0-arm64`** and remaining future engineering items:

### 4.1 Build System & ABI Baseline (`build.zig`)
- **Implemented (`v0.4.0-arm64`):**
  - Explicit `-Dtarget=aarch64-linux-gnu.2.28` / `x86_64-linux-gnu.2.28` release targets for portable `glibc 2.28` `.deb`/`.rpm`/tarball artifacts.
  - `-Dstatic_gate_only=true` option for minimal static `musl` container builds (`-Dtarget=aarch64-linux-musl` / `x86_64-linux-musl`).
  - `build_abi` metadata embedded via `build_options` so `snap-oracle hwinfo` prints the exact build ABI (e.g., `aarch64-linux-gnu.2.28` vs. `aarch64-linux-musl-static`).

### 4.2 Dynamic Linker, `musl`, `$ORIGIN` & NixOS Dependency Resolution (`src/imports.zig`)
- **Implemented (`v0.4.0-arm64`):**
  - `isKnownSystemLib` recognizes `ld-musl-`, `libc.musl-`, `libgcc_s.so`, `libstdc++.so`, `librt.so`, `libresolv.so`, `libutil.so`, `libnsl.so`, `libcrypt.so`, `libanl.so`, `libatomic.so`, and Android Bionic `liblog.so`/`libandroid.so`.
  - Expands `$ORIGIN` / `${ORIGIN}` and walks colon-separated `DT_RUNPATH` / `DT_RPATH` entries, `--root <dir>`, and `--sysroot <dir>` across standard Linux multiarch paths (`/lib/aarch64-linux-gnu`, `/usr/lib/aarch64-linux-gnu`, `/lib64`, `/usr/lib64`, `/lib`, `/usr/lib`).
  - `SO-DEP-005`: Parses `PT_INTERP` and `.gnu.version_r` (`SHT_GNU_verneed`) to detect `glibc` vs. `musl` vs. `bionic` ABI mismatches and `GLIBC_X.Y` version floor violations (`--glibc-max`).
- **Remaining Future Items:**
  - Configurable `libz.so` system-vs-bundled policy and `/etc/ld.so.conf.d/*.conf` parsing under `--sysroot`.

### 4.3 SELinux / W^X-Safe Breakpoint Patching (`src/coverage.zig`, `src/l1_engine.zig`)
- **Implemented (`v0.4.0-arm64`):**
  - `src/coverage.zig` strictly transitions `.text` pages `RX` → `RW` (write breakpoint/restore bytes) → `RX` + `flushCodeRange` (never simultaneously `W+X`), satisfying SELinux `deny_execmem` and W^X seccomp profiles.
  - Tracks `mprotect_denied_count` on `mprotect` failures and prints an actionable SELinux (`execmod`/`execmem`) and container seccomp diagnostic instead of silently arming `0` blocks.
- **Remaining Future Items:**
  - Page-batched `mprotect` across basic blocks during table setup (Track #4) and kernel `cacheflush` fallback on strict hypervisors where `SCTLR_EL1.UCI == 0`.

### 4.4 `/proc/self/maps`-Verified Snapshot Safety (`src/dll_snapshot.zig`)
- **Implemented (`v0.4.0-arm64`):**
  - `ModuleDataSnapshot.initFromSections` parses `/proc/self/maps` on Linux (`readLinuxProcSelfMaps` / `parseLinuxWritableMaps`) to intersect writable ELF sections strictly with live `rw-p` private writable VMAs and skips loader-owned / Full-RELRO sections (`isLoaderOwnedPosixSection`: `.got`, `.dynamic`, `.data.rel.ro`, etc.) so `restore()` never faults with `SIGSEGV`.

### 4.5 Cross-Libc Signal Context & ARMv9 MTE Handling (`src/veh.zig`)
- **Implemented (`v0.4.0-arm64`):**
  - Inspects `siginfo_t.si_code` (`LINUX_SEGV_MTESERR = 9` on Linux ARM64) and `si_addr` / `mcontext._fault_address` to emit deterministic `STATUS_ARM64_MTE_TAG_FAULT` (`SO-CRASH-008`) findings on ARMv9 MTE-enabled Linux 6.x kernels.
- **Remaining Future Items:**
  - Compile-time `glibc`/`musl` `ucontext_t` offset assertions in CI and a `--timeout-ms` POSIX watchdog (`timer_create` / `SIGALRM`, Track #1) to unwind infinite loops cleanly.

### 4.6 Live Linux Hardware & Distro Probing (`src/arm_laptops.zig`, `src/policy.zig`)
- **Implemented (`v0.4.0-arm64`):**
  - Live `getauxval(AT_HWCAP)` / `getauxval(AT_HWCAP2)` probing (`LSE`, `DotProd`, `PAC`, `BTI`, `MTE`, `SVE`, `SVE2`, `SME`, `SME2`, `I8MM`, `BF16`, `FP16`) + `/sys/firmware/devicetree/base/model` / DMI.
  - Live `/etc/os-release`, kernel page-size, SELinux (`/sys/fs/selinux/enforce`), AppArmor, and FIPS (`/proc/sys/crypto/fips_enabled`) reporting in `hwinfo`.
  - All **12** built-in `--distro` compliance presets in `src/policy.zig`:
    - `rhel9-64k` / `ol9-64k` (`pagesize: "64k"`, `hardening: "strict"`, `glibc_max: "2.34"`)
    - `rhel8-64k` (`pagesize: "64k"`, `hardening: "strict"`, `glibc_max: "2.28"`)
    - `fedora-asahi-16k` (`pagesize: "16k"`, `hardening: "strict"`, `glibc_max: "2.40"`, `apple-m3-m4`)
    - `ubuntu-24.04-lts` (`pagesize: "4k"`, `hardening: "baseline"`, `glibc_max: "2.39"`)
    - `debian-12` (`pagesize: "4k"`, `hardening: "baseline"`, `glibc_max: "2.36"`)
    - `al2023-graviton` (`pagesize: "4k"`, `hardening: "baseline"`, `glibc_max: "2.34"`)
    - `gcp-axion` (`pagesize: "4k"`, `hardening: "strict"`, `glibc_max: "2.36"`, `google-axion-c4a`)
    - `azurelinux-cobalt` / `sles15-sp6` (`pagesize: "4k"`, `hardening: "strict"`, `glibc_max: "2.38"`)
    - `alpine-musl` (`libc: "musl"`, `pagesize: "4k"`, `hardening: "baseline"`)
    - `android-15-16k` (`libc: "bionic"`, `pagesize: "16k"`, `hardening: "strict"`)

### 4.7 Distro-Native Supply-Chain SBOM & Hardening Depth (`src/sbom.zig`, `src/hardening.zig`)
- **Implemented (`v0.4.0-arm64`):**
  - FDO ELF Packaging Metadata note (`NT_FDO_PACKAGING_METADATA = 0xCAFE1A7E`) in `src/sbom.zig`, automatically populating `pkg:rpm/...` and `pkg:deb/...` PURLs in CycloneDX 1.5 & SPDX 2.3.
  - `SHT_GNU_verneed` max `GLIBC_X.Y` version reporting in `src/imports.zig` and `src/sbom.zig`.
  - Red Hat / Fedora Annobin build notes (`.gnu.build.attributes`) detection in `src/hardening.zig` (`stack_clash`, `FORTIFY`).
  - User-space Ed25519 offline license verification and SHA-256 hashing via Zig stdlib with zero OpenSSL/system-crypto dependency for deterministic FIPS-mode execution.

---

## 5. Packaging, Distribution Channels & Commercial Certification

### 5.1 Open-Source Distribution Channels
| Channel | Target Distros | Package / Artifact | Automation |
|---|---|---|---|
| **APT Repository (signed `InRelease`)** | Debian 11/12/13, Ubuntu 20.04–26.04 | `snap-oracle_<ver>_arm64.deb`, `_amd64.deb` (glibc 2.28) | `nfpm` + GPG signing in `release.yml`, hosted on GitHub Pages / Cloudsmith / R2 |
| **RPM Repository (DNF/YUM, GPG-signed)** | Fedora, Rocky, Alma, CentOS Stream, openSUSE | `snap-oracle-<ver>-1.aarch64.rpm`, `.x86_64.rpm` | `nfpm` + `createrepo_c` + RPM GPG signing + Fedora COPR |
| **APK Package** | Alpine Linux, Wolfi/Chainguard | `snap-oracle_<ver>_<arch>.apk` (`aarch64`/`x86_64`, static/musl) | `nfpm` in `release.yml` (plus `APKBUILD` for `abuild`) |
| **Arch AUR** | Arch Linux, Arch Linux ARM | `snap-oracle-bin` + `snap-oracle` (`PKGBUILD`) | Automated version bump + SHA-256 update on release tag |
| **Nix Flake** | NixOS (`aarch64-linux`, `x86_64-linux`) | `flake.nix` at repo root + `nixpkgs` PR | Reproducible `zig build` derivation with cached output hash |
| **Universal Tarballs + Checksums** | Any Linux (Gentoo, Void, Slackware, air-gapped) | `snap-oracle-<ver>-linux-{aarch64,x86_64}-{gnu228,musl-static}.tar.gz` | SHA-256 manifest + Sigstore Cosign + SLSA Level 3 provenance + CycloneDX SBOM |

### 5.2 Commercial Enterprise Distribution & Partner Ecosystems
| Commercial Ecosystem | Deliverable | Commercial Value & Procurement Path |
|---|---|---|
| **Red Hat Ecosystem Catalog (RHEL / OpenShift)** | Red Hat UBI 9 / UBI 10 Minimal certified container (`snap-oracle-ubi`) + signed `.rpm` + optional SELinux policy module (`snap_oracle.pp`) | Passes Red Hat container preflight certification (`preflight check container`) for enterprise OpenShift & air-gapped RHEL CI |
| **AWS Marketplace / Graviton Ready** | AL2023-based ARM64/x64 OCI container + AWS CodeBuild / GitHub Actions template + Graviton3/4 `perf-advise` rules | Direct procurement via AWS enterprise billing / EDP drawdown for Graviton migration programs |
| **Microsoft Azure Marketplace / Azure Linux** | Azure Linux 3.0 OCI image + Azure DevOps Extension (`snap-oracle-azdo`) | Native Cobalt 100 / AKS ARM64 compliance gate |
| **SUSE Partner Hub / Rancher** | SUSE BCI-Minimal container + signed SLES 15/16 `.rpm` | Verified compatibility for SLES / Rancher ARM64 enterprise clusters |
| **Air-Gapped Enterprise Bundle** | Offline bundle tarball containing `musl-static` + `gnu228` binaries, `.rpm`/`.deb` packages, pinned `-Dlicense_pubkey` verification, SBOM, and Cosign bundle | Zero-internet installation for defense, government, telecom, and financial buyers |

---

## 6. Multi-Distro CI & Verification Matrix (`.github/workflows/linux-matrix.yml`)

All Linux distributions can be verified automatically in GitHub Actions on native **`ubuntu-24.04-arm`** (ARM64) and **`ubuntu-latest`** (x64) hosts using lightweight container jobs (avoiding expensive dedicated VMs per distro):

| Container Image | Distro Family Verified | Libc / ABI Tested | Checks Executed |
|---|---|---|---|
| `debian:12-slim` & `debian:11-slim` | Debian Stable / Oldstable | `glibc 2.36` / `2.31` | Run `gnu228` binary: `hwinfo`, `distros`, `deps --glibc-max 2.28`, `sbom`, `check --distro debian-12`, live `fuzz` |
| `fedora:41` | Fedora / Upstream RHEL | `glibc 2.40` | Run `gnu228` binary: `hwinfo`, `distros`, `deps --glibc-max 2.28`, `sbom`, `check --distro ubuntu-24.04-lts`, live `fuzz` |
| `redhat/ubi9-minimal` & `rockylinux:8` | RHEL 8/9 Commercial ABI | `glibc 2.28` & `2.34` | Run `gnu228` binary (`rhel8-64k` / `rhel9-64k`): `hwinfo`, `deps --glibc-max 2.28`, `sbom`, `check`, live `fuzz` |
| `alpine:3.21` | Alpine / Musl Container | `musl` (static binary) | Run static `musl` binary: `hwinfo`, `distros`, `check --distro alpine-musl`, `deps /bin/busybox --libc musl`, `sbom` |
| `amazonlinux:2023` | AWS Graviton AL2023 | `glibc 2.34` | Run `gnu228` binary: `hwinfo`, `deps`, `sbom`, `check --distro al2023-graviton`, live `fuzz` |
| `mcr.microsoft.com/azurelinux/base/core:3.0` | Microsoft Azure Linux 3.0 | `glibc 2.38` | Run `gnu228` binary: `hwinfo`, `deps`, `sbom`, `check --distro azurelinux-cobalt`, live `fuzz` |
| `registry.suse.com/bci/bci-minimal:15.6` | SLES 15 SP6 | `glibc 2.31` | Run `gnu228` binary: `hwinfo`, `deps`, `sbom`, `check --distro sles15-sp6`, live `fuzz` |
| `archlinux:base` *(planned expansion)* | Arch Linux | Latest `glibc` | Planned: verify latest toolchain ELF binaries & `.deb`/`.rpm` package installation jobs |

*(Plus periodic bare-metal / VM tests on **64 KB kernel** RHEL 9 ARM64 and **16 KB kernel** Fedora Asahi Linux to validate live `pagesize`, `SnapshotArena`, and `ModuleDataSnapshot` under real 16K/64K kernels.)*
