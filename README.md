# NixOS Configuration

`laptop`（Dell 笔记本，与 Windows 双系统）和用户 `ryuk` 的声明式配置。Home Manager 用户环境
也可以在其他 x86_64 Linux 发行版上单独激活。

- 桌面：niri + Noctalia，登录界面为 greetd + Noctalia Greeter
- 输入法：Fcitx5 + Rime（雾凇拼音数据，自然码双拼）+ Mozc
- 存储：Disko 声明的 Btrfs 子卷；impermanence 在每次启动时重置 `/`
- 密钥：sops-nix + age
- 原生配置：独立仓库 [`aoesun/dotfiles`](https://github.com/aoesun/dotfiles)，通过 Store 外
  符号链接接入

## 结构

```text
flake.nix          输入、mkSystem / mkHome、全部输出
hosts/laptop/      装配层、硬件设置与 Disko 布局
modules/           core、desktop、services、Home Manager 接入层
home/              users、programs、profiles、HM 辅助模块
packages/          包含定制的自有软件包
software.just      按需安装到 nix profile 的软件
scripts/           安装与密钥恢复脚本
secrets/           sops 密文与加密的 age 备份
docs/              设计理由与操作流程
```

## Flake 输出

```text
nixosConfigurations.laptop
homeConfigurations.{ryuk, ryuk-tools}
homeModules.{default, gui, niri, tools}
packages.x86_64-linux.spotify-spiced
formatter / checks
```

## 常用命令

```bash
just              # 列出全部 recipe
just check        # 求值检查
just fmt          # 格式化
just diff         # 构建并与当前系统比较
just test         # 临时激活
just switch       # 激活并设为默认
just software list
```

## 文档

- [架构与设计理由](docs/architecture.md)
- [日常维护](docs/operations.md)
- [密钥管理](docs/secrets.md)
- [安装与新增主机](docs/installing.md)
