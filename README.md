# Mac setup record

Personal setup snapshot for evergreen / IanLin (M4 Max, macOS 26+).
Created after the Apr 2026 logic-board-replacement incident wiped the Nix store.
Replaces the previous nix-darwin/nix-homebrew approach with plain Homebrew + manual configs.

## What's in here

| File | What it is |
|---|---|
| `Brewfile` | All formulae, casks, taps, and VS Code extensions (`brew bundle dump`) |
| `dotfiles/.zshrc` | zsh: oh-my-zsh + powerlevel10k + plugins + ls colors |
| `dotfiles/yabairc` | yabai window-management config (uses SA) |
| `dotfiles/ghostty.config` | Ghostty: Hack Nerd Font Mono, Night Owl theme, tmux prefix keybinds |
| `dotfiles/tmux.conf` | tmux: vi mode, mouse, hjkl pane nav, power-theme |
| `restore.sh` | Bootstrap script — runs everything that can be automated |

## Companion repo

`~/Workspace/nix` (fork of github.com/dimmyjing/nix-config) is the source of:
- `karabiner.json` (caps_lock dual-role + Cmd+H/L → yabai)
- `p10k.zsh` (powerlevel10k theme config)

`restore.sh` reads from there. Keep that repo cloned alongside this one when restoring.

## Restore on a fresh / repaired Mac

Prerequisites:
1. Install Homebrew first: https://brew.sh
2. Clone `~/Workspace/nix` from your fork
3. Clone this repo to `~/Workspace/mac-setup`

Then:

```bash
~/Workspace/mac-setup/restore.sh
```

This handles: brew packages, oh-my-zsh + p10k + syntax-highlighting, tmux plugin manager, copying all dotfiles into place, sudoers entry for yabai, nvram boot-arg, restarting services.

## Manual steps that can't be scripted

These all need GUI / Recovery / explicit user approval:

### 1. Disable SIP (required for yabai scripting addition)

Apple Silicon flow:
1. Apple menu → Shut Down
2. Hold Power until "Loading startup options..."
3. Options → Continue → enter password
4. Utilities → Startup Security Utility → choose your disk → Reduced Security
   - Tick "Allow user management of kernel extensions from identified developers"
5. Utilities → Terminal:
   ```
   csrutil disable
   csrutil authenticated-root disable
   ```
   **Answer `y` to ALL prompts including the one mentioning "Permissive Security"** — that's the gotcha.
6. After running each command, run `csrutil status` *while still in Recovery* and confirm it says `disabled`.
7. Apple menu → Restart.

### 2. Verify with bputil after reboot

```bash
sudo bputil -d
```
Expected:
- `Security Mode: Reduced` (smb0=1)
- `3rd Party Kexts Status: Enabled` (smb2=1)
- `SIP Status: Disabled` (sip0=1)
- `Signed System Volume Status: Disabled` (sip1=1)

### 3. Enable systemextensions developer mode

```bash
sudo systemextensionsctl developer on
```

### 4. Enable Karabiner DriverKit

System Settings → 隐私与安全性 → 登录项与扩展 → **Driver Extensions** → toggle `org.pqrs.Karabiner-DriverKit-VirtualHIDDevice` to ON. Type password to confirm.

If status is stuck on `[terminating for disable but still running]`, reboot once and retry.

### 5. Grant TCC permissions

System Settings → 隐私与安全性:

- **输入监控 (Input Monitoring)**: Karabiner-Elements, Karabiner-Core-Service, karabiner_grabber
- **辅助功能 (Accessibility)**: yabai, Karabiner-Elements

If a permission was previously granted to an old binary signature (after a reinstall), toggle OFF then ON to re-sign.

### 6. Install tmux plugins

In a tmux session, press `Ctrl+B` then `Shift+I`. TPM downloads `tmux-sensible` and `tmux-power`.

### 7. Reduced motion (for snappy space switching even without yabai)

System Settings → 辅助功能 → 显示 → tick "减少动态效果".

(Cannot be set via `defaults write` — `com.apple.universalaccess` is protected.)

## Verifying the install

```bash
# SIP
csrutil status                    # disabled
csrutil authenticated-root status # disabled
nvram boot-args                   # -arm64e_preview_abi

# Karabiner driver
cat "/Library/Application Support/org.pqrs/tmp/karabiner_core_service_state.json"
# expect driver_activated: true, driver_connected: true

# yabai
yabai --version                   # 7.x
tail /tmp/yabai_$USER.err.log     # should be empty
yabai -m space --focus next       # should switch space (no error)

# tmux
tmux -V
```

## Testing the keymaps

- Single-tap **Caps Lock** → emits Esc
- **Caps Lock + a** → emits Ctrl+A
- **Cmd+H / Cmd+L** → previous / next macOS space (instant, no slide animation)
- **Ctrl+H/J/K/L** in tmux → switch pane

## Known gotchas

- **Time Machine doesn't back up `/nix`** — that's how we lost the original setup. Brewfile + this repo + ~/Workspace/nix avoid this completely.
- **Reduced Security alone does NOT let `csrutil disable` persist on Apple Silicon.** You must answer "y" to the Permissive Security prompt during csrutil disable, otherwise it silently no-ops.
- **macOS Cmd+H is "Hide app"** — Karabiner intercepts BEFORE that, so this works as long as the driver is activated. If Cmd+H starts hiding apps, your driver is disabled.
- **Ghostty needs Cmd+Q (full quit) or Cmd+Shift+, (reload) to pick up config changes** — closing/reopening a window isn't enough.
- **Apple Silicon needs `nvram boot-args=-arm64e_preview_abi`** for yabai SA. Without it, SA load fails with "missing required nvram boot-arg".
