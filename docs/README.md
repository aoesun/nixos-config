# 配置文档

具体启用了什么、取什么值，以 Nix 源码为准。

- [架构与设计理由](architecture.md)：两个仓库的分工、分层、impermanence、不受管理的状态。
- [日常维护](operations.md)：just 命令、修改流程、按需启动的服务、SSH、更新与回滚。
- [密钥管理](secrets.md)：sops-nix 与 age 的初始化、恢复、改密码、新增 secret。
- [安装与新增主机](installing.md)：用 Disko 安装，以及添加新的主机输出。
