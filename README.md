# Yecatz

**Stay stressed, dress well.**

一只穿西装、打领带的像素橘猫桌宠。表情冷淡，有自己的性格和音乐品味，会陪你聊天、换装、阅读文件，也能抱着纸箱帮你寄文件。

<img src="Assets/cat.png" alt="穿西装的像素橘猫 Yecatz" width="200">

[下载程序](https://github.com/YenningC/Yecatz/releases) · [Windows 说明](windows/README.md) · [从源码构建](docs/development.md) · [测试与验收](docs/testing.md)

本文对应 **1.0.4**。已发布的平台、安装包和验证情况以具体 Release 说明为准。

## 下载与启动

在 [Releases](https://github.com/YenningC/Yecatz/releases) 选择对应平台的完整 ZIP，普通使用者不需要安装 Python 或 croc。

| 系统 | 安装包 | 打开方式 |
| --- | --- | --- |
| Apple 芯片 Mac，macOS 14+ | [下载 Mac 版](https://github.com/YenningC/Yecatz/releases/download/1.0.4_M/Yecatz-macOS-arm64.zip) | 解压，将 `Yecatz.app` 放到准备长期使用的可写目录，再打开 |
| 64 位 Windows | [下载 Windows 版](https://github.com/YenningC/Yecatz/releases/download/1.0.4_W/Yecatz-Windows-x64.zip) | 解压整个 `Yecatz` 文件夹，运行其中的 `Yecatz.exe`；保留旁边的 `_internal` |

macOS 菜单栏的小领带、Windows 托盘图标和右键菜单是操作入口。Mac 应用目前未经过 Apple 公证；首次打开若被系统拦截，确认下载来源后，可到「系统设置 → 隐私与安全性」选择「仍要打开」。Intel Mac 只有在 Release 提供 `Yecatz-macOS-x64.zip` 时才有对应安装包。

**旧版本用户请先手动更新一次。** 部分旧包的发布标签与程序内版本不一致，可能重复提示更新或无法正确判断版本。请从 Releases 完整下载对应平台的 **1.0.1 或更新版本**，退出旧程序后再运行新版。Windows 建议解压到一个新文件夹；确认新版正常后再清理旧程序，保留自己放在旧目录里的文件。不需要删除用户设置、记忆或 API 密钥。

## 和 Yecatz 相处

| 操作 | 反应 |
| --- | --- |
| 单击 | 随机挥手、送红花、流泪、喝咖啡、整理领带或递便签；低概率触发暴走彩蛋 |
| 双击 | 冒出粉色爱心和泡泡，给一个不抬手的抱抱 |
| 拖动小猫 | 调整桌面位置 |
| 「互动」菜单 | 直接选择喝咖啡、整理领带、递便签或抱抱 |
| 「衣橱」菜单 | 更换服饰和配色，重启后保留选择 |
| 悬浮「…」按钮 | 开始聊天 |
| 眼镜按钮 | 切换阅读文件模式 |
| 普通模式拖入文件 | 将文件放进系统废纸篓或回收站，并播放处理文件动画 |

启动时侧身走入再转向屏幕，待机时呼吸、眨眼。互动以每秒 10 帧播放。挥手和送花会停一拍，喝咖啡时杯口会冒热气，双击时爱心和泡泡从身侧飘起。macOS 上按住 Option 单击可触发暴走动作。

<img src="docs/media/interactions.gif" alt="Yecatz 互动动画演示" width="660">

## 衣橱

### 夜行系列 · 5 套

打开「衣橱 → 夜行系列」就能换上整套造型。选「恢复日常穿搭」可以穿回原先搭好的单品。[查看五套穿搭的互动动画](docs/media/night-demo.gif)

<img src="docs/media/night-collection.png" alt="从左到右依次为雨巷、末班车、初雪、夜航和蓝调" width="850">

- **雨巷**。驼色风衣系上黄铜扣腰带，翻领间露出酒红领带。
- **末班车**。墨绿棒球夹克配奶油色皮袖，胸口绣了一枚 Y。
- **初雪**。莓红针织衫绕肩织了一圈雪花，搭配浅褐长裤。
- **夜航**。棕皮飞行夹克配羊羔绒翻领、橙色拉链和靛蓝牛仔裤。
- **蓝调**。深蓝丝绒礼服配缎面驳领、黑领结和一朵红玫瑰。

### 日常单品

「衣橱 → 上装」可以单独选择外套。Dropout 粉色 Polo 搭焦糖色双肩包，灵感来自 Kanye West 早期的学院造型。Tyler 红皮衣以《搏击俱乐部》为灵感，宽翻领下露出复古花衬衫。歌剧披风在侧身走动时扬起酒红色内衬，白金仪仗礼服用三道金绳装饰前襟，银翼赛车夹克则在钴蓝拼接上压了一条银色反光边。

<img src="docs/media/statement-coats.png" alt="Yecatz 穿着 Dropout 粉色 Polo、Tyler 红皮衣、歌剧披风、白金仪仗礼服和银翼赛车夹克" width="720">

西装和领带支持换色。服饰包括礼服、燕尾服、双排扣西装、马甲，以及围巾、领结、口袋巾、手套、口罩和镶钻面罩。颈饰一次佩戴一种，领结遮住原领带；镶钻面罩沿原本头部轮廓覆盖，并带有闪光。

<img src="docs/media/tailoring-collection.png" alt="双排扣西装、马甲、象牙白领结与三色围巾" width="660">

聊天里藏着一个不会出现在衣橱中的穿搭彩蛋，触发后保留，直到主动换装。Yecatz 的音乐兴趣仍然保留；当前版本不播放、控制或监听音乐。

### Kanye 系列

打开「衣橱 → Kanye 系列」，点选名称即可换上整套。选「恢复日常穿搭」会穿回原先搭好的衣服。直接更换一件日常单品也会退出系列。重启后会记住当前选择。

<img src="docs/media/kanye-collection.png" alt="Yecatz 的十二套 Kanye 穿搭，从 College Dropout 粉色 Polo 到 Donda 红羽绒与橙靴" width="760">

| 造型 | 穿在 Yecatz 身上的细节 |
| --- | --- |
| College Dropout | 粉色 Polo 配焦糖色双肩包，转身时能看到包身 |
| Stronger | 米白夹克和白色百叶窗眼镜，镜片横条之间能看到猫眼 |
| Glow in the Dark | 黑色舞台夹克，镜片上扫过一线红光，两只手套随之亮起 |
| 808s | 灰格纹西装，胸前的红色碎心一明一暗 |
| Pastelle | 蓝红拼色棒球夹克，配浅色鞋 |
| Runaway | 红色西装、西裤和鞋，领口叠一抹金色 |
| Coachella | 奶油色印花衬衫配浅蓝牛仔裤 |
| Watch the Throne | 深色上衣叠穿黑色皮褶裙 |
| Yeezus | 深色长外套配全头镶钻面罩 |
| Pablo | 酒红色宽上衣，胸前印着两行巡演字样 |
| Met Gala | 水晶丹宁夹克配破洞牛仔裤，肩胸处的水晶轮流闪光 |
| Donda | 红色短羽绒、暗红长裤和亮橙色靴子 |

### A$AP Rocky、The Weeknd 和 Prince

在「衣橱」中打开艺人名字，点选整套造型。三个系列都支持侧身入场、转向和眨眼，选「恢复日常穿搭」可以换回之前的搭配。

**A$AP Rocky · 6 套**。粉色卷发筒搭黑西装，耳尖从两边露出。其余造型从黑丹宁的白色车线到系在下巴的 Babushka 印花丝巾，还有鲑粉色 Loewe 西装、2021 Met Gala 的拼布披毯、2023 年叠穿水钻牛仔裤的格裙。[发卷造型参考](https://www.redcarpet-fashionawards.com/2026/07/21/aap-rocky-turns-fenty-skin-launch-into-a-fashion-moment/) · [Rocky 自述穿搭](https://www.vogue.com/slideshow/life-in-looks-asap-rocky) · [2023 Met Gala 造型](https://www.vogue.com/article/rihanna-asap-rocky-met-gala-2023)

<img src="docs/media/rocky-collection.png" alt="Yecatz 的六套 A$AP Rocky 衣装" width="760">

**The Weeknd · 16 套**。从 Mod Club 首演的迷彩夹克，到 Starboy 的皮衣十字链、After Hours 的红西装、AMAs 绷带、Save Your Tears 的亮片礼服、超级碗的水晶西装，再到 Dawn FM 的银鬓、欧洲巡演的银面具和北美巡演的金面具与手套。Kiss Land 棒球夹克和 My Dear Melancholy, 做旧背心取材于官方服饰系列。[首演夹克](https://pitchfork.com/news/61012-the-weeknd-returns-to-torontos-mod-club-site-of-his-first-performance-for-career-spanning-set/) · [超级碗礼服](https://vogue.sg/matthew-m-williams-the-weeknd-super-bowl/) · [金面具原设计](https://www.kiki-inc.com/work/the-weeknd-x-hajime-sorayama-after-hours-til-dawn-2025-north-america-tour)

<img src="docs/media/weeknd-collection.png" alt="Yecatz 的十六套 The Weeknd 专辑、MV、红毯及巡演衣装" width="760">

**Prince · 7 套**。Purple Rain 紫色长礼服、Raspberry Beret 云朵套装、Kiss 黑色短上衣、Lovesexy 黑白波点、1991 VMAs 黄蕾丝、2007 超级碗蓝绿西装，以及 2015 格莱美的金属橙阔腿装。[Purple Rain 馆藏](https://mnhs.gitlab.io/archive/mplsmusic/www.mnhs.org/collections/mplsmusic/featured_objects/princes_costume.html) · [云朵靴与金属橙舞台鞋](https://www.vogue.com/slideshow/prince-shoe-exhibit-paisley-park)

<img src="docs/media/prince-collection.png" alt="Yecatz 穿着七套 Prince 经典舞台装" width="760">

### 随天气搭配

「衣橱 → 随天气搭配」默认开启。Yecatz 按所在城市的季节、温度、天气和昼夜，佩戴春叶、柠檬、枫叶、雪花或雨滴胸针，并在身旁留少量天气点缀。8°C 及以下搭配炭灰围巾，高于 8°C 且不超过 16°C 时搭配马甲；手动选择的服饰优先。

<img src="docs/media/weather-outfits.png" alt="春季胸针与马甲、夏日柠檬、秋日枫叶、雪天围巾、雨滴与夜间背景" width="660">

可以在「天气城市…」填写城市，也可关闭自动搭配。城市留空时会请求 ipwho.is，按公网 IP 估算城市，再把近似经纬度交给 Open-Meteo 查询天气。通常每天更新一次；断网时使用仍有效的缓存，最多保留 48 小时的天气效果，不会频繁弹窗或覆盖手动穿搭。

## 聊天、天气与阅读

先在「聊天设置…」填写 OpenAI 兼容 API 地址、模型和密钥。默认配置是 OpenRouter 地址与 `openrouter/free`；需要自己的密钥，模型可用性、额度和价格以服务商为准。聊天是可选功能，不影响普通桌宠互动。

AI 会根据当前话题生成两个简短回复选项，也可以随时打字。生成选项会额外调用 API。使用支持工具调用的 OpenRouter 模型时，可按需搜索与读取公开网页，工具可能额外收费；其他兼容服务目前只接入普通聊天。

可以问「上海今天天气怎么样」「几点了」「今天几号」，或让它推荐一张专辑。天气由 Open-Meteo 提供，需要联网，不需要聊天 API。macOS 还支持打开浏览器、访达或计算器。

**阅读文件：** 点击眼镜，再拖入一个文件。支持 UTF-8 文本、Markdown、CSV、JSON 等；macOS 另外支持可提取文字的 PDF。每个文件最多 5 MB，最多读取前 20,000 个字符；不支持扫描 PDF、图片或 Word。未配置 API、读取失败或取消时，都不会把文件转入回收站。再次点击眼镜退出阅读模式。

[persona.md](persona.md) 定义的是 **Yecatz 自己**的性格和兴趣，通过提示词引导模型，没有训练或微调模型。聊天消息、人设、已有记忆、快捷回复上下文，以及主动交给它总结的文件文字会发送给所选 API。

两端都支持长期记忆，只从你明确说出的稳定事实中记录偏好、习惯、称呼或长期项目；临时问题、情绪、拖入的文件内容和 Yecatz 自己的回复不会变成事实。自动记录保存在独立区块，原有手写笔记保留；菜单可打开记忆文件查看或修改。说「忘记关于我的记忆」可清除自动记录，也可指定忘记某条偏好。

## 抱着纸箱传文件

1. 发送者选择「传文件 → 寄文件…」。小猫抱箱后，拖入一个普通文件，得到八位数字码。
2. 接收者选择「传文件 → 收文件…」，输入代码并选择保存文件夹。
3. 双方保持程序开启。完成后小猫退出抱箱；也可以从菜单取消传输。

跨网传输复用内置 [croc](https://github.com/schollz/croc)，不要求两台设备在同一局域网，也不需要自己租服务器。每次发送一个普通文件，文件夹请先压缩。接收先写入临时目录，完成后保存，遇到同名文件不会覆盖。等待或传输超过 30 分钟会结束本次操作。

抱箱表示已准备或正在传输，不代表已经连接成功。传输期间暂时屏蔽普通点击、阅读和回收站拖放，结束或取消后恢复。两端需要在线，实际连接仍受网络和中继可达性影响，不能保证所有校园网都可连接。

「同网直连」保留为旧版兼容入口：生成八位码、另一方输入、生成方确认后连接，单文件上限 1 GiB。它依赖局域网互访与 UDP 广播，学校 Wi-Fi 即使名称相同，也可能阻止连接。详细行为和验证范围见 [测试说明](docs/testing.md)。

## 更新与数据

启动时自动检查更新，菜单也可以手动检查。只选择适用平台、架构的正式 Release。确认后下载、校验并准备安装；新版启动确认成功后清理旧程序，启动失败则恢复旧版。源码运行不会自动替换源码目录。

| 平台 | 用户数据 |
| --- | --- |
| macOS | 长期记忆在 `~/Library/Application Support/Yecatz/memory.md`，菜单可打开编辑；偏好保留在系统用户偏好中，密钥保存在钥匙串 |
| Windows | 设置、衣橱在 `%APPDATA%\Yecatz`，长期记忆在其中的 `memory.md`；密钥保存在系统凭据管理器 |

Mac 首次启动会迁移旧版放在应用旁的记忆，保留原文件，不覆盖已有记忆。更新前在用户数据目录的 `UpdateBackups` 备份数据，不将密钥导出到普通文件。Windows 只替换程序运行文件，保留程序目录旁的其他文件；更新意外中断时，可按提示运行 `Restore-Yecatz.cmd` 恢复。

更新安装与文件传输互斥。没有适用安装包、限流、网络或校验失败会提示原因，并保留当前程序。

## 开发与验证

- [开发、目录与构建](docs/development.md)：macOS / Windows 构建、资源、版本及发布约定。
- [测试与验收](docs/testing.md)：可重复执行的测试，以及尚需实机验证的部分。
- [Windows 适配与验收](docs/windows-compatibility.md)：移植约束与 Windows 检查清单。
- [简明使用说明](docs/quick-start.zh.txt)：适合随安装包附带的纯文本说明。
- [历史聊天 DLC](legacy/chat-dlc/README.md)：旧实验存档，不参与当前程序构建。

本轮已在 macOS 验证构建、更新相关自动化和本机 croc 中继传输。Windows 实机、Mac ↔ Windows 实际双向传输、真实校园网络及真实 API 调用仍需要单独验收；自动化通过不等于这些场景已验证。

## 致谢

- [Fusion Pixel Font](https://github.com/TakWolf/fusion-pixel-font)：像素字体，许可证在 `Assets/Font-Licenses/`。
- [Open-Meteo](https://open-meteo.com/)：天气数据。
- [croc](https://github.com/schollz/croc)：跨网传输，版本及完整许可证在 [ThirdParty/croc](ThirdParty/croc/README.md)。
