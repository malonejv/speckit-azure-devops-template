# Azure Pipeline Setup: Specs Sync

> **⚠️ IMPORTANT:** Due to Azure DevOps requiring "hosted parallelism" approval (which can take days/weeks), we recommend using **GitHub Actions** instead.
>
> 👉 **See [github-actions-setup.md](github-actions-setup.md) for the recommended setup.**
>
> This document is kept for reference if you have hosted parallelism already enabled or prefer to use self-hosted agents.

This document explains how to configure the Azure Pipeline that automatically synchronizes Speckit artifacts (specs, plans, tasks) to Azure DevOps work items.

---

## Overview

**What it does:**
- Triggers automatically when `specs/**/*.md` files are pushed to `main` branch
- Reads `spec.md`, `plan.md`, and `tasks.md` from each feature directory
- Creates or updates corresponding work items in Azure DevOps:
  - `spec.md` → **Feature**
  - `plan.md` → **Product Backlog Items (PBIs)**
  - `tasks.md` → **Tasks**

**Pipeline files:**
- `.azure-pipelines/sync-specs.yml` - Pipeline definition
- `build/scripts/Sync-SpecsToAzureDevOps.ps1` - PowerShell sync script

---

## Prerequisites

1. **Azure DevOps organization**: `<your-org>`
2. **Azure DevOps project**: `YourProject`
3. **Personal Access Token (PAT)** with:
   - Scope: `Work Items (Read, Write, & Manage)`
   - Expiration: At least 1 year

---

## Setup Instructions

### Step 1: Create Personal Access Token (PAT)

1. Go to: https://dev.azure.com/<your-org>/_usersSettings/tokens
2. Click **+ New Token**
3. Configure:
   - **Name**: `<YourProject> Specs Sync`
   - **Organization**: `<your-org>`
   - **Expiration**: 1 year (or custom)
   - **Scopes**: Custom defined
     - ✅ **Work Items**: Read, write, & manage
4. Click **Create**
5. **COPY THE TOKEN** (you won't see it again!)

### Step 2: Create Variable Group

1. In Azure DevOps, go to: **Pipelines** → **Library**
2. Click **+ Variable group**
3. Configure:
   - **Variable group name**: `YourProject-secrets`
   - **Variables**:
     - Name: `AZURE_DEVOPS_PAT`
     - Value: `<paste your PAT here>`
     - **Click the lock icon** 🔒 to make it secret
4. Click **Save**

### Step 3: Grant Pipeline Access to Variable Group

1. In the variable group page, click **Pipeline permissions**
2. Click **+** and select the pipeline (or grant access to all pipelines)
3. Click **Save**

### Step 4: Create Pipeline

1. In Azure DevOps, go to: **Pipelines** → **Pipelines**
2. Click **New pipeline**
3. Select **Azure Repos Git** (or GitHub if using GitHub)
4. Select the **YourProject** repository
5. Choose **Existing Azure Pipelines YAML file**
6. Select the file: `.azure-pipelines/sync-specs.yml`
7. Click **Continue**
8. Click **Run** to test the pipeline

---

## Pipeline Behavior

### When does it run?

The pipeline triggers when:
- ✅ Commits are pushed to `main` or `master` branch
- ✅ Changes include files matching `specs/**/*.md`
- ❌ Changes are only in `specs/**/checklists/**` (excluded)

### What does it do?

1. **Checkout**: Clones the repository
2. **List changed files**: Shows which spec files changed (for debugging)
3. **Sync**: Executes `Sync-SpecsToAzureDevOps.ps1`
   - Reads all `spec.md` files in `specs/` directory
   - For each feature:
     - Creates or updates a **Feature** work item
     - Parses `plan.md` and creates/updates **PBIs** under the Feature
     - Parses `tasks.md` and creates/updates **Tasks** under each PBI
4. **Publish logs**: Uploads sync logs as build artifacts

### How are IDs maintained?

The script uses **tags** to ensure stable IDs and avoid duplicates:

- **Feature tag**: `spec:<feature-id>` (e.g., `spec:001-file-comparison-duplicates`)
- **PBI tag**: `pbi:<feature-id>:<pbi-id>` (e.g., `pbi:001-file-comparison-duplicates:folder-comparison`)
- **Task tag**: `task:<feature-id>:<pbi-id>:<task-id>`

When syncing, the script:
1. Queries Azure DevOps for existing work items with the tag
2. If found → **Updates** the work item
3. If not found → **Creates** a new work item

This ensures:
- ✅ Same spec always updates the same Feature
- ✅ No duplicate work items
- ✅ IDs persist across sync runs

---

## Testing the Pipeline

### Manual Test

1. Make a change to a spec file:
   ```bash
   # Edit a spec file
   echo "test" >> specs/001-file-comparison-duplicates/spec.md

   # Commit and push to main
   git add .
   git commit -m "chore(spec): test pipeline sync"
   git push origin main
   ```

2. Go to **Pipelines** in Azure DevOps
3. Find the running pipeline
4. Click to view logs
5. Verify:
   - ✅ Pipeline completed successfully
   - ✅ Work items were created/updated in Azure DevOps

### Verify Work Items

1. Go to **Boards** → **Work Items**
2. Search for tag: `spec:001-file-comparison-duplicates`
3. You should see:
   - 1 Feature
   - Multiple PBIs (children of Feature)
   - Multiple Tasks (children of PBIs)

---

## Troubleshooting

### Pipeline doesn't trigger

**Check:**
- Are you pushing to `main` or `master`?
- Did you modify files in `specs/**/*.md`?
- Did you exclude checklist files (`specs/**/checklists/**`)?

**Solution:**
- Review trigger configuration in `.azure-pipelines/sync-specs.yml`
- Check pipeline run history in Azure DevOps

### Error: "Variable group 'YourProject-secrets' not found"

**Cause:** Variable group not created or pipeline doesn't have access.

**Solution:**
1. Create variable group (see Step 2)
2. Grant pipeline access (see Step 3)

### Error: "401 Unauthorized"

**Cause:** PAT is invalid, expired, or doesn't have correct permissions.

**Solution:**
1. Generate a new PAT with `Work Items (Read, Write, & Manage)` scope
2. Update the `AZURE_DEVOPS_PAT` variable in the variable group
3. Re-run the pipeline

### Work items are duplicated

**Cause:** Tags are not matching correctly (script bug or manual edits).

**Solution:**
1. Manually delete duplicate work items in Azure DevOps
2. Check tags on existing work items
3. Re-run pipeline to re-sync

### Script fails to parse markdown

**Cause:** Unexpected markdown format in spec/plan/tasks files.

**Solution:**
1. Check pipeline logs for specific parsing errors
2. Ensure spec files follow the expected format:
   - `spec.md`: First `#` heading is the title
   - `plan.md`: Each `##` heading is a PBI
   - `tasks.md`: Each `- [ ]` or `###` is a task
3. Fix the markdown formatting
4. Re-run pipeline

---

## Maintenance

### Updating the PAT

PATs expire. When your PAT is about to expire:

1. Generate a new PAT (Step 1)
2. Update the variable group:
   - Go to **Pipelines** → **Library** → `YourProject-secrets`
   - Edit `AZURE_DEVOPS_PAT` variable
   - Paste the new PAT
   - Click **Save**
3. No pipeline changes needed - next run will use the new PAT

### Modifying Sync Logic

If you need to change how specs are parsed or synced:

1. Edit `build/scripts/Sync-SpecsToAzureDevOps.ps1`
2. Test locally:
   ```powershell
   .\build\scripts\Sync-SpecsToAzureDevOps.ps1 `
     -Organization "<your-org>" `
     -Project "YourProject" `
     -PAT "your-pat-here" `
     -Verbose
   ```
3. Commit and push changes
4. Pipeline will use the updated script on next run

---

## Local Testing

You can run the sync script locally for testing:

```powershell
# Navigate to repo root
cd C:\<path-to>\<your-repo>

# Run sync script
.\build\scripts\Sync-SpecsToAzureDevOps.ps1 `
  -Organization "<your-org>" `
  -Project "YourProject" `
  -PAT "your-pat-here" `
  -Verbose
```

**Note:** Use a test PAT or be careful not to commit the PAT to Git!

---

## Architecture

```
Git Push (main)
  │
  ├─ Trigger: specs/**/*.md changed
  │
  └─ Azure Pipeline
      │
      ├─ Step 1: Checkout repo
      │
      ├─ Step 2: List changed files
      │
      ├─ Step 3: Execute Sync-SpecsToAzureDevOps.ps1
      │    │
      │    ├─ Parse specs/*/spec.md → Feature data
      │    ├─ Parse specs/*/plan.md → PBI data
      │    ├─ Parse specs/*/tasks.md → Task data
      │    │
      │    ├─ Query Azure DevOps (by tags)
      │    │
      │    ├─ Create or Update Work Items
      │    │   ├─ Feature (with tag: spec:<id>)
      │    │   ├─ PBIs (with tag: pbi:<id>, parent: Feature)
      │    │   └─ Tasks (with tag: task:<id>, parent: PBI)
      │    │
      │    └─ Return: Success/Failure
      │
      └─ Step 4: Publish logs
```

---

## Next Steps

Once the pipeline is configured:

1. ✅ Generate specs with `/speckit.specify`
2. ✅ Generate plans with `/speckit.plan`
3. ✅ Generate tasks with `/speckit.tasks`
4. ✅ Commit and push to `main`
5. ✅ Pipeline auto-syncs to Azure DevOps
6. ✅ Go to Azure DevOps Boards and manage work items there

**Remember:** Speckit + Git = source of truth. Azure DevOps = tracking and state.
