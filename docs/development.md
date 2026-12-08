# 开发与构建

用户操作见 [README](../README.md)，验证命令见 [测试文档](testing.md)。以下命令从仓库根目录执行，版本示例统一使用 **1.0.3**。

## 目录

| 路径 | 用途 |
| --- | --- |
| `macos/` | macOS Swift 主程序、聊天、命令、天气、更新和传输模块，以及 `Info.plist` |
| `windows/` | Windows Qt 主程序、更新助手、传输模块、构建脚本与测试 |
| `Assets/` | 两端共用的角色图层、配饰、图标、字体和字体许可证 |
| `persona.md` | 当前人设；构建时复制进程序，运行时兼容旧 `persona.txt` |
| `tools/` | 素材生成、组件打包、macOS 更新助手及测试工具 |
| `ThirdParty/croc/` | croc 集成说明和完整许可证 |
| `docs/media/` | README 使用的精选演示图，其他预览作为生成物管理 |
| `legacy/chat-dlc/` | 早期独立聊天与本地模型实验，仅存档 |
| `build.sh` | macOS 构建入口 |
| `.github/workflows/windows.yml` | Windows CI 构建入口 |

`Assets/` 是构建所需的共享资源，源码构建必须保留完整目录。应用程序、ZIP、虚拟环境、下载的 croc 缓存、模型权重和个人记忆不应加入源码提交。正式包使用根目录 `persona.md`，不使用 legacy 目录中的旧设定。

两端通过 `Assets/Wardrobe/collections.json` 读取各系列的衣橱目录和透明图层。正面、眨眼、四格入场分别绘制衣身，小尺寸灯光帧在 `Assets/Wardrobe/Looks/`。需要修改像素衣装时，在 macOS 上从仓库根目录运行以下命令重新生成素材。

```sh
xcrun swiftc -O -parse-as-library macos/WardrobeCollection.swift tools/generate_tailoring.swift tools/looks_*.swift -o /tmp/yecatz-tailoring
/tmp/yecatz-tailoring
```

天气配饰在 `Assets/Weather/`，由 `tools/generate_weather.swift` 生成独立透明层，不修改原猫图。三个原始状态分别有五枚胸针，入场图包含完整四格；七种天气背景为透明 220×265 画布，中央和按钮区域留空。

自动天气使用当地季节、温度和 WMO 天气码；雨雪优先，晴天按日出日落切换日夜。没有手填城市时请求 ipwho.is 获取近似位置，再把经纬度交给 Open-Meteo。默认开启、可关闭，手动衣橱选择优先；天气缓存有期限，网络失败限频重试。

两端长期记忆只从用户明确表达的稳定陈述中提取事实，自动事实写入独立标记区块，旧笔记保留。不要让摘要模型根据文件、问题或助手回复推断用户事实；变更这条边界时同时更新记忆测试。

## macOS

需要 macOS 14+、Xcode 或 Command Line Tools、Python 3。构建使用本机 CPU 架构，不进行跨架构编译：

```bash
./build.sh 1.0.3_M
open Yecatz.app
```

脚本检查必需素材，准备 croc，编译主程序和更新助手，再完成本地签名及验证。成功后在仓库根目录生成 `Yecatz.app`；失败不会用残缺程序替换原有构建。默认本地签名不是 Apple 开发者签名或公证。

Apple 芯片 Mac 的发行 ZIP 可这样生成：

```bash
mkdir -p dist
ditto -c -k --sequesterRsrc --keepParent Yecatz.app dist/Yecatz-macOS-arm64.zip
```

Intel Mac 需要在相应架构环境构建，并使用 `Yecatz-macOS-x64.zip`。不要只修改包名伪装另一种架构。

若 Swift 工具链和系统 SDK 不匹配，可通过 `SDKROOT` 指定已安装且与编译器兼容的 SDK；不要照抄其他机器的固定 SDK 路径。

## Windows

需要 64 位 Windows、Python 3.12；用 PowerShell 执行：

```powershell
.\windows\build.ps1 -Version 1.0.3_W
```

脚本创建 `.venv-win`，安装固定构建依赖，准备 croc，使用 PyInstaller 生成完整运行目录，再输出：

```text
dist/Yecatz/
dist/Yecatz-Windows-x64.zip
```

必须分发完整 ZIP，不能单独分发 `Yecatz.exe`。`_internal` 包含 Qt、共享素材、字体、人设和传输组件；`update-version.json` 保存平台版本。

也可在 GitHub Actions 运行 **Build Windows**。下载对应运行的 Artifact 不等于已经发布 Release；CI、打包与实机验收结果应分别记录。

## croc 组件

两端打包时调用 `tools/bundle_croc.py`。默认下载回退固定为 **v11.6.7**，从官方 Release 获取并检查 SHA-256；缺少组件且下载失败会中止构建。

离线或指定组件：

```bash
python3 tools/bundle_croc.py --platform macos --arch arm64 --source /path/to/croc --output /tmp/yecatz-croc
```

Windows 对应 `--platform windows --arch x64` 和 `croc.exe`。构建也可通过 `YECATZ_CROC_PATH` 指定路径；调用者要保证该可执行文件可信、平台正确、与另一端版本兼容。默认自动发现的本机版本会检查是否为固定版本，下载结果缓存在 `vendor/croc/`。

程序通过参数数组启动组件，不拼接 shell 命令；连接码经 `CROC_SECRET` 传递。开发者可通过 `YECATZ_CROC_RELAY` 指定测试中继，两端必须使用同一地址。更多细节见 [组件说明](../ThirdParty/croc/README.md)。

## 版本与发布约定

| 平台 | 1.0.3 标签 | 资源名 |
| --- | --- | --- |
| macOS | `1.0.3_M` | `Yecatz-macOS-arm64.zip`；如提供 Intel 版则为 `Yecatz-macOS-x64.zip` |
| Windows | `1.0.3_W` | `Yecatz-Windows-x64.zip` |

构建参数、程序内版本和 Release 标签必须一致。Mac 参数写入应用的版本字段，Windows 参数写入 `update-version.json`。更新器仅处理包含适用安装包的正式 Release，忽略草稿、预发布和其他平台标签。

发布前：

1. 从拟发布源码完成相应平台构建及测试，检查包内人设、素材、croc、许可证和版本元数据。
2. 确认包中没有个人记忆、API 密钥、聊天数据或本地模型。
3. 验证完整包的启动和更新路径；记录未覆盖的实机、网络和 API 场景。
4. 为对应平台创建正式标签，附上完整 ZIP、版本变化和实际验证范围。不要把尚未构建的平台写成已提供。
5. 提醒旧包用户手动更新一次，解决旧版本标签与内嵌版本不一致的问题。

本轮源码已整合上游合并 PR #2、#3、#4，包括人设 Markdown 兼容、Windows 拖放回收、多屏 DPI 和更新事务能力。代码整合记录不等于发行或实机验证结果。
