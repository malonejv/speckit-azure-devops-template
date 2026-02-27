#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Initializes the Speckit project template with your project-specific values.

.DESCRIPTION
    This script replaces all template placeholders with your actual project information:
    - <your-org> → Your Azure DevOps/GitHub organization
    - <your-repo> → Your repository name
    - <YourProject> → Your Azure DevOps project name
    - <path-to> → Your local path

    Run this script once after cloning the template repository.

.PARAMETER Organization
    Azure DevOps organization name (e.g., 'mycompany')

.PARAMETER Project
    Azure DevOps project name (e.g., 'MyProject')

.PARAMETER Repository
    GitHub repository name (e.g., 'my-project')

.PARAMETER LocalPath
    Local path to your repository (e.g., 'C:\Projects' or '/home/user/projects')

.PARAMETER AutoDelete
    If set, the script will delete itself after successful execution

.EXAMPLE
    .\initialize-template.ps1
    # Interactive mode - prompts for all values

.EXAMPLE
    .\initialize-template.ps1 -Organization "mycompany" -Project "MyProject" -Repository "my-project" -AutoDelete
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$Organization,

    [Parameter(Mandatory = $false)]
    [string]$Project,

    [Parameter(Mandatory = $false)]
    [string]$Repository,

    [Parameter(Mandatory = $false)]
    [string]$LocalPath,

    [Parameter(Mandatory = $false)]
    [switch]$AutoDelete
)

$ErrorActionPreference = 'Stop'

# Color output functions
function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = 'White'
    )
    Write-Host $Message -ForegroundColor $Color
}

function Write-Header {
    param([string]$Message)
    Write-Host ""
    Write-ColorOutput "============================================================================" "Cyan"
    Write-ColorOutput $Message "Cyan"
    Write-ColorOutput "============================================================================" "Cyan"
    Write-Host ""
}

function Write-Success {
    param([string]$Message)
    Write-ColorOutput "✓ $Message" "Green"
}

function Write-Warning {
    param([string]$Message)
    Write-ColorOutput "⚠ $Message" "Yellow"
}

function Write-Error {
    param([string]$Message)
    Write-ColorOutput "✗ $Message" "Red"
}

# Verify we're in the correct directory
function Test-TemplateDirectory {
    $requiredFiles = @(
        ".claude/CLAUDE.md",
        ".specify/memory/constitution.md",
        "README.md"
    )

    foreach ($file in $requiredFiles) {
        if (-not (Test-Path $file)) {
            Write-Error "Not in template root directory. Missing: $file"
            Write-Host "Please run this script from the repository root."
            exit 1
        }
    }
}

# Get user input
function Get-UserInput {
    Write-Header "Speckit Project Template Initialization"

    Write-Host "This script will configure the template with your project-specific values."
    Write-Host "Press Ctrl+C at any time to cancel."
    Write-Host ""

    # Get Organization
    if (-not $script:Organization) {
        do {
            $script:Organization = Read-Host "Azure DevOps Organization (e.g., 'mycompany')"
            if ([string]::IsNullOrWhiteSpace($script:Organization)) {
                Write-Warning "Organization cannot be empty"
            }
        } while ([string]::IsNullOrWhiteSpace($script:Organization))
    }

    # Get Project
    if (-not $script:Project) {
        do {
            $script:Project = Read-Host "Azure DevOps Project Name (e.g., 'MyProject')"
            if ([string]::IsNullOrWhiteSpace($script:Project)) {
                Write-Warning "Project name cannot be empty"
            }
        } while ([string]::IsNullOrWhiteSpace($script:Project))
    }

    # Get Repository
    if (-not $script:Repository) {
        $defaultRepo = $script:Project.ToLower() -replace '[^a-z0-9-]', '-'
        $input = Read-Host "GitHub Repository Name (default: '$defaultRepo')"
        $script:Repository = if ([string]::IsNullOrWhiteSpace($input)) { $defaultRepo } else { $input }
    }

    # Get Local Path
    if (-not $script:LocalPath) {
        $defaultPath = if ($IsWindows -or $PSVersionTable.PSVersion.Major -le 5) {
            "C:\Projects"
        } else {
            "/home/$(whoami)/projects"
        }
        $input = Read-Host "Local repository path (default: '$defaultPath')"
        $script:LocalPath = if ([string]::IsNullOrWhiteSpace($input)) { $defaultPath } else { $input }
    }

    # Confirm values
    Write-Host ""
    Write-ColorOutput "Configuration Summary:" "Yellow"
    Write-Host "  Organization:    $Organization"
    Write-Host "  Project:         $Project"
    Write-Host "  Repository:      $Repository"
    Write-Host "  Local Path:      $LocalPath"
    Write-Host ""

    $confirm = Read-Host "Continue with these values? (y/n)"
    if ($confirm -ne 'y' -and $confirm -ne 'Y') {
        Write-Host "Cancelled by user."
        exit 0
    }
}

# Replace placeholders in a file
function Update-FileContent {
    param(
        [string]$FilePath,
        [hashtable]$Replacements
    )

    if (-not (Test-Path $FilePath)) {
        return $false
    }

    try {
        $content = Get-Content $FilePath -Raw -Encoding UTF8
        $originalContent = $content
        $modified = $false

        foreach ($placeholder in $Replacements.Keys) {
            $replacement = $Replacements[$placeholder]
            if ($content -match [regex]::Escape($placeholder)) {
                $content = $content -replace [regex]::Escape($placeholder), $replacement
                $modified = $true
            }
        }

        if ($modified) {
            Set-Content -Path $FilePath -Value $content -Encoding UTF8 -NoNewline
            return $true
        }

        return $false
    }
    catch {
        Write-Warning "Failed to update ${FilePath}: $_"
        return $false
    }
}

# Process all files
function Update-AllFiles {
    param(
        [hashtable]$Replacements
    )

    Write-Header "Updating Template Files"

    # Define file patterns to process
    $filePatterns = @(
        "*.md",
        "*.ps1",
        "*.sh",
        "*.yml",
        "*.yaml",
        "*.json"
    )

    # Get all files to process
    $files = Get-ChildItem -Recurse -Include $filePatterns |
        Where-Object {
            $_.FullName -notmatch '[\\/]\.git[\\/]' -and
            $_.FullName -notmatch '[\\/]node_modules[\\/]' -and
            $_.FullName -notmatch '[\\/]\.vs[\\/]' -and
            $_.Name -ne 'initialize-template.ps1' -and
            $_.Name -ne 'initialize-template.sh'
        }

    $updatedCount = 0
    $totalCount = $files.Count

    Write-Host "Processing $totalCount files..."
    Write-Host ""

    foreach ($file in $files) {
        $relativePath = $file.FullName.Substring($PWD.Path.Length + 1)

        if (Update-FileContent -FilePath $file.FullName -Replacements $Replacements) {
            Write-Success "Updated: $relativePath"
            $updatedCount++
        }
    }

    Write-Host ""
    Write-ColorOutput "Updated $updatedCount out of $totalCount files" "Green"
}

# Create .gitignore entry for settings.local.json if it contains secrets
function Update-GitIgnore {
    Write-Header "Updating .gitignore"

    $gitignorePath = ".gitignore"
    if (Test-Path $gitignorePath) {
        $content = Get-Content $gitignorePath -Raw
        if ($content -notmatch "\.claude/settings\.local\.json") {
            Add-Content -Path $gitignorePath -Value "`n# Claude settings (may contain secrets)`n.claude/settings.local.json"
            Write-Success "Added .claude/settings.local.json to .gitignore"
        }
    }
}

# Main execution
try {
    Write-Host ""
    Write-ColorOutput "╔════════════════════════════════════════════════════════════════════╗" "Cyan"
    Write-ColorOutput "║      Speckit Project Template Initialization Script                ║" "Cyan"
    Write-ColorOutput "╚════════════════════════════════════════════════════════════════════╝" "Cyan"
    Write-Host ""

    # Step 1: Verify directory
    Test-TemplateDirectory

    # Step 2: Get user input
    Get-UserInput

    # Step 3: Prepare replacements
    $replacements = @{
        '<your-org>'                = $Organization
        '<YourProject>'             = $Project
        '<your-repo>'               = $Repository
        '<path-to>'                 = $LocalPath
        'your-org'                  = $Organization
        'YourProject'               = $Project
        'your-repo'                 = $Repository
        'your-project-secrets'      = "$Project-secrets".ToLower()
    }

    # Step 4: Update all files
    Update-AllFiles -Replacements $replacements

    # Step 5: Update .gitignore
    Update-GitIgnore

    # Step 6: Show next steps
    Write-Header "Initialization Complete!"

    Write-ColorOutput "Next Steps:" "Yellow"
    Write-Host "  1. Review the updated files to ensure everything is correct"
    Write-Host "  2. Update .specify/memory/constitution.md with your project principles"
    Write-Host "  3. Set up GitHub repository secret AZURE_DEVOPS_PAT:"
    Write-Host "     https://github.com/$Organization/$Repository/settings/secrets/actions"
    Write-Host "  4. Create Azure DevOps variable group '$Project-secrets' with AZURE_DEVOPS_PAT"
    Write-Host "  5. Create your first feature:"
    Write-Host "     git checkout main"
    Write-Host "     /speckit.specify"
    Write-Host ""

    # Step 7: Auto-delete if requested
    if ($AutoDelete) {
        Write-Host ""
        Write-ColorOutput "Auto-delete enabled. Removing initialization scripts..." "Yellow"

        $scriptsToDelete = @(
            "initialize-template.ps1",
            "initialize-template.sh"
        )

        foreach ($script in $scriptsToDelete) {
            if (Test-Path $script) {
                Remove-Item $script -Force
                Write-Success "Deleted: $script"
            }
        }

        Write-Host ""
        Write-ColorOutput "Initialization scripts have been removed." "Green"
        Write-Host "You may want to commit these changes:"
        Write-Host "  git add ."
        Write-Host "  git commit -m 'chore: initialize project from template'"
    }
    else {
        Write-Host ""
        Write-ColorOutput "Tip: Run with -AutoDelete to remove initialization scripts after completion" "Gray"
    }

    Write-Host ""
    Write-ColorOutput "════════════════════════════════════════════════════════════════════" "Green"
    Write-ColorOutput "Template initialization successful! 🎉" "Green"
    Write-ColorOutput "════════════════════════════════════════════════════════════════════" "Green"
    Write-Host ""

}
catch {
    Write-Host ""
    Write-Error "Initialization failed: $_"
    Write-Host ""
    Write-Host $_.ScriptStackTrace
    exit 1
}
