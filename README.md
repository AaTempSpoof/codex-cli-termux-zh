# Codex CLI Termux 简体中文构建

面向 Android Termux ARM64 的非官方 OpenAI Codex CLI 简体中文构建。

当前中文构建为 `0.153.2-zh.1`，内置 Codex CLI `0.153.2`。安装文件通过
GitHub Releases 分发，不使用 npm 仓库。

## 已安装 Termux codex 0.178.0-1 的用户

ARM64 用户可选用 [0.178.0 汉化移植](termux-0.178.0/README.md)，在本机生成独立的
`codex-zh`，保留包管理器安装的 `codex`。这个版本也提供独立的 Rust 源码补丁。
下面的一键安装命令仍对应上面的 Release 版本

## 一键安装或更新

```sh
pkg install curl -y && curl -fsSL https://github.com/AaTempSpoof/codex-cli-termux-zh/releases/latest/download/install.sh | sh
```

以后更新仍然执行同一条命令。安装器会下载最新 Release、校验 SHA-256，
验证新二进制后再替换旧版本。

安装完成后运行：

```sh
codex --version
codex login
codex
```

## 适用范围

- Android Termux
- ARM64 / `aarch64`
- 不依赖 Node.js 或 npm
- TUI、斜杠命令说明及主要子页面为简体中文
- 包含新版 Code Mode 所需的 `codex-code-mode-host`
- 已修复状态栏 5 小时/每周用量窗口因汉化后无法匹配的问题
- 命令名、配置键、API 名称和模型名保持原样
- 服务器动态下发的模型、应用和插件说明可能仍显示原文

此构建关闭了原 Termux 分支的启动更新检查，避免自动替换为英文构建。

## 来源与声明

本构建基于 Apache-2.0 许可的 [OpenAI Codex](https://github.com/openai/codex)
和 [DioNanos/codex-termux](https://github.com/DioNanos/codex-termux)。

这是社区维护的非官方中文构建，与 OpenAI 或 DioNanos 没有隶属或官方发布关系。
仓库附带 `patches/0001-localize-codex-tui.patch`，用于向后续 Termux 源码版本移植汉化。
