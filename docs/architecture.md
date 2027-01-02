# 架构与设计理由

## 两个仓库

| 仓库 | 职责 |
| --- | --- |
| `~/nixos-config` | 程序与依赖、系统服务、用户环境的组合方式 |
| `~/dotfiles` | 频繁编辑的原生配置（fish 缩写、starship、Neovim Lua、niri、Noctalia、Ghostty、yazi、mpv、wiremix、Rime 补丁、navi cheats）和壁纸 |

dotfiles 由 Home Manager 通过 Store 外符号链接接入（`home/modules/dotfiles.nix` 中的
`config.lib.dotfiles.link`）。修改保存后无需创建新世代，由各程序重新加载；版本控制和回滚
由 dotfiles 的 Git 历史负责。这些文件不属于 Nix 闭包，新机器激活配置前必须先克隆 `~/dotfiles`
（`scripts/install-nixos` 会自动完成）。

## 分层

```text
flake.nix                 输入、mkSystem / mkHome、输出
└── hosts/<host>          装配层：选择模块 + 机器专属设置
    ├── modules/core      任何主机都需要的系统基础
    ├── modules/desktop   niri、登录界面、输入法、字体
    ├── modules/services/*        可选服务，由 host 逐个导入
    └── modules/home-manager.nix  把 HM 接入 NixOS
        └── home/users + home/profiles/* → home/programs/*
```

- **机器差异集中于 host**：显卡、引导、zram、Disko 布局、是否启用 impermanence 均在
  `hosts/<host>/` 中声明，`core` 不包含针对特定机器的假设。
- **Home Manager 分为三层**：`users/` 仅定义用户身份，`programs/` 存放具有实质配置的单个
  程序，`profiles/` 负责组合。仅需 `enable` 的程序直接在 profile 中声明。
- **HM 模块支持两种使用方式**：NixOS 集成，以及 standalone 的 `homeConfigurations.ryuk`、
  `ryuk-tools`。因此 `home/` 不得依赖 NixOS 选项。

## 单一定义的值

- 用户名：`flake.nix` 的 `username`，经 specialArgs 传给 NixOS 模块；路径从
  `config.users.users.${username}.home` 推导。
- dotfiles 路径：HM 选项 `dotfiles.path`，默认 `~/dotfiles`。
- unfree 白名单与 overlay：`flake.nix` 的 `nixpkgsConfig` 和 `overlay`，NixOS 与 standalone
  输出共用，保证同一个 profile 在两个入口的求值结果一致。

## 存储与 impermanence

磁盘由 `hosts/<host>/disko-config.nix` 声明：

```text
ESP       FAT32                    -> /boot
system    Btrfs, label=nixos
├── root                           -> /          每次启动重建
├── home                           -> /home
├── nix                            -> /nix
├── persist                        -> /persist
├── swap                           -> /.swapvol  swapfile
└── root-blank                     不挂载，root 的只读空白快照
```

- host 设置 `environment.persistence."/persist".enable = true` 后，
  `modules/core/impermanence.nix` 在 initrd 中把 `root` 恢复为 `root-blank`。
- 需要跨重启的系统状态加入持久化清单；仅由某个服务使用的状态在该服务的模块中声明。
- 回滚服务按 Btrfs label `nixos` 查找设备，Disko 布局必须保留这个 label 和
  `root-blank` 快照。

该方案仅重置 `/`，完整保留 `/home`：既可消除系统状态漂移，又无需逐项声明用户数据。

## 状态版本

`system.stateVersion` 和 `home.stateVersion` 是首次安装时的兼容基准，不是当前软件版本，
更新 nixpkgs 时不修改。

## 不由仓库管理的状态

- 浏览器资料，Bitwarden、GitHub、Spotify 和 coding agent 的登录状态
- Spicetify Marketplace 手动安装的扩展
- Rime 的 `build/`、用户词库与同步目录
- Noctalia 通过 GUI 写入 XDG state 的临时覆盖
- `nix profile` 中按需安装的软件
- `~/.ssh/authorized_keys`

系统 secret 见[密钥管理](secrets.md)。
