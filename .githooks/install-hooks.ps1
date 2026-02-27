#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Installs Git hooks for this repository.

.DESCRIPTION
    This script configures Git to use custom hooks from the .githooks directory.
    This ensures all developers use the same pre-commit checks and validations.

.PARAMETER Force
    Force reinstall even if hooks are already configured

.EXAMPLE
    .\install-hooks.ps1

.EXAMPLE
    .\.githooks\install-hooks.ps1 -Force
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = 'White'
    )
    Write-Host $Message -ForegroundColor $Color
}

function Write-Success {
    param([string]$Message)
    Write-ColorOutput "✓ $Message" "Green"
}

function Write-Info {
    param([string]$Message)
    Write-ColorOutput "→ $Message" "Cyan"
}

function Write-Warning {
    param([string]$Message)
    Write-ColorOutput "⚠ $Message" "Yellow"
}

function Write-Error {
    param([string]$Message)
    Write-ColorOutput "✗ $Message" "Red"
}

# Check if we're in a git repository
if (-not (Test-Path ".git")) {
    Write-Error "Not in a Git repository root directory"
    Write-Host "Please run this script from the repository root."
    exit 1
}

Write-Host ""
Write-ColorOutput "═══════════════════════════════════════════════════════════" "Cyan"
Write-ColorOutput "  Git Hooks Installation" "Cyan"
Write-ColorOutput "═══════════════════════════════════════════════════════════" "Cyan"
Write-Host ""

# Check current hooks path
$currentHooksPath = git config --local core.hooksPath
if ($currentHooksPath -and -not $Force) {
    Write-Warning "Git hooks path is already configured: $currentHooksPath"
    Write-Host ""
    $confirm = Read-Host "Do you want to reconfigure? (y/n)"
    if ($confirm -ne 'y' -and $confirm -ne 'Y') {
        Write-Host "Installation cancelled."
        exit 0
    }
}

# Set Git hooks path to .githooks
Write-Info "Configuring Git to use .githooks directory..."
git config --local core.hooksPath .githooks

Write-Success "Git hooks path configured"

# Make hooks executable (for cross-platform compatibility)
if ($IsLinux -or $IsMacOS -or $PSVersionTable.PSVersion.Major -ge 6) {
    Write-Info "Setting executable permissions on hooks..."

    $hookFiles = Get-ChildItem -Path ".githooks" -File | Where-Object { $_.Extension -eq "" -or $_.Extension -eq ".sh" }

    foreach ($hook in $hookFiles) {
        if ($IsLinux -or $IsMacOS) {
            chmod +x $hook.FullName
        }
    }

    Write-Success "Hook permissions set"
}

Write-Host ""
Write-ColorOutput "═══════════════════════════════════════════════════════════" "Green"
Write-ColorOutput "  Git Hooks Installed Successfully!" "Green"
Write-ColorOutput "═══════════════════════════════════════════════════════════" "Green"
Write-Host ""

Write-Host "Installed hooks:"
Write-Host "  • pre-commit    - Validates code before commits"
Write-Host "  • commit-msg    - Validates commit message format"
Write-Host ""

Write-ColorOutput "The following checks will run on every commit:" "Yellow"
Write-Host "  1. Secret/token detection"
Write-Host "  2. Branch restrictions for specs/plans/tasks"
Write-Host "  3. Large file detection"
Write-Host "  4. Debugging code detection"
Write-Host "  5. Commit message format validation (Conventional Commits)"
Write-Host ""

Write-Host "To bypass hooks (NOT RECOMMENDED):"
Write-Host "  git commit --no-verify"
Write-Host ""

Write-Host "To uninstall hooks:"
Write-Host "  git config --local --unset core.hooksPath"
Write-Host ""
