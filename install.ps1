<#
.SYNOPSIS
    Snap-Oracle Zero-Dependency Windows Installer (ARM64 & x64).
.DESCRIPTION
    Downloads the official signed Snap-Oracle release archive from GitHub Releases,
    verifies its SHA-256 checksum against SHA256SUMS.txt (fail-closed), extracts
    snap-oracle.exe safely into %LOCALAPPDATA%\Programs\Snap-Oracle, and updates
    the current user's PATH.
.EXAMPLE
    irm https://raw.githubusercontent.com/Elephantpanda6/snap-oracle-public/main/install.ps1 | iex
.EXAMPLE
    $env:SNAP_ORACLE_VERSION = "v0.9.0-rc1"; .\install.ps1
#>
[CmdletBinding()]
param(
    [string]$Version = $(if ($env:SNAP_ORACLE_VERSION) { $env:SNAP_ORACLE_VERSION } else { "v0.9.0-rc1" }),
    [string]$InstallDir = $(if ($env:SNAP_ORACLE_INSTALL_DIR) { $env:SNAP_ORACLE_INSTALL_DIR } else { "" }),
    [string]$Repo = $(if ($env:SNAP_ORACLE_REPO) { $env:SNAP_ORACLE_REPO } else { "Elephantpanda6/snap-oracle-public" }),
    [switch]$NoPathUpdate
)

& {
    param(
        [string]$Version,
        [string]$InstallDir,
        [string]$Repo,
        [bool]$NoPathUpdate,
        [bool]$InstallDirBound
    )

    $ErrorActionPreference = "Stop"
    $ProgressPreference = "SilentlyContinue"
    Set-StrictMode -Version Latest

    # Ensure TLS 1.2+ on Windows PowerShell 5.1
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    } catch {
        # Ignore on newer .NET runtimes where OS default TLS is enforced
    }

    function Write-Info {
        param([string]$Message)
        Write-Host "[snap-oracle-install] $Message"
    }

    function Resolve-LatestVersion {
        param([string]$TargetRepo)

        $latestUrl = "https://github.com/$TargetRepo/releases/latest"
        try {
            $req = [System.Net.HttpWebRequest]::Create($latestUrl)
            $req.Method = "HEAD"
            $req.AllowAutoRedirect = $false
            $req.UserAgent = "snap-oracle-installer"
            $resp = $req.GetResponse()
            try {
                $loc = $resp.Headers["Location"]
                if ($loc -and $loc -match '/releases/tag/([^/?#]+)$') {
                    return $Matches[1]
                }
            } finally {
                $resp.Close()
            }
        } catch [System.Net.WebException] {
            $webResp = $_.Exception.Response
            if ($webResp) {
                try {
                    $loc = $webResp.Headers["Location"]
                    if ($loc -and $loc -match '/releases/tag/([^/?#]+)$') {
                        return $Matches[1]
                    }
                } finally {
                    $webResp.Close()
                }
            }
        } catch {
            # Fall back to GitHub REST API below
        }

        $apiUrl = "https://api.github.com/repos/$TargetRepo/releases/latest"
        $release = Invoke-RestMethod -Uri $apiUrl -Headers @{ "User-Agent" = "snap-oracle-installer" } -UseBasicParsing
        if (-not $release.tag_name) {
            throw "Could not resolve latest release tag from $apiUrl"
        }
        return [string]$release.tag_name
    }

    function Get-HostWindowsArch {
        # Query unmasked OS registry value first (avoids Prism x64 emulation misdetection on ARM64 under PowerShell 5.1/.NET 4.8)
        try {
            $regArch = [string](Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' -Name 'PROCESSOR_ARCHITECTURE' -ErrorAction Stop).PROCESSOR_ARCHITECTURE
            switch -Regex ($regArch.Trim()) {
                '^ARM64$'       { return "aarch64" }
                '^(AMD64|X64)$' { return "x86_64" }
            }
        } catch {
            # Fallback to RuntimeInformation and environment variables below
        }

        try {
            $osArch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
            switch -Regex ($osArch) {
                '^(Arm64|ARM64)$' { return "aarch64" }
                '^(X64|AMD64)$'   { return "x86_64" }
            }
        } catch {
            # Fallback to environment variables below
        }

        $rawArch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
        switch -Regex ($rawArch) {
            '^ARM64$'        { return "aarch64" }
            '^(AMD64|X64)$'  { return "x86_64" }
            default          { throw "Unsupported Windows architecture: $rawArch (only ARM64 and x64 are supported)." }
        }
    }

    # Validate repository slug (use \z so trailing newlines are rejected; reject dot path segments)
    if ($Repo -notmatch '^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+\z') {
        throw "Invalid repository slug '$Repo'."
    }
    $repoParts = $Repo.Split('/')
    if ($repoParts[0] -in @('.', '..') -or $repoParts[1] -in @('.', '..')) {
        throw "Invalid repository slug '$Repo'."
    }

    if ([string]::IsNullOrWhiteSpace($InstallDir)) {
        if ($InstallDirBound) {
            throw "-InstallDir cannot be empty or whitespace."
        }
        if ($env:SNAP_ORACLE_INSTALL_DIR) {
            throw "SNAP_ORACLE_INSTALL_DIR cannot be whitespace."
        }
        $localAppData = if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { [Environment]::GetFolderPath('LocalApplicationData') }
        if ([string]::IsNullOrWhiteSpace($localAppData)) {
            throw "Unable to determine LocalApplicationData directory. Specify -InstallDir or SNAP_ORACLE_INSTALL_DIR."
        }
        $InstallDir = Join-Path $localAppData "Programs\Snap-Oracle"
    }

    if ($InstallDir -match '^[A-Za-z]:([^\\/]|$)') {
        throw "Drive-relative InstallDir '$InstallDir' is not supported; supply a full or CWD-relative path."
    }

    $cwdLoc = Get-Location
    if ($cwdLoc.Provider.Name -ne "FileSystem") {
        throw "Current location '$($cwdLoc.Path)' is not on the FileSystem provider."
    }
    $cwdPath = $cwdLoc.ProviderPath
    $InstallDir = if ($InstallDir -match '^[\\/](?![\\/])') {
        [System.IO.Path]::GetFullPath((Join-Path ([System.IO.Path]::GetPathRoot($cwdPath)) $InstallDir.TrimStart('\', '/')))
    } elseif ([System.IO.Path]::IsPathRooted($InstallDir)) {
        [System.IO.Path]::GetFullPath($InstallDir)
    } else {
        [System.IO.Path]::GetFullPath((Join-Path $cwdPath $InstallDir))
    }

    $driveRoot = [System.IO.Path]::GetPathRoot($InstallDir)
    $normTarget = if ($driveRoot -and $InstallDir.Equals($driveRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        $InstallDir
    } else {
        $InstallDir.TrimEnd('\', '/')
    }

    # Resolve & validate version tag
    if ($Version -eq "latest") {
        Write-Info "Resolving latest release tag from $Repo..."
        $Version = Resolve-LatestVersion -TargetRepo $Repo
    } elseif (-not $Version.StartsWith("v")) {
        $Version = "v$Version"
    }

    if ($Version -notmatch '^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?\z') {
        throw "Invalid release version '$Version'. Expected a release tag such as v0.9.0-rc1 or 'latest'."
    }
    $Ver = $Version.Substring(1)

    $Arch = Get-HostWindowsArch
    $Asset = "snap-oracle-$Ver-windows-$Arch.zip"
    $BaseUrl = "https://github.com/$Repo/releases/download/$Version"

    $TempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("snap-oracle-install-" + [System.Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $TempDir -Force | Out-Null

    try {
        $ArchivePath = Join-Path $TempDir $Asset
        $SumsPath = Join-Path $TempDir "SHA256SUMS.txt"

        Write-Info "Downloading $Asset ($Version, $Arch)..."
        Invoke-WebRequest -Uri "$BaseUrl/$Asset" -OutFile $ArchivePath -UseBasicParsing -Headers @{ "User-Agent" = "snap-oracle-installer" }

        Write-Info "Downloading SHA256SUMS.txt for mandatory integrity verification..."
        try {
            Invoke-WebRequest -Uri "$BaseUrl/SHA256SUMS.txt" -OutFile $SumsPath -UseBasicParsing -Headers @{ "User-Agent" = "snap-oracle-installer" }
        } catch {
            throw "Failed to download SHA256SUMS.txt from $BaseUrl. Refusing to install unverified binary. ($_)"
        }

        # Parse SHA256SUMS.txt fail-closed (require exactly one matching 64-hex entry)
        $MatchingHashes = @()
        foreach ($line in (Get-Content -LiteralPath $SumsPath -Encoding UTF8)) {
            $trimmed = $line.Trim()
            if ([string]::IsNullOrEmpty($trimmed)) { continue }
            if ($trimmed -match '^([0-9a-fA-F]{64})\s+\*?(.+)$') {
                $hash = $Matches[1].ToLowerInvariant()
                $name = $Matches[2].Trim()
                if ($name -eq $Asset) {
                    $MatchingHashes += $hash
                }
            }
        }

        if ($MatchingHashes.Count -ne 1) {
            throw "Expected exactly 1 SHA-256 entry for '$Asset' in SHA256SUMS.txt, found $($MatchingHashes.Count). Refusing to continue."
        }

        $ExpectedSha = $MatchingHashes[0]
        $ActualSha = (Get-FileHash -LiteralPath $ArchivePath -Algorithm SHA256).Hash.ToLowerInvariant()

        if ($ActualSha -ne $ExpectedSha) {
            throw "SHA-256 verification FAILED for $Asset! Expected $ExpectedSha, got $ActualSha."
        }
        Write-Info "Verified SHA-256: $ActualSha"

        # Safe Zip-Slip-resistant extraction of allowlisted root files only
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null

        $AllowedFiles = @("snap-oracle.exe", "LICENSE", "COMMERCIAL_LICENSE.md", "README.md")
        $FoundBinary = $false

        $Zip = [System.IO.Compression.ZipFile]::OpenRead($ArchivePath)
        try {
            foreach ($entry in $Zip.Entries) {
                # Reject directory traversal or nested subdirectories
                if ($entry.FullName.Contains("/") -or $entry.FullName.Contains("\") -or $entry.FullName.Contains("..")) {
                    continue
                }
                if ($AllowedFiles -contains $entry.Name) {
                    $destPath = Join-Path $InstallDir $entry.Name
                    $stagePath = "$destPath.tmp." + [System.Guid]::NewGuid().ToString("N")
                    try {
                        [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $stagePath, $false)
                        Move-Item -LiteralPath $stagePath -Destination $destPath -Force
                        if (-not (Test-Path -LiteralPath $destPath -PathType Leaf)) {
                            throw "Failed to install '$($entry.Name)' to '$destPath'."
                        }
                    } finally {
                        if (Test-Path -LiteralPath $stagePath) {
                            Remove-Item -LiteralPath $stagePath -Force -ErrorAction SilentlyContinue
                        }
                    }
                    if ($entry.Name -eq "snap-oracle.exe") {
                        $FoundBinary = $true
                    }
                }
            }
        } finally {
            $Zip.Dispose()
        }

        if (-not $FoundBinary) {
            throw "Archive $Asset did not contain snap-oracle.exe."
        }

        $InstalledExe = Join-Path $InstallDir "snap-oracle.exe"
        Write-Info "Installed snap-oracle $Version to $InstalledExe"

        # Idempotently add InstallDir to User PATH while preserving REG_EXPAND_SZ
        if (-not $NoPathUpdate) {
            $envKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("Environment", $true)
            if (-not $envKey) {
                $envKey = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey("Environment")
            }
            try {
                $rawUserPath = [string]$envKey.GetValue("Path", "", [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
                $valueKind = [Microsoft.Win32.RegistryValueKind]::ExpandString
                if ($null -ne $envKey.GetValue("Path", $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)) {
                    $existingKind = $envKey.GetValueKind("Path")
                    if ($existingKind -eq [Microsoft.Win32.RegistryValueKind]::String -or $existingKind -eq [Microsoft.Win32.RegistryValueKind]::ExpandString) {
                        $valueKind = $existingKind
                    }
                }

                $entries = @()
                if (-not [string]::IsNullOrEmpty($rawUserPath)) {
                    $entries = @($rawUserPath.Split(';') | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
                }
                $alreadyInPath = $false
                foreach ($e in $entries) {
                    $expanded = [Environment]::ExpandEnvironmentVariables($e.Trim()).Trim()
                    $normEntry = if ($expanded -match '^[A-Za-z]:[\\/]$') { $expanded } else { $expanded.TrimEnd('\', '/') }
                    if ($normEntry.Equals($normTarget, [System.StringComparison]::OrdinalIgnoreCase)) {
                        $alreadyInPath = $true
                        break
                    }
                }
                if (-not $alreadyInPath) {
                    $newUserPath = if ($entries.Count -gt 0) { ($entries -join ';') + ';' + $normTarget } else { $normTarget }
                    $envKey.SetValue("Path", $newUserPath, $valueKind)
                    try {
                        [Environment]::SetEnvironmentVariable("SNAP_ORACLE_PATH_REFRESH", $null, "User")
                    } catch {
                        # Non-fatal if environment broadcast is unavailable
                    }
                    Write-Info "Added $normTarget to User PATH (open a new terminal to use 'snap-oracle' globally)."
                }
            } finally {
                $envKey.Close()
            }

            # Also update current PowerShell session PATH
            $procEntries = @($env:Path -split ';' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
            $inProc = $false
            foreach ($e in $procEntries) {
                $t = $e.Trim()
                $normProc = if ($t -match '^[A-Za-z]:[\\/]$') { $t } else { $t.TrimEnd('\', '/') }
                if ($normProc.Equals($normTarget, [System.StringComparison]::OrdinalIgnoreCase)) {
                    $inProc = $true
                    break
                }
            }
            if (-not $inProc) {
                $env:Path = "$normTarget;$env:Path"
            }
        }

        Write-Host ""
        Write-Info "Quick start (Free Community Tier):"
        Write-Host "  `"$InstalledExe`" hwinfo"
        Write-Host "  `"$InstalledExe`" license terms"
        Write-Info "Commercial CI/Enterprise teams: supply your offline Ed25519 key via SNAP_ORACLE_LICENSE."
    } finally {
        if (Test-Path -LiteralPath $TempDir) {
            Remove-Item -LiteralPath $TempDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
} -Version $Version -InstallDir $InstallDir -Repo $Repo -NoPathUpdate ($NoPathUpdate.IsPresent) -InstallDirBound ($PSBoundParameters.ContainsKey('InstallDir'))
