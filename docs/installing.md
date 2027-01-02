# 安装与新增主机

`scripts/install-nixos <host>` 从 NixOS Minimal ISO 安装任何使用 Disko 布局的主机。

> **警告：** 安装会不可恢复地清除该主机 `disko-config.nix` 声明的整块磁盘。`laptop` 的另一块
> 磁盘装有 Windows，不得作为安装目标。

## 新增主机

重新安装已有主机时，可跳过本节。

1. 新建 `hosts/<host>/`，参考 `hosts/laptop/`：
   - `disko-config.nix`：`device` 改为目标盘的 `/dev/disk/by-id/...` 路径，按需调整 swapfile
     大小。保留 Btrfs label `nixos` 和生成 `root-blank` 的 `postCreateHook`，回滚服务依赖
     这两项。
   - `hardware-configuration.nix`：先创建占位文件，使配置可以求值；安装脚本会在目标机上重新
     生成该文件。不得复用其他机器的版本。
   - `default.nix`：

     ```nix
     { ... }:
     {
       imports = [
         ./hardware-configuration.nix
         ./disko-config.nix
         ../../modules/core
         ../../modules/desktop
         ../../modules/home-manager.nix
       ];

       boot.loader = {
         systemd-boot.enable = true;
         efi.canTouchEfiVariables = true;
       };

       networking.hostName = "<host>";

       # Requires the root-blank snapshot from the Disko layout.
       environment.persistence."/persist".enable = true;

       # NixOS release of this machine's first installation.
       system.stateVersion = "<version>";
     }
     ```

     显卡、固件、蓝牙、电源管理等机器专属设置同样在此文件中声明。
2. 在 `flake.nix` 的 `nixosConfigurations` 中加入 `<host> = mkSystem ./hosts/<host>;`，输出名
   与 hostname 保持一致。非 x86_64 架构需先扩展 `mkSystem`。
3. 验证并提交：

   ```bash
   git add hosts/<host> flake.nix
   just check
   nix build .#nixosConfigurations.<host>.config.system.build.toplevel
   ```

不使用 Disko 布局的机器没有 `root-blank` 快照，无法启用 impermanence，也不适用安装脚本；
没有 `/persist` 时还要调整 `modules/core/default.nix` 的 `sops.age.keyFile`。

## 安装

### 1. 进入安装环境

备份目标盘上的数据，以 UEFI 模式从 Minimal ISO 启动。通过 SSH 操作时，需先在目标机控制台执行：

```bash
sudo passwd nixos
sudo systemctl start sshd
ip -br address
```

连接后用 `sudo -i` 进入 root shell。SSH 提示 `xterm-ghostty: unknown terminal type` 时执行
`export TERM=xterm-256color`。

### 2. 克隆配置并确认磁盘

```bash
git clone https://github.com/aoesun/nixos-config.git /root/nixos-config
cd /root/nixos-config
lsblk -e7 -o NAME,SIZE,MODEL,SERIAL,FSTYPE
ls -l /dev/disk/by-id
```

目标盘必须与 `hosts/<host>/disko-config.nix` 声明的 `device` 一致。更换目标盘时，需先修改该文件。

### 3. 运行安装脚本

仓库需要已有 `secrets/age-key.txt.age`，见[密钥管理](secrets.md)。

```bash
./scripts/install-nixos <host>
```

脚本依次执行：

1. 要求输入 age 私钥的备份口令，用它解出 GitHub SSH 私钥，把私有仓库 dotfiles 克隆到内存；
2. 显示目标盘，仅在输入完整设备路径确认后清除磁盘；
3. 用 `flake.lock` 锁定的 Disko 分区、格式化、挂载，并创建 `root-blank` 快照；
4. 把 age 私钥写入新系统的 `/persist`，放置 `~/dotfiles`；
5. 重新生成 `hardware-configuration.nix`，复制当前配置仓库；
6. 安装 NixOS 和 systemd-boot，修正两个仓库与 `~/.ssh` 的所有权。

口令错误、SSH 公钥已从 GitHub 账户移除或网络不通时，脚本在第 1 步退出，磁盘不受影响。

输出 `Installation completed successfully.` 后，重启并移除安装介质。

Disko 已完成而 `nixos-install` 失败时，不应重新运行整个脚本，否则会再次清除磁盘。修正问题后，
在仍处于挂载状态的 `/mnt` 上单独重试 `nixos-install`。

## 首次启动后

用 `ryuk` 和 sops 中设置的密码登录，然后：

1. 检查挂载、swap 和失败的服务：

   ```bash
   findmnt -t btrfs
   swapon --show
   systemctl --failed
   ```

2. 验证回滚：重启后第一个文件应消失，第二个应保留。

   ```bash
   sudo touch /etc/impermanence-root-test
   touch ~/impermanence-home-test
   sudo reboot
   ```

3. 确认网络、图形、声音、输入法和睡眠唤醒正常。
4. 提交安装时生成的 `hosts/<host>/hardware-configuration.nix`。
5. 完成[手动步骤](operations.md#手动步骤)，按需[添加 SSH 客户端](operations.md#ssh-登录)。
