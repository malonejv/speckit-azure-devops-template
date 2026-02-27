# GitHub Actions Setup: Specs Sync

This document explains how to configure GitHub Actions to automatically synchronize Speckit artifacts (specs, plans, tasks) to Azure DevOps work items.

---

## Overview

**What it does:**
- Triggers automatically when `specs/**/*.md` files are pushed to `main` or `master` branch
- Reads `spec.md`, `plan.md`, and `tasks.md` from each feature directory
- Creates or updates corresponding work items in Azure DevOps:
  - `spec.md` → **Feature**
  - `plan.md` → **Product Backlog Items (PBIs)**
  - `tasks.md` → **Tasks**

**Workflow files:**
- `.github/workflows/sync-specs.yml` - GitHub Actions workflow definition
- `build/scripts/Sync-SpecsToAzureDevOps.ps1` - PowerShell sync script (reusable)

---

## Prerequisites

1. **GitHub repository**: `https://github.com/<your-org>/<your-repo>`
2. **Azure DevOps organization**: `<your-org>`
3. **Azure DevOps project**: `<YourProject>`
4. **Personal Access Token (PAT)** with:
   - Scope: `Work Items (Read, Write, & Manage)`
   - Expiration: At least 1 year

---

## Setup Instructions

### Step 1: Create Personal Access Token (PAT)

1. Go to: https://dev.azure.com/<your-org>/_usersSettings/tokens
2. Click **+ New Token**
3. Configure:
   - **Name**: `<YourProject> Specs Sync (GitHub Actions)`
   - **Organization**: `<your-org>`
   - **Expiration**: 1 year (or custom)
   - **Scopes**: Custom defined
     - ✅ **Work Items**: Read, write, & manage
4. Click **Create**
5. **COPY THE TOKEN** (you won't see it again!)

### Step 2: Add Secret to GitHub Repository

1. Go to your GitHub repository: https://github.com/<your-org>/<your-repo>
2. Click **Settings** (repository settings, not your profile)
3. In the left sidebar, click **Secrets and variables** → **Actions**
4. Click **New repository secret**
5. Configure:
   - **Name**: `AZURE_DEVOPS_PAT`
   - **Secret**: `<paste your PAT here>`
6. Click **Add secret**

### Step 3: Verify Workflow File Exists

The workflow file should already exist at: `.github/workflows/sync-specs.yml`

If not, ensure you've pulled the latest changes:
```bash
git pull origin master
```

### Step 4: Test the Workflow

**Option A: Trigger by modifying a spec file**
```bash
# Make a small change to a spec file
echo "" >> specs/001-file-comparison-duplicates/spec.md

# Commit and push
git add specs/001-file-comparison-duplicates/spec.md
git commit -m "test: trigger GitHub Actions workflow"
git push origin master
```

**Option B: Trigger manually**
1. Go to: https://github.com/<your-org>/<your-repo>/actions
2. Click on "Sync Specs to Azure DevOps" workflow
3. Click **Run workflow** button
4. Select branch: `master`
5. Click **Run workflow**

---

## Workflow Behavior

### When does it run?

The workflow triggers when:
- ✅ Commits are pushed to `main` or `master` branch
- ✅ Changes include files matching `specs/**/*.md`
- ❌ Changes are only in `specs/**/checklists/**` (excluded)
- ✅ Manual trigger via "Run workflow" button

### What does it do?

1. **Checkout**: Clones the repository (with last 2 commits for diff)
2. **Verify environment**: Shows repository structure and validates PAT
3. **List changed files**: Shows which spec files changed (for debugging)
4. **Sync**: Executes `Sync-SpecsToAzureDevOps.ps1`
   - Reads all `spec.md` files in `specs/` directory
   - For each feature:
     - Creates or updates a **Feature** work item
     - Parses `plan.md` and creates/updates **PBIs** under the Feature
     - Parses `tasks.md` and creates/updates **Tasks** under each PBI
5. **Upload logs on failure**: If sync fails, uploads logs as artifacts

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

## Verifying the Workflow

### Check Workflow Execution

1. Go to: https://github.com/<your-org>/<your-repo>/actions
2. Click on the most recent workflow run
3. Click on the "sync-specs" job
4. Review the logs:
   - ✅ "Verify pipeline environment" - should show directory structure
   - ✅ "List changed spec files" - should show modified files
   - ✅ "Sync Specs to Azure DevOps" - should show sync progress

### Check Work Items Created

1. Go to Azure DevOps: https://dev.azure.com/<your-org>/<YourProject>
2. Navigate to **Boards** → **Work Items**
3. Search for tag: `spec:001-file-comparison-duplicates`
4. You should see:
   - 1 Feature
   - Multiple PBIs (children of Feature)
   - Multiple Tasks (children of PBIs)

---

## Troubleshooting

### Workflow doesn't trigger

**Check:**
- Are you pushing to `main` or `master`?
- Did you modify files in `specs/**/*.md`?
- Did you exclude checklist files (`specs/**/checklists/**`)?

**Solution:**
- Review workflow run history at: https://github.com/<your-org>/<your-repo>/actions
- Try manual trigger using "Run workflow" button

### Error: "Secret AZURE_DEVOPS_PAT not found"

**Cause:** Secret not added to repository or wrong name.

**Solution:**
1. Go to: https://github.com/<your-org>/<your-repo>/settings/secrets/actions
2. Verify secret named `AZURE_DEVOPS_PAT` exists
3. If not, add it (see Step 2)

### Error: "401 Unauthorized"

**Cause:** PAT is invalid, expired, or doesn't have correct permissions.

**Solution:**
1. Generate a new PAT with `Work Items (Read, Write, & Manage)` scope
2. Update the `AZURE_DEVOPS_PAT` secret in GitHub:
   - Settings → Secrets and variables → Actions
   - Click on `AZURE_DEVOPS_PAT` → Update secret
3. Re-run the workflow

### Work items are duplicated

**Cause:** Tags are not matching correctly (script bug or manual edits).

**Solution:**
1. Manually delete duplicate work items in Azure DevOps
2. Check tags on existing work items
3. Re-run workflow to re-sync

### Script fails to parse markdown

**Cause:** Unexpected markdown format in spec/plan/tasks files.

**Solution:**
1. Check workflow logs for specific parsing errors:
   - Go to: https://github.com/<your-org>/<your-repo>/actions
   - Click on failed run → "sync-specs" job
2. Ensure spec files follow the expected format:
   - `spec.md`: First `#` heading is the title
   - `plan.md`: Each `##` heading is a PBI
   - `tasks.md`: Each `- [ ]` or `###` is a task
3. Fix the markdown formatting
4. Re-run workflow

---

## Advantages over Azure Pipelines

✅ **No parallelism grant needed** - Works immediately
✅ **Free tier**: 2,000 minutes/month for private repos
✅ **Better GitHub integration** - Native to your repo
✅ **Simpler setup** - Just add a secret, no variable groups
✅ **Same result** - Work items still created in Azure DevOps

---

## Maintenance

### Updating the PAT

PATs expire. When your PAT is about to expire:

1. Generate a new PAT (Step 1)
2. Update the GitHub secret:
   - Go to: https://github.com/<your-org>/<your-repo>/settings/secrets/actions
   - Click on `AZURE_DEVOPS_PAT`
   - Click **Update secret**
   - Paste the new PAT
   - Click **Update secret**
3. No workflow changes needed - next run will use the new PAT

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
4. Workflow will use the updated script on next run

### Viewing Workflow Logs

All workflow executions are logged:
1. Go to: https://github.com/<your-org>/<your-repo>/actions
2. Click on any workflow run
3. Click on "sync-specs" job
4. Expand steps to see detailed logs

Logs are retained for 90 days by default.

---

## Architecture

```
Git Push (master)
  │
  ├─ GitHub detects: specs/**/*.md changed
  │
  └─ GitHub Actions Workflow
      │
      ├─ Step 1: Checkout repo
      │
      ├─ Step 2: Verify environment
      │
      ├─ Step 3: List changed files
      │
      ├─ Step 4: Execute Sync-SpecsToAzureDevOps.ps1
      │    │
      │    ├─ Parse specs/*/spec.md → Feature data
      │    ├─ Parse specs/*/plan.md → PBI data
      │    ├─ Parse specs/*/tasks.md → Task data
      │    │
      │    ├─ Query Azure DevOps API (by tags)
      │    │
      │    ├─ Create or Update Work Items
      │    │   ├─ Feature (with tag: spec:<id>)
      │    │   ├─ PBIs (with tag: pbi:<id>, parent: Feature)
      │    │   └─ Tasks (with tag: task:<id>, parent: PBI)
      │    │
      │    └─ Return: Success/Failure
      │
      └─ Step 5: Upload logs (if failed)
```

---

## Workflow YAML Reference

The workflow is defined in `.github/workflows/sync-specs.yml`:

```yaml
name: Sync Specs to Azure DevOps

on:
  push:
    branches: [main, master]
    paths:
      - 'specs/**/*.md'
      - '!specs/**/checklists/**'
  workflow_dispatch:  # Manual trigger

jobs:
  sync-specs:
    runs-on: windows-latest
    steps:
      - uses: actions/checkout@v4
      - name: Sync Specs to Azure DevOps
        run: |
          .\build\scripts\Sync-SpecsToAzureDevOps.ps1 `
            -Organization "<your-org>" `
            -Project "YourProject" `
            -PAT "${{ secrets.AZURE_DEVOPS_PAT }}"
```

---

## Next Steps

Once the workflow is configured:

1. ✅ Generate specs with `/speckit.specify`
2. ✅ Generate plans with `/speckit.plan`
3. ✅ Generate tasks with `/speckit.tasks`
4. ✅ Commit and push to `master`
5. ✅ GitHub Actions auto-syncs to Azure DevOps
6. ✅ Go to Azure DevOps Boards and manage work items there

**Remember:** Speckit + Git = source of truth. Azure DevOps = tracking and state.
