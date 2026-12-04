# x86-64 → ARM64 Ecosystem Demand Report & Integrated Snap-Oracle Development Strategy (2026–2028)

> **Purpose:** Map the highest-demand technologies, regulatory deadlines, and technical bottlenecks driving enterprise **x86-64 → ARM64 migration** across cloud, desktop, mobile, and local AI in 2026–2028 — and integrate all Snap-Oracle engineering tracks (**Tracks #1–#10**) plus net-new migration accelerators into a prioritized, demand-led roadmap.

---

## 1. Executive Summary: Six Forcing Functions Making x86-64 → ARM64 Urgent Now

The shift from x86-64 to ARM64 has crossed from optional optimization into a **deadline-driven engineering mandate** across every major platform simultaneously:

| Forcing Function | Timeline / Hard Cliff | Primary Market Pressure | Why Existing Tools Fail |
|---|---|---|---|
| **1. Hyperscaler FinOps & Custom Silicon** | Active Now (2025–2026 mainstream) | AWS Graviton4, Google Cloud Axion (`C4A`), Azure Cobalt 100, and AmpereOne price **11–27% lower** with **20–65% better price-performance** and ESG/watt gains | Source scanners (`Porting Advisor`, `Arm Migrate Ease`) miss compiled blobs inside `.jar` (JNI), `.whl` (Python), `.node`, and OCI containers |
| **2. Android 15/16+ Mandatory 16 KB Page Size** | Final Play Cliff: **Feb 1, 2027** | Every native `.so` inside Android apps/SDKs (NDK, Flutter, React Native, Unity) must be 16 KB ELF aligned (`p_align >= 0x4000`) or Play rejects updates | Third-party SDKs/AARs ship opaque prebuilt `.so` files that fail silently until Play/device rejection |
| **3. EU Cyber Resilience Act (CRA) Binary Compliance** | Live Reporting: **Sept 11, 2026**<br>Full CE + SBOM: **Dec 11, 2027** | Mandatory 24h exploit reporting, machine-readable **SBOM + VEX**, and binary-verified hardening (PAC/BTI/NX/ASLR/RELRO) on ARM64 products | Source SBOMs miss statically linked C/C++ libs and third-party vendor blobs; raw scanners drown teams without VEX |
| **4. Apple Rosetta 2 Sunset** | Final General OS: **macOS 27**<br>Removed: **macOS 28 (Fall 2027)** | General x86-64 app & Docker container translation ends on macOS 28; forces complete purge of Intel utilities, plugins (VST/AU), drivers, and x86 dev containers | Teams lack automated binary/container audits proving zero residual x86-64 binaries or Universal2 gaps |
| **5. Windows on ARM64 Enterprise Rollout** | Active Now (2025–2026 fleets) | Snapdragon X2 Elite Extreme / X2 Plus & NVIDIA N1/N1X enter enterprise fleets; Prism emulates AVX/AVX2 with a steep perf tax, and **kernel drivers (VPN/EDR) cannot be emulated** | ARM64EC/ARM64X boundary failures, `.NET` `AnyCPU` P/Invoke crashes, and **SVE2 vs. SME2** silicon fragmentation across X1 / X2 / N1X |
| **6. AI Inference Shift (AVX-512/AMX → SME2/SVE2)** | Active Now (2025–2027) | LLM/CV inference migrating off x86 AVX-512/AMX onto **Arm KleidiAI**, **SME2** (Apple M4/M5, Snapdragon X2), **SVE2** (NVIDIA N1X, Graviton4), **MTE**, and **Arm CCA** | Unguarded SME/SVE2 emits `SIGILL` across mixed fleets; C/C++ model loaders (`llama.cpp`, ONNX) expose high-risk memory bugs & numerical drift |

**Strategic Takeaway for Snap-Oracle:** Source-only migration scanners already exist, and generic container scanners already exist — **almost nobody owns the binary-native x86-64 → ARM64 verification, compatibility, security, and differential testing layer**. Snap-Oracle already has the core binary foundation shipped in `v0.4.0-arm64` (PE32+/ARM64EC/ELF64/Mach-O parsers, AArch64 CFG, 4K/16K/64K page auditing, 18 laptop/cloud profiles, 12 Linux/mobile distro presets, archive/OCI scanning, SBOM + offline CVE/VEX, hardening, and snapshot fuzzing). Focusing our next roadmap strictly around **closing the remaining x86-64 → ARM64 migration blind spots** turns Snap-Oracle into an indispensable migration gate.

---

## 2. Seven High-Demand Technologies in the x86-64 → ARM64 Migration Wave

### Pillar 1 — Deep Container, Archive & Transitive Native-Binary Validation *(Highest Immediate Demand)*
- **What Teams Struggle With Today:**
  - `docker buildx --platform linux/amd64,linux/arm64` produces "false-positive green builds": Dockerfiles with hardcoded `curl`/`wget` URLs or `uname -m` conditionals silently bundle `x86_64` binaries inside `linux/arm64` images, failing only at production boot (`exec format error`) or silently crawling under QEMU user-mode emulation.
  - **Opaque Package Blind Spots:** Enterprise Java apps bundle `x86_64`-only JNI `.so` libraries inside `.jar`/`.war`/`.aar` archives (`UnsatisfiedLinkError` at runtime); Python stacks break when a transitive dependency lacks a `manylinux_aarch64`/`musllinux_aarch64` `.whl`; Electron & Node.js apps ship unported `.node` native addons inside `.asar` archives; Android apps ship unaligned 4 KB `.so` blobs inside `.apk`/`.aab` SDKs before the **Feb 1, 2027** Play cliff.
- **Snap-Oracle Status (`v0.4.0-arm64`):** Already ships the zero-dependency **Archive & OCI Layer Binary Scanner** (`src/archive_scan.zig`, wired into `archive-scan`, `check`, `pagesize`, `deps`, and `sbom`), unpacking OCI `.tar`/layers, `.apk`/`.aab`, `.jar`/`.war`/`.aar`, `.whl`, `.zip`, and `.asar` in memory and running `arch`, `pagesize`, `SO-DEP-005` glibc/musl, `harden`, `SO-PERF-006`, and `sbom` checks.
- **Next-Step Depth:** Multi-layer image diffing, RPM/DEB package payload extraction inside OCI layers, and per-layer provenance attribution.

### Pillar 2 — Windows on ARM64 Modernization (`Prism`, `ARM64EC`, `ARM64X`, `.NET` & Kernel Drivers)
- **What Teams Struggle With Today:**
  - **The Kernel-Mode Wall:** Prism only emulates user mode — legacy VPNs, EDR agents, print/hardware drivers, and anti-cheat `.sys` drivers MUST be native ARM64 (`0xAA64`).
  - **Prism AVX/AVX2 Performance Tax:** Windows 11 Prism emulates AVX/AVX2/FMA/BMI/F16C so legacy apps launch, but compute-heavy media/analytics/CAD workloads drop sharply in throughput compared to native ARM64.
  - **ARM64EC / ARM64X & `.NET` P/Invoke Hazards:** Mixing native ARM64 and x64 plugins in-process breaks unless compiled cleanly as ARM64EC/ARM64X without hot x64↔ARM64 exit-thunk loops; `.NET` `AnyCPU` binaries crash at runtime when `P/Invoke` loads an x64-only native DLL.
  - **Multi-Generation Silicon Fragmentation:** Enterprise Windows fleets now span **Snapdragon 8cx Gen 3** (ARMv8.2-A), **Snapdragon X1** (ARMv8.7-A, no SVE/SME), **NVIDIA N1/N1X** (ARMv9.2 + SVE2, **no SME**), and **Snapdragon X2 Elite Extreme / X2 Plus** (ARMv9.2 + **SVE2 + SME2**).
- **Snap-Oracle Status:** Already has 18 profiles, PE32+/ARM64EC/ARM64X header parsing, `SO-PERF-004`/`005` x64 VEX/EVEX detection, and `SO-PERF-006` SVE/SME mismatch gating.
- **High-Demand Next Tech:** Deep **CHPE / ARM64EC exit-thunk hotspot analysis**, PE Load Config (`XFG`, `GuardEHCont`), Windows API-Set (`api-ms-win-*`) resolution, `.sys` kernel-driver native-arch verification, and `.NET` IL/P/Invoke native-DLL architecture auditing.

### Pillar 3 — Apple Silicon Post-Rosetta 2 Readiness (`macOS 27 → 28` Sunset)
- **What Teams Struggle With Today:**
  - **Hard Sunset Window:** `macOS 27` is the final release supporting general-purpose Rosetta 2; **`macOS 28` (Fall 2027)** removes general Intel app translation (keeping only a minimal gaming subset) and breaks legacy x86-64 Docker container workflows.
  - **Long-Tail Binary Traps:** Audio plugins (VST/AU), enterprise CLI helpers, third-party `.dylib` bundles, and incomplete Universal2 Mach-O fat binaries (missing `arm64`/`arm64e` slice or wrong `@rpath`/`@loader_path` resolution) fail silently or block upgrades.
  - **M1–M3 vs. M4/M5 ISA Split:** M4 and M5 (Base/Pro/Max) add **SME/SME2** + GPU Neural Accelerators while still omitting non-streaming SVE/SVE2.
- **Snap-Oracle Status:** Already unwraps Universal Fat Mach-O, checks `arm64`/`arm64e`, audits 16 KB pages, probes live M1–M5 `sysctlbyname` features, and splits M1–M3 vs. M4/M5 compatibility in `audit`.
- **High-Demand Next Tech:** **Rosetta-Free Readiness Gate** (flagging any x86-64-only Mach-O or missing arm64 Fat slice across app bundles/installers), full `@rpath`/`@loader_path` closure, `LC_CODE_SIGNATURE` SuperBlob/entitlements/notarization checks, and macOS `dSYM` line resolution.

### Pillar 4 — Enterprise Cloud & Multi-Distro Linux Porting (64 KB Pages, glibc Floors, Build Systems)
- **What Teams Struggle With Today:**
  - **Build-System & Preprocessor Debt:** Legacy CMake, MSBuild (`.vcxproj`), Make, Bazel, and Cargo files hardcode `-mavx2`, `-msse4.2`, `-march=native`, or x86-only linker flags; naive source scanners flood developers with false positives on code already guarded by `#if defined(__x86_64__) ... #elif defined(__aarch64__)`.
  - **Distro ABI & Page-Size Divergence:** RHEL 8/9 and Oracle Linux UEK run **64 KB pages** and strict `glibc` floors (`2.28` / `2.34`); Fedora Asahi runs **16 KB pages**; Alpine/Wolfi containers run **musl**; AWS Graviton4, Google Axion (`C4A`), and Azure Cobalt 100 require LSE atomics + ARMv9 tuning for peak FinOps ROI.
- **Snap-Oracle Status (`v0.4.0-arm64`):** Already has 12 `--distro` presets (`rhel9-64k`, `gcp-axion`, `al2023-graviton`, `azurelinux-cobalt`, `alpine-musl`, etc.), `google-axion-c4a` profile, `SO-DEP-005` `SHT_GNU_verneed` glibc checking, 4K/16K/64K `pagesize`, preprocessor-aware `#if/#elif` tracking in `portscan`, build-system/Dockerfile scanners (`CMakeLists.txt`, `.vcxproj`, `Dockerfile`, `Makefile`, `Cargo.toml`, `requirements.txt`, `package.json`), and 9-distro CI verification.
- **High-Demand Next Tech:** Auto-generated unified fix-it diffs, Bazel/`meson.build` rules, and bare-metal 16 KB / 64 KB kernel verification runners.

### Pillar 5 — AI / Edge Inference Migration (`AVX-512/AMX` → `KleidiAI`, `SME2`, `SVE2`, `MTE`, `Arm CCA`)
- **What Teams Struggle With Today:**
  - **Matrix/Vector ISA Porting:** Teams moving PyTorch, ExecuTorch, ONNX Runtime, and `llama.cpp` workloads from Intel AVX-512/AMX onto ARM64 must verify that hot GEMM/attention kernels actually dispatch to **Arm KleidiAI**, **SME2** (Snapdragon X2, Apple M4/M5), **SVE2** (NVIDIA N1X, Graviton4, Kompanio 910), or **DotProd/I8MM/BF16** (Snapdragon X1) — AND that SME2/SVE2 kernels are properly guarded behind runtime CPU dispatch so they don't crash older laptops.
  - **AI Runtime Memory Safety & Confidential Compute:** C/C++ model loaders parsing untrusted GGUF/ONNX/Safetensors weights on 64–128 GB UMA laptops and cloud nodes are prime exploit surfaces; **ARMv9 MTE** catches heap UAF/OOB in hardware, while **Arm CCA (Realms)** protects model weights in multi-tenant cloud inference.
- **Snap-Oracle Status:** Already decodes NEON/SVE/SME/DotProd/I8MM/BF16, enforces `SO-PERF-003` & `SO-PERF-006`, triages MTE `SEGV_MTESERR` (`SO-CRASH-008`), and fuzzes binary parsers (including GGUF headers).
- **High-Demand Next Tech:** KleidiAI/ONNX/ggml runtime microkernel detection in `perf-advise` & `sbom`, **L1.5 heap sandbox** for fuzzing real multi-MB `llama.cpp`/ONNX/SQLite loaders without heap leaks, and **Arm CCA / MTE** readiness checks.

### Pillar 6 — Regulatory Binary Security, SBOM & VEX Supply-Chain Compliance (EU CRA & US EO 14028)
- **What Teams Struggle With Today:**
  - **EU CRA Deadlines:** Active exploit reporting began **Sept 11, 2026** (24h early warning to ENISA), and full CE-mark + SBOM enforcement hits **Dec 11, 2027**.
  - **Binary SBOM + VEX Gap:** Manufacturers shipping ARM64 edge/IoT/laptop software with closed-source vendor SDKs cannot rely solely on source lockfiles — they must reconstruct SBOMs from compiled binaries, pair them with **machine-readable VEX** statements (to suppress unreachable CVEs during a 24h incident clock), and verify **PAC/BTI/NX/ASLR/RELRO/Annobin** directly on final shipped binaries.
- **Snap-Oracle Status (`v0.4.0-arm64`):** Already outputs CycloneDX 1.5, SPDX 2.3, and **CycloneDX VEX** JSON with **offline OSV/NVD CVE + VEX** (`snap-oracle sbom --vuln-db`, `--vex-policy`, `--vex-out`, `--format vex`), FDO `.note.package` PURLs, PE `VS_VERSION_INFO`, Go `runtime/debug`, Rust `.dep-v0` (`cargo-auditable`), Mach-O `LC_BUILD_VERSION`, static library fingerprinting, and full PAC/BTI/RELRO/CFG/Annobin scoring.
- **High-Demand Next Tech:** Exact **`file:line` PDB/DWARF v5/dSYM** provenance in SARIF reports and signed in-toto/SLSA SBOM attestation bundling.

### Pillar 7 — Cross-Architecture Behavioral & Numerical Parity Verification
- **What Teams Struggle With Today:**
  - The hardest x86-64 → ARM64 bugs are **silent divergences** that pass compilation and unit tests: weak memory ordering (`acquire`/`release` vs. x86 TSO), unsigned `char` on Linux ARM64 vs. signed `char` on x64, floating-point NaN/saturation differences (`FCVTZS` vs. `CVTTSD2SI`), struct padding/alignment, and SIMD rounding drift.
- **Snap-Oracle Status:** Has framed `diff_protocol.zig`, `worker.zig`, and local `diff`, **but `diff` does not yet drive remote/cross-arch workers over stdio/SSH/TCP or compare output buffers**.
- **High-Demand Next Tech:** Live **Cross-Arch Differential Fabric** driving an x86-64 worker and an ARM64 worker (local Prism/QEMU or remote Snapdragon X2 / Apple M5 / Graviton4 / N1X over SSH/mTLS) side-by-side with output-buffer + dirty-memory hashing and auto-minimized reproducers.

---

## 3. Competitive Landscape & Snap-Oracle's White Space

| Capability | AWS Porting Advisor / Arm Migrate Ease | Docker Buildx | Trivy / Syft / Grype | AFL++ / libFuzzer | **Snap-Oracle (Current + Planned)** |
|---|:---:|:---:|:---:|:---:|:---:|
| Source x64→ARM64 intrinsic & flag scan | Strong | — | — | — | Yes (upgrading w/ `#if` + build files) |
| **Compiled Binary Audit (PE/ARM64EC/ELF/Mach-O)** | — | — | Partial (pkgs) | — | **Core Strength** |
| **Deep Archive / OCI / APK / JAR / WHL Binary Scan** | Gap | Gap | Metadata only | — | **Shipped (`v0.4.0-arm64` M1)** |
| **4K / 16K / 64K Page Congruence + Hardcoded `0x1000`** | — | — | — | — | **Core Strength** |
| **SVE2 vs. SME2 Silicon Trap Detection (`SO-PERF-006`)** | — | — | — | — | **Unique Differentiator** |
| **PAC / BTI / MTE / RELRO / Annobin / CHPE Hardening** | — | — | — | — | **Core Strength** |
| **Binary SBOM + Offline CVE/VEX (EU CRA)** | — | — | Strong (pkg) | — | **Shipped (`v0.4.0-arm64`)** |
| **Zero-Source Binary Snapshot Fuzzing** | — | — | — | Source/QEMU | **Unique Native ARM64 Strength** |
| **Live x86-64 ↔ ARM64 Differential Parity Engine** | — | — | — | — | **Horizon 2 Differentiator (#3)** |

---

## 4. Integrated Development Roadmap: All Tracks (#1–#10) + Net-New Migration Accelerators

```mermaid
flowchart LR
    H1["Horizon 1: Immediate Migration Gate (Shipped in v0.4.0-arm64)<br/>(M1 Archive/OCI Scanner + Track #6 + Track #8)"]
    H2["Horizon 2: Win-ARM / Post-Rosetta / Parity<br/>(Track #7 + Track #5 + Track #3)"]
    H3["Horizon 3: Stateful Fuzzing & AI Runtime Safety<br/>(Track #1 + Track #2 + Track #4)"]
    H4["Horizon 4: Enterprise Scale & Self-Hardening<br/>(Track #9 + Track #10)"]
    H1 --> H2 --> H3 --> H4
```

Below is the **complete integration of all 10 tracks** alongside the highest-demand net-new x86-64 → ARM64 migration capability (**Track M1**), ranked by immediate market pull:

---

### Horizon 1 — Own the x86-64 → ARM64 CI Migration Gate *(Shipped in v0.4.0-arm64)*

| Track | Scope & Target Modules | Migration Demand & Deadline Directly Solved |
|---|---|---|
| **Track M1 *(Shipped)*:<br>Container, Archive & Package Deep Binary Scanner** | Zero-dependency ZIP/TAR/GZIP/ASAR archive & OCI layer inspection (`src/archive_scan.zig`, wired into `archive-scan`, `check`, `pagesize`, `deps`, `sbom`): unpacks and audits nested binaries inside **Docker/OCI tarballs**, **Android `.apk`/`.aab`**, **Java `.jar`/`.war`/`.aar` (JNI)**, **Python `.whl`**, and **Electron `.asar`**. Includes **Google Axion (`google-axion-c4a` / `gcp-axion`)** profile/preset. | Closes the #1 tooling gap left by *Arm Migrate Ease* & `docker buildx`, enforces the **Feb 1, 2027 Android 16 KB Play cliff**, and catches hidden x86-64 blobs before **macOS 28 Rosetta removal** and cloud Graviton/Axion rollouts. |
| **Track #6 *(Shipped)*:<br>Preprocessor- & Build-System-Aware `portscan` + Offline CVE/VEX SBOM** | `src/portscan.zig` tracks nested `#if`/`#elif defined(__aarch64__)` guards (eliminating false positives) and scans **`Dockerfile`**, **`CMakeLists.txt`**, **`.vcxproj`**, **`Makefile`**, **`Cargo.toml`**, **`requirements.txt`**, and **`package.json`**. `src/sbom.zig` supports **offline OSV/NVD CVE + VEX** output, PE `VS_VERSION_INFO`, Go buildinfo, Rust `.dep-v0` (`cargo-auditable`), and Mach-O `LC_BUILD_VERSION`. | Targets **EU CRA compliance (Sept 2026 live reporting / Dec 2027 full enforcement)** and eliminates developer fatigue during large C/C++/Rust/Python/container migrations off x86-64. |
| **Track #8 *(Shipped)*:<br>Signed `v0.4.0` Multi-OS Release & Native Package / CI Distribution** | Signed closed-binary release workflow (`.github/workflows/release.yml` for `.deb`, `.rpm`, `.apk`, `tar.gz`, Windows ARM64/x64, macOS Universal2, multi-arch GHCR images, Cosign + SLSA provenance), drop-in **GitHub Action (`action.yml`)**, **Homebrew formula**, and **WinGet manifests**. | Removes adoption friction so any team migrating to Graviton4/Axion/Cobalt, Snapdragon X2, Apple Silicon, or Android 16K can add Snap-Oracle to CI in 3 lines. |

---

### Horizon 2 — Enterprise Windows-on-ARM, Apple Post-Rosetta & Live Cross-Arch Parity

| Track | Scope & Target Modules | Migration Demand & Deadline Directly Solved |
|---|---|---|
| **Track #7:<br>Deep ARM64EC/ARM64X, PE Load Config, `.NET` P/Invoke & Mach-O Entitlements** | Upgrade `src/hardening.zig` & `src/imports.zig`: parse **PE Load Config** (XFG, GuardEHCont, CHPE ARM64EC exit-thunk hotspots), **Windows API-Sets (`api-ms-win-*`)**, `.sys` kernel-driver native-arch check, `.NET` `AnyCPU` P/Invoke native-DLL audit, and **macOS `@rpath`/`@loader_path` + `LC_CODE_SIGNATURE` SuperBlob/entitlements** + **Rosetta-Free Readiness** gate + real symbol/import stack-canary checks. | Solves the top enterprise blockers on **Windows on ARM64 (Snapdragon X2 / NVIDIA N1X)** and **Apple macOS 27/28 Rosetta 2 sunset** migrations. |
| **Track #5:<br>Windows PDB, Full DWARF v5 & macOS dSYM Exact `file:line` Resolution** | Upgrade `src/symbols.zig` to parse **PDB (MSF/DBI/TPI)**, full **DWARF v4/v5 `DW_LNP`** line tables & inlined frames, and **macOS dSYM** bundles. | Turns static porting/ISA findings (`SO-PERF-006`, `SO-PAGE-004`, `SO-HARDEN-*`) and crashes into exact inline `file.c:line` annotations inside GitHub Code Scanning / GitLab PRs. |
| **Track #3:<br>Live Cross-Arch & Cross-Device `diff` ↔ `worker` (Stdio / SSH / mTLS)** | Wire `snap-oracle diff` (`src/runner.zig`, `src/worker.zig`, `src/diff_protocol.zig`) to execute inputs simultaneously across **x86-64 vs. ARM64** (local Prism/QEMU or remote Snapdragon X2 / Apple M5 / Graviton4 / N1X over SSH/mTLS) with **output-buffer hash**, **dirty-memory hash**, **timing delta**, and auto-minimized side-by-side reproducers (`gen repro --diff`). | Uniquely proves **behavioral & numerical equivalence** after migrating C/C++/Rust/AI kernels from x86-64 to ARM64 (catching `char` signedness, weak memory ordering, `FCVTZS` float saturation, and SIMD/KleidiAI rounding bugs). |

---

### Horizon 3 — Deep Stateful Binary Fuzzing & Local AI Runtime Security

| Track | Scope & Target Modules | Migration Demand & Deadline Directly Solved |
|---|---|---|
| **Track #1:<br>Execution Hang Watchdog (`--timeout-ms`) + Multi-Frame Stack Unwinding** | Upgrade `src/veh.zig`, `src/runner.zig`, `src/crash_triage.zig`: Windows thread-context rewind + POSIX `SIGALRM`/timer watchdog to prevent infinite-loop stalls; real multi-frame stack unwinding (`RtlVirtualUnwind` on Windows, PAC-stripped `x29`/`x30` walk on ARM64 POSIX) for accurate crash deduplication and symbolized SARIF traces. | Makes dynamic fuzzing and cross-arch differential campaigns production-safe on real migrated C/C++ libraries and vendor binaries. |
| **Track #2:<br>L1.5 In-Process Heap Sandbox & Multi-DLL/SO Snapshotting** | Add `src/heap_sandbox.zig` + upgrade `src/dll_snapshot.zig`: IAT/PLT/interpose `malloc`/`free`/`HeapAlloc` into a `MEM_WRITE_WATCH`-resettable arena with redzones/guard pages + snapshot dependent non-OS DLLs/SOs. | Unlocks 24-hour leak-free fuzzing of complex migrated stateful binaries — especially local AI loaders (**`llama.cpp` GGUF, ONNX Runtime, ExecuTorch**), media codecs (`libpng`/`ffmpeg`), and databases (`sqlite3`) on 128 GB ARM64 workstations. |
| **Track #4:<br>Live `--jobs` Corpus Sync + Page-Batched Coverage + CMP-Log & Crossover** | Upgrade `src/pool.zig`, `src/coverage.zig`, `src/cmin.zig`, `src/covreport.zig`, `src/mutator.zig`: live multi-worker corpus/bitmap sync across 12–20 P-cores (Snapdragon X2 Extreme, Apple M5 Max, NVIDIA N1X), page-batched `VirtualProtect`/`mprotect` (**10x+ faster `cmin`/`cov`**), prioritized dynamic dictionary (`.text` magic before `.rdata`), crossover splicing, and CMP-operand solving. | Fully saturates modern 18–20 core ARM64 laptop/server silicon and scales `cmin`/`cov` cleanly to large enterprise binaries (>10k basic blocks). |

---

### Horizon 4 — Enterprise Certification, Fleet Governance & Continuous Self-Hardening

| Track | Scope & Target Modules | Migration Demand & Deadline Directly Solved |
|---|---|---|
| **Track #9:<br>Phase D Enterprise Readiness & Migration Fleet Server** | Ship optional SELinux module (`snap-oracle-selinux`), air-gapped offline installer bundle, **Snap-Oracle Proprietary Free Community Binary + Commercial License** (already enforced offline via Ed25519 in `v0.4.0`), **Arm CCA Realm** & 64 KB RHEL/Oracle / 16 KB Asahi bare-metal benchmark whitepaper, and optional self-hosted **`snap-oracle-server`** migration scorecard (tracking org-wide x86→ARM64 readiness, Rosetta/Android 16K/CRA compliance, waivers, and crash triage). | Makes Snap-Oracle procurement-ready for regulated enterprise, defense, automotive (SOAFEE), and OEM/silicon customers operating in air-gapped networks. |
| **Track #10:<br>Continuous Self-Fuzzing & Parser Hardening** | Run dedicated fuzz harnesses (locally, in ClusterFuzzLite, or on high-RAM cloud/Colab CPUs) against `pe.zig`, `elf_arm64.zig`, `macho_arm64.zig`, `archive_scan.zig`, `imports.zig`, `sbom.zig`, and `report.zig` to guarantee zero crashes/OOMs on hostile customer binaries. | Ensures Snap-Oracle itself meets enterprise security & EU CRA reliability expectations when deployed as a mandatory CI/CD gate on untrusted artifacts. |

---

## 5. Implementation Status & Recommended Next Sprint (Horizon 2)

Horizon 1 (**Track M1**, **Track #6**, and **Track #8**) is shipped in **`v0.4.0-arm64`**. To capture maximum pull from the **2026–2027 x86-64 → ARM64 migration wave**, the next active engineering sprint focuses on Horizon 2:

1. **Completed in `v0.4.0-arm64` — Horizon 1 (Track M1 + Track #6 + Track #8):** Deep `.zip`/`.apk`/`.aab`/`.jar`/`.whl`/`.asar`/OCI `.tar` scanner, Google Axion (`google-axion-c4a`/`gcp-axion`), `#if` preprocessor + `Dockerfile`/build-file `portscan`, offline OSV/NVD CVE + VEX `sbom`, and signed multi-OS release + `action.yml`.
2. **Next Sprint 1 — Track #7 + Track #5 (Windows ARM64EC/P/Invoke, Rosetta-Free Gate & Exact PDB/DWARF v5/dSYM Lines):** Complete CHPE/P/Invoke/entitlements depth and full `file.c:line` SARIF annotations.
3. **Next Sprint 2 — Track #3 (Live Cross-Arch `diff` ↔ `worker` over Stdio / SSH / mTLS):** Drive x86-64 and ARM64 workers side-by-side with output-buffer/dirty-memory hashing and auto-minimized reproducers.
