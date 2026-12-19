#!/usr/bin/env sh
# Snap-Oracle Zero-Dependency POSIX Installer (Linux arm64/x86_64 glibc 2.28 or musl static, macOS Universal2)
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/Elephantpanda6/snap-oracle-public/main/install.sh | sh
#   SNAP_ORACLE_VERSION=v0.9.0-rc1 sh install.sh
#   SNAP_ORACLE_VERSION=latest SNAP_ORACLE_INSTALL_DIR="$HOME/.local/bin" sh install.sh

set -eu

main() {
  REPO="${SNAP_ORACLE_REPO:-Elephantpanda6/snap-oracle-public}"
  VERSION="${SNAP_ORACLE_VERSION:-v0.9.0-rc1}"
  INSTALL_DIR="${SNAP_ORACLE_INSTALL_DIR:-}"
  INSTALL_DIR_SET=0
  if [ "${SNAP_ORACLE_INSTALL_DIR+set}" = "set" ]; then
    INSTALL_DIR_SET=1
  fi
  LIBC_OVERRIDE="${SNAP_ORACLE_LIBC:-auto}"

  usage() {
    cat <<'EOF'
Snap-Oracle Installer (Linux arm64/x86_64 & macOS Universal2)

Options:
  --version <vX.Y.Z|latest>  Release version to install (default: v0.9.0-rc1 or $SNAP_ORACLE_VERSION)
  --install-dir <dir>        Installation directory (default: ~/.local/bin or $SNAP_ORACLE_INSTALL_DIR)
  --musl                     Force Linux static musl binary
  --gnu                      Force Linux glibc 2.28 binary
  -h, --help                 Show this help message

Environment variables:
  SNAP_ORACLE_VERSION        Release tag (e.g. v0.9.0-rc1) or "latest"
  SNAP_ORACLE_INSTALL_DIR    Target directory for the snap-oracle binary
  SNAP_ORACLE_LIBC           auto (default), gnu, or musl
  SNAP_ORACLE_REPO           GitHub repository (default: Elephantpanda6/snap-oracle-public)
EOF
  }

  die() {
    printf '[snap-oracle-install] ERROR: %s\n' "$1" >&2
    exit 1
  }

  info() {
    printf '[snap-oracle-install] %s\n' "$1"
  }

  while [ "$#" -gt 0 ]; do
    case "$1" in
      --version)
        [ "$#" -ge 2 ] || die "--version requires an argument"
        VERSION="$2"
        shift 2
        ;;
      --install-dir)
        [ "$#" -ge 2 ] || die "--install-dir requires an argument"
        INSTALL_DIR="$2"
        INSTALL_DIR_SET=1
        shift 2
        ;;
      --musl)
        LIBC_OVERRIDE="musl"
        shift
        ;;
      --gnu)
        LIBC_OVERRIDE="gnu"
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        die "Unknown option: $1 (use --help for usage)"
        ;;
    esac
  done

  # Resolve and validate install directory after parsing CLI flags (allows --help without $HOME)
  if [ "${INSTALL_DIR_SET}" -eq 1 ]; then
    if [ -z "$(printf '%s' "${INSTALL_DIR}" | tr -d ' \t\r\n')" ]; then
      die "--install-dir / SNAP_ORACLE_INSTALL_DIR must not be empty or whitespace"
    fi
  else
    if [ -z "${HOME:-}" ]; then
      die "HOME is unset or empty; specify --install-dir <dir> or SNAP_ORACLE_INSTALL_DIR."
    fi
    INSTALL_DIR="${HOME}/.local/bin"
  fi
  case "${INSTALL_DIR}" in
    -*)
      INSTALL_DIR="./${INSTALL_DIR}"
      ;;
  esac

  # Validate repository slug (reject embedded/trailing newlines and dot path segments)
  printf '%s\n' "${REPO}" | awk 'END { exit !(NR == 1 && $0 ~ /^[A-Za-z0-9._-]+\/[A-Za-z0-9._-]+$/) }' \
    || die "Invalid SNAP_ORACLE_REPO='${REPO}'"
  case "/${REPO}/" in
    */../*|*/./*)
      die "Invalid SNAP_ORACLE_REPO='${REPO}'"
      ;;
  esac

  # Detect HTTP downloader and probe GNU wget TLS/HTTPS hardening flags
  WGET_HTTPS_ONLY=0
  WGET_TLS12=0
  if command -v curl >/dev/null 2>&1; then
    HTTP_TOOL="curl"
  elif command -v wget >/dev/null 2>&1; then
    HTTP_TOOL="wget"
    _wget_help="$(wget --help 2>&1 || true)"
    case "${_wget_help}" in
      *--https-only*) WGET_HTTPS_ONLY=1 ;;
    esac
    case "${_wget_help}" in
      *--secure-protocol*) WGET_TLS12=1 ;;
    esac
  else
    die "Neither curl nor wget is installed. Please install curl or wget and retry."
  fi

  command -v tar >/dev/null 2>&1 || die "tar is required to extract the release archive."
  command -v awk >/dev/null 2>&1 || die "awk is required to verify SHA256SUMS.txt."
  command -v grep >/dev/null 2>&1 || die "grep is required to verify SHA256SUMS.txt."
  command -v mktemp >/dev/null 2>&1 || die "mktemp is required for safe temporary staging."

  http_download() {
    _url="$1"
    _out="$2"
    case "${_url}" in
      https://*) ;;
      *) die "Refusing non-HTTPS download URL: ${_url}" ;;
    esac
    if [ "${HTTP_TOOL}" = "curl" ]; then
      curl -fsSL --proto '=https' --tlsv1.2 "${_url}" -o "${_out}"
    else
      set --
      if [ "${WGET_HTTPS_ONLY}" -eq 1 ]; then
        set -- "$@" --https-only
      fi
      if [ "${WGET_TLS12}" -eq 1 ]; then
        set -- "$@" --secure-protocol=TLSv1_2
      fi
      wget "$@" -qO "${_out}" "${_url}"
    fi
  }

  resolve_latest_version() {
    _resolved=""
    if [ "${HTTP_TOOL}" = "curl" ]; then
      _eff_url="$(curl -fsSLI --proto '=https' --tlsv1.2 -o /dev/null -w '%{url_effective}' "https://github.com/${REPO}/releases/latest" 2>/dev/null || true)"
      case "${_eff_url}" in
        */releases/tag/*)
          _resolved="${_eff_url##*/releases/tag/}"
          ;;
      esac
    fi

    if [ -z "${_resolved}" ]; then
      _api_tmp="${TMP_DIR}/latest.json"
      http_download "https://api.github.com/repos/${REPO}/releases/latest" "${_api_tmp}" \
        || die "Failed to resolve latest release from https://github.com/${REPO}/releases/latest"
      _resolved="$(sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "${_api_tmp}" | head -n 1)"
    fi

    [ -n "${_resolved}" ] || die "Unable to determine latest release tag for ${REPO}."
    printf '%s' "${_resolved}"
  }

  detect_linux_flavor() {
    case "${LIBC_OVERRIDE}" in
      musl) printf 'musl-static'; return 0 ;;
      gnu)  printf 'gnu228'; return 0 ;;
      auto) ;;
      *) die "Invalid SNAP_ORACLE_LIBC='${LIBC_OVERRIDE}'. Expected auto, gnu, or musl." ;;
    esac

    if [ -f /etc/alpine-release ]; then
      printf 'musl-static'
      return 0
    fi

    _ldd_out="$(ldd --version 2>&1 || true)"
    case "${_ldd_out}" in
      *musl*|*MUSL*)
        printf 'musl-static'
        return 0
        ;;
    esac

    _glibc_ver=""
    if command -v getconf >/dev/null 2>&1; then
      _glibc_ver="$(getconf GNU_LIBC_VERSION 2>/dev/null | awk '{print $2}' || true)"
    fi
    if [ -z "${_glibc_ver}" ]; then
      case "${_ldd_out}" in
        *GNU*|*GLIBC*|*glibc*|*EGLIBC*|*"Free Software Foundation"*)
          _glibc_ver="$(printf '%s\n' "${_ldd_out}" | head -n 1 | sed -n 's/.* \([0-9][0-9]*\.[0-9][0-9]*\).*/\1/p')"
          ;;
      esac
    fi

    if [ -n "${_glibc_ver}" ]; then
      case "${_glibc_ver}" in
        *.*)
          _major="${_glibc_ver%%.*}"
          _rest="${_glibc_ver#*.}"
          _minor="${_rest%%.*}"
          case "${_major}:${_minor}" in
            ""|:*|*:|*:*:*|*[!0-9:]*) ;;
            *)
              if [ "${_major}" -gt 2 ] || { [ "${_major}" -eq 2 ] && [ "${_minor}" -ge 28 ]; }; then
                printf 'gnu228'
                return 0
              fi
              ;;
          esac
          ;;
      esac
    fi

    # Automatic static fallback for musl, older glibc (<2.28), or minimal containers
    printf 'musl-static'
  }

  compute_sha256() {
    _file="$1"
    if command -v sha256sum >/dev/null 2>&1; then
      sha256sum < "${_file}" | awk '{print tolower($1)}'
    elif command -v shasum >/dev/null 2>&1; then
      shasum -a 256 < "${_file}" | awk '{print tolower($1)}'
    elif command -v openssl >/dev/null 2>&1; then
      openssl dgst -sha256 < "${_file}" | awk '{print tolower($NF)}'
    else
      die "No SHA-256 verification tool found (need sha256sum, shasum, or openssl)."
    fi
  }

  STAGE_BIN=""
  TMP_DIR="$(mktemp -d 2>/dev/null || mktemp -d -t snap-oracle-install)"
  cleanup() {
    if [ -n "${TMP_DIR:-}" ]; then
      rm -rf -- "${TMP_DIR}"
    fi
    if [ -n "${STAGE_BIN:-}" ]; then
      rm -f -- "${STAGE_BIN}"
    fi
  }
  trap cleanup EXIT
  trap 'trap - EXIT HUP INT TERM; cleanup; kill -s HUP $$' HUP
  trap 'trap - EXIT HUP INT TERM; cleanup; kill -s INT $$' INT
  trap 'trap - EXIT HUP INT TERM; cleanup; kill -s TERM $$' TERM

  # Resolve & validate version tag
  if [ "${VERSION}" = "latest" ]; then
    info "Resolving latest release tag from ${REPO}..."
    VERSION="$(resolve_latest_version)"
  else
    case "${VERSION}" in
      v*) ;;
      *) VERSION="v${VERSION}" ;;
    esac
  fi

  printf '%s\n' "${VERSION}" | awk 'END { exit !(NR == 1 && $0 ~ /^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?$/) }' \
    || die "Invalid release version '${VERSION}'. Expected a tag such as v0.9.0-rc1 or 'latest'."
  VER="${VERSION#v}"

  # Detect platform and target archive
  OS="$(uname -s)"
  RAW_ARCH="$(uname -m)"

  case "${RAW_ARCH}" in
    aarch64|arm64) ARCH="aarch64" ;;
    x86_64|amd64)  ARCH="x86_64" ;;
    *) die "Unsupported CPU architecture: ${RAW_ARCH}" ;;
  esac

  case "${OS}" in
    Linux)
      FLAVOR="$(detect_linux_flavor)"
      ASSET="snap-oracle-${VER}-linux-${ARCH}-${FLAVOR}.tar.gz"
      ;;
    Darwin)
      ASSET="snap-oracle-${VER}-macos-universal.tar.gz"
      ;;
    MINGW*|MSYS*|CYGWIN*)
      die "Detected Windows shell (${OS}). Please use install.ps1 in PowerShell instead."
      ;;
    *)
      die "Unsupported operating system: ${OS}"
      ;;
  esac

  BASE_URL="https://github.com/${REPO}/releases/download/${VERSION}"
  ARCHIVE_PATH="${TMP_DIR}/${ASSET}"
  SUMS_PATH="${TMP_DIR}/SHA256SUMS.txt"

  info "Downloading ${ASSET} (${VERSION})..."
  http_download "${BASE_URL}/${ASSET}" "${ARCHIVE_PATH}" \
    || die "Failed to download ${BASE_URL}/${ASSET}"

  info "Downloading SHA256SUMS.txt for mandatory integrity verification..."
  http_download "${BASE_URL}/SHA256SUMS.txt" "${SUMS_PATH}" \
    || die "Failed to download ${BASE_URL}/SHA256SUMS.txt. Refusing to install unverified binary."

  EXPECTED_SHA="$(awk -v asset="${ASSET}" '
    {
      sub(/\r$/, "")
      if (NF >= 2 && ($2 == asset || $2 == "*" asset)) {
        hash = tolower($1)
        found++
      }
    }
    END {
      if (found != 1) exit 1
      print hash
    }
  ' "${SUMS_PATH}" || true)"

  printf '%s\n' "${EXPECTED_SHA}" | grep -Eq '^[0-9a-f]{64}$' \
    || die "No unique valid SHA-256 entry found for ${ASSET} in SHA256SUMS.txt."

  ACTUAL_SHA="$(compute_sha256 "${ARCHIVE_PATH}")"
  printf '%s\n' "${ACTUAL_SHA}" | grep -Eq '^[0-9a-f]{64}$' \
    || die "Failed to compute SHA-256 checksum for downloaded archive."

  if [ "${EXPECTED_SHA}" != "${ACTUAL_SHA}" ]; then
    die "SHA-256 mismatch for ${ASSET}! Expected ${EXPECTED_SHA}, got ${ACTUAL_SHA}."
  fi
  info "Verified SHA-256: ${ACTUAL_SHA}"

  # Extract only the snap-oracle executable and verify it is a regular non-symlink file
  tar -xzf "${ARCHIVE_PATH}" -C "${TMP_DIR}" snap-oracle \
    || die "Failed to extract snap-oracle from ${ASSET}."

  if [ ! -f "${TMP_DIR}/snap-oracle" ] || [ -L "${TMP_DIR}/snap-oracle" ]; then
    die "Extracted snap-oracle is missing or not a regular file."
  fi

  mkdir -p -- "${INSTALL_DIR}"
  if [ -d "${INSTALL_DIR}/snap-oracle" ]; then
    die "Refusing to overwrite existing directory at ${INSTALL_DIR}/snap-oracle."
  fi
  STAGE_BIN="$(mktemp "${INSTALL_DIR}/.snap-oracle.tmp.XXXXXX")" \
    || die "Failed to create temporary staging file in ${INSTALL_DIR}."
  cat -- "${TMP_DIR}/snap-oracle" > "${STAGE_BIN}"
  chmod 0755 -- "${STAGE_BIN}"
  mv -f -- "${STAGE_BIN}" "${INSTALL_DIR}/snap-oracle"
  STAGE_BIN=""

  info "Installed snap-oracle ${VERSION} to ${INSTALL_DIR}/snap-oracle"

  case ":${PATH:-}:" in
    *":${INSTALL_DIR}:"*)
      ;;
    *)
      printf '\n'
      info "NOTE: ${INSTALL_DIR} is not currently in your PATH."
      info "Add it to your shell profile:"
      printf '  export PATH="%s:$PATH"\n' "${INSTALL_DIR}"
      ;;
  esac

  printf '\n'
  info "Quick start (Free Community Tier):"
  printf '  %s hwinfo\n' "${INSTALL_DIR}/snap-oracle"
  printf '  %s license terms\n' "${INSTALL_DIR}/snap-oracle"
  info "Commercial CI/Enterprise teams: supply your offline Ed25519 key via SNAP_ORACLE_LICENSE."
}

main "$@"
