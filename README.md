# 班刻 · BanKe

[![License: MIT](https://img.shields.io/badge/License-MIT-2E7D65.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.29-02569B.svg)](https://flutter.dev)

> 把日子，排成自己喜欢的节奏。

**班刻**是一款原创、开源、离线优先的轮班日历。它把「选模板 → 自动铺班 → 单日微调 → 看统计」做成一条直观的路径：不需要账号、订阅、广告或 Google Play。项目包含 **Flutter Web 调试版**与 **Android 应用**（普通到岗通知、原生桌面/侧屏排班卡片）。

**源码仓库**：<https://github.com/kkkknn/banlv-calendar> · **下载**：[GitHub Releases v1.0.0](https://github.com/kkkknn/banlv-calendar/releases/tag/v1.0.0) · **许可**：[MIT](LICENSE) · **第三方组件**：[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)

![班刻 · 浏览器调试版](docs/screenshots/web_preview.png)

> 上图是 Edge 浏览器实际运行的桌面调试版（2026-12-21）：宽屏时 App 位于居中的手机比例画布中，窄窗口自动使用真实响应式布局。下文保留早期桌面 QA 预览与 OnePlus PYB110 真机验证记录。

## 浏览器调试（本地预览）

启动后打开：<http://127.0.0.1:8088>（仅本机访问）。

如果服务已停止，在项目根目录任选一种方式重新启动：

```powershell
# 方式一：现成脚本（默认 127.0.0.1:8088，等待编译后保持运行）
powershell -NoProfile -ExecutionPolicy Bypass -File .\tool\run_web.ps1

# 方式二：直接运行 Flutter
flutter run -d web-server --web-hostname=127.0.0.1 --web-port=8088
```

- **操作**：鼠标点击按钮／日期；在月历区域按住鼠标左右拖动可跟手翻月；也可用触控板或触屏滑动。滚轮上下滚动页面。底部四个标签继续切换日历、轮班、统计、设置。
- **浏览器画布**：宽度大于 `640px` 时，把 App 放在居中的 `440px` 手机比例画布中，底部弹层也限制在画布内；窗口缩到 `640px` 以下自动采用窄屏布局。最大高度 `900px`，小窗口会自适应高度并保留滚动。
- **中文字体**：Web 版内置开源 **Noto Sans SC**（Regular / Medium / Bold，SIL OFL 1.1，许可证在 `assets/fonts/OFL-NotoSansSC.txt`），不依赖 Google Fonts 联网下载，避免中文回退字体导致布局和字重跳动。
- **数据位置**：浏览器里的班次、模板、单日调整和统计口径存在当前浏览器的 `localStorage`（键 `flutter.banlv_state_v1`），刷新会保留；换浏览器或清除站点数据会回到引导页。与 Android 真机数据互不相通。
- **到岗通知（只保留这一种提醒）**：浏览器设置页点「通知权限 → 去开启」后在浏览器弹窗允许即可；页面打开期间会按班次提前量调用浏览器 Notification API。关闭页面后浏览器计时器不会运行，不承诺后台或关闭页面后的送达。Android 端也只保留通知权限，已移除精确闹钟特殊权限、设置入口和代码路径。排班、倒计时、快速排班、统计照常调试；移动端适配放到功能稳定后的阶段。
- **已验证**：Edge 实际加载、选《上二休二》并应用、浏览器刷新后数据保留、滚轮滚动、快速排班栏、方向性翻月、鼠标按住拖动跟手及松手吸附、`回到今天`；浏览器控制台无 error／exception。另在隔离测试配置中授予浏览器通知权限并刷新，确认页面识别「已开启／已安排 200 次未来通知／下一次 12月22日 07:30」；未把自动化中未观察到的系统通知弹窗宣称为已实测。

## 已实现的 MVP

| 体验 | 班刻的做法 |
| --- | --- |
| 月历一眼看清 | 周一起始的月历日期格保持**统一暖纸色**；白班、夜班、休息等只以格子底部的小色块显示班制名称（如「白班」「夜班」「休息」），不再显示工时，也不会铺满日期格或改变格子背景。日期格同时显示农历日／节气／节日、法定节假日「休」与调休「班」角标；今天用松绿圆点、选中日用陶橙描边；支持箭头或左右滑动翻月、一键回到今天。 |
| 轮班自动铺班 | 内置 **白白夜夜休休 / 上二休二 / 上五休二**；也可新建任意周期模板。选开始日期后先看前 14 天预览，确认即自动循环铺到之后所有日期。 |
| 单日改班 | 点某天直接打开当日改班面板选另一种班、休息或清空；也可点月历标题旁的笔刷进入**快速排班**，选白班/夜班/休息等笔刷后连点日期直接铺班。只影响当天，不动周期模板；可恢复模板原班并一键撤销。 |
| 今日 / 下一班 | 顶部深松绿卡片实时显示状态和秒级倒计时：今天有班、正在当班（含跨夜班）、已下班、今天休息、距首班。跨夜班在次日凌晨仍正确显示「正在当班」。 |
| Android 桌面／侧屏卡片 | 原生 AppWidget：顶部显示今日班次与「距下班 HH:mm」，下面 **两行**分别展示本周、下周的周一至周日排班。深松绿卡片、班次色块，点一下打开班刻。 |
| 自定义班次与到岗通知 | 名称、日历简称、11 种色块、起止时间、休息扣除（0–120 分钟）、到岗通知提前量（5–120 分钟或不提醒）；支持跨日班和休息类型。提醒统一为普通通知，不再包含闹钟／精确闹钟入口。 |
| 工时 / 夜班 / 加班统计 | 月度实际工时、夜班次数、夜间工时、加班时长，日均与工作日数，每日工时柱状图，按班次分布。标准工时/日和夜间时段可改。 |

### 其他细节

- **首次打开**就是一张白纸和原创引导，不预置任何虚假的个人排班；点击「去排一套轮班」即可开始。
- **快速排班模式**：参考截图里最直观的「点一下就上班次」体验，班刻把笔刷放在月历标题旁；进入后底部浮出可横向滑动的班次调色盘，点日期即铺所选班次。继续选其他笔刷可连续涂改；提示条会抬高到调色盘上方，不挡操作；完成后一键退出。
- **顺滑翻月**：月历改为 `PageView` 月份画布，箭头翻月是 `420ms easeOutCubic` 方向性横向滑动（下月从右进、上月从左进）；鼠标／手指拖动时页面实时跟手，松手按距离和速度吸附到相邻月或回弹。每页固定六周网格，避免 4／5／6 周月份切换时高度跳动；快速连续翻月也只由最新目标更新选中日。翻月后保留「日」并在短月自动收紧到月末。
- **袖珍班次色块**：日期号在上、农历在下，班次色块只占底部约 15–19px 的小圆角块；色块直接显示班制名称（白班、夜班、早班、休息或自定义名称），不再显示 `12h` 等工时；较长的自定义名称会自动缩小适配。休息同样以自身的柔和米色块显示。选中、今天和法定节假日角标都不改变格子背景，颜色也不再串到相邻日期。
- **离线农历与法定节假日**：内置 MIT 许可的 `lunar` 历法库，农历、节气、传统节日、干支、生肖、宜忌、冲煞等全部本地计算，无网络请求。法定节假日与调休采用库内置的官方安排快照，目前覆盖 **2001–2027 年**：放假日右上角标「休」，调休上班日标「班」，并显示元旦／春节等节日名称；超出快照范围的年份仍显示农历、节气与黄历，但不会猜测「休／班」，黄历卡底部会提示当年安排未内置。
- **数据来源与更新**：历法与节假日不是手写对照表，而是来自 pub.dev 的开源包 [`lunar`](https://pub.dev/packages/lunar)（作者 6tail，MIT，当前锁定 1.8.0）；黄历卡底部也直接标明来源与快照年份。升级依赖 `flutter pub upgrade lunar` 即可获取作者随国务院安排更新的法定节假日数据；如果未来需要不更新安装包就同步官方公告，可再增加在线拉取与离线快照合并，但当前版本完全离线、无需网络。
- **底部当日黄历**：选中日期时，日历底部在改班卡片下方显示「当日黄历」，随点选和翻月即时更新：农历月日、干支年月日、生肖、纳音、值神／黄黑道、建除十二神、冲煞与完整宜忌列表。内容属于传统民俗文化参考，不构成择日、医疗或投资建议。
- **主题化编辑器**：新建／编辑班次与新建／编辑轮班模板统一采用深松绿实时预览英雄卡、暖纸→浅杏渐变底、奶白分组卡片、陶橙／鼠尾草色图标徽标、定制圆角输入框与固定底栏；新建班次页的班次色块、名称、简称、时间、性质随输入即时预览。班次色调节奏与原生日历、倒计时卡一致。
- **无网权限**：Release APK 的清单只请求通知和开机后重排通知，不请求 `INTERNET`、精确闹钟、定位、通讯录等；没有埋点、广告 SDK、账号或支付 SDK。
- **本机持久化**：班次、模板、单日调整、统计口径保存为一个版本化 JSON（`SharedPreferences` 应用私有空间）。异常损坏的数据会安全回退默认配置。
- **只保留通知提醒**：Android 原生 Kotlin 仅用系统的**非精确**后台投递时机来发出普通通知；不申请 `SCHEDULE_EXACT_ALARM`、没有闹钟响铃／闹钟页面、常驻计划里只有下一条通知；触发后自动排下一条；重启、改时间、改时区、重装更新后从持久计划恢复。Android 13+ 只需通知权限。
- **两种构建**：`debug` 便于 `flutter run` / logcat 调试；`release` 体积更小、无 INTERNET 权限，适合日常离线使用。两者本机均用 Android Debug 证书签名，可覆盖升级；应用数据保留。

## 编辑器新版预览

| 新建班次 · 实时预览 | 新建轮班模板 · 循环编排 |
| --- | --- |
| ![新版新建班次](docs/screenshots/web_shift_editor.png) | ![新版新建模板](docs/screenshots/web_template_editor.png) |

| 班次时间、到岗通知与配色 | 设置 · 只保留通知 |
| --- | --- |
| ![新版班次编辑下半部分](docs/screenshots/web_shift_editor_details.png) | ![只保留通知的设置页](docs/screenshots/web_notifications.png) |

## 农历、节假日与黄历预览

| 袖珍班次色块 + 农历日期 | 法定节假日与调休角标 |
| --- | --- |
| ![统一纸色日期格、底部袖珍色块与农历](docs/screenshots/web_preview.png) | ![2027 年 1 月元旦休与调休班标记、节气与农历](docs/screenshots/web_lunar_holidays.png) |

![选中日的底部黄历卡：农历冬月十三、干支、宜忌、值神与冲煞](docs/screenshots/web_almanac.png)

> 以上三张为更新后的 Edge 浏览器实际截图。元旦三天显示「休」与「元旦」；1 月 31 日调休显示「班」；普通日期显示农历日，节气日优先显示小寒／大寒／冬至，传统节日如腊八、祭灶日也有标识。

## Android 桌面／侧屏排班卡片

这是真正可被 Android 启动器添加的原生 **AppWidget**（不是 App 内截图，也不是网页卡片）。

![Android 11 模拟器桌面上的班刻 3×2 排班卡片](docs/screenshots/android_widget_closeup.png)

**添加到桌面或侧屏卡片区**：

1. 在 Android 桌面空白处长按 →「小部件 / 卡片」（不同品牌名称可能是「窗口小工具」「服务卡片」）。
2. 找到 **班刻 · 排班卡片**。
3. 拖到桌面，或拖到系统的侧屏卡片区。能否把第三方 Android AppWidget 放进某个品牌特有的侧屏／侧边栏，由该卡片区的宿主决定；只要它列出标准 AppWidget，班刻的卡片就会出现。卡片支持横向／纵向放大缩小，添加到桌面后会立即读取最新排班。

**卡片内容**：

- **顶部今日区**：正在当班时（含前一天夜班跨到次日凌晨）显示班制名、时间范围、`正在当班` 和金色的 **「距下班 HH:mm」**，例如 `距下班 10:15`，只精确到分钟。
- 还未到上班时间显示今日班次与「距上班 HH:mm」；已过结束时间显示「今日已下班」；休息日显示「今天休息」；还没铺班显示今日未排班和引导。不会在非当班状态胡乱显示一个下班倒计时。
- **下方两行排班日历**：第一行 `本周`、第二行 `下周`，都是周一到周日七列；每列上方是星期和公历日期，下方是袖珍班次色块。色块只写 **白班 / 夜班 / 早班 / 休息等班制名称**，不显示工时。班次名称超过两个汉字时回退到班次简称，避免在小屏上挤压。今天用金色日期强调，今天所在的本周标签也是金色。
- **实时更新**：内置每分钟一次的非精确 RTC 轻量刷新（不唤醒锁屏、不申请精确闹钟）；最后一张卡片移除后自动取消。实测 `10:15 → 10:14` 自动变化。另外保留 AppWidget 自带的 30 分钟周期兜底。
- **数据同步**：Flutter 在启动及每次保存排班／模板／单日调整后，把 `today-8天 … today+400天` 的预计算日历通过 `syncHomeWidget` 通道发给原生私有存储。原生只按日期选择并渲染，不重复实现轮班算法，所以卡片与 App 内的模板、覆盖关系一致。超过 400 天未打开 App 时未来日期会显示 `—`，打开 App 后快照即自动续期。
- **实测环境**：Pixel Launcher / Android 11（API 30）模拟器，3×2 卡片。使用真实渲染截图作为小部件预览；实际验证了从启动器添加卡片、应用模板后数据落盘、当班 `距下班 10:15→10:14`、上班前 `距上班 00:29`、跨夜 `跨夜当班·距下班 06:29`、休息日与已下班文案，以及系统时间／时区更改后的刷新。当前没有连接实体 OnePlus 手机，因此品牌侧屏面板本身的入口未做实机验证。

完整桌面截图：[android_widget_home.png](docs/screenshots/android_widget_home.png)。原生实现见 `BanlvWidgetProvider.kt`、`res/layout/banlv_widget.xml`、`res/xml/banlv_widget_info.xml`；Flutter 快照见 `lib/domain/widget_snapshot.dart`。

## 早期桌面渲染预览

> 以下是改版前的 Windows 桌面 QA 截图，用于保留初始视觉记录；当前界面以浏览器版为准。

| 快速排班 | 首次引导 |
| --- | --- |
| ![快速排班](docs/screenshots/quick.png) | ![首次引导](docs/screenshots/onboarding.png) |

| 月历主界面 | 轮班模板 |
| --- | --- |
| ![月历主界面](docs/screenshots/calendar.png) | ![轮班](docs/screenshots/roster.png) |

| 统计 | 设置与提醒 |
| --- | --- |
| ![统计](docs/screenshots/stats.png) | ![设置](docs/screenshots/settings.png) |

原创品牌图形是一个「开口的时钟环 + 一点轨道圆」：底色用暖陶橙，纸色背景、深松绿主色与朱砂橙强调色共同构成「班刻」的视觉语言。图标与启动图均由 [生成脚本](tool/generate_brand_assets.py) 从几何图元绘制，没有使用 Supershift 或任何第三方图标包素材。

## 真机验证记录（上一阶段基线）

**设备**：OnePlus PYB110，Android 17 / SDK 37，arm64-v8a；包名 `com.banlv.kcalendar`，安装版本 `1.0.0`（调试构建），`primaryCpuAbi=arm64-v8a`。

| 真机快速排班 | 真机提醒状态 |
| --- | --- |
| ![真机快速排班](docs/screenshots/device_quick.png) | ![真机提醒状态](docs/screenshots/device_settings.png) |

- **安装与启动**：通过无线 ADB 安装返回 `Success`（约 42 秒）；启动后进程存活、`topResumedActivity` 为 `com.banlv.kcalendar/.MainActivity`，logcat 无 `FATAL EXCEPTION`／`AndroidRuntime` 崩溃。
- **模板铺班**：在手机上打开《上二休二》铺班面板并确认；界面从空白引导切换为彩色月历，12/20 白、12/21 夜、12/22—23 休、12/24 白，以此循环。顶部倒计时按秒变化，20:37 时正确显示「今日已下班 · 距下一班 · 明天夜班」。
- **快速排班**：真机点月历笔刷进入快速排班，选「休息」笔刷后点 12/13，色块与选中卡片立即变为休息；之后退出笔刷，点该日打开面板并选择「恢复为不排班」，设备端持久化的 `overrides` 回到 `{}`，没有留下测试数据。
- **原生提醒落盘**：调试用 `run-as` 读取应用私有 `shared_prefs/banlv_native_reminders.xml`，实际生成 **200 条**未来提醒（从 2026-12-21 19:30 的夜班提醒开始）；`dumpsys alarm` 中存在 `com.banlv.kcalendar` 的 `RTC_WAKEUP` 闹钟条目，目标时间换算为 2026-12-21 19:30 +08:00；设置页真机显示「已安排 200 次未来提醒 / 下一次 12月21日 19:30」。
- **权限待用户在手机上确认**：真机检查时 `POST_NOTIFICATIONS` 尚未授权，精确闹钟特殊访问也未开启，所以设置页正确显示「去开启／去允许」，系统闹钟当前是允许休眠的非精确回退。未修改系统权限，也没有把设备时间跳到 19:30 去等待通知弹出；因此「到点可见通知」的最后一环需用户在手机上授权后实测，不应把本记录理解为已观察到通知弹出。

> 以上是移除精确闹钟之前那次真机安装的历史记录。本轮已从源码与 Manifest 删除精确闹钟权限、页面入口和原生分支；之后只按普通通知方式重新构建与验证，未再远程安装到手机。

## 安装到 OnePlus PYB110（无线 ADB）

已提供 [无线安装脚本](tool/install_wireless.ps1)。它每次现场读取 `adb mdns services`，从 `_adb-tls-connect._tcp` 中发现**本次**动态端口，不会写死旧端口；连接后校验设备状态、覆盖安装并启动。

```powershell
# 1) 手机与电脑同一 Wi-Fi；开发者选项 → 无线调试保持打开，手机保持解锁
# 2) 在项目根目录运行（默认装 debug；自动选择 dist/ 或 build/ 中的 APK）
powershell -NoProfile -ExecutionPolicy Bypass -File .\tool\install_wireless.ps1

# 装日常使用的 release 包
powershell -NoProfile -ExecutionPolicy Bypass -File .\tool\install_wireless.ps1 -ApkPath .\dist\banlv-1.0.0-arm64-release.apk
```

如果当前没有 mDNS 服务，脚本会退出并提示，不会猜测或扫描端口。此时请在手机上重新打开无线调试（或先在同一无线调试页完成这台电脑的配对），再运行脚本。若路由器屏蔽了 mDNS，但手机无线调试页仍显示“IP 地址和端口”，可把**本次**显示的 5 位端口通过 `-Port 40123` 这样的参数传入；端口每次开启都可能变化，请不要沿用旧值。

Deliverable APK（构建后复制到 `dist/`）：

- `dist/banlv-1.0.0-arm64-release.apk`：推荐日常安装；arm64-v8a，约 38.8 MB（内置三款 Noto Sans SC 字重后体积增加）。仅 `POST_NOTIFICATIONS`、`RECEIVE_BOOT_COMPLETED` 和 AndroidX 自动权限，已用 aapt2 确认**没有** `SCHEDULE_EXACT_ALARM` 与 `INTERNET`；v2 验签通过。
- `dist/banlv-1.0.0-arm64-debug.apk`：调试构建，约 96.6 MB，含 Flutter 调试所需 INTERNET 权限。

> 这两个 APK 已按本轮源码重新构建（浏览器调试版、跟手翻月、内置字体、简化通知、主题化编辑器、农历法定节假日与黄历），Kotlin/Gradle 编译通过；本轮没有重新远程安装到手机，真机验证表是上一阶段基线的历史记录。日常体验优先用浏览器调试地址；手机适配等后续功能稳定后再继续。

## 从源码构建与测试

本机验证环境：Flutter 3.29.2 / Dart 3.7.2、JDK 17、Android SDK（compile/target 35）、Gradle 8.9、Gradle Plugin 8.5.2、Kotlin 1.9.0。Android 最低版本 8.0（API 26），原生提醒层使用 `java.time` 和 `NotificationChannel`。农历、节气、黄历与法定节假日由 MIT 许可的 [`lunar` 1.8.0](https://pub.dev/packages/lunar)（作者 6tail）离线计算；它是第三方开源历法依赖，本项目的品牌、界面与排班逻辑仍为原创实现。

先安装 Flutter 3.29.x、JDK 17 与 Android SDK，并让 `flutter`、`java`、`adb` 可用。Windows PowerShell 示例：

```powershell
$env:JAVA_HOME = 'C:\Android\jdk-17'
$env:ANDROID_HOME = 'C:\Android\Sdk'
$env:Path = "$env:JAVA_HOME\bin;$env:ANDROID_HOME\platform-tools;$env:Path"

flutter pub get
flutter analyze
flutter test

flutter build apk --debug --target-platform android-arm64
flutter build apk --release --target-platform android-arm64

# 浏览器版检查
flutter build web --release
```

`tool/run_web.ps1` 与 `tool/install_wireless.ps1` 默认从 `PATH` 查找 Flutter/adb，也支持显式传入 `-FlutterPath`、`-AdbPath`、`-PhoneIp`。构建产物在 `build/`（Web 静态包在 `build/web`）；`dist/` 下的 APK 是本地发布产物，不入库，克隆后按上面命令重新生成。

输出在 `build/app/outputs/flutter-apk/`：`app-debug.apk` 与 `app-release.apk`。Release 当前沿用 Flutter 模板的 debug keystore 签名，适合个人侧载测试；如以后要上架应用商店，请换成自己保管的正式发布密钥并重新评估签名与上架政策。

## 统计口径

这些规则在 `lib/domain/statistics.dart` 中实现并有单元测试：

- 每个工作日按**班次开始日期**归入月份；夜班跨到次月仍计入开始月份。
- 班次跨度：同日内 `结束 − 开始`；结束时间不晚于开始时间时视为跨日，加 24 小时。
- **实际工时** = 班次跨度 − 休息扣除，最低为 0。默认白班/夜班均为 12 小时跨度、不扣休息；早班 8 小时。
- **加班** = `max(0, 当日实际工时 − 每日标准工时)`，默认标准 8 小时/日，可在设置改为 6、7、7.5、8、9、10、12 小时。
- **夜间工时** = 班次与夜间时段的环形重叠分钟数。默认 22:00–次日 06:00，可自定义；20:00–08:00 的夜班默认累计 8 小时夜间工时。
- **夜班次数** = 与夜间时段重叠达到 **2 小时**的工作班数量；不足 2 小时只计夜间工时，不计次数。
- 休息类型不计工时、不计夜班、不提醒。统计会立即反映当日单日调整。

## 数据模型与边界

- 一个周期模板是一个有序班次类型 id 列表；从「开始日期」起按真实日历日差取模，不按自然月重置。
- 每个日期在当前 MVP 中只保留一个生效班次（不支持同一天多条/多段班次或自定义日程）；休息类型也是班次占位。
- 同一时刻只有一套启用的基础轮班。应用新模板会从所选开始日期起重排基础班次；**已有单日调整会保留**，因此它们可能和新模板不同。
- 修改正在使用的模板节奏会立即重排由它生成的日期（不会删除单日调整）。这是当前 MVP 的设计边界，不是历史版本系统。
- 修改某个班次类型会影响所有引用它的模板/日期；被模板、单日调整使用或内置的类型禁止直接删除，可改名、改色、改时间。
- 本版尚未实现云同步、多套班表并存、薪酬计算、导入导出、自动备份与历史版本回滚。
- 法定节假日是随 `lunar` 版本内置的官方安排快照（2001–2027）；节日与农历以历法库为准，黄历宜忌属于传统民俗文本，不是科学预测。每次公开发布前可在 `pubspec.lock` 核对锁定版本并更新快照。

## 到岗通知说明

- 只保留一种提醒：**普通通知**。班次编辑页叫「到岗通知」，可选 `不提醒 / 提前 5、10、15、30、60、120 分钟`；休息类型固定不提醒。设置页只有「通知权限」和通知计划摘要，不再有「准时送达／精确闹钟」行。
- Dart 端只生成未来约 400 天的本地计划（`ReminderPlanner`）。**Android** 原生层把计划保存在私有 `SharedPreferences`，用最早一条设置 `AlarmManager.setAndAllowWhileIdle` 的**非精确**后台投递时机，触发后只发普通通知并排下一条。不申请 `SCHEDULE_EXACT_ALARM`、不调用 `setExact*`、没有精确闹钟权限设置入口；重启、改时间、改时区、更新后重排。省电策略可能使通知略有延后，不保证精确到秒。
- **浏览器版**使用同一份计划与提前量：通知权限默认未开启，点击设置里的「通知权限 → 去开启」由浏览器询问；授权后保留最近一条 `Timer`，到点调用 Web Notification API 发出到岗通知。只在页面打开期间有效（后台标签的计时器也可能被浏览器节流），关闭页面不会送达；不申请移动端系统精确闹钟。权限状态以浏览器 `Notification.permission` 为准。
- Android 13+ 只需同意「通知」运行权限；Android 12 及以下无需精确闹钟特殊访问。通知不依赖服务器、账号或 Google Play；如果用户强行停止应用、系统禁止自启动或浏览器拒绝通知，送达会受系统约束。

## 工程结构

```text
lib/
  models/models.dart              班次、模板、设置与版本化数据结构
  domain/schedule_engine.dart     纯函数：基础排班、覆盖、下一班/跨夜状态
  domain/statistics.dart          纯函数：工时、夜班重叠、加班、月度聚合
  domain/reminder_planner.dart    纯函数：未来提醒计划
  domain/chinese_almanac.dart     离线农历、节气、法定节假日/调休与黄历字段（lunar 封装、按日缓存）
  domain/widget_snapshot.dart     给 Android 卡片的 409 天预计算排班快照
  data/local_store.dart           SharedPreferences JSON 持久化
  data/reminder_gateway.dart      Android MethodChannel；Web 通知权限与单条计时投递；桌面安全降级
  data/home_widget_gateway.dart   syncHomeWidget 通道；Web/桌面 no-op
  data/web_notification_bridge*.dart  浏览器 Notification API 桥接与 VM stub
  state/app_controller.dart       不可变数据更新、持久化、提醒与桌面卡片快照同步
  app.dart                        MaterialApp；Web 宽屏居中画布与窄屏响应式切换
  theme/app_theme.dart            原创设计令牌与 Material 3 主题
  screens/shift_type_editor_screen.dart  主题化新建／编辑班次页（实时预览）
  screens/template_editor_screen.dart     主题化新建／编辑轮班模板页
  screens/                        其余日历/轮班/统计/设置页面与底部选择面板
  widgets/editor_kit.dart         深松绿预览英雄卡、奶白分组面板、编辑器输入样式
  widgets/calendar_day_tile.dart  中性纸色日期格、农历/休班角标、袖珍班次色块
  widgets/almanac_card.dart        底部当日黄历卡片（独立可复用组件）
  widgets/                        品牌标、卡片、选择器、通用控件
assets/fonts/                     开源 Noto Sans SC Regular/Medium/Bold 与 OFL 许可证
web/                              index.html / manifest / 原创 PWA 图标（浏览器入口）
android/app/src/main/kotlin/com/banlv/kcalendar/
  MainActivity.kt                 MethodChannel、仅通知权限、通知系统设置跳转
  ReminderScheduler.kt            非精确后台投递普通通知、通知渠道、接收器、重启重排
  BanlvWidgetProvider.kt          原生 AppWidget：今日状态／HH:mm 倒计时／本周下周两行、快照存储、非精确分钟刷新
android/app/src/main/res/layout/banlv_widget.xml   RemoteViews 卡片布局
android/app/src/main/res/drawable*/             深松绿卡片底、11 个班次色块、启动器预览图
android/app/src/main/res/xml/banlv_widget_info.xml  卡片尺寸、30 分钟兜底周期、预览元数据
android/app/src/main/res/          原创自适应图标、启动页、通知小图标、主题色
test/                              65 个领域/控制器/Widget 测试
tool/                              run_web.ps1、无线安装、品牌素材生成（含 Web 图标）
docs/screenshots/                  浏览器实测、历史桌面与真机截图
```

## 测试

`flutter test` 当前 **65 项全部通过**，`flutter analyze` 无告警。覆盖：

- 六天/四天周期、跨月、闰年、单日覆盖/显式清空/恢复、开始日前不铺班；
- 今日/下一班、倒计时、跨夜当班、班次结束整点、休息日及未来首班；
- 工时/休息扣除/夜班圆形重叠/夜班次数阈值/加班/自定义口径/月度聚合/单日调整后的统计；
- 提醒提前量、前一日触发、休息日跳过、单日改班后的提醒、未来约 400 天、计划字段；
- 本地存储完整往返、损坏回退、撤销、删除保护、权限状态刷新、重置；
- Widget 流程：首次引导 → 选模板 → 铺班 → 倒计时；点日期直接改班与撤销；快速排班笔刷连点铺班/跳过同班次/恢复模板/撤销/退出；翻月/跳回今天；统计与设置；新建班次/模板；360×800 紧凑屏（含快速排班栏）无布局溢出。
- 翻月动画：下一月从右滑入的中间帧位置与方向、动画终态、鼠标拖动中页面实时跟手、松手吸附下月、反向拖动回上月并更新选中日。
- 简化提醒与浏览器网关：状态不含精确闹钟字段；只授权通知后刷新启用态；同一份计划未授权时保留计划、授权后进入可送达状态。
- 新版编辑器：新建班次页显示主题预览、分组与实时名称更新；新建模板页显示节奏预览、命名实时更新并可正常保存。
- 农历与节假日：2026 春节正月初一、干支生肖、宜忌冲煞纳音；普通日冬月十三与缓存；2026 元旦调休 1 月 4 日记「班」、冬至节气替换农历日显示；2027 春节数据和 2028 不猜测节假日。
- 性能与回归：黄历解析使用有上限的近期缓存，连续翻过数百天后不会无限积累；近期日期直接命中，淘汰项可重算得到相同结果。
- 日期格样式与黄历：有班／休息／未排班单元格背景同为固定纸色；班次色块保留班次色且明显小于格高；农历十三、元旦「休」、调休「班」可见；底部黄历随选中日渲染并随翻月更新；360×800 窄屏无溢出。
- Android 卡片数据：409 天快照覆盖昨天跨夜、本周、下周与一年多滚动；模板轮转、休息类型、单日改班、显式清空、未排班正确；周日晚间快照仍包含完整本周和下周；控制器启动、应用模板、改班、恢复时都会同步。
- Android 原生卡片运行验证：在 API 30 模拟器构建、安装、长按桌面添加 3×2 AppWidget；实际核对当班、上班前、跨夜、休息、已下班与分钟跳动，并检查启动器无加载错误。

早期生成桌面截图的临时 Windows QA 壳已从工作区删除；现在仓库同时包含 `web/` 浏览器入口与 Android 工程。

## 后续路线

1. **继续完善桌面／侧屏卡片**：增加更多可挑选尺寸预设与设置页内的一键添加引导；在实体 OnePlus 手机侧屏上确认具体入口与外观。
2. **先完善浏览器版功能**：结合浏览器反馈继续打磨交互，再统一评估移动端布局、浏览器关闭页面后的通知投递和离线 PWA 细节。
3. **导入 / 导出**：JSON 全量备份、CSV 工时、iCal 订阅/导出。
4. **备份与恢复**：本地 SAF 文件选择、可校验的加密备份（仍不依赖云账号）。
5. **薪酬估算**：按班次/节假日倍率、夜班津贴、小时工资估算，保持估算口径透明可关闭。
6. 更多轮班规则：多套班表并行、临时换班双方确认、模板版本与历史冻结。

---

## 开源许可与贡献

- 本项目源码以 **[MIT License](LICENSE)** 开源，欢迎 star、issue 与 pull request。
- 第三方历法库 `lunar`（MIT）、内置 Noto Sans SC 字体（SIL OFL 1.1）等见 **[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)**；字体许可原文随仓库保存。
- 开发约定、环境与提交前检查见 **[CONTRIBUTING.md](CONTRIBUTING.md)**；版本变化见 **[CHANGELOG.md](CHANGELOG.md)**。
- Pull request 合并前请在本地运行格式检查、`flutter analyze` 与 `flutter test`，并在描述中写明验证环境。
- 班刻的名称、原创图标、界面设计与排班实现为本项目原创；Supershift 等第三方产品仅作为用户描述的功能参照，未使用其代码、素材、名称商标或私有接口。

---

**原创声明**：班刻是独立实现，仅参考用户描述的交互目标（月历色块、快速改班、自动轮班、倒计时、提醒与统计）。未使用、反编译、复制或再分发 Supershift 的代码、图标、名称、商标、订阅校验或私有接口；旧 Flutter 仓库仅作工具链参考，未作修改。
