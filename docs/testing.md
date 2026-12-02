# 测试与验收

测试应使用临时文件和模拟数据。不要用私人文件测试传输、删除或更新。所有命令从仓库根目录执行，构建要求见 [开发文档](development.md)。

## 验证范围

| 检查 | 能说明什么 | 不能替代什么 |
| --- | --- | --- |
| Swift 编译与 macOS 打包 | 当前源码可编译，资源和内嵌组件可打包 | 另一种 CPU 架构、Apple 公证 |
| 更新单元测试与临时应用测试 | 版本选择、分页、ZIP 校验、备份、替换和失败回滚逻辑 | 所有用户目录权限、真实系统中断 |
| Qt 自动化 | 拖放事件、模式优先级、更新界面和多屏相关回归 | Windows 实际回收站、凭据与显示器体验 |
| 本机独立 croc relay | 八位码、中文空格文件名、零字节文件、内容完整性及控制器生命周期 | Mac ↔ Windows 双机、校园网络或公共中继可达性 |
| 真实 API 验收 | 当前服务商、模型和工具配置实际可用 | 未来额度、价格或服务可用性 |

本轮已完成 macOS 构建和更新相关自动化，以及真实本机 croc 中继传输。Windows 实机、Mac ↔ Windows 实际双向传输、真实校园网络和真实 API 仍需单独验收。以每次实际输出及 Release 记录为准，不把跳过的用例写成通过。

## macOS 更新

```bash
xcrun swiftc -swift-version 5 -parse-as-library macos/Updates.swift tools/test_updates.swift -o /tmp/yecatz-update-tests
/tmp/yecatz-update-tests
python3 -m unittest discover -s tools -p 'test_update_zip.py' -v
python3 -m unittest discover -s tools -p 'test_mac_update_helper.py' -v
```

这些测试使用模拟 Release、临时 ZIP 和临时假应用，不下载安装真实发布。安装助手测试使用 macOS 原生应用交换接口；如指定 SDK，沿用构建时兼容的 `SDKROOT`。

## Python 与 Windows Qt

不启动桌宠的更新和传输逻辑测试：

```bash
python3 -m unittest discover -s windows -p 'test_update*.py' -v
python3 -m unittest discover -s windows -p 'test_croc_transfer.py' -v
```

Windows 安装助手与系统相关测试会在不支持的平台跳过。Qt 测试需要安装 `windows/requirements.txt`；它们使用无窗口显示环境，但仍执行真实 Qt 事件。

在已完成构建的 Windows PowerShell 中运行全部 Windows 测试：

```powershell
.\.venv-win\Scripts\python.exe -m unittest discover -s windows -p "test_*.py" -v
```

CI 中的 Windows 测试可以验证该运行器环境，仍需按 [Windows 验收清单](../Windows适配需求.md) 检查真实用户操作。

## 本机 croc 中继

先准备匹配本机平台的 croc；可使用构建缓存或通过 `YECATZ_CROC_PATH` 指向可执行文件。下面的测试临时启动只监听本机的独立 relay，仅传输测试生成的文件：

```bash
YECATZ_TEST_CROC_RELAY=1 python3 -m unittest discover -s windows -p 'test_croc_transfer.py' -v
```

在 Windows PowerShell 中：

```powershell
$env:YECATZ_CROC_PATH = (Resolve-Path build\croc-bundle\croc.exe).Path
$env:YECATZ_TEST_CROC_RELAY = "1"
.\.venv-win\Scripts\python.exe -m unittest discover -s windows -p "test_croc_transfer.py" -v
```

Swift 控制器的真实进程测试：

```bash
xcrun swiftc -swift-version 5 macos/CrocTransfer.swift tools/test_croc_controller.swift -o /tmp/yecatz-croc-controller-tests
python3 tools/test_croc_controller.py --croc vendor/croc/macos-arm64/croc --test-binary /tmp/yecatz-croc-controller-tests
```

Intel Mac 或自备组件请调整 `--croc` 路径。该测试涵盖实际送达、目录拒绝、空成功退出的识别、失败接收清理、取消与同名不覆盖。Python relay 用例另外覆盖前导零连接码和零字节文件。

## 发布前手动检查

- 从完整安装包启动，确认没有开发环境也能显示字体、服饰、人设并启动传输组件。
- 检查每种互动的完整手部、停顿、恢复，以及服饰在正面、眨眼、侧身和纸箱状态的覆盖关系。
- 分别验证普通回收、阅读、传输三种拖放模式，尤其是失败或取消后的行为。
- 用测试 API 配置检查聊天、两个话题选项、自由输入、网页工具及错误提示。
- 两台设备分别做同网与跨网双向传输，核对文件内容；再验证实际校园网络，记录失败时的网络条件。
- 用测试版本验证更新保留数据、新版启动确认、旧程序清理、失败回滚及中断恢复。

Windows 的详细逐项要求见 [Windows 适配与验收](../Windows适配需求.md)。
