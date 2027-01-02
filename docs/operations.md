# 日常维护

配置仓库位于 `~/nixos-config`，原生配置位于 `~/dotfiles`。不使用 `/etc/nixos`。

## 命令入口

| Recipe | 用途 |
| --- | --- |
| `just check` | 求值全部 flake 输出，不构建（每次修改后的最低验证） |
| `just check-all` | 构建全部 checks：两个 HM profile 与 Nix 格式检查 |
| `just fmt` | 格式化 Nix 文件（跳过生成的硬件配置） |
| `just build` / `just diff` | 构建系统到 `result-system` / 并与当前系统比较闭包 |
| `just home [ryuk-tools]` | 构建 standalone HM profile |
| `just test` | 临时激活，重启后回到原默认世代 |
| `just switch` / `just boot` | 激活并设为默认 / 只设为下次启动默认 |
| `just update` / `just update-input <name>` | 更新全部 / 单个 flake 输入 |
| `just history` | 查看系统世代 |
| `just clean` / `just clean-all` | 删除 7 天前 / 全部非当前世代并回收 Store |
| `just claude-code` | 安装 Claude Code 到 `nix profile`；更新用 `nix profile upgrade nix-claude-code` |

其他按需软件通过 navi 安装到 `nix profile`，清单为 `~/dotfiles/navi/data/packages.yaml`。
`nix profile` 中的软件不随 rebuild 安装或更新；`packages/` 中的包由 profile 引用，随 rebuild 安装。

## 修改流程

1. 编辑 Nix 文件；新增的 `.nix` 文件需先执行 `git add`，否则 flake 求值时不包含该文件。
2. 改动结构、流程或约定时，同步更新 `docs/` 和 `AGENTS.md`。
3. 运行 `just fmt` 和 `just check`，必要时通过 `just diff` 查看闭包变化。
4. 通过 `just test` 验证后，执行 `just switch`。
5. 审阅 diff 后提交；涉及 dotfiles 的改动应先提交 dotfiles 仓库。

更换登录界面或新增持久化路径时，应执行 `just boot` 并重启，不应使用 `just test`。

## 修改 dotfiles

已链接的文件不需要 rebuild：

- niri：保存后自动重载；修改后运行 `niri validate` 检查语法。
- Noctalia：`config.toml` 热重载。
- Rime：在 Fcitx5 菜单执行“重新部署”。缓存未更新时，备份后清理 Rime 的 `build/`，保留
  用户词库和同步目录。
- Neovim：重启后生效。使用新插件前，需先将其加入 `home/programs/neovim.nix`。

新增需要部署的文件时，在 Nix 中用 `config.lib.dotfiles.link` 增加链接并 rebuild。
`nvim/lua/` 和 `navi/` 是整目录链接，在其中新增文件无需修改 Nix 配置。

## 按需启动的服务

| 服务 | 启动 | 停止 |
| --- | --- | --- |
| Samba（只读共享 `~/Public`） | `sudo systemctl start samba.target` | `sudo systemctl stop samba.target` |
| SSH 密码登录（2222 端口，4 小时后自动停止） | `sudo systemctl start sshd-password` | `sudo systemctl stop sshd-password` |
| Sunshine（1080p 内屏） | `systemctl --user start sunshine` | `systemctl --user stop sunshine` |
| Sunshine（1440p 虚拟屏） | `systemctl --user start sunshine-virtual` | `systemctl --user stop sunshine-virtual` |

防火墙规则始终生效；服务停止后，相应端口没有程序监听。Sunshine 运行期间合盖不会触发睡眠，
使用完毕后应停止该服务。

Moonlight 每次连接时，Sunshine 都会把系统默认输出改为 `sink-sunshine-stereo`，所有程序的声音随之转到电视。
若只需把部分程序的声音送到电视，连接后在 `wiremix` 中操作：

1. 在 Output Devices 页选中 Speaker，按 `d` 恢复为默认输出。
2. 在 Playback 页选中目标程序，按 `c`，选择 `sink-sunshine-stereo`。

## SSH 登录

22 端口仅接受公钥认证。添加长期使用的客户端：

1. 在客户端运行 `ssh-keygen -t ed25519`，得到 `~/.ssh/id_ed25519.pub`。
2. 把公钥内容追加为 laptop 上 `~/.ssh/authorized_keys` 的一行（文件权限 0600）。
3. 在客户端运行 `ssh ryuk@<laptop 的 IP>`。

首次使用 `ssh-copy-id` 添加公钥时依赖密码认证，需先启动下述临时服务，并指定 `-p 2222`。
已授权的公钥可通过 `ssh-keygen -lf ~/.ssh/authorized_keys` 查看。

对于不适合存放密钥的设备（例如工作电脑），可临时启用密码认证：

1. 在 laptop 上运行 `sudo systemctl start sshd-password`，也可通过已授权设备的 SSH 会话执行。
2. 在客户端运行 `ssh -p 2222 ryuk@<laptop 的 IP>`。
3. 使用完毕后运行 `sudo systemctl stop sshd-password`。未手动停止时，服务在 4 小时后自动停止。
   服务停止后不再接受新连接，已建立的会话不受影响。

## 更新软件与内核

```bash
git status                    # 建议在工作区无未提交改动时更新
just update                   # 只修改 flake.lock
git diff -- flake.lock        # 确认输入仍指向预期分支
just check && just diff       # 重点检查内核、systemd、显卡驱动、桌面组件
just test                     # 检查服务、网络与桌面
just switch
```

内核、initrd、内核模块或 systemd/glibc 发生重要变化时，需重启并通过 `uname -r` 确认内核版本。
`systemctl --failed` 与 `journalctl -b -p err` 无异常后提交 `flake.lock`。
建议每一至四周更新一次，以控制单次更新的变更范围。

## 回滚

```bash
sudo nixos-rebuild switch --rollback
```

也可在 systemd-boot 菜单中选择旧世代（最多保留 5 项）。问题由依赖更新引起时，应使用
`git restore flake.lock`（未提交）或 `git revert`（已提交）恢复锁文件，避免下次重建时再次
使用存在问题的版本。

## 在其他发行版使用用户环境

安装 Nix 并启用 flakes，把两个仓库克隆到固定位置。dotfiles 是私有仓库，需先在该机器上配置可访问它的
GitHub SSH 密钥：

```bash
git clone git@github.com:aoesun/dotfiles.git ~/dotfiles
git clone https://github.com/aoesun/nixos-config ~/nixos-config
cd ~/nixos-config
nix run home-manager/master -- switch --flake .#ryuk        # 或 .#ryuk-tools
```

standalone HM 不创建系统用户、不修改 `/etc/shells`，也不安装桌面和输入法框架。宿主系统需预先
提供 `ryuk` 用户和 fish 登录 Shell；使用 GUI profile 时，还需提供图形会话和 Fcitx5 Rime。
首次激活前，应移走目标路径上已有的普通文件，避免与 HM 链接冲突。

## 手动步骤

- Chromium 扩展的“允许在无痕模式下运行”：在 `chrome://extensions` 中逐个开启。桌面入口
  默认以无痕模式启动，未开启此选项时扩展不生效。
- 新的 GitHub SSH 公钥需要添加到 GitHub 账户（私钥由 sops-nix 部署到
  `~/.ssh/id_ed25519`）。
