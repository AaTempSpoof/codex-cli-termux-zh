#!/usr/bin/env sh
set -eu

REPOSITORY="AaTempSpoof/codex-cli-termux-zh"
ASSET_NAME="codex-cli-termux-zh-aarch64.tar.gz"
RELEASE_BASE_URL="https://github.com/$REPOSITORY/releases/latest/download"
TERMUX_PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
USER_CACHE_ROOT="${XDG_CACHE_HOME:-$HOME/.cache}"
INSTALL_ROOT="$TERMUX_PREFIX/lib/codex-cli-termux-zh"

DOWNLOAD_DIR=""
NEW_ROOT=""
BACKUP_DIR=""
INSTALL_MUTATED=0
INSTALL_COMPLETE=0

cleanup() {
  if [ "$INSTALL_MUTATED" -eq 1 ] && [ "$INSTALL_COMPLETE" -eq 0 ]; then
    rm -rf -- "$INSTALL_ROOT"
    if [ -n "$BACKUP_DIR" ] && [ -d "$BACKUP_DIR/previous" ]; then
      mv -- "$BACKUP_DIR/previous" "$INSTALL_ROOT"
    fi
  fi

  if [ -n "$DOWNLOAD_DIR" ]; then
    case "$DOWNLOAD_DIR" in
      "$USER_CACHE_ROOT"/codex-github-install.*)
        rm -rf -- "$DOWNLOAD_DIR"
        ;;
    esac
  fi

  if [ -n "$NEW_ROOT" ]; then
    case "$NEW_ROOT" in
      "$TERMUX_PREFIX"/lib/codex-cli-termux-zh.new.*)
        rm -rf -- "$NEW_ROOT"
        ;;
    esac
  fi

  if [ -n "$BACKUP_DIR" ] && [ -d "$BACKUP_DIR" ]; then
    case "$BACKUP_DIR" in
      "$TERMUX_PREFIX"/lib/codex-cli-termux-zh.backup.*)
        rmdir -- "$BACKUP_DIR" 2>/dev/null || true
        ;;
    esac
  fi
}
trap cleanup EXIT HUP INT TERM

case "$(uname -m)" in
  aarch64|arm64) ;;
  *)
    echo "错误：此构建仅支持 Android Termux ARM64。" >&2
    exit 1
    ;;
esac

case "$TERMUX_PREFIX" in
  /*) ;;
  *)
    echo "错误：PREFIX 必须是绝对路径。" >&2
    exit 1
    ;;
esac

for required_command in curl tar sha256sum mktemp readlink; do
  if ! command -v "$required_command" >/dev/null 2>&1; then
    echo "错误：缺少 $required_command，请先执行 pkg install curl coreutils tar -y。" >&2
    exit 1
  fi
done

mkdir -p -- "$USER_CACHE_ROOT" "$TERMUX_PREFIX/bin" "$TERMUX_PREFIX/lib"

for command_name in codex codex-exec; do
  command_path="$TERMUX_PREFIX/bin/$command_name"
  if [ -e "$command_path" ] && [ ! -L "$command_path" ]; then
    echo "错误：$command_path 已存在且不是符号链接，未覆盖。" >&2
    exit 1
  fi
done

DOWNLOAD_DIR=$(mktemp -d "$USER_CACHE_ROOT/codex-github-install.XXXXXX")
ARCHIVE_PATH="$DOWNLOAD_DIR/$ASSET_NAME"
CHECKSUM_PATH="$DOWNLOAD_DIR/$ASSET_NAME.sha256"

echo "正在从 GitHub 下载 Codex CLI Termux 中文版…"
curl -fL --retry 3 --connect-timeout 20 \
  -o "$ARCHIVE_PATH" "$RELEASE_BASE_URL/$ASSET_NAME"
curl -fL --retry 3 --connect-timeout 20 \
  -o "$CHECKSUM_PATH" "$RELEASE_BASE_URL/$ASSET_NAME.sha256"

(cd "$DOWNLOAD_DIR" && sha256sum -c "$ASSET_NAME.sha256")

NEW_ROOT=$(mktemp -d "$TERMUX_PREFIX/lib/codex-cli-termux-zh.new.XXXXXX")
tar -xzf "$ARCHIVE_PATH" -C "$NEW_ROOT" --strip-components=1

for required_file in \
  bin/codex \
  bin/codex-exec \
  bin/codex.bin \
  bin/codex-code-mode-host \
  bin/libc++_shared.so \
  VERSION; do
  if [ ! -f "$NEW_ROOT/$required_file" ]; then
    echo "错误：Release 安装包缺少 $required_file。" >&2
    exit 1
  fi
done

chmod 755 \
  "$NEW_ROOT/bin/codex" \
  "$NEW_ROOT/bin/codex-exec" \
  "$NEW_ROOT/bin/codex.bin" \
  "$NEW_ROOT/bin/codex-code-mode-host"
chmod 644 "$NEW_ROOT/bin/libc++_shared.so" "$NEW_ROOT/VERSION"

NEW_VERSION=$(PREFIX="$TERMUX_PREFIX" "$NEW_ROOT/bin/codex" --version)
case "$NEW_VERSION" in
  "codex-cli "*) ;;
  *)
    echo "错误：下载的 Codex 二进制验证失败。" >&2
    exit 1
    ;;
esac

if ! HOST_HELP=$(LD_LIBRARY_PATH="$NEW_ROOT/bin" "$NEW_ROOT/bin/codex-code-mode-host" --help 2>&1); then
  echo "错误：下载的 Code Mode host 无法在当前 Android 上加载。" >&2
  printf '%s\n' "$HOST_HELP" >&2
  exit 1
fi
case "$HOST_HELP" in
  *"Usage: "*) ;;
  *)
    echo "错误：Code Mode host 帮助输出验证失败。" >&2
    exit 1
    ;;
esac

if [ -e "$INSTALL_ROOT" ]; then
  BACKUP_DIR=$(mktemp -d "$TERMUX_PREFIX/lib/codex-cli-termux-zh.backup.XXXXXX")
  mv -- "$INSTALL_ROOT" "$BACKUP_DIR/previous"
fi

if ! mv -- "$NEW_ROOT" "$INSTALL_ROOT"; then
  if [ -n "$BACKUP_DIR" ] && [ -d "$BACKUP_DIR/previous" ]; then
    mv -- "$BACKUP_DIR/previous" "$INSTALL_ROOT"
  fi
  echo "错误：无法替换 Codex 安装目录。" >&2
  exit 1
fi
NEW_ROOT=""
INSTALL_MUTATED=1

if ! ln -sfn ../lib/codex-cli-termux-zh/bin/codex "$TERMUX_PREFIX/bin/codex" ||
   ! ln -sfn ../lib/codex-cli-termux-zh/bin/codex-exec "$TERMUX_PREFIX/bin/codex-exec"; then
  echo "错误：无法创建 Codex 命令链接。" >&2
  exit 1
fi

FINAL_VERSION=$(PREFIX="$TERMUX_PREFIX" "$TERMUX_PREFIX/bin/codex" --version)
if [ "$FINAL_VERSION" != "$NEW_VERSION" ]; then
  echo "错误：安装后的版本验证失败。" >&2
  exit 1
fi

INSTALL_COMPLETE=1

if [ -n "$BACKUP_DIR" ]; then
  rm -rf -- "$BACKUP_DIR"
  BACKUP_DIR=""
fi

PACKAGE_VERSION=$(sed -n '1p' "$INSTALL_ROOT/VERSION")
echo "安装完成：$FINAL_VERSION（中文构建 $PACKAGE_VERSION）"
