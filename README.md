# iTerm2 Plan A + Git 工作流

使用你的 Git 仓库把 iTerm2 偏好（含颜色、主题、键位、窗口样式）、字体、Dynamic Profiles 等长期同步。

## 脚本
- `setup_iterm2_sync_old_mac_git.sh`：在**老 Mac**运行，把现有配置推送到远端仓库。
- `setup_iterm2_sync_new_mac_git.sh`：在**新 Mac**运行，从远端拉取并应用配置。

## 快速开始
**老 Mac：**
```bash
REPO_URL="git@github.com:PengJiang520/iterm2-sync.git"    # 改成你的仓库地址
SYNC_DIR="$HOME/iterm2-sync"                    # 本地同步目录（可自定义）
bash setup_iterm2_sync_old_mac_git.sh "$REPO_URL" "$SYNC_DIR"
```
这会：
- 若目录未建/非仓库：自动 `git clone`；否则自动 `git pull`。
- 将 iTerm2 设置为从 `SYNC_DIR` 读取/保存偏好，并写入 `com.googlecode.iterm2.plist`。
- 备份 Dynamic Profiles、常见字体到 `fonts/`，可选备份 `.zshrc`/`.p10k.zsh` 到 `extras/`。
- 自动 `git add/commit/push` 到远端默认分支。

**新 Mac：**
```bash
REPO_URL="git@github.com:PengJiang520/iterm2-sync.git"
SYNC_DIR="$HOME/iterm2-sync"
bash setup_iterm2_sync_new_mac_git.sh "$REPO_URL" "$SYNC_DIR"
```
这会：
- 自动 `git clone`（或 `pull` 更新）
- 指向 `SYNC_DIR` 作为 iTerm2 偏好目录
- 安装 `fonts/` 下字体并恢复 Dynamic Profiles

## 建议
- **仓库设为私有**（若包含字体/个人配置）。或在 `.gitignore` 里排除 `fonts/` 并在新机用 Homebrew 安装字体：
  ```bash
  brew tap homebrew/cask-fonts
  brew install --cask font-meslo-lg-nerd-font
  ```
- 如使用 powerlevel10k，推荐 MesloLGS Nerd Font。
