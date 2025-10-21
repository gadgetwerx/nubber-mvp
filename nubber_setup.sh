#!/usr/bin/env bash
# Nubber Unified Setup Script (version 1.0.0)

set -euo pipefail

# ============================================================================
# Global Variables
# ============================================================================

SCRIPT_VERSION="1.0.0"
SCRIPT_NAME="Nubber Unified Setup Script"
LOG_FILE="nubber_setup_$(date +%Y%m%d_%H%M%S).log"
DRY_RUN=false
YES_MODE=false
MODULES=()
ALL_MODULES=false
AVAILABLE_MODULES=("core" "node" "python" "docker" "vscode" "dotfiles" "project")

# Project module flags
PROJECT_NAME=""
PROJECT_LICENSE="mit"
INIT_GIT=false
FORCE_OVERWRITE=false

# Platform detection
OS_TYPE=""
ARCH=""

# ============================================================================
# Logging Functions
# ============================================================================

log() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] $*"
    echo "$msg" | tee -a "$LOG_FILE"
}

log_error() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $*"
    echo "$msg" | tee -a "$LOG_FILE" >&2
}

log_dry_run() {
    if [[ "$DRY_RUN" == true ]]; then
        log "[DRY-RUN] $*"
    fi
}

# ============================================================================
# Platform Detection
# ============================================================================

detect_platform() {
    if [[ "$OSTYPE" == "darwin"* ]]; then
        OS_TYPE="macos"
        ARCH=$(uname -m)
    elif [[ -f /etc/debian_version ]] || [[ -f /etc/lsb-release ]]; then
        OS_TYPE="linux"
        ARCH=$(uname -m)
    else
        log_error "Unsupported operating system: $OSTYPE"
        exit 1
    fi
    log "Detected platform: $OS_TYPE ($ARCH)"
}

# ============================================================================
# Helper Functions
# ============================================================================

command_exists() {
    command -v "$1" >/dev/null 2>&1
}

confirm() {
    if [[ "$YES_MODE" == true ]]; then
        return 0
    fi
    read -r -p "$1 [y/N] " response
    [[ "$response" =~ ^[Yy]$ ]]
}

run_cmd() {
    if [[ "$DRY_RUN" == true ]]; then
        log_dry_run "$*"
    else
        log "Running: $*"
        "$@"
    fi
}

# ============================================================================
# Module: Core
# ============================================================================

module_core() {
    log "=== Module: Core ==="
    
    if [[ "$OS_TYPE" == "macos" ]]; then
        if ! command_exists brew; then
            log "Installing Homebrew..."
            if [[ "$DRY_RUN" == false ]]; then
                /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
                
                if [[ "$ARCH" == "arm64" ]]; then
                    eval "$(/opt/homebrew/bin/brew shellenv)"
                else
                    eval "$(/usr/local/bin/brew shellenv)"
                fi
            else
                log_dry_run "Would install Homebrew"
            fi
        else
            log "Homebrew already installed"
        fi
        
        run_cmd brew update
        run_cmd brew install git curl wget
        
    elif [[ "$OS_TYPE" == "linux" ]]; then
        log "Updating package lists..."
        run_cmd sudo apt-get update
        
        log "Installing core packages..."
        run_cmd sudo apt-get install -y git curl wget build-essential
    fi
    
    log "Core module complete"
}

# ============================================================================
# Module: Node
# ============================================================================

module_node() {
    log "=== Module: Node ==="
    
    if command_exists node; then
        log "Node.js already installed: $(node --version)"
    else
        if [[ "$OS_TYPE" == "macos" ]]; then
            run_cmd brew install node
        elif [[ "$OS_TYPE" == "linux" ]]; then
            if [[ "$DRY_RUN" == false ]]; then
                curl -fsSL https://deb.nodesource.com/setup_lts.x | sudo -E bash -
            else
                log_dry_run "Would download Node.js setup script"
            fi
            run_cmd sudo apt-get install -y nodejs
        fi
    fi
    
    if command_exists npm && [[ "$DRY_RUN" == false ]]; then
        log "Node.js version: $(node --version)"
        log "npm version: $(npm --version)"
    fi
    
    log "Node module complete"
}

# ============================================================================
# Module: Python
# ============================================================================

module_python() {
    log "=== Module: Python ==="
    
    if [[ "$OS_TYPE" == "macos" ]]; then
        run_cmd brew install python3
    elif [[ "$OS_TYPE" == "linux" ]]; then
        run_cmd sudo apt-get install -y python3 python3-pip python3-venv
    fi
    
    if command_exists python3 && [[ "$DRY_RUN" == false ]]; then
        log "Python version: $(python3 --version)"
        log "pip version: $(python3 -m pip --version)"
    fi
    
    log "Python module complete"
}

# ============================================================================
# Module: Docker
# ============================================================================

module_docker() {
    log "=== Module: Docker ==="
    
    if command_exists docker; then
        log "Docker already installed"
        if [[ "$DRY_RUN" == false ]]; then
            log "Docker version: $(docker --version)"
        fi
    else
        if [[ "$OS_TYPE" == "macos" ]]; then
            run_cmd brew install --cask docker
            log "Please start Docker Desktop manually"
        elif [[ "$OS_TYPE" == "linux" ]]; then
            if [[ "$DRY_RUN" == false ]]; then
                curl -fsSL https://get.docker.com -o get-docker.sh
                sudo sh get-docker.sh
                rm get-docker.sh
                sudo usermod -aG docker "$USER"
                log "Docker installed. You may need to log out and back in for group membership to take effect"
            else
                log_dry_run "Would install Docker"
            fi
        fi
    fi
    
    log "Docker module complete"
}

# ============================================================================
# Module: VSCode
# ============================================================================

module_vscode() {
    log "=== Module: VSCode ==="
    
    if command_exists code; then
        log "VSCode already installed"
    else
        if [[ "$OS_TYPE" == "macos" ]]; then
            run_cmd brew install --cask visual-studio-code
        elif [[ "$OS_TYPE" == "linux" ]]; then
            if [[ "$DRY_RUN" == false ]]; then
                wget -qO- https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor > packages.microsoft.gpg
                sudo install -D -o root -g root -m 644 packages.microsoft.gpg /etc/apt/keyrings/packages.microsoft.gpg
                sudo sh -c 'echo "deb [arch=amd64,arm64,armhf signed-by=/etc/apt/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main" > /etc/apt/sources.list.d/vscode.list'
                rm -f packages.microsoft.gpg
                sudo apt-get update
                sudo apt-get install -y code
            else
                log_dry_run "Would install VSCode"
            fi
        fi
    fi
    
    log "VSCode module complete"
}

# ============================================================================
# Module: Dotfiles
# ============================================================================

module_dotfiles() {
    log "=== Module: Dotfiles ==="
    
    local dotfiles_repo="${DOTFILES_REPO:-}"
    
    if [[ -z "$dotfiles_repo" ]]; then
        log "No DOTFILES_REPO environment variable set, skipping dotfiles module"
        return 0
    fi
    
    local dotfiles_dir="$HOME/.dotfiles"
    
    if [[ -d "$dotfiles_dir" ]]; then
        log "Dotfiles directory already exists at $dotfiles_dir"
        if [[ "$DRY_RUN" == false ]]; then
            cd "$dotfiles_dir"
            git pull
            cd - > /dev/null
        else
            log_dry_run "Would update dotfiles"
        fi
    else
        log "Cloning dotfiles from $dotfiles_repo"
        run_cmd git clone "$dotfiles_repo" "$dotfiles_dir"
    fi
    
    if [[ -f "$dotfiles_dir/install.sh" ]] && [[ "$DRY_RUN" == false ]]; then
        log "Running dotfiles install script"
        cd "$dotfiles_dir"
        bash install.sh
        cd - > /dev/null
    elif [[ -f "$dotfiles_dir/install.sh" ]]; then
        log_dry_run "Would run dotfiles install script"
    fi
    
    log "Dotfiles module complete"
}

# ============================================================================
# Module: Project
# ============================================================================

create_file_if_missing() {
    local filepath="$1"
    local content="$2"
    
    if [[ -f "$filepath" ]] && [[ "$FORCE_OVERWRITE" == false ]]; then
        log "File exists, skipping: $filepath"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        log_dry_run "Would create: $filepath"
    else
        echo "$content" > "$filepath"
        log "Created: $filepath"
    fi
}

create_dir_if_missing() {
    local dirpath="$1"
    
    if [[ -d "$dirpath" ]]; then
        log "Directory exists, skipping: $dirpath"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        log_dry_run "Would create directory: $dirpath"
    else
        mkdir -p "$dirpath"
        log "Created directory: $dirpath"
    fi
}

module_project() {
    log "=== Module: Project ==="
    
    if [[ -z "$PROJECT_NAME" ]]; then
        PROJECT_NAME=$(basename "$(pwd)")
    fi
    
    log "Scaffolding project: $PROJECT_NAME"
    
    # README.md
    local readme_content="# $PROJECT_NAME

A development project bootstrapped with Nubber Unified Setup Script.

## Quick Start

\`\`\`bash
# Install dependencies
# Add your install commands here

# Run
# Add your run commands here
\`\`\`

## Project Structure

- \`src/\` - Source code
- \`scripts/\` - Build and utility scripts
- \`tests/\` - Test files
- \`docs/\` - Documentation

## License

See LICENSE file for details.
"
    create_file_if_missing "README.md" "$readme_content"
    
    # LICENSE
    if [[ "$PROJECT_LICENSE" == "mit" ]]; then
        local year
        year=$(date +%Y)
        local license_content="MIT License

Copyright (c) $year $PROJECT_NAME

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the \"Software\"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
"
        create_file_if_missing "LICENSE" "$license_content"
    fi
    
    # .editorconfig
    local editorconfig_content="root = true

[*]
charset = utf-8
end_of_line = lf
insert_final_newline = true
trim_trailing_whitespace = true
indent_style = space
indent_size = 2

[*.md]
trim_trailing_whitespace = false

[Makefile]
indent_style = tab
"
    create_file_if_missing ".editorconfig" "$editorconfig_content"
    
    # .gitattributes
    local gitattributes_content="* text=auto eol=lf
*.jpg binary
*.png binary
*.gif binary
*.ico binary
*.mov binary
*.mp4 binary
*.mp3 binary
*.flv binary
*.fla binary
*.swf binary
*.gz binary
*.zip binary
*.7z binary
*.ttf binary
*.eot binary
*.woff binary
*.pyc binary
*.pdf binary
"
    create_file_if_missing ".gitattributes" "$gitattributes_content"
    
    # .gitignore
    local gitignore_content="# Node
node_modules/
npm-debug.log*
yarn-debug.log*
yarn-error.log*
.npm
.eslintcache

# Python
__pycache__/
*.py[cod]
*\$py.class
*.so
.Python
venv/
ENV/
env/
.venv
pip-log.txt
pip-delete-this-directory.txt
.pytest_cache/

# macOS
.DS_Store
.AppleDouble
.LSOverride
._*

# Linux
*~
.directory

# VSCode
.vscode/
!.vscode/settings.json
!.vscode/tasks.json
!.vscode/launch.json
!.vscode/extensions.json

# Environment
.env
.env.local
.env.*.local

# Logs
logs/
*.log

# Build outputs
dist/
build/
*.egg-info/
"
    create_file_if_missing ".gitignore" "$gitignore_content"
    
    # .env.example
    local env_example_content="# Environment variables template
# Copy to .env and fill in your values

# Example variables:
# DATABASE_URL=postgresql://localhost/mydb
# API_KEY=your_api_key_here
"
    create_file_if_missing ".env.example" "$env_example_content"
    
    # .vscode/settings.json
    create_dir_if_missing ".vscode"
    local vscode_settings_content='{
  "editor.formatOnSave": true,
  "editor.codeActionsOnSave": {
    "source.fixAll": "explicit"
  },
  "files.insertFinalNewline": true,
  "files.trimTrailingWhitespace": true,
  "files.eol": "\\n"
}
'
    create_file_if_missing ".vscode/settings.json" "$vscode_settings_content"
    
    # .github/workflows/ci.yml
    create_dir_if_missing ".github/workflows"
    local ci_workflow_content='name: CI

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main, develop ]

jobs:
  lint:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Placeholder lint
        run: echo "Add your linting commands here"
'
    create_file_if_missing ".github/workflows/ci.yml" "$ci_workflow_content"
    
    # Directory structure
    create_dir_if_missing "src"
    create_dir_if_missing "scripts"
    create_dir_if_missing "tests"
    create_dir_if_missing "docs"
    
    # .keep files for empty directories
    if [[ "$DRY_RUN" == false ]]; then
        for dir in src scripts tests docs; do
            if [[ ! -f "$dir/.keep" ]] && [[ -z "$(ls -A "$dir" 2>/dev/null)" ]]; then
                touch "$dir/.keep"
                log "Created: $dir/.keep"
            fi
        done
    else
        log_dry_run "Would create .keep files in empty directories"
    fi
    
    # Git initialization
    if [[ "$INIT_GIT" == true ]]; then
        if [[ ! -d ".git" ]]; then
            run_cmd git init
            log "Initialized git repository"
        else
            log "Git repository already initialized"
        fi
        
        if [[ "$DRY_RUN" == false ]] && [[ -d ".git" ]]; then
            git add .
            if ! git diff --cached --quiet; then
                git commit -m "chore: initial scaffold"
                log "Created initial commit"
            else
                log "No changes to commit"
            fi
        elif [[ "$DRY_RUN" == true ]]; then
            log_dry_run "Would add files and create initial commit"
        fi
    fi
    
    log "Project module complete"
}

# ============================================================================
# Main Execution
# ============================================================================

usage() {
    cat << EOF
$SCRIPT_NAME (version $SCRIPT_VERSION)

Usage: $0 [OPTIONS]

Options:
  -h, --help              Show this help message
  -y, --yes               Non-interactive mode (assume yes)
  -n, --dry-run           Dry run mode (show what would be done)
  -a, --all               Install all modules
  -m, --modules MODULES   Comma-separated list of modules to install
                          Available: ${AVAILABLE_MODULES[*]}
  
  Project module options:
  --project-name NAME     Project name (default: current directory name)
  --license TYPE          License type: mit|none (default: mit)
  --init-git              Initialize git repository and create initial commit
  --force                 Overwrite existing files

Environment variables:
  DOTFILES_REPO          Git repository URL for dotfiles module

Examples:
  $0 -y --all
  $0 -y --modules core,node,python
  $0 -y --modules project --project-name "My App" --init-git
  $0 -n --modules project,core,node

EOF
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                usage
                exit 0
                ;;
            -y|--yes)
                YES_MODE=true
                shift
                ;;
            -n|--dry-run)
                DRY_RUN=true
                shift
                ;;
            -a|--all)
                ALL_MODULES=true
                shift
                ;;
            -m|--modules)
                IFS=',' read -ra MODULES <<< "$2"
                shift 2
                ;;
            --project-name)
                PROJECT_NAME="$2"
                shift 2
                ;;
            --license)
                PROJECT_LICENSE="$2"
                shift 2
                ;;
            --init-git)
                INIT_GIT=true
                shift
                ;;
            --force)
                FORCE_OVERWRITE=true
                shift
                ;;
            *)
                log_error "Unknown option: $1"
                usage
                exit 1
                ;;
        esac
    done
    
    # Default modules if none specified
    if [[ "$ALL_MODULES" == false ]] && [[ ${#MODULES[@]} -eq 0 ]]; then
        MODULES=("project" "core")
        log "No modules specified, defaulting to: ${MODULES[*]}"
    fi
    
    # Expand --all
    if [[ "$ALL_MODULES" == true ]]; then
        MODULES=("${AVAILABLE_MODULES[@]}")
    fi
    
    # Validate modules
    for module in "${MODULES[@]}"; do
        local valid=false
        for available in "${AVAILABLE_MODULES[@]}"; do
            if [[ "$module" == "$available" ]]; then
                valid=true
                break
            fi
        done
        if [[ "$valid" == false ]]; then
            log_error "Invalid module: $module"
            log_error "Available modules: ${AVAILABLE_MODULES[*]}"
            exit 1
        fi
    done
}

main() {
    log "$SCRIPT_NAME (version $SCRIPT_VERSION)"
    log "Log file: $LOG_FILE"
    
    parse_args "$@"
    detect_platform
    
    if [[ "$DRY_RUN" == true ]]; then
        log "=== DRY RUN MODE ==="
    fi
    
    log "Modules to install: ${MODULES[*]}"
    
    for module in "${MODULES[@]}"; do
        case $module in
            core)
                module_core
                ;;
            node)
                module_node
                ;;
            python)
                module_python
                ;;
            docker)
                module_docker
                ;;
            vscode)
                module_vscode
                ;;
            dotfiles)
                module_dotfiles
                ;;
            project)
                module_project
                ;;
        esac
    done
    
    log "=== Setup Complete ==="
    log "Log saved to: $LOG_FILE"
}

main "$@"