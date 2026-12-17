#!/usr/bin/env bash
#
# install-mtga.sh - Install Magic: The Gathering Arena on Linux using Bottles (Flatpak).
#
# What it does:
#   1. Makes sure the Bottles Flatpak is installed.
#   2. Creates a 64-bit bottle with the "Gaming" environment
#      (DXVK, VKD3D-Proton, d3dx9, d3dcompiler_43/47, core fonts, mono, gecko).
#   3. Downloads the latest official MTG Arena installer from Wizards of the Coast.
#   4. Runs the installer inside the bottle and registers the launcher as a program.
#
# Configuration (environment variables):
#   BOTTLE_NAME  Name of the bottle to create      (default: MTGA)
#   RUNNER       Wine runner to use                (default: protosoda-11.0-3)
#
# Usage:
#   ./install-mtga.sh
#   BOTTLE_NAME=Arena RUNNER=soda-11.0-10 ./install-mtga.sh

set -euo pipefail

BOTTLE_NAME="${BOTTLE_NAME:-MTGA}"
RUNNER="${RUNNER:-protosoda-11.0-3}"
PROGRAM_NAME="MTG Arena"

FLATPAK_ID="com.usebottles.bottles"
VERSION_URL="https://mtgarena.downloads.wizards.com/Live/Windows64/version"
LAUNCHER_SUBPATH="drive_c/Program Files/Wizards of the Coast/MTGA/MTGALauncher/MTGALauncher.exe"

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

if [[ -t 1 ]]; then
  BOLD=$'\e[1m'; GREEN=$'\e[32m'; YELLOW=$'\e[33m'; RED=$'\e[31m'; RESET=$'\e[0m'
else
  BOLD=""; GREEN=""; YELLOW=""; RED=""; RESET=""
fi

info() { printf '%s==>%s %s\n' "$GREEN$BOLD" "$RESET" "$*"; }
warn() { printf '%sWarning:%s %s\n' "$YELLOW$BOLD" "$RESET" "$*" >&2; }
die()  { printf '%sError:%s %s\n' "$RED$BOLD" "$RESET" "$*" >&2; exit 1; }

bottles_cli() {
  flatpak run --command=bottles-cli "$FLATPAK_ID" "$@"
}

usage() {
  sed -n '2,/^$/s/^# \{0,1\}//p' "$0"
}

# ---------------------------------------------------------------------------
# Steps
# ---------------------------------------------------------------------------

check_requirements() {
  command -v flatpak >/dev/null 2>&1 || die "flatpak is not installed. Install it with your distribution's package manager first."
  command -v curl >/dev/null 2>&1    || die "curl is not installed."
}

ensure_bottles() {
  if flatpak info "$FLATPAK_ID" >/dev/null 2>&1; then
    info "Bottles is already installed."
    return
  fi

  info "Installing Bottles from Flathub (user installation)..."
  flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  flatpak install --user -y flathub "$FLATPAK_ID"
}

ensure_components() {
  local components
  components="$(bottles_cli -j list components 2>/dev/null || true)"

  if ! grep -q '"runners": \[ *"' <<<"$components"; then
    die "Bottles has no Wine runner yet. Open Bottles once ('flatpak run $FLATPAK_ID'), complete the first-run setup, then run this script again."
  fi

  if grep -q "\"$RUNNER\"" <<<"$components"; then
    info "Using runner: $RUNNER"
    RUNNER_ARGS=(--runner "$RUNNER")
  else
    warn "Runner '$RUNNER' is not downloaded; Bottles' default runner will be used instead."
    warn "To use it, download it in Bottles > Preferences > Runners and recreate the bottle."
    RUNNER_ARGS=()
  fi
}

bottle_exists() {
  grep -q "\"$BOTTLE_NAME\": {" <<<"$(bottles_cli -j list bottles 2>/dev/null || true)"
}

create_bottle() {
  if bottle_exists; then
    info "Bottle '$BOTTLE_NAME' already exists, reusing it."
    return
  fi

  info "Creating bottle '$BOTTLE_NAME' with the Gaming environment (this installs dependencies and can take several minutes)..."
  bottles_cli new \
    --bottle-name "$BOTTLE_NAME" \
    --environment gaming \
    --arch win64 \
    "${RUNNER_ARGS[@]}"

  bottle_exists || die "Bottle creation failed. Check the output above."
}

download_installer() {
  local version_json installer_url
  info "Looking up the latest MTG Arena installer..."
  version_json="$(curl -fsSL "$VERSION_URL")" || die "Could not reach $VERSION_URL"

  installer_url="$(sed -n 's/.*"CurrentInstallerURL": *"\([^"]*\)".*/\1/p' <<<"$version_json" | head -n1)"
  [[ -n "$installer_url" ]] || die "Could not find the installer URL in the version manifest."

  # Download inside the bottle, so the Bottles sandbox can always read it.
  local installers_dir="$BOTTLE_PATH/drive_c/installers"
  mkdir -p "$installers_dir"
  INSTALLER="$installers_dir/$(basename "$installer_url")"

  if [[ -s "$INSTALLER" ]]; then
    info "Installer already downloaded: $(basename "$INSTALLER")"
  else
    info "Downloading $(basename "$installer_url")..."
    curl -fL --progress-bar -o "$INSTALLER.part" "$installer_url"
    mv "$INSTALLER.part" "$INSTALLER"
  fi
}

run_installer() {
  info "Running the MTG Arena installer inside the bottle..."
  bottles_cli run -b "$BOTTLE_NAME" -e "$INSTALLER"

  # The installer may return before all files are written; give it some time.
  local launcher="$BOTTLE_PATH/$LAUNCHER_SUBPATH"
  for _ in $(seq 1 60); do
    [[ -f "$launcher" ]] && return
    sleep 2
  done
  die "MTG Arena launcher not found at '$launcher'. The installation may have failed."
}

register_program() {
  if grep -q '"executable": "MTGALauncher.exe"' <<<"$(bottles_cli -j programs -b "$BOTTLE_NAME" 2>/dev/null || true)"; then
    info "'$PROGRAM_NAME' is already registered in the bottle."
    return
  fi

  info "Adding '$PROGRAM_NAME' to the bottle's programs..."
  bottles_cli add -b "$BOTTLE_NAME" -n "$PROGRAM_NAME" -p "$BOTTLE_PATH/$LAUNCHER_SUBPATH"
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

main() {
  if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    usage
    exit 0
  fi

  check_requirements
  ensure_bottles
  ensure_components
  create_bottle

  local bottles_root
  bottles_root="$(bottles_cli info bottles-path 2>/dev/null | tail -n1)"
  [[ -d "$bottles_root" ]] || die "Could not determine the Bottles data directory."
  BOTTLE_PATH="$bottles_root/$BOTTLE_NAME"

  if [[ -f "$BOTTLE_PATH/$LAUNCHER_SUBPATH" ]]; then
    info "MTG Arena is already installed in '$BOTTLE_NAME'."
  else
    download_installer
    run_installer
  fi

  register_program

  cat <<EOF

${GREEN}${BOLD}Done!${RESET} Start MTG Arena from Bottles (bottle '$BOTTLE_NAME' > '$PROGRAM_NAME'), or with:

  flatpak run --command=bottles-cli $FLATPAK_ID run -b "$BOTTLE_NAME" -p "$PROGRAM_NAME"

The first launch downloads the game data (several GB): let the launcher finish.
EOF
}

main "$@"
