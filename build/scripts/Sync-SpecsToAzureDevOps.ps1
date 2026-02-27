<#
.SYNOPSIS
    Syncs Speckit artifacts (specs, plans, tasks) to Azure DevOps work items.

.DESCRIPTION
    This script reads spec.md, plan.md, and tasks.md files from the specs/ directory
    and creates or updates corresponding work items in Azure DevOps:
    - spec.md → Feature
    - plan.md → Product Backlog Items (PBIs)
    - tasks.md → Tasks

    The script maintains stable IDs using tags to avoid duplicates.

.PARAMETER Organization
    Azure DevOps organization name (e.g., 'your-org')

.PARAMETER Project
    Azure DevOps project name (e.g., 'YourProject')

.PARAMETER PAT
    Personal Access Token with Work Items (Read, Write, & Manage) permissions

.EXAMPLE
    .\Sync-SpecsToAzureDevOps.ps1 -Organization "your-org" -Project "YourProject" -PAT "your-pat-here"
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Organization,

    [Parameter(Mandatory = $true)]
    [string]$Project,

    [Parameter(Mandatory = $true)]
    [string]$PAT
)

$ErrorActionPreference = 'Stop'
$BaseUri = "https://dev.azure.com/$Organization/$Project/_apis"
$ApiVersion = "7.0"

# Create authentication headers
$Token = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$PAT"))

# Headers for JSON Patch operations (create/update work items)
$Headers = @{
    Authorization  = "Basic $Token"
    'Content-Type' = 'application/json-patch+json'
}

# Headers for WIQL queries (search work items)
$HeadersWiql = @{
    Authorization  = "Basic $Token"
    'Content-Type' = 'application/json'
}

#region Helper Functions

function Write-Log {
    param(
        [string]$Message,
        [ValidateSet('Info', 'Success', 'Warning', 'Error')]
        [string]$Level = 'Info'
    )

    $colors = @{
        Info    = 'Cyan'
        Success = 'Green'
        Warning = 'Yellow'
        Error   = 'Red'
    }

    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    Write-Host "[$timestamp] [$Level] $Message" -ForegroundColor $colors[$Level]
}

function Get-WorkItemByTag {
    param(
        [string]$Tag,
        [string]$WorkItemType
    )

    try {
        Write-Verbose "Searching for work item with tag: $Tag, type: $WorkItemType"

        $wiqlQuery = @{
            query = "SELECT [System.Id], [System.Title], [System.Tags] FROM WorkItems WHERE [System.Tags] CONTAINS '$Tag' AND [System.WorkItemType] = '$WorkItemType' AND [System.TeamProject] = '$Project'"
        } | ConvertTo-Json

        Write-Verbose "WIQL Query: $($wiqlQuery)"

        $uri = "$BaseUri/wit/wiql?api-version=$ApiVersion"
        $result = Invoke-RestMethod -Uri $uri -Method Post -Headers $HeadersWiql -Body $wiqlQuery

        Write-Verbose "WIQL returned $($result.workItems.Count) work items"

        if ($result.workItems.Count -gt 0) {
            $workItemId = $result.workItems[0].id
            Write-Log "Found existing work item #$workItemId for tag '$Tag'" -Level Info
            return $workItemId
        }

        Write-Verbose "No existing work item found for tag '$Tag'"
        return $null
    }
    catch {
        Write-Log "Error querying work item by tag '$Tag': $($_.Exception.Message)" -Level Error
        if ($_.ErrorDetails.Message) {
            Write-Log "API Response: $($_.ErrorDetails.Message)" -Level Error
        }
        return $null
    }
}

function New-WorkItem {
    param(
        [string]$WorkItemType,
        [hashtable]$Fields,
        [string[]]$Tags,
        [int]$ParentId
    )

    try {
        $operations = @()

        # Add field operations
        foreach ($field in $Fields.GetEnumerator()) {
            $operations += @{
                op    = "add"
                path  = "/fields/$($field.Key)"
                value = $field.Value
            }
        }

        # Add tags
        if ($Tags) {
            $tagString = $Tags -join "; "
            Write-Verbose "Adding tags: $tagString"
            $operations += @{
                op    = "add"
                path  = "/fields/System.Tags"
                value = $tagString
            }
        }

        # Add parent relationship
        if ($ParentId -gt 0) {
            $operations += @{
                op    = "add"
                path  = "/relations/-"
                value = @{
                    rel = "System.LinkTypes.Hierarchy-Reverse"
                    url = "https://dev.azure.com/$Organization/$Project/_apis/wit/workItems/$ParentId"
                }
            }
        }

        $body = $operations | ConvertTo-Json -Depth 10
        $uri = "$BaseUri/wit/workitems/`$$WorkItemType`?api-version=$ApiVersion"

        Write-Verbose "Creating $WorkItemType with payload: $body"

        $result = Invoke-RestMethod -Uri $uri -Method Post -Headers $Headers -Body $body

        $createdTags = $result.fields.'System.Tags'
        Write-Log "Created $WorkItemType #$($result.id): $($result.fields.'System.Title')" -Level Success
        Write-Verbose "Created with tags: $createdTags"

        return $result.id
    }
    catch {
        Write-Log "Error creating $WorkItemType : $($_.Exception.Message)" -Level Error
        if ($_.ErrorDetails.Message) {
            Write-Log "Azure DevOps API Response: $($_.ErrorDetails.Message)" -Level Error
        }
        Write-Log "Request URI: $uri" -Level Error
        Write-Log "Request Body: $body" -Level Error
        throw
    }
}

function Update-WorkItem {
    param(
        [int]$WorkItemId,
        [hashtable]$Fields,
        [string[]]$Tags
    )

    try {
        $operations = @()

        # Update fields
        foreach ($field in $Fields.GetEnumerator()) {
            $operations += @{
                op    = "replace"
                path  = "/fields/$($field.Key)"
                value = $field.Value
            }
        }

        # Update tags
        if ($Tags) {
            $tagString = $Tags -join "; "
            $operations += @{
                op    = "replace"
                path  = "/fields/System.Tags"
                value = $tagString
            }
        }

        $body = $operations | ConvertTo-Json -Depth 10
        $uri = "$BaseUri/wit/workitems/$WorkItemId`?api-version=$ApiVersion"

        $result = Invoke-RestMethod -Uri $uri -Method Patch -Headers $Headers -Body $body
        Write-Log "Updated work item #$WorkItemId" -Level Success

        return $result.id
    }
    catch {
        Write-Log "Error updating work item #$WorkItemId : $($_.Exception.Message)" -Level Error
        throw
    }
}

function Parse-SpecFile {
    param([string]$Path)

    if (-not (Test-Path $Path)) {
        return $null
    }

    $content = Get-Content $Path -Raw

    # Extract feature ID from path (e.g., specs/001-feature-name/spec.md)
    $featureId = ($Path -split '[/\\]')[-2]

    # Extract title (first H1)
    if ($content -match '^#\s+(.+)$') {
        $title = $Matches[1] -replace 'Feature Specification:\s*', ''
    }
    else {
        $title = $featureId
    }

    # Build description from metadata and PBI summaries
    $description = ""

    # Extract Input/User Description
    if ($content -match '\*\*Input\*\*:\s*(.+)') {
        $userInput = $Matches[1].Trim()
        $description += "$userInput`n`n"
    }

    # Extract Status
    if ($content -match '\*\*Status\*\*:\s*(.+)') {
        $status = $Matches[1].Trim()
        $description += "**Status**: $status`n`n"
    }

    # Extract PBI summaries (first paragraph of each PBI)
    $description += "**Product Backlog Items:**`n`n"
    $pbiMatches = [regex]::Matches($content, '(?m)^### Product Backlog Item \d+ - (.+?) \(Priority: (P\d+)\)\s*\n\s*\n(.+?)(?=\n\n\*\*)')

    foreach ($match in $pbiMatches) {
        $pbiTitle = $match.Groups[1].Value.Trim()
        $priority = $match.Groups[2].Value.Trim()
        $pbiSummary = $match.Groups[3].Value.Trim()

        # Limit summary to first 150 characters
        if ($pbiSummary.Length -gt 150) {
            $pbiSummary = $pbiSummary.Substring(0, 150) + "..."
        }

        $description += "- **[$priority] $pbiTitle**: $pbiSummary`n"
    }

    return @{
        FeatureId   = $featureId
        Title       = $title
        Description = $description.Trim()
    }
}

function Parse-PlanFile {
    param([string]$Path)

    if (-not (Test-Path $Path)) {
        return @()
    }

    $content = Get-Content $Path -Raw
    $pbis = @()

    # Extract PBIs (assuming each ## heading is a PBI)
    $pbiMatches = [regex]::Matches($content, '(?ms)^##\s+(.+?)\n(.+?)(?=\n##|\z)')

    foreach ($match in $pbiMatches) {
        $title = $match.Groups[1].Value.Trim()
        $description = $match.Groups[2].Value.Trim()

        # Generate stable PBI ID from title
        $pbiId = ($title -replace '\W', '-').ToLower()

        $pbis += @{
            PbiId       = $pbiId
            Title       = $title
            Description = $description
        }
    }

    return $pbis
}

function Parse-TasksFile {
    param([string]$Path)

    if (-not (Test-Path $Path)) {
        return @()
    }

    $content = Get-Content $Path -Raw
    $tasks = @()

    # Extract tasks (assuming markdown list items or ### headings)
    # Format: - [ ] Task title or ### Task title
    $taskMatches = [regex]::Matches($content, '(?m)^(?:[-*]\s+\[.\]\s+(.+)|###\s+(.+))$')

    foreach ($match in $taskMatches) {
        $title = if ($match.Groups[1].Success) { $match.Groups[1].Value } else { $match.Groups[2].Value }
        $title = $title.Trim()

        # Generate stable task ID
        $taskId = ($title -replace '\W', '-').ToLower()

        $tasks += @{
            TaskId = $taskId
            Title  = $title
        }
    }

    return $tasks
}

#endregion

#region Main Script

Write-Log "Starting sync: Specs → Azure DevOps ($Organization/$Project)" -Level Info

try {
    # Find all spec directories
    $specDirs = Get-ChildItem -Path "specs" -Directory -ErrorAction SilentlyContinue

    if (-not $specDirs) {
        Write-Log "No spec directories found in specs/" -Level Warning
        exit 0
    }

    foreach ($specDir in $specDirs) {
        Write-Log "Processing feature: $($specDir.Name)" -Level Info

        $specPath = Join-Path $specDir.FullName "spec.md"
        $planPath = Join-Path $specDir.FullName "plan.md"
        $tasksPath = Join-Path $specDir.FullName "tasks.md"

        # Parse spec.md
        $spec = Parse-SpecFile -Path $specPath
        if (-not $spec) {
            Write-Log "No spec.md found in $($specDir.Name), skipping..." -Level Warning
            continue
        }

        $featureTag = "spec:$($spec.FeatureId)"

        # Create or update Feature
        $featureId = Get-WorkItemByTag -Tag $featureTag -WorkItemType "Feature"

        $featureFields = @{
            'System.Title'        = $spec.Title
            'System.Description'  = $spec.Description
            'System.AreaPath'     = $Project
            'System.IterationPath' = $Project
        }

        if ($featureId) {
            Write-Log "Feature already exists (ID: $featureId), updating..." -Level Info
            Update-WorkItem -WorkItemId $featureId -Fields $featureFields -Tags @($featureTag)
        }
        else {
            Write-Log "Creating new Feature..." -Level Info
            $featureId = New-WorkItem -WorkItemType "Feature" -Fields $featureFields -Tags @($featureTag)
        }

        # Parse and sync PBIs
        $pbis = Parse-PlanFile -Path $planPath
        if ($pbis.Count -gt 0) {
            Write-Log "Found $($pbis.Count) PBIs to sync" -Level Info

            foreach ($pbi in $pbis) {
                $pbiTag = "pbi:$($spec.FeatureId):$($pbi.PbiId)"
                $pbiId = Get-WorkItemByTag -Tag $pbiTag -WorkItemType "Product Backlog Item"

                $pbiFields = @{
                    'System.Title'         = $pbi.Title
                    'System.Description'   = $pbi.Description
                    'System.AreaPath'      = $Project
                    'System.IterationPath' = $Project
                }

                if ($pbiId) {
                    Update-WorkItem -WorkItemId $pbiId -Fields $pbiFields -Tags @($pbiTag, $featureTag)
                }
                else {
                    $pbiId = New-WorkItem -WorkItemType "Product Backlog Item" -Fields $pbiFields -Tags @($pbiTag, $featureTag) -ParentId $featureId
                }

                # Parse and sync Tasks for this PBI
                $tasks = Parse-TasksFile -Path $tasksPath
                if ($tasks.Count -gt 0) {
                    Write-Log "Found $($tasks.Count) tasks to sync for PBI '$($pbi.Title)'" -Level Info

                    foreach ($task in $tasks) {
                        $taskTag = "task:$($spec.FeatureId):$($pbi.PbiId):$($task.TaskId)"
                        $taskId = Get-WorkItemByTag -Tag $taskTag -WorkItemType "Task"

                        $taskFields = @{
                            'System.Title'         = $task.Title
                            'System.AreaPath'      = $Project
                            'System.IterationPath' = $Project
                        }

                        if ($taskId) {
                            Update-WorkItem -WorkItemId $taskId -Fields $taskFields -Tags @($taskTag, $pbiTag, $featureTag)
                        }
                        else {
                            New-WorkItem -WorkItemType "Task" -Fields $taskFields -Tags @($taskTag, $pbiTag, $featureTag) -ParentId $pbiId | Out-Null
                        }
                    }
                }
            }
        }

        Write-Log "Completed sync for feature: $($specDir.Name)" -Level Success
    }

    Write-Log "Sync completed successfully!" -Level Success
    exit 0
}
catch {
    Write-Log "Sync failed: $($_.Exception.Message)" -Level Error
    Write-Log $_.ScriptStackTrace -Level Error
    exit 1
}

#endregion
