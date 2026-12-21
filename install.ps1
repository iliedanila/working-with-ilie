# Links each agent's global files to this repository, so one copy feeds them all.
# Safe to run again. A real file already in a link's place is moved to
# ~/.working-with-ilie-backup/<time>/ first, never deleted.
param(
    [string]$HomeDir = $env:USERPROFILE
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$Repo = [System.IO.Path]::GetFullPath($PSScriptRoot).TrimEnd('\')
$HomeRoot = [System.IO.Path]::GetFullPath($HomeDir).TrimEnd('\')
$HomePrefix = $HomeRoot + '\'
$Copilot = if ($env:COPILOT_HOME) {
    [System.IO.Path]::GetFullPath($env:COPILOT_HOME).TrimEnd('\')
} else {
    Join-Path $HomeRoot ".copilot"
}
$CopilotPrefix = $Copilot + '\'
$Backup = Join-Path $HomeRoot (".working-with-ilie-backup\" + (Get-Date -Format "yyyyMMdd-HHmmss"))
$script:CanCreateSymLink = $false

function New-SymLink {
    param(
        [Parameter(Mandatory = $true)][string]$LinkPath,
        [Parameter(Mandatory = $true)][string]$TargetPath,
        [switch]$Directory
    )

    # Use cmd.exe mklink so Developer Mode works in Windows PowerShell 5.1
    # (PowerShell 5.1's New-Item -ItemType SymbolicLink requires elevation even with Developer Mode).
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "cmd.exe"
    $psi.Arguments = if ($Directory) {
        '/d /c mklink /D "%WWI_LINK%" "%WWI_TARGET%" 2>&1'
    } else {
        '/d /c mklink "%WWI_LINK%" "%WWI_TARGET%" 2>&1'
    }
    $psi.EnvironmentVariables["WWI_LINK"] = $LinkPath
    $psi.EnvironmentVariables["WWI_TARGET"] = $TargetPath
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true

    $proc = [System.Diagnostics.Process]::Start($psi)
    $output = $proc.StandardOutput.ReadToEnd()
    $proc.WaitForExit()
    if ($proc.ExitCode -ne 0) {
        throw $output.Trim()
    }
}

function Assert-CanCreateSymLink {
    if ($script:CanCreateSymLink) {
        return
    }

    $probeTarget = Join-Path $Repo "global-rules.md"
    $probeLink = Join-Path ([System.IO.Path]::GetTempPath()) ("working-with-ilie-probe-" + [guid]::NewGuid().ToString("N"))
    try {
        New-SymLink -LinkPath $probeLink -TargetPath $probeTarget
        $script:CanCreateSymLink = $true
    } catch {
        [Console]::Error.WriteLine("Cannot create symbolic links. Turn on Developer Mode in Windows Settings, or run this script from PowerShell as Administrator.")
        [Console]::Error.WriteLine($_.Exception.Message)
        exit 1
    } finally {
        if ([System.IO.File]::Exists($probeLink)) {
            [System.IO.File]::Delete($probeLink)
        }
    }
}

function Set-AgentLink {
    param(
        [Parameter(Mandatory = $true)][string]$RelativeSource,
        [Parameter(Mandatory = $true)][string]$Target
    )

    $source = [System.IO.Path]::GetFullPath((Join-Path $Repo $RelativeSource)).TrimEnd('\')
    if (-not (Test-Path -LiteralPath $source)) {
        throw "Source not found: $source"
    }
    $isDir = (Get-Item -LiteralPath $source -Force).PSIsContainer
    $targetPath = [System.IO.Path]::GetFullPath($Target).TrimEnd('\')

    $targetParent = [System.IO.Path]::GetDirectoryName($targetPath)

    $existing = Get-Item -LiteralPath $targetPath -Force -ErrorAction SilentlyContinue
    if ($existing -and $existing.LinkType -eq "SymbolicLink" -and ($existing.PSIsContainer -eq $isDir)) {
        $targets = @($existing.Target | Where-Object { $_ })
        if ($targets.Count -gt 0) {
            $rawTarget = $targets[0]
            $resolvedTarget = if ([System.IO.Path]::IsPathRooted($rawTarget)) {
                [System.IO.Path]::GetFullPath($rawTarget)
            } else {
                [System.IO.Path]::GetFullPath((Join-Path $targetParent $rawTarget))
            }
            if ($resolvedTarget.TrimEnd('\') -ieq $source) {
                Write-Host "already linked: $targetPath"
                return
            }
        }
    }

    Assert-CanCreateSymLink

    [System.IO.Directory]::CreateDirectory($targetParent) | Out-Null

    $backupDest = $null
    if ($existing) {
        [System.IO.Directory]::CreateDirectory($Backup) | Out-Null
        $rel = if ($targetPath.StartsWith($HomePrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
            $targetPath.Substring($HomePrefix.Length)
        } elseif ($targetPath.StartsWith($CopilotPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
            "copilot\" + $targetPath.Substring($CopilotPrefix.Length)
        } else {
            [System.IO.Path]::GetFileName($targetPath)
        }
        $backupDest = Join-Path $Backup ($rel -replace '[\\/:]', '__')
        Move-Item -LiteralPath $targetPath -Destination $backupDest
        Write-Host "moved the old file to ${Backup}: $targetPath"
    }

    try {
        New-SymLink -LinkPath $targetPath -TargetPath $source -Directory:$isDir
    } catch {
        if ($backupDest -and (Get-Item -LiteralPath $backupDest -Force -ErrorAction SilentlyContinue)) {
            Move-Item -LiteralPath $backupDest -Destination $targetPath
        }
        throw
    }

    Write-Host "linked: $targetPath -> $source"
}

# The rules every agent reads in every project.
Set-AgentLink "global-rules.md" (Join-Path $HomeRoot ".claude\CLAUDE.md")
Set-AgentLink "global-rules.md" (Join-Path $HomeRoot ".codex\AGENTS.md")
Set-AgentLink "global-rules.md" (Join-Path $HomeRoot ".gemini\GEMINI.md")

# Claude Code's personal agent and skill.
Set-AgentLink "claude\agents\architect.md" (Join-Path $HomeRoot ".claude\agents\architect.md")
Set-AgentLink "claude\skills\setup-pipeline" (Join-Path $HomeRoot ".claude\skills\setup-pipeline")

# Antigravity (App and CLI): native subagent frontmatter + shared skill.
Set-AgentLink "antigravity\agents\architect.md" (Join-Path $HomeRoot ".gemini\config\agents\architect.md")
Set-AgentLink "claude\skills\setup-pipeline" (Join-Path $HomeRoot ".gemini\config\skills\setup-pipeline")

# Codex: shared skill (Codex has no global custom-subagents folder).
Set-AgentLink "claude\skills\setup-pipeline" (Join-Path $HomeRoot ".codex\skills\setup-pipeline")

# The GitHub Copilot app (and Copilot CLI): the same rules, agent and skill.
# Copilot reads the agent's Claude tool names as its own (Read is its view tool).
Set-AgentLink "global-rules.md" (Join-Path $Copilot "copilot-instructions.md")
Set-AgentLink "claude\agents\architect.md" (Join-Path $Copilot "agents\architect.agent.md")
Set-AgentLink "claude\skills\setup-pipeline" (Join-Path $Copilot "skills\setup-pipeline")
