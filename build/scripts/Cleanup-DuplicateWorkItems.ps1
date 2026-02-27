<#
.SYNOPSIS
    Identifies and optionally removes duplicate work items in Azure DevOps.

.DESCRIPTION
    This script helps clean up duplicate Features, PBIs, and Tasks by finding
    work items with the same tag and allowing you to delete duplicates while
    keeping the most recent one.

.PARAMETER Organization
    Azure DevOps organization name (e.g., 'your-org')

.PARAMETER Project
    Azure DevOps project name (e.g., 'YourProject')

.PARAMETER PAT
    Personal Access Token with Work Items (Read, Write, & Manage) permissions

.PARAMETER TagPattern
    Pattern to search for tags (e.g., 'spec:001-*' or 'spec:*')

.PARAMETER DryRun
    If true, only lists duplicates without deleting them (default: true)

.EXAMPLE
    .\Cleanup-DuplicateWorkItems.ps1 -Organization "your-org" -Project "YourProject" -PAT "your-pat" -TagPattern "spec:*"
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Organization,

    [Parameter(Mandatory = $true)]
    [string]$Project,

    [Parameter(Mandatory = $true)]
    [string]$PAT,

    [Parameter(Mandatory = $false)]
    [string]$TagPattern = "spec:*",

    [Parameter(Mandatory = $false)]
    [bool]$DryRun = $true
)

$ErrorActionPreference = 'Stop'
$BaseUri = "https://dev.azure.com/$Organization/$Project/_apis"
$ApiVersion = "7.0"

# Create authentication headers
$Token = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$PAT"))

# Headers for JSON Patch operations (delete work items)
$Headers = @{
    Authorization  = "Basic $Token"
    'Content-Type' = 'application/json-patch+json'
}

# Headers for WIQL queries (search work items)
$HeadersWiql = @{
    Authorization  = "Basic $Token"
    'Content-Type' = 'application/json'
}

function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = 'White'
    )
    Write-Host $Message -ForegroundColor $Color
}

function Get-WorkItemsByTag {
    param([string]$Tag)

    try {
        # Get all work items from project (WIQL CONTAINS doesn't work well with tag prefixes)
        # We'll filter by tag pattern in PowerShell after getting results
        $wiqlQuery = @{
            query = "SELECT [System.Id], [System.Title], [System.WorkItemType], [System.Tags], [System.CreatedDate] FROM WorkItems WHERE [System.TeamProject] = '$Project' AND [System.WorkItemType] IN ('Feature', 'Product Backlog Item', 'Task') ORDER BY [System.CreatedDate] DESC"
        } | ConvertTo-Json

        $uri = "$BaseUri/wit/wiql?api-version=$ApiVersion"
        $result = Invoke-RestMethod -Uri $uri -Method Post -Headers $HeadersWiql -Body $wiqlQuery

        if ($result.workItems.Count -eq 0) {
            return @()
        }

        # Get full work item details
        $ids = $result.workItems.id -join ","
        $detailsUri = "$BaseUri/wit/workitems?ids=$ids&`$expand=all&api-version=$ApiVersion"
        $details = Invoke-RestMethod -Uri $detailsUri -Method Get -Headers $Headers

        # Filter by tag pattern in PowerShell
        $filtered = $details.value | Where-Object {
            $tags = $_.fields.'System.Tags'
            if ($tags) {
                $tagList = $tags -split "; "
                $tagList | Where-Object { $_ -like $Tag }
            }
        }

        return $filtered
    }
    catch {
        Write-ColorOutput "Error querying work items: $($_.Exception.Message)" -Color Red
        return @()
    }
}

function Remove-WorkItem {
    param([int]$WorkItemId)

    try {
        $uri = "$BaseUri/wit/workitems/$WorkItemId`?api-version=$ApiVersion"
        Invoke-RestMethod -Uri $uri -Method Delete -Headers $Headers | Out-Null
        Write-ColorOutput "  [OK] Deleted work item #$WorkItemId" -Color Green
        return $true
    }
    catch {
        Write-ColorOutput "  [ERROR] Failed to delete work item #$WorkItemId : $($_.Exception.Message)" -Color Red
        return $false
    }
}

#region Main Script

Write-ColorOutput "=== Azure DevOps Duplicate Work Item Cleanup ===" -Color Cyan
Write-ColorOutput ""
Write-ColorOutput "Organization: $Organization" -Color Gray
Write-ColorOutput "Project: $Project" -Color Gray
Write-ColorOutput "Tag Pattern: $TagPattern" -Color Gray
Write-ColorOutput "Mode: $(if ($DryRun) { 'DRY RUN (no deletions)' } else { 'LIVE (will delete duplicates)' })" -Color $(if ($DryRun) { 'Yellow' } else { 'Red' })
Write-ColorOutput ""

# Get all work items with Speckit tags
Write-ColorOutput "Searching for work items with tags matching '$TagPattern'..." -Color Cyan

$allWorkItems = Get-WorkItemsByTag -Tag $TagPattern

if ($allWorkItems.Count -eq 0) {
    Write-ColorOutput "No work items found with tag pattern '$TagPattern'" -Color Yellow
    exit 0
}

Write-ColorOutput "Found $($allWorkItems.Count) total work items" -Color Green
Write-ColorOutput ""

# Group by tag to find duplicates
$tagGroups = @{}

foreach ($wi in $allWorkItems) {
    $tags = $wi.fields.'System.Tags'
    if ($tags) {
        $tagList = $tags -split "; "
        foreach ($tag in $tagList) {
            if ($tag -like $TagPattern) {
                if (-not $tagGroups.ContainsKey($tag)) {
                    $tagGroups[$tag] = @()
                }
                $tagGroups[$tag] += $wi
            }
        }
    }
}

# Find and report duplicates
$duplicatesFound = $false

foreach ($tag in $tagGroups.Keys | Sort-Object) {
    $items = $tagGroups[$tag]

    if ($items.Count -gt 1) {
        $duplicatesFound = $true

        Write-ColorOutput "=============================================" -Color Yellow
        Write-ColorOutput "DUPLICATE: Tag '$tag' has $($items.Count) work items" -Color Yellow
        Write-ColorOutput ""

        # Sort by created date (newest first)
        $sorted = $items | Sort-Object { $_.fields.'System.CreatedDate' } -Descending

        for ($i = 0; $i -lt $sorted.Count; $i++) {
            $wi = $sorted[$i]
            $id = $wi.id
            $title = $wi.fields.'System.Title'
            $type = $wi.fields.'System.WorkItemType'
            $created = [DateTime]::Parse($wi.fields.'System.CreatedDate').ToString('yyyy-MM-dd HH:mm:ss')
            $state = $wi.fields.'System.State'

            $isKeep = $i -eq 0
            $marker = if ($isKeep) { "[KEEP]" } else { "[DELETE]" }
            $color = if ($isKeep) { "Green" } else { "Red" }

            Write-ColorOutput "  $marker #$id - $type - $title" -Color $color
            Write-ColorOutput "         Created: $created | State: $state" -Color Gray

            # Delete duplicates (keep the newest)
            if (-not $isKeep -and -not $DryRun) {
                $deleted = Remove-WorkItem -WorkItemId $id
                if ($deleted) {
                    Start-Sleep -Milliseconds 500  # Rate limiting
                }
            }
        }

        Write-ColorOutput ""
    }
}

Write-ColorOutput "=============================================" -Color Cyan

if (-not $duplicatesFound) {
    Write-ColorOutput "[SUCCESS] No duplicates found!" -Color Green
}
elseif ($DryRun) {
    Write-ColorOutput "[PREVIEW] This was a DRY RUN. No work items were deleted." -Color Yellow
    Write-ColorOutput ""
    Write-ColorOutput "To delete the duplicates, run again with: -DryRun `$false" -Color Yellow
}
else {
    Write-ColorOutput "[SUCCESS] Cleanup completed!" -Color Green
}

exit 0

#endregion
