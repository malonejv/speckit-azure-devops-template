#!/usr/bin/env bash

#
# Speckit Project Template Initialization Script
#
# This script replaces all template placeholders with your actual project information:
# - <your-org> → Your Azure DevOps/GitHub organization
# - <your-repo> → Your repository name
# - <YourProject> → Your Azure DevOps project name
# - <path-to> → Your local path
#
# Run this script once after cloning the template repository.
#
# Usage:
#   ./initialize-template.sh [--org ORG] [--project PROJECT] [--repo REPO] [--path PATH] [--auto-delete]
#
# Examples:
#   ./initialize-template.sh
#   ./initialize-template.sh --org mycompany --project MyProject --repo my-project --auto-delete
#

set -e  # Exit on error

# Color output functions
COLOR_RESET='\033[0m'
COLOR_RED='\033[0;31m'
COLOR_GREEN='\033[0;32m'
COLOR_YELLOW='\033[0;33m'
COLOR_CYAN='\033[0;36m'
COLOR_GRAY='\033[0;90m'

print_color() {
    local color=$1
    shift
    echo -e "${color}$@${COLOR_RESET}"
}

print_header() {
    echo ""
    print_color "$COLOR_CYAN" "============================================================================"
    print_color "$COLOR_CYAN" "$1"
    print_color "$COLOR_CYAN" "============================================================================"
    echo ""
}

print_success() {
    print_color "$COLOR_GREEN" "✓ $1"
}

print_warning() {
    print_color "$COLOR_YELLOW" "⚠ $1"
}

print_error() {
    print_color "$COLOR_RED" "✗ $1"
}

# Parse command line arguments
ORGANIZATION=""
PROJECT=""
REPOSITORY=""
LOCAL_PATH=""
AUTO_DELETE=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --org)
            ORGANIZATION="$2"
            shift 2
            ;;
        --project)
            PROJECT="$2"
            shift 2
            ;;
        --repo)
            REPOSITORY="$2"
            shift 2
            ;;
        --path)
            LOCAL_PATH="$2"
            shift 2
            ;;
        --auto-delete)
            AUTO_DELETE=true
            shift
            ;;
        -h|--help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --org ORG          Azure DevOps organization name"
            echo "  --project PROJECT  Azure DevOps project name"
            echo "  --repo REPO        GitHub repository name"
            echo "  --path PATH        Local repository path"
            echo "  --auto-delete      Delete initialization scripts after completion"
            echo "  -h, --help         Show this help message"
            echo ""
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Verify we're in the correct directory
verify_template_directory() {
    local required_files=(
        ".claude/CLAUDE.md"
        ".specify/memory/constitution.md"
        "README.md"
    )

    for file in "${required_files[@]}"; do
        if [[ ! -f "$file" ]]; then
            print_error "Not in template root directory. Missing: $file"
            echo "Please run this script from the repository root."
            exit 1
        fi
    done
}

# Get user input
get_user_input() {
    print_header "Speckit Project Template Initialization"

    echo "This script will configure the template with your project-specific values."
    echo "Press Ctrl+C at any time to cancel."
    echo ""

    # Get Organization
    while [[ -z "$ORGANIZATION" ]]; do
        read -p "Azure DevOps Organization (e.g., 'mycompany'): " ORGANIZATION
        if [[ -z "$ORGANIZATION" ]]; then
            print_warning "Organization cannot be empty"
        fi
    done

    # Get Project
    while [[ -z "$PROJECT" ]]; do
        read -p "Azure DevOps Project Name (e.g., 'MyProject'): " PROJECT
        if [[ -z "$PROJECT" ]]; then
            print_warning "Project name cannot be empty"
        fi
    done

    # Get Repository
    if [[ -z "$REPOSITORY" ]]; then
        local default_repo=$(echo "$PROJECT" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9-]/-/g')
        read -p "GitHub Repository Name (default: '$default_repo'): " REPOSITORY
        REPOSITORY=${REPOSITORY:-$default_repo}
    fi

    # Get Local Path
    if [[ -z "$LOCAL_PATH" ]]; then
        local default_path="$HOME/projects"
        read -p "Local repository path (default: '$default_path'): " LOCAL_PATH
        LOCAL_PATH=${LOCAL_PATH:-$default_path}
    fi

    # Confirm values
    echo ""
    print_color "$COLOR_YELLOW" "Configuration Summary:"
    echo "  Organization:    $ORGANIZATION"
    echo "  Project:         $PROJECT"
    echo "  Repository:      $REPOSITORY"
    echo "  Local Path:      $LOCAL_PATH"
    echo ""

    read -p "Continue with these values? (y/n): " confirm
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo "Cancelled by user."
        exit 0
    fi
}

# Replace placeholders in a file
update_file_content() {
    local file=$1
    local temp_file="${file}.tmp"

    if [[ ! -f "$file" ]]; then
        return 1
    fi

    # Use sed to replace placeholders
    # macOS uses BSD sed, Linux uses GNU sed, so we need to handle both
    if sed --version >/dev/null 2>&1; then
        # GNU sed
        sed -i.bak \
            -e "s|<your-org>|$ORGANIZATION|g" \
            -e "s|<YourProject>|$PROJECT|g" \
            -e "s|<your-repo>|$REPOSITORY|g" \
            -e "s|<path-to>|$LOCAL_PATH|g" \
            -e "s|your-org|$ORGANIZATION|g" \
            -e "s|YourProject|$PROJECT|g" \
            -e "s|your-repo|$REPOSITORY|g" \
            -e "s|your-project-secrets|$(echo $PROJECT-secrets | tr '[:upper:]' '[:lower:]')|g" \
            "$file"
        rm -f "${file}.bak"
    else
        # BSD sed (macOS)
        sed -i '' \
            -e "s|<your-org>|$ORGANIZATION|g" \
            -e "s|<YourProject>|$PROJECT|g" \
            -e "s|<your-repo>|$REPOSITORY|g" \
            -e "s|<path-to>|$LOCAL_PATH|g" \
            -e "s|your-org|$ORGANIZATION|g" \
            -e "s|YourProject|$PROJECT|g" \
            -e "s|your-repo|$REPOSITORY|g" \
            -e "s|your-project-secrets|$(echo $PROJECT-secrets | tr '[:upper:]' '[:lower:]')|g" \
            "$file"
    fi

    return 0
}

# Process all files
update_all_files() {
    print_header "Updating Template Files"

    local file_patterns=(
        "*.md"
        "*.ps1"
        "*.sh"
        "*.yml"
        "*.yaml"
        "*.json"
    )

    local updated_count=0
    local total_count=0

    echo "Finding files to process..."
    echo ""

    # Find all files matching patterns, excluding certain directories
    local files=()
    for pattern in "${file_patterns[@]}"; do
        while IFS= read -r -d '' file; do
            # Skip git directory, node_modules, and initialization scripts
            if [[ "$file" != *"/.git/"* ]] && \
               [[ "$file" != *"/node_modules/"* ]] && \
               [[ "$file" != *"/.vs/"* ]] && \
               [[ "$(basename "$file")" != "initialize-template.ps1" ]] && \
               [[ "$(basename "$file")" != "initialize-template.sh" ]]; then
                files+=("$file")
            fi
        done < <(find . -name "$pattern" -type f -print0 2>/dev/null)
    done

    total_count=${#files[@]}
    echo "Processing $total_count files..."
    echo ""

    for file in "${files[@]}"; do
        local relative_path="${file#./}"

        if update_file_content "$file"; then
            # Check if file was actually modified
            if git diff --quiet "$file" 2>/dev/null || ! git ls-files --error-unmatch "$file" >/dev/null 2>&1; then
                # File was modified or not tracked by git
                print_success "Updated: $relative_path"
                ((updated_count++))
            fi
        fi
    done

    echo ""
    print_color "$COLOR_GREEN" "Updated $updated_count out of $total_count files"
}

# Update .gitignore
update_gitignore() {
    print_header "Updating .gitignore"

    local gitignore_path=".gitignore"
    if [[ -f "$gitignore_path" ]]; then
        if ! grep -q "\.claude/settings\.local\.json" "$gitignore_path"; then
            echo "" >> "$gitignore_path"
            echo "# Claude settings (may contain secrets)" >> "$gitignore_path"
            echo ".claude/settings.local.json" >> "$gitignore_path"
            print_success "Added .claude/settings.local.json to .gitignore"
        fi
    fi
}

# Main execution
main() {
    echo ""
    print_color "$COLOR_CYAN" "╔════════════════════════════════════════════════════════════════════╗"
    print_color "$COLOR_CYAN" "║      Speckit Project Template Initialization Script                ║"
    print_color "$COLOR_CYAN" "╚════════════════════════════════════════════════════════════════════╝"
    echo ""

    # Step 1: Verify directory
    verify_template_directory

    # Step 2: Get user input
    get_user_input

    # Step 3: Update all files
    update_all_files

    # Step 4: Update .gitignore
    update_gitignore

    # Step 5: Show next steps
    print_header "Initialization Complete!"

    print_color "$COLOR_YELLOW" "Next Steps:"
    echo "  1. Review the updated files to ensure everything is correct"
    echo "  2. Update .specify/memory/constitution.md with your project principles"
    echo "  3. Set up GitHub repository secret AZURE_DEVOPS_PAT:"
    echo "     https://github.com/$ORGANIZATION/$REPOSITORY/settings/secrets/actions"
    echo "  4. Create Azure DevOps variable group '$PROJECT-secrets' with AZURE_DEVOPS_PAT"
    echo "  5. Create your first feature:"
    echo "     git checkout main"
    echo "     /speckit.specify"
    echo ""

    # Step 6: Auto-delete if requested
    if [[ "$AUTO_DELETE" == true ]]; then
        echo ""
        print_color "$COLOR_YELLOW" "Auto-delete enabled. Removing initialization scripts..."

        local scripts_to_delete=(
            "initialize-template.ps1"
            "initialize-template.sh"
        )

        for script in "${scripts_to_delete[@]}"; do
            if [[ -f "$script" ]]; then
                rm -f "$script"
                print_success "Deleted: $script"
            fi
        done

        echo ""
        print_color "$COLOR_GREEN" "Initialization scripts have been removed."
        echo "You may want to commit these changes:"
        echo "  git add ."
        echo "  git commit -m 'chore: initialize project from template'"
    else
        echo ""
        print_color "$COLOR_GRAY" "Tip: Run with --auto-delete to remove initialization scripts after completion"
    fi

    echo ""
    print_color "$COLOR_GREEN" "════════════════════════════════════════════════════════════════════"
    print_color "$COLOR_GREEN" "Template initialization successful! 🎉"
    print_color "$COLOR_GREEN" "════════════════════════════════════════════════════════════════════"
    echo ""
}

# Run main function
main "$@"
