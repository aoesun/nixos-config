# 日常维护

配置仓库位于 `~/nixos-config`，原生配置位于 `~/dotfiles`。`/etc/nixos` 不使用。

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
| `just software list` | 列出可按需安装的软件与 coding agents |

`just software <name>` 装进 `nix profile`，不随 rebuild 安装或更新。`packages/` 中的包由
profile 引用，随 rebuild 安装。

## 修改流程

1. 编辑 Nix 文件；新增的 `.nix` 文件先 `git add`，否则 flake 看不到。
2. 改动结构、流程或约定时，同步更新 `docs/` 和 `AGENTS.md`。
3. `just fmt`、`just check`，必要时用 `just diff` 查看闭包变化。
4. `just test` 验证，再 `just switch`。
5. 审阅 diff 后提交；同时改了 dotfiles 时先提交 dotfiles。

更换登录界面或新增持久化路径时用 `just boot` 加重启，不用 `just test`。

## 修改 dotfiles

已链接的文件不需要 rebuild：

- niri：先运行 `niri validate`；保存后自动重载。
- Noctalia：`config.toml` 热重载。
- Rime：在 Fcitx5 菜单执行“重新部署”。缓存未更新时，备份后清理 Rime 的 `build/`，保留
  用户词库和同步目录。
- Neovim：重启生效。新插件先加入 `home/programs/neovim.nix`。

新增需要部署的文件时，在 Nix 中用 `config.lib.dotfiles.link` 增加链接并 rebuild。
`nvim/lua/` 和 `navi/` 是整目录链接，其中新增文件无需改 Nix。

## 按需启动的服务

| 服务 | 启动 | 停止 |
| --- | --- | --- |
| Samba（只读共享 `~/Public`） | `sudo systemctl start samba.target` | `sudo systemctl stop samba.target` |
| SSH 密码登录（2222 端口，4 小时后自动停止） | `sudo systemctl start sshd-password` | `sudo systemctl stop sshd-password` |
| Sunshine（1080p 内屏） | `systemctl --user start sunshine` | `systemctl --user stop sunshine` |
| Sunshine（1440p 虚拟屏） | `systemctl --user start sunshine-virtual` | `systemctl --user stop sunshine-virtual` |

防火墙规则始终存在，服务停止时这些端口没有程序监听。Sunshine 运行期间合盖不会睡眠，
用完需要停止。

## SSH 登录

22 端口只接受公钥。添加长期使用的客户端：

1. 在客户端运行 `ssh-keygen -t ed25519`，得到 `~/.ssh/id_ed25519.pub`。
2. 把公钥内容追加为 laptop 上 `~/.ssh/authorized_keys` 的一行（文件权限 0600）。
3. 在客户端运行 `ssh ryuk@<laptop 的 IP>`。

`ssh-copy-id` 首次添加时依赖密码登录，需要先启动下面的临时服务，并加上 `-p 2222`。`ssh-keygen -lf ~/.ssh/authorized_keys` 列出
已授权的公钥。

不适合存放密钥的电脑（例如工作电脑）临时用密码登录：

1. 在 laptop 上运行 `sudo systemctl start sshd-password`，也可以从已授权的设备 SSH 进来执行。
2. 在客户端运行 `ssh -p 2222 ryuk@<laptop 的 IP>`。
3. 用完运行 `sudo systemctl stop sshd-password`；不手动停止时，4 小时后不再接受新连接。停止服务
   不会断开已有会话。

## 更新软件与内核

```bash
git status                    # 最好从干净工作区开始
just update                   # 只修改 flake.lock
git diff -- flake.lock        # 确认输入仍指向预期分支
just check && just diff       # 重点看内核、systemd、显卡驱动、桌面组件
just test                     # 观察服务、网络与桌面
just switch
```

内核、initrd、内核模块或 systemd/glibc 有重要变化时重启，并用 `uname -r` 确认。
`systemctl --failed` 与 `journalctl -b -p err` 无异常后提交 `flake.lock`。
建议每一到四周小步更新一次。

## 回滚

```bash
sudo nixos-rebuild switch --rollback
```

也可以在 systemd-boot 菜单中选择旧世代（最多保留 5 项）。问题来自依赖更新时，用
`git restore flake.lock`（未提交）或 `git revert`（已提交）恢复锁文件，避免下次重建再次
选中问题版本。

## 在其他发行版使用用户环境

安装 Nix 并启用 flakes，把两个仓库克隆到固定位置：

```bash
git clone https://github.com/aoesun/dotfiles ~/dotfiles
git clone https://github.com/aoesun/nixos-config ~/nixos-config
cd ~/nixos-config
nix run home-manager/master -- switch --flake .#ryuk        # 或 .#ryuk-tools
```

standalone HM 不创建系统用户、不修改 `/etc/shells`，也不安装桌面和输入法框架。宿主需要
自备 `ryuk` 用户、fish 登录 Shell，使用 GUI profile 时还需要图形会话和 Fcitx5 Rime。
首次激活前先移走目标路径上的普通文件，避免与 HM 链接冲突。

## 手动步骤

- Chromium 扩展的“允许在无痕模式下运行”：在 `chrome://extensions` 中逐个开启。桌面入口
  默认以无痕模式启动，不开启则扩展不生效。
- 新的 GitHub SSH 公钥需要添加到 GitHub 账户（私钥由 sops-nix 部署到
  `~/.ssh/id_ed25519`）。
