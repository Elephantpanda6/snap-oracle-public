# Snap-Oracle ARM64 Architecture, Future Roadmap & Laptop Ecosystem Guide

## 1. Why Snap-Oracle Exists in the ARM64 Era

Modern personal computing has shifted decisively toward **ARM64 laptops and workstations**: **Qualcomm Snapdragon X2 Elite Extreme / X2 Elite / X2 Plus** and **Snapdragon X Elite / X Plus / X / 8cx Gen 3** (Windows on ARM64), **NVIDIA N1 / N1X Grace-Blackwell "RTX Spark"** 18-core & 20-core 128 GB AI laptops, **Apple Silicon M1–M5 (Base / Pro / Max)** (macOS & Asahi Linux), **MediaTek Kompanio Ultra 910 (MT8196)** Chromebooks/Linux ultrabooks, and **Huawei Kirin X90** ARM64 laptops.

Yet security tooling, binary fuzzers, and ABI verification tools still lag behind x86_64:
- **Closed-source Windows on ARM64 DLLs, drivers, printers, and VPN/AV agents** ship compiled `0xAA64` / `0xA641` (ARM64EC) PE32+ binaries without source or DWARF symbols.
- **Local AI runtimes** (`llama.cpp` GGUF loaders, ONNX Runtime, NPU graph compilers) parse untrusted model headers and tensors directly on 64–128 GB unified-memory ARM64 laptops.
- **Subtle cross-arch & microarchitecture bugs** appear exclusively on ARM64:
  - Weak memory ordering (`acquire`/`release` vs x86 TSO).
  - Unaligned SIMD / SVE2 traps or missing `SVE`/`SME` support on Snapdragon X1 (`ARMv8.7-A`).
  - `BTI` landing-pad faults and `PAC` pointer-authentication tag corruption.
  - `16 KB` OS page assumptions failing on Apple Silicon / Asahi Linux vs `4 KB` Windows/Linux.
  - Signed vs unsigned `char` differences (`-fsigned-char` x64 vs unsigned `char` on Linux ARM64).

`snap-oracle` solves this by combining **binary-only static analysis**, **OS-native one-shot coverage traps**, **snapshot state isolation**, and **hardware-aware laptop tuning** in a single dependency-free Zig `0.17.1` toolchain.

---

## 2. Supported ARM64 Laptop, Workstation, Cloud & Mobile Matrix (25 Profiles)

| Profile ID (`--laptop` / `--profile`) | SKUs / Aliases | SoC / Microarchitecture | ISA & Security Extensions | Boost / Cache / BW / AI | Page / Cache Line | Recommended Tuning |
|---|---|---|---|---|---|---|
| `snapdragon-x2-elite-extreme` | `X2E-96-100`, `x2-extreme` | 12x Oryon Gen 3 Prime + 6x Perf (3nm) | **ARMv9.2-A, LSE, PAC, BTI, MTE, SVE2, SME, SME2**, BF16/I8MM | 5.0 GHz / 53 MB / 228 GB/s / 80 TOPS | 4 KB / 64 B | 12 workers (`0x0FFF`), 256 KiB arena, `--bti-safe` |
| `snapdragon-x2-elite` | `X2E-88-100`, `x2-elite`, `x2` | 12x Oryon Gen 3 Prime + 6x Perf (3nm) | **ARMv9.2-A, LSE, PAC, BTI, MTE, SVE2, SME, SME2**, BF16/I8MM | 4.7 GHz / 53 MB / 152 GB/s / 80 TOPS | 4 KB / 64 B | 12 workers (`0x0FFF`), 128 KiB arena, `--bti-safe` |
| `snapdragon-x2-elite-12c` | `X2E-80-100`, `x2-12c` | 6x Oryon Gen 3 Prime + 6x Perf (3nm) | **ARMv9.2-A, LSE, PAC, BTI, MTE, SVE2, SME, SME2**, BF16/I8MM | 4.7 GHz / 34 MB / 152 GB/s / 80 TOPS | 4 KB / 64 B | 6 workers (`0x003F`), 128 KiB arena, `--bti-safe` |
| `snapdragon-x2-plus` | `X2P-64-100`, `X2P-42-100`, `x2-plus` | 6x–10x Oryon Gen 3 Prime (3nm) | **ARMv9.2-A, LSE, PAC, BTI, MTE, SVE2, SME, SME2**, BF16/I8MM | 4.0 GHz / 34 MB / 152 GB/s / 80 TOPS | 4 KB / 64 B | 8 workers (`0x03FF`), 128 KiB arena, `--bti-safe` |
| `snapdragon-x-elite` | `X1E-78/80/84`, `x1-elite` | 12x Qualcomm Oryon Gen 1 (4nm) | ARMv8.7-A, LSE, PAC, **BTI**, BF16/I8MM *(No SVE2/SME)* | 4.2 GHz / 42 MB / 135 GB/s / 45 TOPS | 4 KB / 64 B | 10 workers (`0x0FFF`), 64 KiB arena |
| `snapdragon-x-plus` | `X1P-42/46/64`, `x1-plus` | 8x–10x Qualcomm Oryon Gen 1 (4nm) | ARMv8.7-A, LSE, PAC, **BTI**, BF16/I8MM *(No SVE2/SME)* | 3.4 GHz / 42 MB / 135 GB/s / 45 TOPS | 4 KB / 64 B | 6 workers (`0x00FF`), 64 KiB arena |
| `snapdragon-x` | `X1-26-100`, `snapdragon-x1` | 8x Qualcomm Oryon Gen 1 (4nm) | ARMv8.7-A, LSE, PAC, **BTI**, BF16/I8MM *(No SVE2/SME)* | 3.0 GHz / 30 MB / 135 GB/s / 45 TOPS | 4 KB / 64 B | 6 workers (`0x00FF`), 64 KiB arena |
| `snapdragon-8cx-gen3` | `SC8280XP`, `SQ3`, `8cx` | 4x Cortex-X1 + 4x Cortex-A78 (5nm) | ARMv8.2-A, LSE, DotProd *(No PAC/BTI/I8MM/BF16/SVE/SME)* | 3.0 GHz / 14 MB / 68 GB/s / 29 TOPS | 4 KB / 64 B | 4 workers (`0x00F0`), 64 KiB arena |
| `nvidia-n1x-spark` | `N1X-20C`, `GB10`, `rtx-spark` | 10x Cortex-X925 + 10x A725 + Blackwell 48-SM | ARMv9.2-A, LSE, PAC, BTI, MTE, **SVE2** *(No SME)* | 4.1 GHz / 32 MB / 273 GB/s / 1000 FP4 TOPS | 4 KB / 64 B | 10 P-core workers (`0x03FF`), 256 KiB arena |
| `nvidia-n1-laptop` | `N1X-18C`, `N1-12C`, `n1` | 9x Cortex-X925 + 9x A725 + Blackwell 40-SM | ARMv9.2-A, LSE, PAC, BTI, MTE, **SVE2** *(No SME)* | 4.0 GHz / 28 MB / 256 GB/s / 800 FP4 TOPS | 4 KB / 64 B | 9 P-core workers (`0x01FF`), 256 KiB arena |
| `apple-m5-pro-max` | `M5 Pro`, `M5 Max`, `m5-max` | 6x Apple Super + 12x Perf (TSMC N3P) | ARMv9.2-A, LSE, PAC, BTI, **SME, SME2** *(No non-streaming SVE)* | 4.6 GHz / 64 MB / 460 GB/s / 45 TOPS + GPU NA | **16 KB** / 128 B | 12 workers (QoS `USER_INTERACTIVE`), 256 KiB arena |
| `apple-m5` | `M5`, `m5`, `macbook-air-m5` | 4x Apple Super + 6x E-Cores (TSMC N3P) | ARMv9.2-A, LSE, PAC, BTI, **SME, SME2** *(No non-streaming SVE)* | 4.5 GHz / 24 MB / 153 GB/s / 45 TOPS + GPU NA | **16 KB** / 128 B | 4 workers (QoS `USER_INTERACTIVE`), 128 KiB arena |
| `apple-m4` | `M4`, `M4 Pro`, `M4 Max`, `m4` | Apple M4 P+E Cores (TSMC N3E) | ARMv9.2-A, LSE, PAC, BTI, **SME, SME2**, BF16/I8MM *(No SVE)* | 4.5 GHz / 36 MB / 273 GB/s / 38 TOPS | **16 KB** / 128 B | 8 P-core workers, 128 KiB arena |
| `apple-m3` | `M3`, `M3 Pro`, `M3 Max`, `m3` | Apple M3 P+E Cores (TSMC N3B) | ARMv8.6-A, LSE, PAC, BTI, BF16/I8MM *(No SVE/SME)* | 4.05 GHz / 32 MB / 200 GB/s / 18 TOPS | **16 KB** / 128 B | 8 P-core workers, 128 KiB arena |
| `apple-m2` | `M2`, `M2 Pro`, `M2 Max`, `M2 Ultra` | Apple Avalanche + Blizzard | ARMv8.6-A, LSE, PAC, BTI, BF16/I8MM *(No SVE/SME)* | 3.5 GHz / 20 MB / 100 GB/s / 15 TOPS | **16 KB** / 128 B | 4 P-core workers, 128 KiB arena |
| `apple-m1` | `M1`, `M1 Pro`, `M1 Max`, `M1 Ultra` | Apple Firestorm + Icestorm | ARMv8.5-A, LSE, PAC (`arm64e`) *(No BTI/BF16/I8MM/SVE/SME)* | 3.2 GHz / 16 MB / 68 GB/s / 11 TOPS | **16 KB** / 128 B | 4 P-core workers, 128 KiB arena |
| `mediatek-kompanio-ultra` | `MT8196`, `kompanio-ultra-910` | 1x Cortex-X925 + 3x X4 + 4x A720 (3nm) | ARMv9.2-A, PAC, BTI, MTE, **SVE2** *(No SME)* | 3.62 GHz / 12 MB / 68 GB/s / 50 TOPS | 4 KB / 64 B | 4 Big-core workers (`0x00F0`), `--bti-safe` |
| `huawei-kirin-x90` | `Hi9600`, `kirin-x90` | 10x HiSilicon Custom Taishan (10C/20T) | ARMv8.2-A+ LSE, PAC, BF16/I8MM *(No SVE/SME)* | 2.5 GHz / 16 MB / 102 GB/s / 40 TOPS | 4 KB / 64 B | 6 P-core workers (`0x003F`), 128 KiB arena |
| `google-axion-c4a` | `Axion`, `C4A`, `gcp-axion`, `Neoverse-V2` | Arm Neoverse V2 (Google Titanium offload) | ARMv9.0-A, LSE, PAC, BTI, **SVE2**, BF16/I8MM *(No SME)* | 3.4 GHz / 32 MB / 350 GB/s | 4 KB / 64 B | 8 workers, 128 KiB arena (GCP C4A / GKE) |
| `aws-graviton4` | `Graviton4`, `graviton`, `aws-graviton4` | Arm Neoverse V2 | ARMv9.0-A, LSE, PAC, BTI, **SVE2**, BF16/I8MM *(No SME)* | 2.8 GHz / 32 MB / 307 GB/s | 4 KB (64 KB Linux) / 64 B | 8 workers, 64 KiB arena (AWS c8g/m8g/r8g) |
| `aws-graviton3` | `Graviton3`, `Graviton3E`, `Neoverse-V1` | Arm Neoverse V1 | ARMv8.4-A, LSE, PAC, **SVE (256b)**, BF16/I8MM *(No SVE2/BTI/SME)* | 2.6 GHz / 32 MB / 300 GB/s | 4 KB (64 KB Linux) / 64 B | 8 workers, 64 KiB arena (AWS c7g/m7g/r7g) |
| `azure-cobalt-100` | `Cobalt-100`, `Neoverse-N2` | Arm Neoverse N2 | ARMv9.0-A, LSE, PAC, BTI, **SVE2**, BF16/I8MM *(No SME)* | 3.4 GHz / 32 MB / 280 GB/s | 4 KB / 64 B | 8 workers, 64 KiB arena (Azure Dpsv6 / GHA ARM64) |
| `ampereone` | `AmpereOne`, `A192-32X` | AmpereOne Custom | ARMv8.6-A, LSE, PAC, BTI, BF16/I8MM *(No SVE/SVE2/SME)* | 3.0 GHz / 32 MB / 320 GB/s | 4 KB / 64 B | 8 workers, 64 KiB arena (OCI A2 / bare-metal) |
| `ampere-altra-n1` | `Altra`, `Graviton2`, `Neoverse-N1`, `t2a` | Arm Neoverse N1 | ARMv8.2-A, LSE, DotProd *(No PAC/BTI/BF16/I8MM/SVE/SME)* | 3.0 GHz / 16 MB / 204 GB/s | 4 KB / 64 B | 8 workers, 64 KiB arena (lowest-common cloud baseline) |
| `android-arm64-v8a` | `arm64-v8a`, `Android-15-16K` | Generic Android ARMv8.0-A Mobile Fleet | ARMv8.0-A universal ABI *(guard LSE/DotProd/I8MM/SVE2/SME)* | 3.0 GHz / 8 MB / 64 GB/s | **16 KB** / 64 B | 4 workers (`0x00F0`), 64 KiB arena (Google Play 16KB) |

> **Alias Note:** `Neoverse-V2` resolves to `google-axion-c4a` (first Neoverse V2 profile in `ALL_PROFILES`); use `Graviton4` or `aws-graviton4` to select AWS Graviton4 explicitly.

### Cross-Silicon ISA Compatibility Nuances (`perf-advise` / `check` `SO-PERF-006` & `audit` 9-Target Matrix)

> **Scope Note:** `audit` emits a built-in **9-target ARM64 laptop/OS compatibility matrix** (Snapdragon 8cx Gen 3, Snapdragon X1, Snapdragon X2, NVIDIA N1/N1X, Apple M1–M3 macOS, Apple M4/M5 macOS, Linux ARM64 4 KB, Linux ARM64 SVE2 Kompanio/N1X, and Asahi Linux 16 KB) and does not check cloud profiles (such as Graviton3) or SVE1-vs-SVE2 splits. Use `perf-advise --profile <id>` or `check --profile <id>` (`SO-PERF-006`) to evaluate any of the **25 profiles** in `profiles`.

- **Snapdragon X2 Elite Extreme / X2 Elite / X2 Plus**: Supports **BOTH SVE2 and SME/SME2** alongside ARMv9.2-A PAC/BTI/MTE.
- **NVIDIA N1 / N1X & MediaTek Kompanio Ultra 910 (MT8196)**: Supports **SVE2 + PAC + BTI + MTE**, but **NOT SME/SME2** — unguarded SME binaries trap with `SIGILL` / `STATUS_ILLEGAL_INSTRUCTION`.
- **Apple Silicon M4 / M5 (Base / Pro / Max)**: Supports **SME/SME2 + PAC + BTI**, but **NOT non-streaming SVE/SVE2** — unguarded SVE binaries trap on macOS & Asahi Linux. **Apple M3 / M2** lack both SVE and SME; **Apple M1** lacks BTI, BF16/I8MM, SVE, and SME.
- **Snapdragon X1 (Elite/Plus/X)**: Supports **LSE + PAC + BTI + DotProd + I8MM + BF16**, but **NEITHER SVE nor SME**. **Huawei Kirin X90**: Supports **LSE + PAC + BF16 + I8MM**, no BTI/SVE/SME.
- **AWS Graviton3 (Neoverse V1)**: Supports **SVE1 (256-bit) + PAC + BF16/I8MM**, but **NO SVE2, BTI, or SME** *(note: `SO-PERF-006` currently classifies SVE1 and SVE2 instructions together, so SVE2-only instructions on SVE1-capable `aws-graviton3` are not yet distinguished from SVE1, and `audit` does not check Graviton3 or SVE1-vs-SVE2)*. **AmpereOne**: ARMv8.6-A + PAC + BTI + BF16/I8MM, **NO SVE/SVE2/SME**.
- **Snapdragon 8cx Gen 3 / Ampere Altra (Neoverse N1)**: ARMv8.2-A baseline (**LSE + DotProd only**; no PAC/BTI/I8MM/BF16/SVE/SME). **Android `arm64-v8a`**: Universal ARMv8.0-A + **16 KB** page alignment mandate.

### Live OS Hardware Probing (`snap-oracle hwinfo`) & Core Pinning (`--laptop`)
- **Windows on ARM64**: Queries `IsProcessorFeaturePresent` across Windows 11 SDK feature IDs (`PF_ARM_V8*`, `PF_ARM_SVE`, `PF_ARM_SVE2`, `PF_ARM_LSE2`, `PF_ARM_V82_I8MM`, `PF_ARM_V82_FP16`, `PF_ARM_V86_BF16`, `PF_ARM_SME`, `PF_ARM_SME2`) + `HKLM\...\CentralProcessor\0\ProcessorNameString` and pins workers with `SetProcessAffinityMask`.
- **Apple Silicon macOS**: Queries live `sysctlbyname` (`machdep.cpu.brand_string` and `hw.optional.arm.FEAT_LSE/LSE2/DotProd/PAuth/BTI/I8MM/BF16/FP16/SME/SME2`) and schedules workers onto Performance/Super cores via `pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE)`.
- **Linux ARM64**: Queries live `getauxval(AT_HWCAP/AT_HWCAP2)` (including `HWCAP2_SME2 = 1 << 37`, `MTE`, `BTI`, `SVE2`, `SME`, `I8MM`, `BF16`) + `/sys/firmware/devicetree/base/model` / DMI + `/etc/os-release` + SELinux/AppArmor/FIPS and pins workers with `sched_setaffinity`.

---

## 3. High-Value Real-World Use Cases

1. **AI Model Loader Security (`gguf_header_parse` & ONNX/Safetensors Parsers)**:
   - On 128 GB ARM64 AI laptops (NVIDIA N1X / Apple Max / Snapdragon X2), local AI models are untrusted binary files downloaded from the web. `snap-oracle` auto-extracts magic bytes (`"GGUF"`, tensor tags) directly from `MOVZ`/`MOVK` instructions and `.rdata` to fuzz parser bounds before loading weights.
2. **Pre-Flight ISA Compatibility & Hardening Audits (`snap-oracle audit`)**:
   - Before deploying an ARM64 binary fleet-wide across heterogeneous laptops:
     - Detects accidental **SVE/SME instructions** that will crash with `STATUS_ILLEGAL_INSTRUCTION` (`0xC000001D`) on Snapdragon X1 (`ARMv8.7-A`).
     - Detects **4 KB segment alignment** in Linux ELF64 binaries that fail to `mmap` on Apple Silicon **Asahi Linux (`16 KB` pages)**.
     - Verifies **PAC (`paciasp`/`retaa`)** and **BTI (`bti c`)** coverage and counts **LL/SC (`LDXR`/`STXR`)** exclusive-monitor loops vs modern **LSE (`LDADDAL`/`SWP`)** atomics.
3. **Zero-Source Stateful DLL Fuzzing (`ModuleDataSnapshot`)**:
   - Real DLLs keep global counters, caches, and parser state in `.data`/`.bss`. Without snapshot restoration, crashes become non-deterministic. `snap-oracle` restores modified `.data`/`.bss` pages after every run and every minimizer step (`stateful_counter` verifies this in CI).
4. **Cross-Architecture Differential Verification (`diff` & `worker` v2)**:
   - Compares any two CLI executables, shared libraries, multi-arch Docker containers (`--a-docker`/`--b-docker` with `--a-platform`/`--b-platform`), or remote SSH workers (`--b-ssh`) using framed `diff_protocol` v2 (BLAKE3 output hash, exit code, crash/NTSTATUS/signal parity, optional `--ulp-tolerance`, `--timeout-ms`, and bounded `ddmin` `--minimize` reproducer generation) to catch `FCVTZS` float saturation, signed-`char`, and SIMD rounding divergences.

---

## 4. Command Reference Overview (`v0.9.0-rc1`)

| CLI Subcommand | Scope |
|---|---|
| `check` / `archive-scan` | Unified ARM64 migration & compliance gate across directories, binaries, `.apk`/`.aab`, `.jar`/`.war`/`.aar`, `.whl`, `.asar`, `.zip`, streaming `.tar`/`.tar.gz`/`.tar.zst`/`.tar.xz`, OCI `.tar` images (with layer whiteouts), macOS `.app`/`.pkg`/`.dmg` (`--rosetta-free`), and Windows `.msix`/`.msi` |
| `audit` / `inspect` / `sym` | PE32+/ELF64/Mach-O headers, AArch64 ISA telemetry (PAC/BTI/LSE/RCPC/NEON/SVE/Streaming-SVE/SME/DotProd/I8MM/BF16), 9-target ARM64 laptop/OS compatibility matrix (`perf-advise --profile` / `check --profile` evaluate any of the 25 profiles in `profiles`), Rust v0 demangling, and DWARF v2–v5 `file:line` resolution |
| `hwinfo` / `profiles` / `distros` / `rules` | Live host hardware/ISA/page-size probe, 25 hardware profiles, 13 Linux/mobile `--distro` presets, and full rule catalog + remediation lookup |
| `deps` / `pagesize` / `harden` | Dependency & `SHT_GNU_verneed` glibc ABI checks, 4K/16K/64K page alignment & APK ZIP alignment, and binary hardening checks (PIE/RELRO/NX/CFG/PAC/BTI/Codesign/MTE) |
| `perf-advise` / `portscan` | Scalar FP, LL/SC vs LSE, dispatch-aware target-ISA checks; C/C++/Rust/Zig, `Dockerfile`, CMake/MSBuild/Cargo/Makefile, and `requirements.txt`/`package.json` porting scan |
| `sbom` | Spec-valid CycloneDX 1.6 & SPDX 2.3 binary provenance export (pipe into Grype, Trivy, or `osv-scanner` for production CVE feeds; experimental local `--vuln-db` / `--vex-policy`) |
| `diff` / `worker` | Cross-architecture differential parity gate (local CLI/lib, multi-arch Docker `--a-docker`/`--b-docker`, remote SSH `--b-ssh`, bounded `ddmin` minimization) |
| `report` / `baseline` / `crashdb` / `ci` / `license` | SARIF 2.1.0, JUnit XML, GitHub Actions (`gha`), JSON/text conversion, baseline diffing, crash database, CI pipeline templates, and offline Ed25519 v2 license verification |
| `fuzz` / `replay` / `triage` / `cmin` / `cov` / `gen` / `bench` | Local binary-only dynamic fuzzing, crash replay/minimization, ARM64 crash triage (PAC/BTI/MTE), corpus distillation, coverage export (HTML/JSON/LCOV/DrCov), harness/repro generator, and benchmarks |
