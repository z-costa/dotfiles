#!/usr/bin/env bash
# Sets up these dotfiles on macOS or Linux. Safe to run more than once.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Links the config files into your home folder and installs oh-my-zsh with its
plugins. Files that are in the way are moved to ~/.dotfiles-backup first.

Options:
  --packages   Also install everything in the Brewfile (macOS)
  --rex        Also apply the saved Rex appearance settings (macOS, quit Rex first)
  --dry-run    Show what would happen without changing anything
  -h, --help   Show this help
EOF
}

packages=false rex=false dry_run=false
for arg in "$@"; do
  case $arg in
    --packages) packages=true ;;
    --rex) rex=true ;;
    --dry-run) dry_run=true ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; usage >&2; exit 2 ;;
  esac
done

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
backup="$HOME/.dotfiles-backup/$(date +%Y-%m-%d_%H%M%S)"
os=$(uname -s)

run() {
  if $dry_run; then echo "  would run: $*"; else "$@"; fi
}

# link <path in repo> <destination>
link() {
  local src="$repo/$1" dst=$2
  if [[ -L $dst && $(readlink "$dst") == "$src" ]]; then
    echo "ok      $dst"
    return
  fi
  if [[ -e $dst || -L $dst ]]; then
    echo "backup  $dst"
    run mkdir -p "$backup/$(dirname "$1")"
    run mv "$dst" "$backup/$1"
  fi
  echo "link    $dst"
  run mkdir -p "$(dirname "$dst")"
  run ln -s "$src" "$dst"
}

# clone <url> <destination>
clone() {
  if [[ -e $2 ]]; then
    echo "ok      $2"
  else
    echo "clone   $2"
    run git clone --quiet --depth 1 "$1" "$2"
  fi
}

command -v git >/dev/null || { echo "git is required. Install it and run this again." >&2; exit 1; }

echo "== oh-my-zsh"
omz="$HOME/.oh-my-zsh"
clone https://github.com/ohmyzsh/ohmyzsh.git "$omz"
clone https://github.com/zsh-users/zsh-autosuggestions.git "$omz/custom/plugins/zsh-autosuggestions"
clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$omz/custom/plugins/zsh-syntax-highlighting"

echo "== Config files"
link .zshrc "$HOME/.zshrc"
link .gitconfig "$HOME/.gitconfig"
link .oh-my-zsh/custom/themes/ze.zsh-theme "$omz/custom/themes/ze.zsh-theme"
for file in init.el config.el packages.el; do
  link ".config/doom/$file" "$HOME/.config/doom/$file"
done
if [[ $os == Darwin ]]; then
  link .config/ghostty/config.ghostty "$HOME/Library/Application Support/com.mitchellh.ghostty/config.ghostty"
  link .config/emacs-plus/build.yml "$HOME/.config/emacs-plus/build.yml"
else
  link .config/ghostty/config.ghostty "$HOME/.config/ghostty/config.ghostty"
fi

if $packages; then
  echo "== Packages"
  if [[ $os != Darwin ]]; then
    echo "The Brewfile is for macOS. Install packages with your own package manager."
  else
    brew=$(command -v brew || true)
    if [[ -z $brew && -x /opt/homebrew/bin/brew ]]; then brew=/opt/homebrew/bin/brew; fi
    if [[ -z $brew ]]; then
      echo "Homebrew is missing. Install it from https://brew.sh and run this again." >&2
      exit 1
    fi
    run "$brew" bundle install --file="$repo/Brewfile"
  fi
fi

if $rex; then
  echo "== Rex"
  if [[ $os != Darwin ]]; then
    echo "Rex appearance settings only apply to the Mac app."
  else
    run "$repo/rex/settings.sh" import
  fi
fi

echo "== Done"
if [[ ! -x $HOME/miniforge3/bin/conda ]]; then
  echo "conda is missing: https://github.com/conda-forge/miniforge (install to ~/miniforge3)"
fi
if [[ ! -x $HOME/.config/emacs/bin/doom ]]; then
  echo "Doom Emacs is missing: git clone --depth 1 https://github.com/doomemacs/doomemacs ~/.config/emacs && ~/.config/emacs/bin/doom install"
fi
if [[ ${SHELL:-} != */zsh ]]; then
  echo "zsh is not your default shell. Install it if needed, then run: chsh -s \"\$(command -v zsh)\""
fi
echo "Open a new terminal, or run: exec zsh"
