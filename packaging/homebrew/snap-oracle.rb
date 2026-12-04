# Snap-Oracle Homebrew Formula (Official Signed Closed-Binary Distribution)
# License: Snap-Oracle Proprietary Software & Free Community Binary License + Paid Commercial License
# - Free Community Binary Tier: personal, academic, non-profit, and local evaluation use.
# - Commercial Team / Enterprise Tiers: paid offline Ed25519 license (zero phone-home).
# See LICENSE and COMMERCIAL_LICENSE.md for full terms.
class SnapOracle < Formula
  desc "ARM64-first cross-OS migration gate, container/archive binary auditor, SBOM/VEX extractor & snapshot fuzzer"
  homepage "https://github.com/Elephantpanda6/snap-oracle-public"
  version "0.4.0"
  license :cannot_represent

  on_macos do
    url "https://github.com/Elephantpanda6/snap-oracle-public/releases/download/v#{version}/snap-oracle-#{version}-macos-universal.tar.gz"
    sha256 "REPLACE_WITH_MACOS_UNIVERSAL_SHA256_FROM_RELEASE"
  end

  on_linux do
    on_arm do
      url "https://github.com/Elephantpanda6/snap-oracle-public/releases/download/v#{version}/snap-oracle-#{version}-linux-aarch64-gnu228.tar.gz"
      sha256 "REPLACE_WITH_LINUX_AARCH64_SHA256_FROM_RELEASE"
    end
    on_intel do
      url "https://github.com/Elephantpanda6/snap-oracle-public/releases/download/v#{version}/snap-oracle-#{version}-linux-x86_64-gnu228.tar.gz"
      sha256 "REPLACE_WITH_LINUX_X86_64_SHA256_FROM_RELEASE"
    end
  end

  def install
    bin.install "snap-oracle"
    doc.install "README.md", "LICENSE", "COMMERCIAL_LICENSE.md"
  end

  def caveats
    <<~EOS
      Snap-Oracle is distributed as an official signed binary under a Proprietary
      Free Community Binary License + Paid Commercial License:
        - Free Community Tier: local hardware/binary audits, basic SBOM, and local text/JSON checks.
        - Commercial CI / Enterprise features (SARIF/JUnit/GHA gates, OCI container scans,
          enterprise Linux distro presets, offline CVE/VEX) require an offline Ed25519 license
          supplied via SNAP_ORACLE_LICENSE or --license <file>.

      Run `snap-oracle license terms` or see #{doc}/COMMERCIAL_LICENSE.md for full details.
    EOS
  end

  test do
    assert_match "Snap-Oracle Host ARM64 Capability Probe", shell_output("#{bin}/snap-oracle hwinfo 2>&1")
    assert_match "snapdragon-x2-elite-extreme", shell_output("#{bin}/snap-oracle profiles x2e-96-100 2>&1")
    assert_match "gcp-axion", shell_output("#{bin}/snap-oracle distros 2>&1")
  end
end
