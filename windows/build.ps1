param([string]$Version = "")

$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
$requiredAssets = @("cat.png", "cat-blink.png", "cat-entry.png", "AppIcon.icns", "pixel-zh-hans.ttf", "tie-status.png", "Interactions.json", "Wardrobe/collections.json")
$missingAssets = @(
    foreach ($name in $requiredAssets) {
        $path = Join-Path "Assets" $name
        $asset = Get-Item -LiteralPath $path -ErrorAction SilentlyContinue
        if (-not $asset -or $asset.PSIsContainer -or $asset.Length -eq 0) {
            $path
        }
    }
)
if ($missingAssets.Count -gt 0) {
    throw ("缺少必需素材或文件为空，请向维护者取得完整的 Assets 目录：`n  " + ($missingAssets -join "`n  "))
}

if (-not (Test-Path ".venv-win\Scripts\python.exe")) {
    py -3.12 -m venv .venv-win
    if ($LASTEXITCODE -ne 0) { throw "请先安装 Windows 版 Python 3.12。" }
}
$python = ".venv-win\Scripts\python.exe"
if (-not $Version) {
    $sourceVersion = & $python -c "import ast; from pathlib import Path; tree = ast.parse(Path('windows/updates.py').read_text(encoding='utf-8')); print(next(ast.literal_eval(node.value) for node in tree.body if isinstance(node, ast.Assign) and any(isinstance(target, ast.Name) and target.id == 'VERSION' for target in node.targets)))"
    if ($LASTEXITCODE -ne 0) { throw "读取 Windows 默认版本失败。" }
    $Version = "$sourceVersion`_W"
}
if ($Version -cnotmatch '^[0-9]+\.[0-9]+\.[0-9]+_W$') {
    throw "版本参数应使用 1.0.0_W 格式。"
}
& $python -m pip install -r windows/requirements.txt pyinstaller==6.22.2 pillow==12.0.0
if ($LASTEXITCODE -ne 0) { throw "安装构建依赖失败。" }
$personaDirectory = Join-Path (Get-Location) "build/persona-bundle"
New-Item -ItemType Directory -Path $personaDirectory -Force | Out-Null
$personaFile = Join-Path $personaDirectory "persona.md"
# Older Windows worktrees may still have CRLF even after .gitattributes is added.
# Stage the canonical LF bytes without modifying the user's editable persona file.
& $python -c "from pathlib import Path; import sys; Path(sys.argv[1]).write_bytes(Path('persona.md').read_bytes().replace(b'\r\n', b'\n'))" $personaFile
if ($LASTEXITCODE -ne 0) { throw "准备人设文件失败。" }
$crocDirectory = Join-Path (Get-Location) "build/croc-bundle"
New-Item -ItemType Directory -Path $crocDirectory -Force | Out-Null
$crocBinary = Join-Path $crocDirectory "croc.exe"
& $python tools/bundle_croc.py --platform windows --arch x64 --output $crocBinary --download
if ($LASTEXITCODE -ne 0) { throw "打包跨网传输组件失败。" }
$originalBuildPath = $env:PATH
try {
    # Qt uses Windows ICU; unrelated PATH entries can contain incompatible ICU DLLs.
    $env:PATH = "$env:SystemRoot\System32;$originalBuildPath"
    & $python -m PyInstaller --noconfirm --clean --windowed --collect-data tzdata --name Yecatz --icon Assets/AppIcon.icns --add-data "Assets;Assets" --add-data "$personaFile;." --add-data "windows/install-update.ps1;." --add-data "$crocBinary;." --add-data "ThirdParty/croc;ThirdParty/croc" windows/yecatz.py
} finally {
    $env:PATH = $originalBuildPath
}
if ($LASTEXITCODE -ne 0) { throw "Windows 构建失败。" }
$versionFile = Join-Path (Get-Location) "dist/Yecatz/update-version.json"
$versionJson = @{ version = $Version } | ConvertTo-Json -Compress
[System.IO.File]::WriteAllText($versionFile, $versionJson, [System.Text.UTF8Encoding]::new($false))
Compress-Archive -Path dist/Yecatz -DestinationPath dist/Yecatz-Windows-x64.zip -Force
# Use the same archive validation as the updater, so a published package can be installed.
$validatePackage = @'
import hashlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile

sys.path.insert(0, "windows")
import updates

archive = Path("dist/Yecatz-Windows-x64.zip")
with tempfile.TemporaryDirectory(prefix="yecatz-package-check-") as temporary:
    app = updates.extract_package(archive, Path(temporary), sys.argv[1])
    resources = app / "_internal"
    required = [resources / "persona.md", resources / "install-update.ps1", resources / "croc.exe",
                resources / "Assets/cat.png", resources / "Assets/cat-blink.png",
                resources / "Assets/cat-entry.png", resources / "Assets/pixel-zh-hans.ttf",
                resources / "Assets/Interactions.json", resources / "Assets/Wardrobe/collections.json"]
    required += [resources / "Assets/Weather" / ("backdrop-" + kind + ".png")
                 for kind in ("sun", "moon", "cloud", "rain", "snow", "fog", "storm")]
    required += [resources / "Assets/Weather" / (sprite + "-pin-" + kind + ".png")
                 for sprite in ("cat", "cat-blink", "cat-entry")
                 for kind in ("leaf", "lemon", "maple", "frost", "drop")]
    missing = [str(path.relative_to(app)) for path in required if not path.is_file() or not path.stat().st_size]
    if missing:
        raise SystemExit("Missing packaged resources: " + ", ".join(missing))
    if (resources / "croc.exe").read_bytes()[:2] != b"MZ":
        raise SystemExit("The bundled croc executable is not a Windows program.")
    for bundled, original in ((resources / "persona.md", Path("persona.md")),
                              (resources / "install-update.ps1", Path("windows/install-update.ps1"))):
        expected = original.read_bytes()
        if original.name == "persona.md":
            expected = expected.replace(b"\r\n", b"\n")
        if bundled.read_bytes() != expected:
            raise SystemExit("Packaged resource differs from the source: " + str(original))
    if os.environ.get("GITHUB_ACTIONS") == "true":
        committed_persona = subprocess.check_output(["git", "show", "HEAD:persona.md"])
        if (resources / "persona.md").read_bytes() != committed_persona:
            raise SystemExit("Packaged persona differs from the committed Git blob.")
    if not (resources / "ThirdParty/croc").is_dir():
        raise SystemExit("The croc license directory is missing.")
    if not (resources / "tzdata/zoneinfo/Asia/Shanghai").is_file():
        raise SystemExit("The IANA time zone database is missing.")
digest = hashlib.sha256(archive.read_bytes()).hexdigest()
archive.with_suffix(archive.suffix + ".sha256").write_text(digest + "  " + archive.name + "\n", encoding="ascii")
print("Validated " + sys.argv[1] + " package; SHA-256: " + digest)
'@
$validatePackage | & $python - $Version
if ($LASTEXITCODE -ne 0) { throw "Windows 发布包校验失败，请勿上传此包。" }
Write-Host "已创建并校验 dist/Yecatz-Windows-x64.zip ($Version)"
