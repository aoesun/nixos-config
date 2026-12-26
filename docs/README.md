# 配置文档

实际启用的功能与配置值以 Nix 源码为准。

- [架构与设计理由](architecture.md)：两个仓库的分工、分层、impermanence、不受管理的状态。
- [日常维护](operations.md)：just 命令、修改流程、按需启动的服务、SSH、更新与回滚。
- [密钥管理](secrets.md)：sops-nix 与 age 的初始化与恢复、修改登录密码、新增 secret。
- [安装与新增主机](installing.md)：使用 Disko 安装系统，以及新增主机输出。
