#
# HouHub Server installer for Windows
# Usage:
#   irm https://raw.githubusercontent.com/fleap-fly/houhub/main/install.ps1 | iex
#   .\install.ps1 -Version v0.5.0
#

param(
    [string]$Version = "",
    [string]$InstallDir = "",
    [switch]$NoCleanup
)

$ErrorActionPreference = "Stop"
$Repo = "fleap-fly/houhub"
$Artifact = "houhub-server-windows-x64"

# Where the server goes when no -InstallDir is given. Not
# $env:LOCALAPPDATA\houhub: the houhub desktop app installs itself there for
# one user, and it ships houhub-mcp.exe, houhub-computer-helper.exe and web\
# of its own, which each installer would replace with its own. Earlier
# versions of this script installed the server there all the same. A server
# they left there stays — unless the desktop app is there too: then it moves
# here (see "Move out of the desktop app's folder" below).
$DefaultDir = Join-Path $env:LOCALAPPDATA "houhub-server"
$LegacyDir = Join-Path $env:LOCALAPPDATA "houhub"
$MoveFrom = ""
if (-not $InstallDir) {
    $InstallDir = $DefaultDir
    if (Test-Path -LiteralPath (Join-Path $LegacyDir "houhub-server.exe") -PathType Leaf) {
        if (Test-Path -LiteralPath (Join-Path $LegacyDir "houhub.exe") -PathType Leaf) {
            $MoveFrom = $LegacyDir
        } else {
            $InstallDir = $LegacyDir
        }
    }
}
# Absolute, from where PowerShell is — as its own file commands read a
# relative path — not from the process's directory, which .NET's path
# functions use and which PowerShell does not move.
$InstallDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($InstallDir)
# A desktop app folder's bin\ is the desktop's too: it holds the copy of its
# houhub-cli.exe that goes on PATH.
function Test-DesktopBinDir([string]$Dir) {
    try {
        $Dir = $Dir.TrimEnd('\', '/')
        if (-not $Dir -or (Split-Path -Leaf $Dir) -ne "bin") { return $false }
        $parent = Split-Path -Parent $Dir
        return [bool]($parent -and (Test-Path -LiteralPath (Join-Path $parent "houhub.exe") -PathType Leaf))
    } catch {
        # A PATH entry no path command can read is no desktop app's.
        return $false
    }
}
if (Test-Path -LiteralPath (Join-Path $InstallDir "houhub.exe") -PathType Leaf) {
    Write-Error "$InstallDir holds the houhub desktop app, whose houhub-mcp.exe, houhub-computer-helper.exe, houhub-cli.exe and web\ the server's would replace. Install houhub-server in a folder of its own (by default $DefaultDir)."
    exit 1
}
if (Test-DesktopBinDir $InstallDir) {
    Write-Error "$InstallDir is the houhub desktop app's bin\ folder, whose houhub-cli.exe the server's would replace. Install houhub-server in a folder of its own (by default $DefaultDir)."
    exit 1
}

# Names of binaries this installer manages. houhub-server is the user-facing
# entry point; houhub-mcp is the stdio MCP companion that the server's ACP
# layer spawns per session for delegation. Both must live in the same
# directory — `locate_houhub_mcp_binary()` in src-tauri/src/acp/connection.rs
# resolves the companion as a sibling of the running server executable.
$ManagedBins = @("houhub-server", "houhub-mcp")
# Looked for on PATH as well: the two above, and houhub-cli, the command-line
# client the release ships beside them (older releases do not).
$ScannedBins = @("houhub-server", "houhub-mcp", "houhub-cli")

# Stale houhub-server / houhub-mcp binaries elsewhere in PATH are removed by
# default so the user's `houhub-server` command always runs the freshly
# installed binary AND the runtime locates the matching companion via the
# exe-sibling lookup. Pass -NoCleanup (or set HOUHUB_NO_CLEANUP=1) to disable.
$Cleanup = -not $NoCleanup
if ($env:HOUHUB_NO_CLEANUP -eq "1") {
    $Cleanup = $false
}

function Get-CanonicalPath([string]$Path) {
    if (-not $Path) { return "" }
    try {
        return (Resolve-Path -LiteralPath $Path -ErrorAction Stop).Path
    } catch {
        return $Path
    }
}

# Whether two PATH entries name the same folder: compared expanded, without a
# trailing backslash, ignoring case — not as substrings, since
# ...\Local\houhub is a prefix of ...\Local\houhub-server.
function Test-SameDir([string]$A, [string]$B) {
    $a = [Environment]::ExpandEnvironmentVariables($A).TrimEnd('\')
    $b = [Environment]::ExpandEnvironmentVariables($B).TrimEnd('\')
    return $a -eq $b
}

function Test-PathHasDir([string]$PathValue, [string]$Dir) {
    if (-not $PathValue) { return $false }
    foreach ($entry in $PathValue.Split(';')) {
        if ($entry -and (Test-SameDir $entry $Dir)) { return $true }
    }
    return $false
}

function Read-BinVersion([string]$BinPath) {
    if (-not (Test-Path -LiteralPath $BinPath)) { return "" }
    $stdout = Join-Path $env:TEMP ("houhub-ver-" + [Guid]::NewGuid().ToString() + ".txt")
    $stderr = Join-Path $env:TEMP ("houhub-vererr-" + [Guid]::NewGuid().ToString() + ".txt")
    try {
        $proc = Start-Process -FilePath $BinPath -ArgumentList "--version" `
            -NoNewWindow -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
        $exited = $proc.WaitForExit(3000)
        if (-not $exited) { try { $proc.Kill() } catch {} }
        if (Test-Path $stdout) {
            $line = (Get-Content $stdout -ErrorAction SilentlyContinue | Select-Object -First 1)
            if ($line) { return $line.Trim() }
        }
        return ""
    } catch {
        return ""
    } finally {
        Remove-Item $stdout -Force -ErrorAction SilentlyContinue
        Remove-Item $stderr -Force -ErrorAction SilentlyContinue
    }
}

# ── Resolve version ──

if (-not $Version) {
    Write-Host "Fetching latest release..."
    $release = Invoke-RestMethod "https://api.github.com/repos/$Repo/releases/latest"
    $Version = $release.tag_name
    if (-not $Version) {
        Write-Error "Could not determine latest version"
        exit 1
    }
}

$TargetVer = $Version -replace '^v', ''

# ── Scan PATH for houhub-server binaries that shadow the target install ──
#
# A binary "shadows" the install if it appears in PATH BEFORE the destination
# directory: that's the binary `Get-Command houhub-server` returns after install.
# Unlike install.sh (which doesn't modify PATH), this script appends
# `$InstallDir` to user PATH below when it's missing, so any pre-existing
# houhub-server in PATH ends up before the destination after install and must be
# cleaned. We therefore collect conflicts even when the destination isn't on
# PATH yet: stop the walk at the destination if present, otherwise scan to the
# end (post-install, the destination will be at the tail).

$DestBin = Join-Path $InstallDir "houhub-server.exe"
$DestBinReal = Get-CanonicalPath $DestBin
$InstallDirReal = Get-CanonicalPath $InstallDir

$PathConflicts = @()
# Earlier-on-PATH files that belong to the desktop app: reported, never removed.
$DesktopShadows = @()
$seenReal = @{}
$pathDirs = @()
if ($env:Path) { $pathDirs = $env:Path.Split(';') }
# Scan PATH for both managed binaries — a stale `houhub-mcp.exe` in an earlier
# PATH entry would be picked by the runtime's `which` fallback once
# `houhub-server.exe` was upgraded out from under it, breaking delegation in
# subtle ways. Track conflicts uniformly for cleanup.
foreach ($dir in $pathDirs) {
    if (-not $dir) { continue }
    # Match by canonical path string so the destination is recognized even when
    # the directory doesn't exist yet (e.g. first install into a fresh prefix).
    $dirReal = Get-CanonicalPath $dir
    if ($dirReal -eq $InstallDirReal) {
        break
    }
    # In the desktop app's folder only a houhub-server.exe is a server's
    # leftover: the houhub-mcp.exe and houhub-cli.exe there are the desktop
    # app's own, and so is everything in its bin\ folder.
    $desktopDir = Test-Path -LiteralPath (Join-Path $dir "houhub.exe") -PathType Leaf
    $desktopBin = Test-DesktopBinDir $dir
    foreach ($name in $ScannedBins) {
        foreach ($leaf in @("$name.exe", $name)) {
            $bin = Join-Path $dir $leaf
            if (Test-Path -LiteralPath $bin -PathType Leaf) {
                $real = Get-CanonicalPath $bin
                if ($seenReal.ContainsKey($real)) { continue }
                $seenReal[$real] = $true
                if ($desktopBin -or ($desktopDir -and $name -ne "houhub-server")) {
                    if ($name -eq "houhub-cli") { $DesktopShadows += $bin }
                    continue
                }
                $PathConflicts += $bin
            }
        }
    }
}

# What does `houhub-server` actually resolve to in the current PATH?
$ActiveBin = ""
$resolved = Get-Command houhub-server -ErrorAction SilentlyContinue
if ($resolved) { $ActiveBin = $resolved.Source }

# ── Version detection — prefer the binary the user actually invokes ──

$VersionCheckBin = ""
if ($ActiveBin -and (Test-Path -LiteralPath $ActiveBin)) {
    $VersionCheckBin = $ActiveBin
} elseif (Test-Path -LiteralPath $DestBin) {
    $VersionCheckBin = $DestBin
}

$CurrentVersion = ""
$WasRunning = $false
if ($VersionCheckBin) {
    $CurrentVersion = Read-BinVersion $VersionCheckBin
}

# Only short-circuit when the active binary is up to date AND the destination
# itself has it AND no other PATH entries shadow it.
if ($CurrentVersion -and ($CurrentVersion -eq $TargetVer) `
        -and ($PathConflicts.Count -eq 0) `
        -and (Test-Path -LiteralPath $DestBin)) {
    Write-Host "houhub-server is already at version $TargetVer, nothing to do."
    exit 0
}

if ($CurrentVersion) {
    Write-Host "Upgrading houhub-server: $CurrentVersion -> $TargetVer..."
} else {
    Write-Host "Installing houhub-server $Version (windows/x64)..."
}

# ── Warn about houhub-server binaries shadowing the target install ──

if ($PathConflicts.Count -gt 0) {
    Write-Host ""
    Write-Host "Found other houhub-server binaries in PATH that may shadow ${DestBin}:"
    foreach ($c in $PathConflicts) {
        if ((Split-Path -Leaf $c) -like "houhub-cli*") {
            # Only removed if this release ships a houhub-cli (known once extracted).
            Write-Host "  - $c  (removed if this release includes houhub-cli)"
            continue
        }
        $cv = Read-BinVersion $c
        if ($cv) {
            Write-Host "  - $c  (version $cv)"
        } else {
            Write-Host "  - $c"
        }
    }
    if ($Cleanup) {
        Write-Host "These will be removed after installation. Pass -NoCleanup to keep them."
    } else {
        Write-Host "Keeping them (-NoCleanup). You may need to remove them manually so that"
        Write-Host "typing 'houhub-server' runs the new install at $DestBin."
    }
    Write-Host ""
}

# ── Stop running service before upgrade ──
#
# houhub-mcp.exe is the stdio MCP companion spawned per ACP session.
# On Windows, Copy-Item -Force fails with a sharing violation if the
# target .exe is currently running (the OS holds an exclusive write
# lock on executable images), and Remove-Item fails the same way. Stop
# what runs from the files this script replaces or removes — and only
# that: the desktop app runs a houhub-mcp.exe and a houhub-computer-helper.exe
# of its own, from its own folder. A process whose path cannot be read
# (another user's, an elevated one) is left alone; Stop-Process could not
# stop it either.

$Changing = @(
    (Join-Path $InstallDir "houhub-server.exe"),
    (Join-Path $InstallDir "houhub-mcp.exe"),
    (Join-Path $InstallDir "houhub-computer-helper.exe"),
    (Join-Path (Join-Path $InstallDir "houhub-speech") "houhub-speech.exe")
)
if ($Cleanup) {
    # A houhub-cli is never stopped for this: a run in progress is the user's.
    # One in use is moved aside instead (see the install below).
    $Changing += @($PathConflicts | Where-Object { (Split-Path -Leaf $_) -notlike "houhub-cli*" })
    if ($MoveFrom) { $Changing += (Join-Path $MoveFrom "houhub-server.exe") }
}
$Changing = @($Changing | ForEach-Object {
    [System.IO.Path]::GetFullPath($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($_))
})

# The processes named $Name that run one of the files in $Changing. Their
# paths come from CIM, which reads every process's, whatever this
# PowerShell's bitness: a 32-bit one cannot read a 64-bit process's own
# `Path`. Where CIM cannot be had, Get-Process reads what it can. On some
# machines a WMI query never returns, so CIM gets a time limit, and once it
# has failed it is not asked again.
$script:CimWorks = $true
function Get-RunningFrom([string]$Name) {
    if ($script:CimWorks) {
        try {
            $running = @(Get-CimInstance Win32_Process -Filter "Name = '$Name.exe'" -OperationTimeoutSec 15 -ErrorAction Stop |
                Where-Object {
                    $_.ExecutablePath -and ($Changing -contains [System.IO.Path]::GetFullPath($_.ExecutablePath))
                })
            return @($running | ForEach-Object { Get-Process -Id $_.ProcessId -ErrorAction SilentlyContinue })
        } catch {
            $script:CimWorks = $false
        }
    }
    return @(Get-Process -Name $Name -ErrorAction SilentlyContinue | Where-Object {
        $path = $null
        try { $path = $_.Path } catch {}
        $path -and ($Changing -contains [System.IO.Path]::GetFullPath($path))
    })
}

$ServerProcesses = Get-RunningFrom "houhub-server"
if ($ServerProcesses) {
    Write-Host "Stopping running houhub-server process(es)..."
    $WasRunning = $true
    $ServerProcesses | Stop-Process -Force
    Start-Sleep -Seconds 2
    # Verify stopped
    $StillRunning = Get-RunningFrom "houhub-server"
    if ($StillRunning) {
        $StillRunning | Stop-Process -Force
        Start-Sleep -Seconds 1
    }
    Write-Host "houhub-server stopped."
}

# houhub-computer-helper.exe exits with the houhub-server that started it, but
# not necessarily before the copy below; it holds its file the same way.
# Stopped with the cua-driver it runs (`taskkill /T`).
$HelperProcesses = Get-RunningFrom "houhub-computer-helper"
if ($HelperProcesses) {
    Write-Host "Stopping running houhub-computer-helper process(es)..."
    foreach ($p in $HelperProcesses) {
        try { & taskkill.exe /F /T /PID $p.Id 2>$null | Out-Null } catch {}
    }
    Start-Sleep -Seconds 1
}

# houhub-speech.exe, voice input's engine, likewise ends with its houhub-server,
# and holds its libraries until it has.
$SpeechProcesses = Get-RunningFrom "houhub-speech"
if ($SpeechProcesses) {
    Write-Host "Stopping running houhub-speech process(es)..."
    $SpeechProcesses | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1
}

$McpProcesses = Get-RunningFrom "houhub-mcp"
if ($McpProcesses) {
    Write-Host "Stopping running houhub-mcp companion process(es)..."
    $McpProcesses | Stop-Process -Force
    Start-Sleep -Seconds 1
    $StillRunning = Get-RunningFrom "houhub-mcp"
    if ($StillRunning) {
        $StillRunning | Stop-Process -Force
        Start-Sleep -Seconds 1
    }
}

# ── Download and extract ──

$Url = "https://github.com/$Repo/releases/download/$Version/$Artifact.zip"
$TmpDir = Join-Path $env:TEMP "houhub-install-$(Get-Random)"
New-Item -ItemType Directory -Force -Path $TmpDir | Out-Null
$ZipPath = Join-Path $TmpDir "$Artifact.zip"
# Two paths per Join-Path: Windows PowerShell 5.1 takes no third (it has no
# -AdditionalChildPath), and under "Stop" a third aborts the script.
$ArtifactDir = Join-Path $TmpDir $Artifact

Write-Host "Downloading $Url..."
try {
    Invoke-WebRequest -Uri $Url -OutFile $ZipPath -UseBasicParsing
} catch {
    Write-Error "Download failed. Check that version $Version exists and has a $Artifact asset."
    exit 1
}

Write-Host "Extracting..."
Expand-Archive -Path $ZipPath -DestinationPath $TmpDir -Force

# ── Install ──
#
# Verify both binaries are present in the archive BEFORE writing anything
# to InstallDir. Without the companion, delegation degrades silently on
# every new ACP session — fail fast instead.

New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null

foreach ($name in $ManagedBins) {
    $src = Join-Path $ArtifactDir "$name.exe"
    if (-not (Test-Path $src)) {
        Write-Error "$name.exe not found in archive $Artifact.zip: the release is incomplete, please report it."
        exit 1
    }
}
# houhub-cli.exe: the command-line client (`houhub-cli run …`), installed when
# the release ships it. A running exe cannot be replaced, but it can be
# renamed: the current one is moved aside to `houhub-cli.exe.old-<time>` FIRST —
# before any file is changed, so a failure leaves the old install whole — and
# a CLI in the middle of a run (the user's) keeps going from the renamed file.
# Asides no longer in use are deleted below, now and on later installs.
$CliSrc = Join-Path $ArtifactDir "houhub-cli.exe"
$CliDst = Join-Path $InstallDir "houhub-cli.exe"
$CliStatus = "absent"
$CliAside = ""
if (Test-Path -LiteralPath $CliDst -PathType Leaf) {
    $CliAside = Join-Path $InstallDir "houhub-cli.exe.old-$(Get-Date -Format yyyyMMddHHmmssfff)"
    try {
        Rename-Item -LiteralPath $CliDst -NewName (Split-Path -Leaf $CliAside) -ErrorAction Stop
    } catch {
        $why = $_.Exception.Message
        $users = @()
        if ($script:CimWorks) {
            try {
                $users = @(Get-CimInstance Win32_Process -Filter "Name = 'houhub-cli.exe'" -OperationTimeoutSec 15 -ErrorAction Stop |
                    Where-Object { $_.ExecutablePath -and ([System.IO.Path]::GetFullPath($_.ExecutablePath) -eq [System.IO.Path]::GetFullPath($CliDst)) } |
                    ForEach-Object { $_.ProcessId })
            } catch {}
        }
        $who = if ($users.Count -gt 0) { " (in use by PID $($users -join ', '))" } else { "" }
        $stopped = if ($WasRunning) { " houhub-server was stopped for the upgrade: start it again." } else { "" }
        Write-Error "Cannot move $CliDst aside to replace it$who, so no file was changed. Let that houhub-cli finish, then run the installer again.$stopped $why"
        exit 1
    }
    $CliStatus = "removed"
}

try {
    foreach ($name in $ManagedBins) {
        $src = Join-Path $ArtifactDir "$name.exe"
        $dst = Join-Path $InstallDir "$name.exe"
        Copy-Item $src -Destination $dst -Force
    }
    if (Test-Path -LiteralPath $CliSrc -PathType Leaf) {
        Copy-Item $CliSrc -Destination $CliDst -Force
        $CliStatus = "installed"
    }
} catch {
    # The install stops here: the houhub-cli moved aside goes back in place.
    if ($CliAside -and -not (Test-Path -LiteralPath $CliDst)) {
        Rename-Item -LiteralPath $CliAside -NewName "houhub-cli.exe" -ErrorAction SilentlyContinue
    }
    throw
}
# Without a houhub-cli in this release (a downgrade) the one moved aside above
# stays removed: a newer CLI would talk to an older server.
Get-ChildItem -LiteralPath $InstallDir -Filter "houhub-cli.exe.old-*" -ErrorAction SilentlyContinue |
    ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue }
# houhub-computer-helper.exe: computer use, which houhub-server offers only when
# started with HOUHUB_COMPUTER_USE=1 in a desktop session. Installed when the
# release ships it (older ones do not).
$HelperSrc = Join-Path $ArtifactDir "houhub-computer-helper.exe"
if (Test-Path $HelperSrc) {
    Copy-Item $HelperSrc -Destination (Join-Path $InstallDir "houhub-computer-helper.exe") -Force
}

# Re-canonicalize destination now that the file exists. Pre-install canon may
# leave the final non-existent component unresolved, which would mis-compare
# against the post-install Get-Command result.
$DestBinReal = Get-CanonicalPath $DestBin

# Install web assets
$WebSrc = Join-Path $ArtifactDir "web"
$WebDir = Join-Path $InstallDir "web"
if (Test-Path $WebSrc) {
    Write-Host "Installing web assets to $WebDir..."
    if (Test-Path $WebDir) { Remove-Item $WebDir -Recurse -Force }
    Copy-Item $WebSrc -Destination $WebDir -Recurse
}

# houhub-speech\: voice input's engine, the program and the libraries it loads
# from its own folder, when the release ships it. Replaced whole, since the
# engine loads every backend library it finds there and would load an old one
# too; a release without it (a downgrade) has no use for the one left there.
$SpeechSrc = Join-Path $ArtifactDir "houhub-speech"
$SpeechDir = Join-Path $InstallDir "houhub-speech"
$SpeechInstalled = $false
if (Test-Path -LiteralPath $SpeechDir) { Remove-Item -LiteralPath $SpeechDir -Recurse -Force }
if (Test-Path -LiteralPath $SpeechSrc -PathType Container) {
    Copy-Item -LiteralPath $SpeechSrc -Destination $SpeechDir -Recurse
    $SpeechInstalled = $true
}

# ── Add to PATH ──

$UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
if (-not (Test-PathHasDir $UserPath $InstallDir)) {
    [Environment]::SetEnvironmentVariable("Path", "$UserPath;$InstallDir", "User")
    Write-Host "Added $InstallDir to user PATH (restart terminal to take effect)"
}
# Mirror the change into the current process so the post-install verification
# below can resolve `houhub-server`. Without this, the first-time install would
# always exit non-zero on Windows because Get-Command runs against the in-process
# $env:Path that does not yet include $InstallDir.
if (-not (Test-PathHasDir $env:Path $InstallDir)) {
    $env:Path = "$env:Path;$InstallDir"
}

# ── Cleanup ──

Remove-Item $TmpDir -Recurse -Force -ErrorAction SilentlyContinue

# ── Remove shadowing binaries from earlier PATH entries ──

$ExitStatus = 0

# Without a houhub-cli in this release there is nothing a stale one shadows.
if ($CliStatus -ne "installed") {
    $PathConflicts = @($PathConflicts | Where-Object { (Split-Path -Leaf $_) -notlike "houhub-cli*" })
}

if ($Cleanup -and $PathConflicts.Count -gt 0) {
    Write-Host ""
    Write-Host "Removing stale houhub-server binaries..."
    foreach ($c in $PathConflicts) {
        try {
            Remove-Item -LiteralPath $c -Force -ErrorAction Stop
            Write-Host "  removed $c"
        } catch {
            $why = $_.Exception.Message
            # A houhub-cli still running: out of the way by name, gone once it ends.
            $moved = $false
            if ((Split-Path -Leaf $c) -like "houhub-cli*") {
                try {
                    Rename-Item -LiteralPath $c -NewName "$(Split-Path -Leaf $c).old-$(Get-Date -Format yyyyMMddHHmmssfff)" -ErrorAction Stop
                    Write-Host "  moved $c aside (still running; delete the .old file once it ends)"
                    $moved = $true
                } catch {}
            }
            if (-not $moved) {
                Write-Host "  failed to remove $c (remove it manually so 'houhub-server' resolves to the new install): $why"
                $ExitStatus = 1
            }
        }
    }
}

if ($CliStatus -eq "installed" -and $DesktopShadows.Count -gt 0) {
    Write-Host ""
    Write-Host "Kept (they belong to the houhub desktop app, and come before $InstallDir on PATH):"
    foreach ($c in $DesktopShadows) {
        Write-Host "  $c  (typing 'houhub-cli' runs this one, the same program)"
    }
}

# ── Move out of the desktop app's folder ──
#
# The server an earlier version of this script installed in $MoveFrom, the
# desktop app's folder, now lives in $InstallDir. Of what is left there only
# houhub-server.exe is the server's: houhub-mcp.exe, houhub-computer-helper.exe
# and web\ are the desktop app's. The folder went on the user PATH for the
# server, and comes off it.

if ($MoveFrom) {
    $OldBin = Join-Path $MoveFrom "houhub-server.exe"
    if ($Cleanup) {
        if (Test-Path -LiteralPath $OldBin) {
            try {
                Remove-Item -LiteralPath $OldBin -Force -ErrorAction Stop
                Write-Host "  removed $OldBin"
            } catch {
                Write-Host "  failed to remove $OldBin (remove it manually): $($_.Exception.Message)"
                $ExitStatus = 1
            }
        }
        $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
        if (Test-PathHasDir $UserPath $MoveFrom) {
            $Kept = @($UserPath.Split(';') | Where-Object { $_ -and -not (Test-SameDir $_ $MoveFrom) })
            [Environment]::SetEnvironmentVariable("Path", ($Kept -join ';'), "User")
            Write-Host "Removed $MoveFrom from user PATH"
        }
        $env:Path = (@($env:Path.Split(';') | Where-Object { $_ -and -not (Test-SameDir $_ $MoveFrom) }) -join ';')
    } else {
        Write-Host "Keeping $OldBin (-NoCleanup); remove it so 'houhub-server' runs the new install."
    }
    Write-Host ""
    Write-Host "houhub-server moved from $MoveFrom to ${InstallDir}: the houhub desktop app is installed"
    Write-Host "in $MoveFrom, and the two would keep replacing each other's files."
    Write-Host "If a service, scheduled task or shortcut starts $OldBin, or HOUHUB_STATIC_DIR"
    Write-Host "points to $MoveFrom\web, point it at $InstallDir instead."
}

# ── Restart service if it was running ──

if ($WasRunning) {
    Write-Host ""
    Write-Host "Note: houhub-server was stopped for the upgrade."
    Write-Host "Please restart it manually to ensure your environment variables (HOUHUB_PORT, HOUHUB_TOKEN, etc.) are preserved:"
    Write-Host "  `$env:HOUHUB_STATIC_DIR=`"$WebDir`"; houhub-server"
}

# ── Done ──

$InstalledVer = ""
try {
    $InstalledVer = (& (Join-Path $InstallDir "houhub-server.exe") --version 2>$null).Trim()
} catch {}
if (-not $InstalledVer) { $InstalledVer = $TargetVer }

Write-Host ""
Write-Host "houhub-server installed to $InstallDir\houhub-server.exe"
Write-Host "houhub-mcp    installed to $InstallDir\houhub-mcp.exe"
if ($CliStatus -eq "installed") {
    Write-Host "houhub-cli    installed to $CliDst"
} elseif ($CliStatus -eq "removed") {
    Write-Host "houhub-cli    removed: this release has none"
}
if ($SpeechInstalled) {
    Write-Host "houhub-speech installed to $SpeechDir\"
}
Write-Host "Version: $InstalledVer"

# Final smoke: houhub-mcp.exe must exist next to houhub-server.exe so the
# runtime's `locate_houhub_mcp_binary()` exe-sibling lookup hits. A failure
# here means the zip was malformed or a previous Copy-Item was silently
# blocked — surface it loudly rather than ship a half-broken install.
$McpPath = Join-Path $InstallDir "houhub-mcp.exe"
if (-not (Test-Path -LiteralPath $McpPath)) {
    Write-Host ""
    Write-Host "Error: $McpPath missing after install."
    Write-Host "       Delegation (sub-agent tooling) will not work. Re-run the installer."
    $ExitStatus = 1
}

# Verify the user's `houhub-server` command actually resolves to the new binary.
$ActiveBinAfter = ""
$resolvedAfter = Get-Command houhub-server -ErrorAction SilentlyContinue
if ($resolvedAfter) { $ActiveBinAfter = $resolvedAfter.Source }
$ActiveBinAfterReal = Get-CanonicalPath $ActiveBinAfter

if (-not $ActiveBinAfter) {
    Write-Host ""
    Write-Host "Note: $InstallDir is not on the current session's PATH."
    Write-Host "Open a new terminal (PATH was just updated) or run:"
    Write-Host "  `$env:Path = `"$InstallDir;`$env:Path`""
    $ExitStatus = 1
} elseif ($ActiveBinAfterReal -ne $DestBinReal) {
    Write-Host ""
    Write-Host "Warning: typing 'houhub-server' still runs $ActiveBinAfter, not $DestBin."
    Write-Host "Another binary earlier in PATH is shadowing the new install. To fix, either:"
    Write-Host "  - re-run without -NoCleanup (the default removes shadowing binaries), or"
    Write-Host "  - remove the stale binary manually: Remove-Item '$ActiveBinAfter', or"
    Write-Host "  - put $InstallDir before its directory in PATH."
    $ExitStatus = 1
}

Write-Host ""
Write-Host "Quick start:"
Write-Host "  `$env:HOUHUB_STATIC_DIR=`"$WebDir`"; houhub-server"
Write-Host ""
Write-Host "Or with custom settings:"
Write-Host "  `$env:HOUHUB_PORT=`"3080`"; `$env:HOUHUB_TOKEN=`"your-secret`"; `$env:HOUHUB_STATIC_DIR=`"$WebDir`"; houhub-server"

exit $ExitStatus
