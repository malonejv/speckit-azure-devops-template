# Cleanup Duplicate Work Items

This guide explains how to identify and remove duplicate Features, PBIs, and Tasks in Azure DevOps.

---

## Why Duplicates Happen

Duplicates can occur when:
- Tags are not being properly saved or searched
- The WIQL query doesn't find existing work items
- The sync script runs before tags are fully indexed

---

## Prerequisite: Verify Tags Are Present

Before cleaning up duplicates, verify that work items actually have tags assigned.

### Option A: Manual Verification

1. Go to: https://dev.azure.com/<your-org>/YourProject/_workitems
2. Open one of the duplicate Features
3. Check the **Tags** field - should contain: `spec:001-file-comparison-duplicates`
4. If tags are missing, use the Fix Missing Tags workflow below

### Option B: Automated Diagnostic Workflow

**Run the Fix Missing Tags workflow to identify and repair missing tags:**

1. Go to: https://github.com/<your-org>/<your-repo>/actions/workflows/fix-missing-tags.yml
2. Click **"Run workflow"**
3. Select **"Diagnostic Only (Show Issues)"**
4. Review the output to see which work items are missing tags
5. If issues found, run again with **"Fix Tags (Add Missing Tags)"**
6. Once tags are fixed, proceed with cleanup workflow below

---

## Option 1: GitHub Actions Workflow (RECOMMENDED) ⭐

**Run cleanup directly from GitHub with confirmation dialog**

### Step 1: Go to Actions

https://github.com/<your-org>/<your-repo>/actions/workflows/cleanup-duplicates.yml

### Step 2: Run Workflow (Preview First)

1. Click **"Run workflow"** button
2. Configure:
   - **Action**: Select `Preview Only (Dry Run)`
   - **Tag pattern**: `spec:*` (default, searches all spec tags)
3. Click **"Run workflow"**

### Step 3: Review Results

1. Click on the running workflow
2. Expand "Find and cleanup duplicates" step
3. Review output:
   ```
   DUPLICATE: Tag 'spec:001-...' has 3 work items

     [KEEP] #125 - Feature - ...
     [DELETE] #124 - Feature - ...
     [DELETE] #123 - Feature - ...
   ```

### Step 4: Execute Cleanup (If Correct)

1. Go back to: https://github.com/<your-org>/<your-repo>/actions/workflows/cleanup-duplicates.yml
2. Click **"Run workflow"** again
3. Configure:
   - **Action**: Select `DELETE Duplicates (PERMANENT)` ⚠️
   - **Tag pattern**: `spec:*`
4. Click **"Run workflow"**
5. Confirm in logs that duplicates were deleted

**Advantages:**
- ✅ No need to run scripts locally
- ✅ Uses GitHub Secret (PAT not exposed)
- ✅ Full audit trail in GitHub Actions
- ✅ Requires explicit confirmation to delete
- ✅ Safe preview before deletion

---

## Option 2: Manual Cleanup in Azure DevOps UI

### Step 1: Identify Duplicates

1. Go to: https://dev.azure.com/<your-org>/YourProject/_workitems
2. In the search box, enter: `Tags:spec:001-file-comparison-duplicates`
3. Review all work items with this tag
4. Look for multiple Features with the same title

### Step 2: Decide Which to Keep

For each set of duplicates:
- **Keep the NEWEST** work item (most recent Created Date)
- **Delete the OLDER** duplicates

Check the **Created Date** column to identify which is newest.

### Step 3: Delete Duplicates

For each duplicate to delete:
1. Click on the work item to open it
2. Click the "..." menu in the top right
3. Select **Delete**
4. Confirm deletion

### Step 4: Verify Cleanup

After deleting duplicates:
1. Search again: `Tags:spec:001-file-comparison-duplicates`
2. Verify only ONE Feature remains
3. Note the ID of the remaining Feature

---

## Option 2: Automated Cleanup with PowerShell Script

### Prerequisites

- PowerShell 5.1 or later
- Azure DevOps PAT with `Work Items (Read, Write, & Manage)` permissions

### Step 1: Dry Run (List Duplicates)

```powershell
cd C:\<path-to>\<your-repo>

.\build\scripts\Cleanup-DuplicateWorkItems.ps1 `
  -Organization "<your-org>" `
  -Project "YourProject" `
  -PAT "your-pat-here" `
  -TagPattern "spec:*" `
  -DryRun $true
```

**Output will show:**
```
DUPLICATE: Tag 'spec:001-file-comparison-duplicates' has 2 work items

  [KEEP] #123 - Feature - Comparación de carpetas y detección de duplicados
         Created: 2026-02-26 10:30:00 | State: New

  [DELETE] #122 - Feature - Comparación de carpetas y detección de duplicados
         Created: 2026-02-26 09:45:00 | State: New
```

### Step 2: Review Output

- **[KEEP]** = Newest work item (will be preserved)
- **[DELETE]** = Older duplicates (will be removed)

Verify the script correctly identified which to keep.

### Step 3: Execute Cleanup

If everything looks correct:

```powershell
.\build\scripts\Cleanup-DuplicateWorkItems.ps1 `
  -Organization "<your-org>" `
  -Project "YourProject" `
  -PAT "your-pat-here" `
  -TagPattern "spec:*" `
  -DryRun $false  # ← This will DELETE duplicates
```

**⚠️ WARNING:** This will permanently delete work items. Make sure you reviewed the dry run output first!

### Step 4: Verify Cleanup

Run the dry run again to confirm no duplicates remain:

```powershell
.\build\scripts\Cleanup-DuplicateWorkItems.ps1 `
  -Organization "<your-org>" `
  -Project "YourProject" `
  -PAT "your-pat-here" `
  -TagPattern "spec:*" `
  -DryRun $true
```

Should output: `✓ No duplicates found!`

---

## After Cleanup: Test Sync Again

Once duplicates are cleaned up and only one Feature remains:

### Option A: Manual Trigger

```
https://github.com/<your-org>/<your-repo>/actions/workflows/sync-specs.yml
→ Run workflow
→ Branch: master
→ Run workflow
```

### Option B: Trigger with Spec Change

```bash
# Make a small change
echo " " >> specs/001-file-comparison-duplicates/spec.md

# Commit and push
git add specs/001-file-comparison-duplicates/spec.md
git commit -m "test: verify sync updates existing feature"
git push origin master
```

### Expected Behavior

The workflow logs should show:
```
Searching for work item with tag: spec:001-file-comparison-duplicates, type: Feature
WIQL returned 1 work items
Found existing work item #123 for tag 'spec:001-file-comparison-duplicates'
Updated work item #123
```

**✅ SUCCESS:** If you see "Found existing work item" and "Updated work item", the duplicate issue is fixed!

**❌ FAILURE:** If it creates a new work item again, the tag search still isn't working. Check:
1. Tags are properly formatted: `spec:001-file-comparison-duplicates` (no extra spaces)
2. WIQL query syntax is correct
3. Tags are fully indexed in Azure DevOps (can take a few seconds)

---

## Preventing Future Duplicates

The fix we applied adds better logging to help diagnose the issue:

1. **Tag Creation Logging**: Shows what tags are being added
2. **Search Logging**: Shows WIQL query and results
3. **Verbose Mode**: Enabled automatically in GitHub Actions

If duplicates occur again, check the workflow logs for:
- "Adding tags: spec:..." (confirms tags are added)
- "WIQL returned X work items" (should be 1 for existing features)
- "Found existing work item #..." (confirms update path)

---

## Common Issues

### Issue: WIQL returns 0 work items but Feature exists

**Cause:** Tags might not be indexed yet or have formatting issues.

**Solution:**
1. Run the Fix Missing Tags workflow (recommended):
   - Go to: https://github.com/<your-org>/<your-repo>/actions/workflows/fix-missing-tags.yml
   - Run in diagnostic mode first to identify missing tags
   - Run in fix mode to add missing tags automatically
2. Or manually verify:
   - Open the Feature in Azure DevOps
   - Check the **Tags** field
   - Verify it contains: `spec:001-file-comparison-duplicates`
   - If tag is missing, add it manually and save

### Issue: Multiple tags on one work item

**Cause:** Normal behavior - work items can have multiple tags for hierarchy.

**Example:**
```
Feature: spec:001-file-comparison-duplicates
PBI: spec:001-file-comparison-duplicates; pbi:001-file-comparison-duplicates:folder-comparison
Task: spec:001-file-comparison-duplicates; pbi:...; task:...
```

This is correct! Each level adds its own tag plus inherits parent tags.

### Issue: Script fails with 401 Unauthorized

**Cause:** PAT is invalid or doesn't have correct permissions.

**Solution:**
1. Generate new PAT with `Work Items (Read, Write, & Manage)`
2. Update PAT in command or GitHub secret

---

## Manual Cleanup Checklist

Use this checklist for manual cleanup:

- [ ] Search for all work items with tag: `spec:001-file-comparison-duplicates`
- [ ] Identify duplicate Features (same title, different IDs)
- [ ] Note the Created Date of each duplicate
- [ ] Keep the NEWEST Feature (most recent Created Date)
- [ ] Delete OLDER duplicates
- [ ] Verify only one Feature remains
- [ ] Run sync workflow to test update behavior
- [ ] Check logs for "Found existing work item" message
- [ ] Confirm no new duplicates were created

---

## Getting Help

If duplicates persist after cleanup:
1. Share the GitHub Actions workflow logs (especially the "Sync Specs to Azure DevOps" step with verbose output)
2. Share screenshot of the Tags field from Azure DevOps work item
3. Confirm the WIQL query output from the logs
