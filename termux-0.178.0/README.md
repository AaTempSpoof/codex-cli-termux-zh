# Termux Codex 0.178.0 简体中文移植

从原有汉化中移植常用终端界面文案，补充新版斜杠命令、快捷键提示和状态栏选项。保留命令名、配置键、模型标识和快捷键占位符。这个目录独立于原有 Release 安装流程

## 在本机生成独立的 codex-zh

适用于 Android Termux 原生 aarch64 软件包 `codex 0.178.0-1`，需要 Python 3.11+ 和约 280 MiB 空间。在仓库根目录运行

```sh
dpkg-query -W codex
python termux-0.178.0/install.py --check
python termux-0.178.0/install.py
~/.local/bin/codex-zh
```

如果 `~/.local/bin` 已在 PATH 中，可以直接执行 `codex-zh`。运行 `codex` 仍使用原版。两者默认共用原有的 Codex 配置、登录状态和会话

- `--check` 在临时目录生成副本，核对输入和输出 SHA-256，再运行副本的 `--version`，结束后清理临时目录
- 安装器只使用本机文件，遇到不同构建或已有目标路径会退出。副本位于 `~/.local/share/codex-zh-0.178.0-1/`，通过符号链接复用 Termux 包中的 `codex-code-mode-host`
- `zh_CN.json` 每行记录一个只读数据段内的文件偏移、英文原文和中文译文。按 UTF-8 字节数补空格，保持原长度。部分字符串会被编译器拆分并嵌入机器指令，例如主题选择标题，因此副本只应用筛选过的 259 条文案
- 界面仍会有英文，例如部分菜单标题、服务端下发的描述、帮助和错误消息。升级 Termux 包后副本不会自动更新，配套的 host 可能改变，请先使用原版，等新版本适配。不要绕过校验或沿用旧偏移

如需卸载，仅在确认以下路径属于此次安装后执行

```sh
unlink ~/.local/bin/codex-zh
cd ~/.local/share/codex-zh-0.178.0-1 && unlink codex-code-mode-host && unlink codex && cd .. && rmdir codex-zh-0.178.0-1
```

## 从源码构建时应用翻译

[源码补丁](../patches/0001-localize-codex-tui-0.178.0.patch) 基于 [openai/codex 的 rust-v0.178.0](https://github.com/openai/codex/tree/rust-v0.178.0)，包含无需受二进制字节数限制的译文。在干净的 Codex 源码根目录运行，替换下方补丁路径

```sh
patch_file=/path/to/codex-cli-termux-zh/patches/0001-localize-codex-tui-0.178.0.patch
git apply --check "$patch_file"
git apply "$patch_file"
```

补丁只修改 `codex-rs/tui` 下的界面文案和提示资源，不包含 Android 的编译适配。可配合对应版本的 [Termux 构建配方](https://github.com/termux/termux-packages/tree/master/packages/codex) 使用。不要叠加旧版本汉化补丁，也不要在自行编译的程序上再运行本目录安装器

## 验证

在本仓库根目录执行 `python -B -m unittest discover -s termux-0.178.0 -v` 检查词条边界、占位符、版本拒绝和已有文件保护。交互验证可在窄屏和宽屏各打开一次 `/`、`/model`、`/theme`、`/review`、`/statusline`、`/title`、`/permissions`、`/resume` 和 `/keymap`，检查菜单文字并按 Esc 返回。尤其注意主题预览是否能正常打开
