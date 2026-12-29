#!/usr/bin/env bash
# Sets up these dotfiles on macOS or Linux. Safe to run more than once.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Links the config files into your home folder and installs oh-my-zsh with its
plugins and the Fira Code font. Files that are in the way are moved to
~/.dotfiles-backup first.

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

fira_version=6.2
fira_sha256=0949915ba8eb24d89fd93d10a7ff623f42830d7c5ffc3ecbf960e4ecad3e3e79

# download_fira_code <destination folder>
download_fira_code() {
  local tmp sum
  tmp=$(mktemp -d)
  # shellcheck disable=SC2064 # expand now, tmp is local
  trap "rm -rf '$tmp'" EXIT
  curl -fsSL -o "$tmp/fira.zip" \
    "https://github.com/tonsky/FiraCode/releases/download/$fira_version/Fira_Code_v$fira_version.zip"
  if command -v sha256sum >/dev/null; then
    sum=$(sha256sum "$tmp/fira.zip")
  else
    sum=$(shasum -a 256 "$tmp/fira.zip")
  fi
  if [[ ${sum%% *} != "$fira_sha256" ]]; then
    echo "The Fira Code download doesn't match its checksum, not installing it." >&2
    return 1
  fi
  mkdir -p "$1"
  unzip -qjo "$tmp/fira.zip" 'ttf/*.ttf' -d "$1"
  if command -v fc-cache >/dev/null; then fc-cache -f "$1"; fi
}

install_fira_code() {
  local dest="$HOME/.local/share/fonts/FiraCode" tool
  if [[ $os == Darwin ]]; then dest="$HOME/Library/Fonts/FiraCode"; fi
  if [[ -n $(find "$HOME/Library/Fonts" /Library/Fonts "$HOME/.local/share/fonts" \
    /usr/share/fonts /usr/local/share/fonts -name 'FiraCode-*' 2>/dev/null || true) ]]; then
    echo "ok      Fira Code"
    return
  fi
  if $packages && [[ $os == Darwin ]]; then
    echo "later   Fira Code (in the Brewfile)"
    return
  fi
  for tool in curl unzip; do
    if ! command -v "$tool" >/dev/null; then
      echo "skip    Fira Code: install $tool and run this again" >&2
      return
    fi
  done
  echo "install Fira Code to $dest"
  run download_fira_code "$dest"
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

echo "== Font"
install_fira_code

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
