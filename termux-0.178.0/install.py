"""Build a side-by-side Chinese TUI from Termux codex 0.178.0-1 (aarch64)."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ORIGINAL = "a82017b41171f7b5f256030650818628fb2a5e933d5757004b2ae634ce3b5640"
LOCALIZED = "c068a1435b19192c9597124496d59c70bda61c44a6c7839fc6ac3cff5c20b425"
# File offsets of .rodata in the pinned ELF, from readelf -S.
START, END = 0x7DC000, 0x14E5E04
CATALOG = Path(__file__).with_name("zh_CN.json")


def sha256(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def translate(section, entries):
    previous_end = 0
    for offset, english, chinese in entries:
        start = int(offset, 16) - START
        before, after = english.encode(), chinese.encode()
        end = start + len(before)
        if not previous_end <= start < end <= len(section):
            raise ValueError(f"{offset} 范围越界、重叠或顺序错误")
        if section[start:end] != before:
            raise ValueError(f"{offset} 原文不匹配")
        if not after or len(after) > len(before):
            raise ValueError(f"{offset} 译文字节数不合适")
        section[start:end] = after.ljust(len(before))
        previous_end = end


def build(source, output):
    # Work only on a private copy. Never run it until both hashes match.
    shutil.copyfile(source, output)
    if sha256(output) != ORIGINAL:
        raise ValueError("仅支持 Termux aarch64 codex 0.178.0-1，原文件 SHA-256 不匹配")
    entries = json.loads(CATALOG.read_text(encoding="utf-8"))
    with output.open("r+b") as stream:
        stream.seek(START)
        section = bytearray(stream.read(END - START))
        translate(section, entries)
        stream.seek(START)
        stream.write(section)
    if sha256(output) != LOCALIZED:
        raise ValueError("生成文件 SHA-256 不匹配")
    output.chmod(0o700)
    version = subprocess.check_output([output, "--version"], text=True, timeout=15)
    if version.strip() != "codex-cli 0.178.0":
        raise ValueError("中文版启动验证失败")
    print(f"{version.strip()} 已验证，共 {len(entries)} 条文案")


def install(prefix, home, check):
    host = prefix / "bin/codex-code-mode-host"
    if not os.access(host, os.X_OK):
        raise ValueError(f"找不到可执行的 {host}")
    root = home / ".local/share/codex-zh-0.178.0-1"
    entry = home / ".local/bin/codex-zh"
    if not check and (os.path.lexists(root) or os.path.lexists(entry)):
        raise ValueError(f"{root} 或 {entry} 已存在，未覆盖")
    with tempfile.TemporaryDirectory(dir=home) as tmp:
        binary = Path(tmp) / "codex"
        build(prefix / "bin/codex", binary)
        if check:
            return
        entry.parent.mkdir(parents=True, exist_ok=True)
        root.mkdir(mode=0o700, parents=True)
        try:
            (root / host.name).symlink_to(host)
            binary.rename(root / "codex")
            entry.symlink_to(root / "codex")
        except BaseException:
            shutil.rmtree(root)
            raise
    print(f"已安装到 {entry}，原版 codex 保持不变")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="只生成临时副本并校验")
    args = parser.parse_args()
    try:
        install(Path(os.environ["PREFIX"]), Path.home(), args.check)
    except (OSError, KeyError, ValueError, subprocess.SubprocessError) as exc:
        parser.exit(1, f"错误：{exc}\n")
