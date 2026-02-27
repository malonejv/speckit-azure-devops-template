#!/usr/bin/env bash

#
# Install Git Hooks
#
# This script configures Git to use custom hooks from the .githooks directory.
#

set -e

# Colors
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_info() {
    echo -e "${CYAN}→ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

# Check if we're in a git repository
if [ ! -d ".git" ]; then
    print_error "Not in a Git repository root directory"
    echo "Please run this script from the repository root."
    exit 1
fi

echo ""
echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}  Git Hooks Installation${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
echo ""

# Check current hooks path
CURRENT_HOOKS_PATH=$(git config --local core.hooksPath || echo "")
if [ -n "$CURRENT_HOOKS_PATH" ] && [ "$1" != "--force" ]; then
    print_warning "Git hooks path is already configured: $CURRENT_HOOKS_PATH"
    echo ""
    read -p "Do you want to reconfigure? (y/n): " confirm
    if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
        echo "Installation cancelled."
        exit 0
    fi
fi

# Set Git hooks path to .githooks
print_info "Configuring Git to use .githooks directory..."
git config --local core.hooksPath .githooks

print_success "Git hooks path configured"

# Make hooks executable
print_info "Setting executable permissions on hooks..."
chmod +x .githooks/pre-commit 2>/dev/null || true
chmod +x .githooks/commit-msg 2>/dev/null || true

print_success "Hook permissions set"

echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}  Git Hooks Installed Successfully!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo ""

echo "Installed hooks:"
echo "  • pre-commit    - Validates code before commits"
echo "  • commit-msg    - Validates commit message format"
echo ""

echo -e "${YELLOW}The following checks will run on every commit:${NC}"
echo "  1. Secret/token detection"
echo "  2. Branch restrictions for specs/plans/tasks"
echo "  3. Large file detection"
echo "  4. Debugging code detection"
echo "  5. Commit message format validation (Conventional Commits)"
echo ""

echo "To bypass hooks (NOT RECOMMENDED):"
echo "  git commit --no-verify"
echo ""

echo "To uninstall hooks:"
echo "  git config --local --unset core.hooksPath"
echo ""
