# dotfiles

My configs for macOS and Ubuntu: zsh, Ghostty, Rex, Doom Emacs and git.

## New Mac

```sh
git clone https://github.com/z-costa/dotfiles.git ~/dotfiles
cd ~/dotfiles && ./install.sh --packages
```

- The first `git` command may open a popup to install Apple's Command Line Tools.
  Accept it, wait for it to finish, then run the clone again.
- Homebrew asks for your password. Ignore the "Next steps" it prints at the end,
  `.zshrc` already has them.

## New Ubuntu machine

```sh
sudo apt install git
git clone https://github.com/z-costa/dotfiles.git ~/dotfiles
cd ~/dotfiles && ./install.sh --packages
chsh -s "$(command -v zsh)"
```

Log out and back in to start using zsh.

Rex has no Linux app yet, so this installs only its server. To open this machine's
terminals from Rex on a Mac, run `rex server install` and make sure the Mac can log
in over SSH.

## What it does

| Command | Result |
| --- | --- |
| `./install.sh` | Links the configs, installs oh-my-zsh with its plugins, Fira Code and Fira Sans |
| `./install.sh --packages` | Also installs Ghostty, Rex, Miniforge (conda and mamba), Emacs, Doom Emacs and other programs. On macOS these are listed in the `Brewfile` |
| `./install.sh --rex` | Also applies the saved Rex appearance settings. Quit Rex first |
| `./install.sh --dry-run` | Shows what would happen without changing anything |

Files that are in the way are moved to `~/.dotfiles-backup`.

Don't run `conda init` or `mamba shell init`. `.zshrc` already has their hooks.

## If something fails

Fix the error and run the same command again. It skips what is already done. If
Doom's own setup failed, run this instead:

```sh
~/.config/emacs/bin/doom sync
```

## Prompt

The `ze` theme has two settings. Try them in one tab:

```sh
ZE_PALETTE=catppuccin ZE_SYMBOL=waves exec zsh
```

To keep them, set them in `.zshrc` above `source $ZSH/oh-my-zsh.sh`.

| Setting | Values |
| --- | --- |
| `ZE_PALETTE` | `default` (Dracula), `catppuccin`, `half-life`, `half-life-catppuccin` |
| `ZE_SYMBOL` | `lambda` λ (default), `waves` ≋, `hammer-and-sickle` ☭, `yin-yang` ☯, `biohazard` ☣, `nuclear` ☢ |

## Saving changes

The configs in the home folder are links to this repo, so edit them as usual, then:

```sh
cd ~/dotfiles
git diff
git add -A && git commit -m "Describe the change" && git push
```

This repo is public. Check the diff for passwords and tokens before committing.

Rex keeps its settings elsewhere. After changing how it looks, run
`./rex/settings.sh export` before committing. After installing new Homebrew
programs, update the `Brewfile`:

```sh
brew bundle dump --force --formula --cask --tap --file=Brewfile
```

To push from a new machine, add its SSH key to GitHub, then run:

```sh
git remote set-url origin git@github.com:z-costa/dotfiles.git
```
