#!/usr/bin/env python3
"""Bundle an installed croc, or fetch one pinned upstream release with SHA-256.

Python 3.9+, standard library only. Never executes archive contents or installers.
"""
from __future__ import annotations

import argparse
import hashlib
import io
import os
import platform
import shutil
import struct
import subprocess
import tarfile
import tempfile
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VERSION = "v11.6.7"
ASSETS = {
    ("macos", "arm64"): ("macOS-ARM64.tar.gz", "3933971f25c70230cb0330ea398c4952b425314e825471c50b07591670541bc4"),
    ("macos", "x64"): ("macOS-64bit.tar.gz", "47b0fd2ac4c7754e7a6ce4ebec545f7d8ed4be83ca7e45d717d1214fe99f8892"),
    ("windows", "x64"): ("Windows-64bit.zip", "44de6a9d107e0021238222f3cbf83696e83d627e951fb0bfe3ad615786e539e0"),
    ("windows", "arm64"): ("Windows-ARM64.zip", "94f3149757173e1ae3b54ae56433d12504933d8f8c86d5109193e6a11c5d537e"),
    ("windows", "x86"): ("Windows-32bit.zip", "9a7b59b2d150fcd5c53f0818e73e7d3c48bba6396ea555f5e89ea2513e1e5043"),
}


def compatible(path, system, arch):
    """Avoid embedding a host executable in a package for another platform."""
    try:
        with open(path, "rb") as f:
            header = f.read(64)
            if system == "windows":
                if header[:2] != b"MZ" or len(header) < 64:
                    return False
                f.seek(struct.unpack_from("<I", header, 60)[0])
                pe = f.read(6)
                return pe[:4] == b"PE\0\0" and struct.unpack("<H", pe[4:])[0] == {"x64": 0x8664, "arm64": 0xaa64, "x86": 0x14c}[arch]
            cpu = {"arm64": 0x100000c, "x64": 0x1000007}[arch]
            if header[:4] == b"\xcf\xfa\xed\xfe":
                return struct.unpack_from("<I", header, 4)[0] == cpu
            if header[:4] == b"\xca\xfe\xba\xbe":
                f.seek(8)
                count = struct.unpack_from(">I", header, 4)[0]
                return any(struct.unpack_from(">I", f.read(20))[0] == cpu for _ in range(min(count, 16)))
    except (OSError, ValueError, KeyError, struct.error):
        pass
    return False


def find_source(system, arch, explicit=None):
    name = "croc.exe" if system == "windows" else "croc"
    explicit = explicit or os.environ.get("YECATZ_CROC_PATH")
    if explicit:
        candidate = Path(explicit).expanduser().resolve()
        if not compatible(candidate, system, arch):
            raise ValueError("指定的 croc 不是目标系统/架构的可执行文件。")
        return candidate
    candidates = [shutil.which(name),
                  "/opt/homebrew/bin/croc", "/usr/local/bin/croc",
                  str(Path.home() / ".local" / "bin" / name),
                  str(Path.home() / "go" / "bin" / name)]
    host = "windows" if os.name == "nt" else "macos" if platform.system() == "Darwin" else "other"
    for candidate in candidates:
        if candidate and system == host and compatible(candidate, system, arch):
            try:
                version = subprocess.run([candidate, "--version"], capture_output=True, text=True, timeout=5, check=True).stdout.strip()
                if version == f"croc version {VERSION[1:]}":
                    return Path(candidate).resolve()
            except (OSError, subprocess.SubprocessError):
                pass
    cached = ROOT / "vendor" / "croc" / f"{system}-{arch}" / name
    return cached if compatible(cached, system, arch) else None


def fetch_binary(system, arch):
    suffix, expected = ASSETS[(system, arch)]
    name = "croc.exe" if system == "windows" else "croc"
    url = f"https://github.com/schollz/croc/releases/download/{VERSION}/croc_{VERSION}_{suffix}"
    request = urllib.request.Request(url, headers={"User-Agent": "Yecatz-build/1"})
    with urllib.request.urlopen(request, timeout=45) as response:
        raw = response.read(100 * 1024 * 1024 + 1)
    if len(raw) > 100 * 1024 * 1024 or hashlib.sha256(raw).hexdigest() != expected:
        raise ValueError("croc 下载校验失败，不会加入安装包。")
    # Only the single expected regular binary is read; no extractall/path traversal.
    if suffix.endswith(".zip"):
        with zipfile.ZipFile(io.BytesIO(raw)) as archive:
            matches = [m for m in archive.infolist() if m.filename == name and not m.is_dir()]
            if len(matches) != 1 or matches[0].file_size > 100 * 1024 * 1024:
                raise ValueError("croc 压缩包结构不正确。")
            binary = archive.read(matches[0])
    else:
        with tarfile.open(fileobj=io.BytesIO(raw), mode="r:gz") as archive:
            matches = [m for m in archive.getmembers() if m.name == name and m.isfile()]
            if len(matches) != 1 or matches[0].size > 100 * 1024 * 1024:
                raise ValueError("croc 压缩包结构不正确。")
            binary = archive.extractfile(matches[0]).read()
    cache = ROOT / "vendor" / "croc" / f"{system}-{arch}" / name
    cache.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=cache.parent, delete=False) as output:
        output.write(binary)
        temporary = Path(output.name)
    try:
        if not compatible(temporary, system, arch):
            raise ValueError("下载的 croc 架构不正确。")
        temporary.chmod(0o755)
        os.replace(temporary, cache)
    finally:
        temporary.unlink(missing_ok=True)
    return cache


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--platform", choices=["macos", "windows"], required=True)
    parser.add_argument("--arch", choices=["arm64", "x64", "x86"], required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--source", help="Explicit installed croc executable")
    parser.add_argument("--download", action="store_true", help="Fetch pinned upstream archive if no local binary exists")
    args = parser.parse_args()
    if (args.platform, args.arch) not in ASSETS:
        parser.error("Unsupported target architecture")
    try:
        source = find_source(args.platform, args.arch, args.source)
        if source is None and args.download:
            print(f"Downloading and checking croc {VERSION} for {args.platform}-{args.arch}...", flush=True)
            source = fetch_binary(args.platform, args.arch)
        if source is None:
            raise ValueError("没有找到 croc。指定 --source，安装 croc，或添加 --download。")
        args.output.parent.mkdir(parents=True, exist_ok=True)
        if source.resolve() != args.output.resolve():
            shutil.copy2(source, args.output)
        args.output.chmod(0o755)
        print(f"Bundled croc: {source} -> {args.output}")
    except Exception as error:
        parser.exit(1, f"croc: {error}\n")


if __name__ == "__main__":
    main()
