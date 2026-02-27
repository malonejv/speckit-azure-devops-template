# Speckit Project Template

A template repository for software projects using Speckit workflow with Claude Code and Azure DevOps integration.

[![GitHub Actions](https://github.com/<your-org>/<your-repo>/workflows/Sync%20Specs%20to%20Azure%20DevOps/badge.svg)](https://github.com/<your-org>/<your-repo>/actions)
[![Azure DevOps](https://dev.azure.com/<your-org>/<YourProject>/_apis/build/status/<your-org>.<your-repo>?branchName=main)](https://dev.azure.com/<your-org>/<YourProject>/_build/latest?definitionId=&branchName=main)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)
[![Conventional Commits](https://img.shields.io/badge/Conventional%20Commits-1.0.0-yellow.svg)](https://conventionalcommits.org)

---

## Overview

This template provides a complete setup for managing software projects using:
- **Speckit** - Specification-driven development with Claude Code
- **Azure DevOps** - Work item tracking and project management
- **GitHub Actions** - Automated synchronization of specs to Azure DevOps
- **Structured Workflow** - Clear separation between planning (cold mode) and implementation (hot mode)

---

## Quick Start

### 1. Create Repository from Template

Click "Use this template" on GitHub or clone this repository:

```bash
git clone <your-repo-url>
cd <your-repo>
```

### 2. Initialize the Template

Run the initialization script to configure the template with your project values:

**On Windows (PowerShell):**
```powershell
.\initialize-template.ps1
```

**On Linux/macOS (Bash):**
```bash
./initialize-template.sh
```

The script will prompt you for:
- **Organization**: Your Azure DevOps organization name (e.g., `mycompany`)
- **Project**: Your Azure DevOps project name (e.g., `MyProject`)
- **Repository**: Your GitHub repository name (e.g., `my-project`)
- **Local Path**: Your local repository path (e.g., `C:\Projects` or `/home/user/projects`)

**Non-interactive mode:**
```bash
# PowerShell
.\initialize-template.ps1 -Organization "mycompany" -Project "MyProject" -Repository "my-project" -AutoDelete

# Bash
./initialize-template.sh --org mycompany --project MyProject --repo my-project --auto-delete
```

The script will:
- ✅ Replace all placeholders (`<your-org>`, `<YourProject>`, etc.) with your values
- ✅ Update all configuration files, workflows, and documentation
- ✅ Optionally delete itself when done (with `-AutoDelete` or `--auto-delete`)

### 3. Configure Azure DevOps Integration

1. **Create Personal Access Token (PAT)**
   - Go to Azure DevOps: `https://dev.azure.com/<your-org>/_usersSettings/tokens`
   - Create token with scope: `Work Items (Read, Write, & Manage)`
   - Save the token securely

2. **Add GitHub Secret**
   - Go to: `https://github.com/<your-org>/<your-repo>/settings/secrets/actions`
   - Create secret: `AZURE_DEVOPS_PAT` = `<your-pat-token>`

3. **Create Azure DevOps Variable Group** (if using Azure Pipelines)
   - Go to: `https://dev.azure.com/<your-org>/<your-project>/_library`
   - Create group: `<your-project>-secrets`
   - Add variable: `AZURE_DEVOPS_PAT` (mark as secret)

### 4. Start Using Speckit

```bash
git checkout main
/speckit.specify   # Create your first feature spec
```

See the [Workflow](#workflow) section below for detailed usage.

---

## Project Structure

```
project-root/
├── .github/workflows/        # GitHub Actions workflows
├── .azure-pipelines/         # Azure Pipelines (alternative)
├── .claude/                  # Speckit agents and commands
├── .specify/                 # Speckit templates and constitution
├── build/scripts/            # Build and sync scripts
├── docs/                     # Documentation
├── specs/                    # Feature specifications (source of truth)
│   └── 001-feature-name/
│       ├── spec.md           # Feature specification
│       ├── plan.md           # Implementation plan
│       └── tasks.md          # Task breakdown
└── src/                      # Source code
    └── [your-project]/
        └── [your-modules]/
```

---

## Workflow

This project follows a **Speckit-based workflow** where specifications are the single source of truth:

### 1. Modo Frío (Planning) - on `main` branch
```bash
# Checkout main
git checkout main
git pull

# Generate/update specs
/speckit.specify
/speckit.plan
/speckit.tasks

# Commit and push
git commit -m "chore(spec): update feature specification"
git push origin main
```

👉 **GitHub Actions automatically syncs specs → Azure DevOps** (Features, PBIs, Tasks)

### 2. Modo Caliente (Implementation) - on feature branches
```bash
# Create feature branch
git checkout -b feature/001-pbi-1-folder-comparison

# Implement
/speckit.implement 001-pbi-1

# Code, commit, push
git commit -m "feat: implement folder comparison"
git push origin feature/001-pbi-1-folder-comparison

# Create Pull Request → develop
```

---

## Setup: GitHub Actions Sync

To enable automatic synchronization of specs to Azure DevOps:

### Quick Setup

1. **Create Azure DevOps PAT**
   - Go to: `https://dev.azure.com/<your-org>/_usersSettings/tokens`
   - Create token with scope: `Work Items (Read, Write, & Manage)`

2. **Add GitHub Secret**
   - Go to: `https://github.com/<your-org>/<your-repo>/settings/secrets/actions`
   - Create secret: `AZURE_DEVOPS_PAT` = `<your-pat>`

3. **Update Workflow Configuration**
   - Edit `.github/workflows/sync-specs.yml`
   - Replace organization and project placeholders with your values

4. **Test**
   - Modify any file in `specs/**/*.md`
   - Commit and push to `main`
   - Check: `https://github.com/<your-org>/<your-repo>/actions`

### Detailed Documentation

- **GitHub Actions Setup**: [docs/github-actions-setup.md](docs/github-actions-setup.md) ⭐ **RECOMMENDED**
- **Azure Pipelines Setup**: [docs/pipeline-setup.md](docs/pipeline-setup.md) (requires parallelism grant)
- **Workflow Guide**: [docs/workflow.md](docs/workflow.md)

---

## Links

- **Repository**: [Update with your repository URL]
- **Azure DevOps**: [Update with your Azure DevOps URL]
- **Boards**: [Update with your Azure DevOps boards URL]

---

## What's Included

This template includes:

- ✅ **Speckit Commands** - Pre-configured agents for specify, plan, tasks, implement, etc.
- ✅ **GitHub Actions Workflows** - Automatic sync of specs to Azure DevOps
- ✅ **Azure Pipelines** - Alternative to GitHub Actions (optional)
- ✅ **PowerShell Scripts** - Sync and cleanup utilities for Azure DevOps
- ✅ **Documentation** - Setup guides for GitHub Actions, Azure Pipelines, and workflows
- ✅ **Project Constitution** - Template for defining project principles
- ✅ **Initialization Scripts** - Automatic configuration for new projects

---

## Development Status

🚧 **Template ready for customization**

- ✅ Speckit configuration complete
- ✅ GitHub Actions workflows configured
- ✅ Azure Pipelines alternative available
- ✅ Documentation and workflow guides
- 📝 Ready for your project specifications

---

## Contributing

Feel free to fork and adapt this template for your own projects.

---

## Troubleshooting

### Script Execution Issues

**PowerShell (Windows):**
```powershell
# If you get execution policy error, run:
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser

# Then run the script:
.\initialize-template.ps1
```

**Bash (Linux/macOS):**
```bash
# If you get permission denied, make it executable:
chmod +x initialize-template.sh

# Then run the script:
./initialize-template.sh
```

### Manual Configuration

If you prefer to configure manually without using the initialization scripts:

1. Search and replace the following placeholders across all files:
   - `<your-org>` → Your Azure DevOps/GitHub organization
   - `<YourProject>` → Your Azure DevOps project name
   - `<your-repo>` → Your GitHub repository name
   - `<path-to>` → Your local repository path
   - `your-org` → Your organization (lowercase contexts)
   - `YourProject` → Your project name
   - `your-repo` → Your repository name

2. Update `.specify/memory/constitution.md` with your project principles

3. Configure GitHub/Azure DevOps secrets and variable groups

---

## License

MIT License - Feel free to use this template for your projects.
