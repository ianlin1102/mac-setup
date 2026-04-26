#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NIX_REPO="$HOME/Workspace/nix"

echo "==> Brewfile (formulae, casks, taps, vscode ext)"
brew bundle --file="$HERE/Brewfile"

echo "==> oh-my-zsh"
[ -d ~/.oh-my-zsh ] || git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh ~/.oh-my-zsh

echo "==> powerlevel10k"
[ -d ~/.oh-my-zsh/custom/themes/powerlevel10k ] || \
  git clone --depth=1 https://github.com/romkatv/powerlevel10k ~/.oh-my-zsh/custom/themes/powerlevel10k

echo "==> zsh-syntax-highlighting"
[ -d ~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting ] || \
  git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting ~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting

echo "==> tmux plugin manager"
[ -d ~/.config/tmux/plugins/tpm ] || {
  mkdir -p ~/.config/tmux/plugins
  git clone --depth=1 https://github.com/tmux-plugins/tpm ~/.config/tmux/plugins/tpm
}

echo "==> dotfiles from $NIX_REPO and from this dir"
mkdir -p ~/.config/yabai ~/.config/karabiner ~/.config/ghostty ~/.config/tmux

cp "$NIX_REPO/modules/shared/config/p10k.zsh"    ~/.p10k.zsh
cp "$NIX_REPO/modules/darwin/config/karabiner.json" ~/.config/karabiner/karabiner.json
cp "$HERE/dotfiles/.zshrc"             ~/.zshrc
cp "$HERE/dotfiles/yabairc"            ~/.config/yabai/yabairc
chmod +x ~/.config/yabai/yabairc
cp "$HERE/dotfiles/ghostty.config"     ~/.config/ghostty/config
cp "$HERE/dotfiles/tmux.conf"          ~/.config/tmux/tmux.conf

echo "==> nvram boot-arg for yabai SA on Apple Silicon (idempotent)"
sudo nvram boot-args=-arm64e_preview_abi

echo "==> sudoers entry for password-less yabai --load-sa"
HASH="$(shasum -a 256 "$(which yabai)" | cut -d' ' -f1)"
echo "$(whoami) ALL=(root) NOPASSWD: sha256:$HASH $(which yabai) --load-sa" | \
  sudo tee /private/etc/sudoers.d/yabai >/dev/null
sudo chmod 440 /private/etc/sudoers.d/yabai

echo "==> start services"
yabai --restart-service
brew services start tmux 2>/dev/null || true

cat <<'EOF'

✓ Automated steps done.

Manual steps still required (see README.md):
  1. Boot to Recovery, run csrutil disable + authenticated-root disable
     (answer Y to all prompts including Permissive Security)
  2. After reboot, enable Karabiner DriverKit in System Settings
     → Privacy & Security → Login Items & Extensions → Driver Extensions
  3. Grant Accessibility / Input Monitoring to: Karabiner-Elements,
     Karabiner-Core-Service, karabiner_grabber, yabai
  4. Install tmux plugins: open tmux, press Ctrl+B then Shift+I

EOF
