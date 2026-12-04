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

## 2. Supported ARM64 Laptop, Workstation & Cloud Matrix (18 Profiles)

| Profile ID (`--laptop` / `--profile`) | SKUs / Aliases | SoC / Microarchitecture | ISA & Security Extensions | Boost / Cache / BW / AI | Page / Cache Line | Recommended Tuning |
|---|---|---|---|---|---|---|
| `snapdragon-x2-elite-extreme` | `X2E-96-100`, `x2-extreme` | 12x Oryon Gen 3 Prime + 6x Perf (3nm) | **ARMv9.2-A, LSE, PAC, BTI, MTE, SVE2, SME, SME2**, BF16/I8MM | 5.0 GHz / 53 MB / 228 GB/s / 80 TOPS | 4 KB / 64 B | 12 workers (`0x0FFF`), 256 KiB arena, `--bti-safe` |
| `snapdragon-x2-elite` | `X2E-88-100`, `x2-elite`, `x2` | 12x Oryon Gen 3 Prime + 6x Perf (3nm) | **ARMv9.2-A, LSE, PAC, BTI, MTE, SVE2, SME, SME2**, BF16/I8MM | 4.7 GHz / 53 MB / 152 GB/s / 80 TOPS | 4 KB / 64 B | 12 workers (`0x0FFF`), 128 KiB arena, `--bti-safe` |
| `snapdragon-x2-elite-12c` | `X2E-80-100`, `x2-12c` | 6x Oryon Gen 3 Prime + 6x Perf (3nm) | **ARMv9.2-A, LSE, PAC, BTI, MTE, SVE2, SME, SME2**, BF16/I8MM | 4.7 GHz / 34 MB / 152 GB/s / 80 TOPS | 4 KB / 64 B | 6 workers (`0x003F`), 128 KiB arena, `--bti-safe` |
| `snapdragon-x2-plus` | `X2P-64-100`, `X2P-42-100`, `x2-plus` | 6x–10x Oryon Gen 3 Prime (3nm) | **ARMv9.2-A, LSE, PAC, BTI, MTE, SVE2, SME, SME2**, BF16/I8MM | 4.0 GHz / 34 MB / 152 GB/s / 80 TOPS | 4 KB / 64 B | 8 workers (`0x03FF`), 128 KiB arena, `--bti-safe` |
| `snapdragon-x-elite` | `X1E-78/80/84`, `x1-elite` | 12x Qualcomm Oryon Gen 1 (4nm) | ARMv8.7-A, LSE, PAC, BF16/I8MM *(No SVE2/SME)* | 4.2 GHz / 42 MB / 135 GB/s / 45 TOPS | 4 KB / 64 B | 10 workers (`0x0FFF`), 64 KiB arena |
| `snapdragon-x-plus` | `X1P-42/46/64`, `x1-plus` | 8x–10x Qualcomm Oryon Gen 1 (4nm) | ARMv8.7-A, LSE, PAC, BF16/I8MM *(No SVE2/SME)* | 3.4 GHz / 42 MB / 135 GB/s / 45 TOPS | 4 KB / 64 B | 6 workers (`0x00FF`), 64 KiB arena |
| `snapdragon-x` | `X1-26-100`, `snapdragon-x1` | 8x Qualcomm Oryon Gen 1 (4nm) | ARMv8.7-A, LSE, PAC, BF16/I8MM *(No SVE2/SME)* | 3.0 GHz / 30 MB / 135 GB/s / 45 TOPS | 4 KB / 64 B | 6 workers (`0x00FF`), 64 KiB arena |
| `snapdragon-8cx-gen3` | `SC8280XP`, `SQ3`, `8cx` | 4x Cortex-X1 + 4x Cortex-A78 (5nm) | ARMv8.2-A, LSE, DotProd *(No PAC/BTI/I8MM/BF16/SVE/SME)* | 3.0 GHz / 14 MB / 68 GB/s / 29 TOPS | 4 KB / 64 B | 4 workers (`0x00F0`), 64 KiB arena |
| `nvidia-n1x-spark` | `N1X-20C`, `GB10`, `rtx-spark` | 10x Cortex-X925 + 10x A725 + Blackwell 48-SM | ARMv9.2-A, LSE, PAC, BTI, MTE, **SVE2** *(No SME)* | 4.1 GHz / 32 MB / 273 GB/s / 1000 FP4 TOPS | 4 KB / 64 B | 10 P-core workers (`0x03FF`), 256 KiB arena |
| `nvidia-n1-laptop` | `N1X-18C`, `N1-12C`, `n1` | 9x Cortex-X925 + 9x A725 + Blackwell 40-SM | ARMv9.2-A, LSE, PAC, BTI, MTE, **SVE2** *(No SME)* | 4.0 GHz / 28 MB / 256 GB/s / 800 FP4 TOPS | 4 KB / 64 B | 9 P-core workers (`0x01FF`), 256 KiB arena |
| `apple-m5-pro-max` | `M5 Pro`, `M5 Max`, `m5-max` | 6x Apple Super + 12x Perf (TSMC N3P) | ARMv9.2-A, LSE, PAC, BTI, **SME, SME2** *(No non-streaming SVE)* | 4.6 GHz / 64 MB / 460 GB/s / 45 TOPS + GPU NA | **16 KB** / 128 B | 12 workers (QoS `USER_INTERACTIVE`), 256 KiB arena |
| `apple-m5` | `M5`, `m5`, `macbook-air-m5` | 4x Apple Super + 6x E-Cores (TSMC N3P) | ARMv9.2-A, LSE, PAC, BTI, **SME, SME2** *(No non-streaming SVE)* | 4.5 GHz / 24 MB / 153 GB/s / 45 TOPS + GPU NA | **16 KB** / 128 B | 4 workers (QoS `USER_INTERACTIVE`), 128 KiB arena |
| `apple-m3-m4` | `M3/M4`, `m4-max`, `m4-pro` | Apple M3/M4 P+E Cores | ARMv8.6-A (M3) / ARMv9.2-A + **SME/SME2** (M4) *(No SVE)* | 4.5 GHz / 36 MB / 273 GB/s / 38 TOPS | **16 KB** / 128 B | 8 P-core workers, 128 KiB arena |
| `apple-m1-m2` | `M1/M2`, `m1-max`, `m2-pro` | Firestorm/Avalanche + Icestorm/Blizzard | ARMv8.5-A, LSE, PAC (`arm64e`) *(No BTI/SVE/SME)* | 3.5 GHz / 20 MB / 100 GB/s / 15 TOPS | **16 KB** / 128 B | 4 P-core workers, 128 KiB arena |
| `mediatek-kompanio-ultra` | `MT8196`, `kompanio-ultra-910` | 1x Cortex-X925 + 3x X4 + 4x A720 (3nm) | ARMv9.2-A, PAC, BTI, MTE, **SVE2** *(No SME)* | 3.62 GHz / 12 MB / 68 GB/s / 50 TOPS | 4 KB / 64 B | 4 Big-core workers (`0x00F0`), `--bti-safe` |
| `huawei-kirin-x90` | `Hi9600`, `kirin-x90` | 10x HiSilicon Custom Taishan (10C/20T) | ARMv8.2-A+ LSE, PAC, BF16/I8MM *(No SVE/SME)* | 2.5 GHz / 16 MB / 102 GB/s / 40 TOPS | 4 KB / 64 B | 6 P-core workers (`0x003F`), 128 KiB arena |
| `google-axion-c4a` | `Axion`, `C4A`, `gcp-axion` | Arm Neoverse V2 (Google Titanium offload) | ARMv9.0-A, LSE, PAC, BTI, **SVE2**, BF16/I8MM *(No SME)* | 3.4 GHz / 32 MB / 350 GB/s | 4 KB / 64 B | 8 workers, 128 KiB arena (GCP C4A / GKE) |
| `ampere-neoverse-cloud` | `Graviton4`, `Cobalt-100`, `AmpereOne` | Arm Neoverse N1 / N2 / V2 | ARMv8.2–9.0-A, LSE, PAC, BTI, SVE2 *(No SME)* | 3.4 GHz / 32 MB / 307 GB/s | 4 KB (64 KB Linux) / 64 B | 8 workers, 64 KiB arena (CI / cloud fleet) |

### Cross-Silicon ISA Compatibility Nuances Checked Automatically (`audit` & `SO-PERF-006`)
- **Snapdragon X2 Elite Extreme / X2 Elite / X2 Plus**: Supports **BOTH SVE2 and SME/SME2** alongside ARMv9.2-A PAC/BTI/MTE.
- **NVIDIA N1 / N1X & MediaTek Kompanio Ultra 910 (MT8196)**: Supports **SVE2 + PAC + BTI + MTE**, but **NOT SME/SME2** — unguarded SME binaries trap with `SIGILL` / `STATUS_ILLEGAL_INSTRUCTION`.
- **Apple Silicon M4 / M5 (Base / Pro / Max)**: Supports **SME/SME2 + PAC + BTI**, but **NOT non-streaming SVE/SVE2** — unguarded SVE binaries trap on macOS & Asahi Linux.
- **Snapdragon X1 (Elite/Plus/X) & Huawei Kirin X90**: Supports **LSE + PAC + DotProd + I8MM + BF16**, but **NEITHER SVE nor SME**.
- **Snapdragon 8cx Gen 3 / SQ3 (Legacy WoA)**: ARMv8.2-A baseline (**LSE + DotProd only**; no I8MM/BF16/SVE/SME).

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
4. **Cross-Device & Cross-Build Differential Verification (`diff` + `worker`)**:
   - Run two ARM64 optimization builds (`-O2` vs `-O3 -mcpu=oryon-1`), ARM64 vs ARM64EC, or x64 vs ARM64 side-by-side over `diff_protocol` frames to expose ABI, float saturation (`FCVTZS`), or signed-char divergences.

---

## 4. Future Engineering Roadmap

1. **TCP / SSH Remote `diff` Bridge**: Extend `worker` stdio framing with a lightweight TCP listener so an x64 developer workstation can drive live `snap-oracle diff` directly against a Snapdragon X Elite or NVIDIA N1X laptop on the local LAN.
2. **ARM64 Hardware Performance Counters**: Expose PMU cycle and cache-miss counters alongside existing ARMv9 Memory Tagging Extension (`MTE`) synchronous tag-check fault reporting (`SIGSEGV` `SEGV_MTESERR` / `SO-CRASH-008`) on Snapdragon X2, NVIDIA N1X, and MediaTek ARMv9 Linux kernels.
3. **Hyper-V / KVM L2 Micro-VM Fallback**: Wrap targets that spawn child threads or kernel handles inside a lightweight Hyper-V / KVM snapshot loop while keeping L1 in-process speed (`150k–700k exec/s`) for pure parser targets.
4. **ARM64EC Hot Guest-Exit Profiler**: Extend existing `CHPEMetadataPointer`, `#`-decorated thunk, and `.a64xrm` detection in `src/imports.zig` / `pe.zig` with runtime exit-thunk hotspot tracing.

## ARM64 Compliance, Porting & Analysis Modules (v0.3.0 → v0.4.0-arm64)

| Module | CLI Subcommand | Purpose |
|---|---|---|
| `src/archive_scan.zig` | `archive-scan`, `check`, `pagesize`, `deps`, `sbom` | Zero-dependency ZIP/TAR/GZIP/ASAR/OCI deep binary scanner for containers, `.apk`/`.aab`, `.jar`/`.war`/`.aar`, `.whl`, `.asar` (`SO-ARC-001`/`002`) |
| `src/finding.zig` + `src/report.zig` | `report`, `--format sarif\|json\|junit\|gha` | GitHub Code Scanning SARIF 2.1.0, Jenkins JUnit, deterministic FNV-1a finding fingerprints |
| `src/imports.zig` | `deps` | PE/ARM64EC/ELF/Mach-O dependency closure, `$ORIGIN`/`DT_RUNPATH`/`--sysroot`, & mixed-arch/glibc/musl checks (`SO-DEP-001`..`005`) |
| `src/pagesize.zig` | `pagesize` | 4K/16K/64K kernel readiness (`p_align`, ELF mmap congruence, W^X boundary overlap, `0x1000` constants) |
| `src/hardening.zig` | `harden` | PE CFG/ASLR/NX + PAC/BTI prologue ratio; ELF PIE/RELRO/NX/`TEXTREL`/MTE; Mach-O `CS_RUNTIME`/PIE |
| `src/sbom.zig` | `sbom` | CycloneDX 1.5, SPDX 2.3 & CycloneDX VEX JSON; offline OSV/NVD CVE/VEX (`--vuln-db`, `--vex-out`, `--vex-policy`), FDO `.note.package` PURLs, PE `VS_VERSION_INFO`, Go `runtime/debug`, Rust `.dep-v0`, Mach-O `LC_BUILD_VERSION`, RSDS/Rich/GNU build-id/`LC_UUID`, & archive aggregation |
| `src/perfadvisor.zig` | `perf-advise` | Scalar FP back-edge loops, LL/SC vs LSE contention, DotProd/I8MM/BF16 gaps, x64 VEX/EVEX translation |
| `src/portscan.zig` | `portscan` | Comment/literal- & `#if`/`#elif`-aware C/C++/Rust/Zig source, `Dockerfile` (`SO-PORT-010`), build-system (`SO-PORT-009`), package manifest (`SO-PORT-011`), & binary porting scanner |
| `src/crash_triage.zig` | `triage` | Defensive CWE root-cause classification (`pac_auth_fail`, `wild_write`, `null_deref`, input taint check) |
| `src/harnessgen.zig` | `gen harness\|repro` | Ready-to-compile C, Zig, Rust (`cargo-fuzz`), and Python reproducers & harnesses |
| `src/cmin.zig` | `cmin` | Exact basic-block weighted set-cover seed distillation + delta-debugging `--tmin` |
| `src/covreport.zig` | `cov` | Binary DrCov v2 (IDA/Ghidra/Binary Ninja Lighthouse), LCOV, JSON diff, self-contained HTML grid |
| `src/symbols.zig` | `sym` | Unified PE `.pdata`/COFF/exports, ELF symtab, Mach-O symbols, Itanium/MSVC demangler, DWARF `.debug_line` |
| `src/bench.zig` | `bench` | Hardware fleet microbenchmarks (`decode`, `cfg`, `mutate`, `snapshot`, `exec`) with median/p95/MAD regression gate |
| `src/crashdb.zig` | `crashdb`, `baseline` | CRC32-verified persistent JSONL database & legacy finding suppression (`--baseline`) |
| `src/ci_gate.zig` | `ci init\|gate` | Native ARM64 CI workflow templates & expiring ISO-date waiver policy enforcement |
| `src/license.zig` | `license` | Offline Ed25519 license verification + authorized-use & non-liability summary |
