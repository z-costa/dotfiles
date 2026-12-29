#!/usr/bin/env bash
# Sets up these dotfiles on macOS or Linux. Safe to run more than once.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Links the config files into your home folder and installs oh-my-zsh with its
plugins and the Fira Code and Fira Sans fonts. Files that are in the way are
moved to ~/.dotfiles-backup first.

Options:
  --packages   Also install programs: Ghostty, Rex, Miniforge (conda and mamba),
               Emacs and Doom Emacs. Uses Homebrew on macOS (installing it if it's
               missing) and apt on Ubuntu, and may ask for your password. Rex on
               Linux is only the server.
  --rex        Also apply the saved Rex appearance settings (macOS, quit Rex
               first). A new Rex installed by --packages gets them anyway.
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

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# fetch <url> <sha256> <file>
fetch() {
  local sum
  curl -fsSL -o "$3" "$1"
  if command -v sha256sum >/dev/null; then
    sum=$(sha256sum "$3")
  else
    sum=$(shasum -a 256 "$3")
  fi
  if [[ ${sum%% *} != "$2" ]]; then
    echo "The download doesn't match its checksum, not installing it: $1" >&2
    return 1
  fi
}

fira_code() {
  local version=6.2
  fetch "https://github.com/tonsky/FiraCode/releases/download/$version/Fira_Code_v$version.zip" \
    0949915ba8eb24d89fd93d10a7ff623f42830d7c5ffc3ecbf960e4ecad3e3e79 "$tmp/fira-code.zip"
  mkdir -p "$1"
  unzip -qjo "$tmp/fira-code.zip" 'ttf/*.ttf' -d "$1"
}

fira_sans() {
  local commit=413dae4776d9fd4fdda7651041994200d1d87a76 style sum
  mkdir -p "$tmp/fira-sans"
  while read -r style sum; do
    fetch "https://raw.githubusercontent.com/google/fonts/$commit/ofl/firasans/FiraSans-$style.ttf" \
      "$sum" "$tmp/fira-sans/FiraSans-$style.ttf"
  done <<'EOF'
Regular c29556a2719bf613ef3d5e070e40d903a8965d9c081beca1375dc1e6e0f93c23
Italic a4204f9a8029c1c55daa5385ac95936f74abea3e232770f1fb2862a19d1dfa13
Bold a4d8e149ecdd4874a0726eb0af894488b3b31c423d6b0017c8f415ed1b795b45
BoldItalic 1b96c16db9819bcaa9d588068bb397bb6e977c4874965d3d50d789a1943757eb
EOF
  mkdir -p "$1"
  cp "$tmp"/fira-sans/*.ttf "$1/"
}

# install_font <name> <file prefix> <function that installs it to a folder>
install_font() {
  local dest="$HOME/.local/share/fonts/$2" tool
  if [[ $os == Darwin ]]; then dest="$HOME/Library/Fonts/$2"; fi
  if [[ -n $(find "$HOME/Library/Fonts" /Library/Fonts "$HOME/.local/share/fonts" \
    /usr/share/fonts /usr/local/share/fonts -name "$2-*" 2>/dev/null || true) ]]; then
    echo "ok      $1"
    return
  fi
  for tool in curl unzip; do
    if ! command -v "$tool" >/dev/null; then
      echo "skip    $1: install $tool and run this again" >&2
      return
    fi
  done
  echo "install $1 to $dest"
  run "$3" "$dest"
  if command -v fc-cache >/dev/null; then run fc-cache -f "$dest"; fi
}

miniforge() {
  local version=26.11.0-0
  fetch "https://github.com/conda-forge/miniforge/releases/download/$version/Miniforge3-$version-$1.sh" \
    "$2" "$tmp/miniforge.sh"
  bash "$tmp/miniforge.sh" -b -p "$HOME/miniforge3"
}

install_miniforge() {
  local dir="$HOME/miniforge3" platform sum
  if [[ -x $dir/bin/conda ]]; then
    echo "ok      $dir"
    return
  fi
  if [[ -e $dir ]]; then
    echo "skip    Miniforge: $dir exists but has no conda in it. Move it away and run this again." >&2
    return
  fi
  case $os-$(uname -m) in
    Darwin-arm64) platform=MacOSX-arm64 sum=f509ae502e54439ac040dc2bd16fe4fb6e94fcc69d268bc3ed4043e055bbcf73 ;;
    Darwin-x86_64) platform=MacOSX-x86_64 sum=2852b36316bea41257e46078fb2c0562fa0fd05d9f0d3f5fb242abe449edea7e ;;
    Linux-x86_64) platform=Linux-x86_64 sum=40056e9f80834988db372dd68fe3c62d1dde98ea1d83d47c68e3850e64d188d7 ;;
    Linux-aarch64) platform=Linux-aarch64 sum=52ee785a0d93d7ad9d917bb02acba83e4ffa86d5ea8d39e1fca34a0f88493648 ;;
    *) echo "skip    Miniforge: no download for $os $(uname -m)" >&2; return ;;
  esac
  echo "install Miniforge (conda and mamba) to $dir"
  run miniforge "$platform" "$sum"
}

# What the Brewfile covers on macOS, limited to what these configs use.
apt_packages=(
  git zsh curl unzip fontconfig
  emacs ripgrep fd-find aspell aspell-en shellcheck
  build-essential cmake libtool-bin libvterm-dev                # Doom vterm
  autoconf automake pkg-config libpng-dev zlib1g-dev            # Doom pdf
  libpoppler-glib-dev libpoppler-private-dev
)

as_root() {
  if [[ $(id -u) == 0 ]]; then "$@"; else sudo "$@"; fi
}

find_brew() {
  local path
  if command -v brew; then return; fi
  for path in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x $path ]]; then echo "$path"; return; fi
  done
}

homebrew() {
  curl -fsSL -o "$tmp/homebrew.sh" https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh
  /bin/bash "$tmp/homebrew.sh"
}

install_packages() {
  local brew
  if [[ $os == Darwin ]]; then
    brew=$(find_brew)
    if [[ -z $brew ]]; then
      echo "install Homebrew (ignore its \"Next steps\", .zshrc already has them)"
      run homebrew
      brew=$(find_brew)
    fi
    if [[ -n $brew ]]; then
      run "$brew" bundle install --file="$repo/Brewfile"
      eval "$("$brew" shellenv)"
    elif $dry_run; then
      run brew bundle install --file="$repo/Brewfile"
    else
      echo "Homebrew was installed but can't be found. Open a new terminal and run this again." >&2
      exit 1
    fi
  elif command -v apt-get >/dev/null; then
    run as_root apt-get update
    run as_root apt-get install -y "${apt_packages[@]}"
  else
    echo "Only Homebrew and apt are supported. Install these yourself: ${apt_packages[*]}" >&2
    exit 1
  fi
}

# On macOS, Ghostty is in the Brewfile.
install_ghostty_linux() {
  if command -v ghostty >/dev/null; then
    echo "ok      Ghostty"
  elif [[ -n $(apt-cache show ghostty 2>/dev/null || true) ]]; then
    echo "install Ghostty with apt"
    run as_root apt-get install -y ghostty
  elif command -v snap >/dev/null; then # Ubuntu before 26.04
    echo "install Ghostty with snap"
    run as_root snap install ghostty --classic
  else
    echo "skip    Ghostty: no package found, see https://ghostty.org/docs/install/binary" >&2
  fi
}

# rex_app <applications folder>
rex_app() {
  local image="$tmp/rex" status=0
  curl -fsSL -o "$tmp/rex.dmg" https://blob.superlogical.com/download/rex-app/stable/latest.dmg
  mkdir "$image"
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$image" "$tmp/rex.dmg"
  # The download has no fixed checksum, so check that its developer signed it.
  if codesign --verify --deep --strict \
    -R='anchor apple generic and certificate leaf[subject.OU] = "AG92C3PT77"' "$image/Rex.app"; then
    ditto "$image/Rex.app" "$1/Rex.app" || status=1
  else
    echo "Rex isn't signed by its developer, not installing it." >&2
    status=1
  fi
  hdiutil detach -quiet "$image"
  return $status
}

rex_server() {
  curl -fsSL -o "$tmp/rex.sh" https://pkgs.superlogical.com/rex/install.sh
  sh "$tmp/rex.sh"
}

install_rex() {
  if [[ $os == Darwin ]]; then
    if [[ -d /Applications/Rex.app ]]; then
      echo "ok      Rex"
      return
    fi
    echo "install Rex to /Applications"
    run rex_app /Applications
    rex=true
  elif command -v rex >/dev/null; then
    echo "ok      Rex server"
  else
    echo "install Rex server"
    run rex_server
    echo "To reach this machine from Rex on your Mac, run: rex server install"
  fi
}

install_doom() {
  local dir="$HOME/.config/emacs"
  if [[ -x $dir/bin/doom ]]; then
    echo "ok      $dir"
    return
  fi
  if [[ -e $dir ]]; then
    echo "skip    Doom Emacs: $dir already has another Emacs config" >&2
    return
  fi
  clone https://github.com/doomemacs/doomemacs.git "$dir"
  if ! run "$dir/bin/doom" install --force --no-config; then
    echo "Doom's setup failed. Fix the error above, then run: $dir/bin/doom sync" >&2
    exit 1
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
  install_packages
  if [[ $os != Darwin ]]; then install_ghostty_linux; fi
  install_rex
fi

echo "== Fonts"
install_font "Fira Code" FiraCode fira_code
install_font "Fira Sans" FiraSans fira_sans

if $packages; then
  echo "== Miniforge"
  install_miniforge
  echo "== Doom Emacs"
  install_doom
fi

if $rex; then
  echo "== Rex settings"
  if [[ $os != Darwin ]]; then
    echo "Rex appearance settings only apply to the Mac app."
  else
    run "$repo/rex/settings.sh" import
  fi
fi

echo "== Done"
if [[ ! -x $HOME/miniforge3/bin/conda ]]; then
  echo "Miniforge (conda and mamba) is missing: run ./install.sh --packages"
fi
if [[ ! -x $HOME/.config/emacs/bin/doom ]]; then
  echo "Doom Emacs is missing: run ./install.sh --packages"
elif [[ -e $HOME/.emacs.d ]]; then
  echo "Emacs will use ~/.emacs.d instead of Doom. Rename that folder to use Doom."
fi
if [[ ${SHELL:-} != */zsh ]]; then
  echo "zsh is not your default shell. Install it if needed, then run: chsh -s \"\$(command -v zsh)\""
fi
echo "Open a new terminal, or run: exec zsh"
