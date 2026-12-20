# 班刻 · BanKe

> 把日子，排成自己喜欢的节奏。

**班刻**是一款原创、离线优先的 Android 轮班日历。它把「选模板 → 自动铺班 → 单日微调 → 看统计」做成一条直观的路径：不需要账号、订阅、广告或 Google Play，所有排班与统计都只在本机完成。

![班刻在 OnePlus PYB110 上的实际界面](docs/screenshots/device_calendar.png)

> 上图是 **OnePlus PYB110 / Android 17（SDK 37）真机**运行调试构建的实际截图：调试时在手机上实际应用了「上二休二」（自 2026-12-20 起），倒计时、单日改班和本机提醒计划均在真机上读取验证。下文另外提供同一套 Flutter 界面的桌面渲染预览；桌面预览使用静态演示日期，提醒权限区域用模拟的 Android 状态。

## 已实现的 MVP

| 体验 | 班刻的做法 |
| --- | --- |
| 月历一眼看清 | 周一起始的月历色块，班次简称和工作时长直接显示在色块里；今天、选中日、单日调整有独立标识；支持左右滑动或箭头翻月、一键回到今天。 |
| 轮班自动铺班 | 内置 **白白夜夜休休 / 上二休二 / 上五休二**；也可新建任意周期模板。选开始日期后先看前 14 天预览，确认即自动循环铺到之后所有日期。 |
| 单日改班 | 点某天直接打开当日改班面板选另一种班、休息或清空；也可点月历标题旁的笔刷进入**快速排班**，选白班/夜班/休息等笔刷后连点日期直接铺班。只影响当天，不动周期模板；可恢复模板原班并一键撤销。 |
| 今日 / 下一班 | 顶部深松绿卡片实时显示状态和秒级倒计时：今天有班、正在当班（含跨夜班）、已下班、今天休息、距首班。跨夜班在次日凌晨仍正确显示「正在当班」。 |
| 自定义班次与提醒 | 名称、日历简称、11 种色块、起止时间、休息扣除（0–120 分钟）、到岗提醒提前量（5–120 分钟或不提醒）；支持跨日班和休息类型。 |
| 工时 / 夜班 / 加班统计 | 月度实际工时、夜班次数、夜间工时、加班时长，日均与工作日数，每日工时柱状图，按班次分布。标准工时/日和夜间时段可改。 |

### 其他细节

- **首次打开**就是一张白纸和原创引导，不预置任何虚假的个人排班；点击「去排一套轮班」即可开始。
- **快速排班模式**：参考截图里最直观的「点一下就上班次」体验，班刻把笔刷放在月历标题旁；进入后底部浮出可横向滑动的班次调色盘，点日期即铺所选班次。继续选其他笔刷可连续涂改；提示条会抬高到调色盘上方，不挡操作；完成后一键退出。
- **无网权限**：Release APK 的清单只请求通知、精确闹钟（特殊访问）和开机重排提醒，不请求 `INTERNET`、定位、通讯录等；没有埋点、广告 SDK、账号或支付 SDK。
- **本机持久化**：班次、模板、单日调整、统计口径保存为一个版本化 JSON（`SharedPreferences` 应用私有空间）。异常损坏的数据会安全回退默认配置。
- **提醒可重排**：Android 原生 Kotlin 用 `AlarmManager` 提前提醒；只常驻一个最近闹钟，响铃后自动排下一个；重启、改时间、改时区、重装更新后从持久计划恢复。
- **两种构建**：`debug` 便于 `flutter run` / logcat 调试；`release` 体积更小、无 INTERNET 权限，适合日常离线使用。两者本机均用 Android Debug 证书签名，可覆盖升级；应用数据保留。

## 桌面渲染预览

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

## 真机验证记录

**设备**：OnePlus PYB110，Android 17 / SDK 37，arm64-v8a；包名 `com.banlv.kcalendar`，安装版本 `1.0.0`（调试构建），`primaryCpuAbi=arm64-v8a`。

| 真机快速排班 | 真机提醒状态 |
| --- | --- |
| ![真机快速排班](docs/screenshots/device_quick.png) | ![真机提醒状态](docs/screenshots/device_settings.png) |

- **安装与启动**：通过无线 ADB 安装返回 `Success`（约 42 秒）；启动后进程存活、`topResumedActivity` 为 `com.banlv.kcalendar/.MainActivity`，logcat 无 `FATAL EXCEPTION`／`AndroidRuntime` 崩溃。
- **模板铺班**：在手机上打开《上二休二》铺班面板并确认；界面从空白引导切换为彩色月历，12/20 白、12/21 夜、12/22—23 休、12/24 白，以此循环。顶部倒计时按秒变化，20:37 时正确显示「今日已下班 · 距下一班 · 明天夜班」。
- **快速排班**：真机点月历笔刷进入快速排班，选「休息」笔刷后点 12/13，色块与选中卡片立即变为休息；之后退出笔刷，点该日打开面板并选择「恢复为不排班」，设备端持久化的 `overrides` 回到 `{}`，没有留下测试数据。
- **原生提醒落盘**：调试用 `run-as` 读取应用私有 `shared_prefs/banlv_native_reminders.xml`，实际生成 **200 条**未来提醒（从 2026-12-21 19:30 的夜班提醒开始）；`dumpsys alarm` 中存在 `com.banlv.kcalendar` 的 `RTC_WAKEUP` 闹钟条目，目标时间换算为 2026-12-21 19:30 +08:00；设置页真机显示「已安排 200 次未来提醒 / 下一次 12月21日 19:30」。
- **权限待用户在手机上确认**：真机检查时 `POST_NOTIFICATIONS` 尚未授权，精确闹钟特殊访问也未开启，所以设置页正确显示「去开启／去允许」，系统闹钟当前是允许休眠的非精确回退。未修改系统权限，也没有把设备时间跳到 19:30 去等待通知弹出；因此「到点可见通知」的最后一环需用户在手机上授权后实测，不应把本记录理解为已观察到通知弹出。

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

- `dist/banlv-1.0.0-arm64-release.apk`：推荐日常安装；arm64-v8a，约 18–20 MB。
- `dist/banlv-1.0.0-arm64-debug.apk`：调试构建，含 Flutter 热重载/VM Service 所需 INTERNET 权限，体积较大。

## 从源码构建与测试

本机验证环境：Flutter 3.29.2 / Dart 3.7.2、JDK 17、Android SDK（compile/target 35）、Gradle 8.9、Gradle Plugin 8.5.2、Kotlin 1.9.0。Android 最低版本 8.0（API 26），原生提醒层使用 `java.time` 和 `NotificationChannel`。

```powershell
$env:JAVA_HOME = 'E:\Code\Java\jdk-17.0.21.1+2'
$env:ANDROID_HOME = 'E:\Code\AndroidLibrary'
$env:Path = 'E:\Code\Flutter\flutter\bin;' + $env:JAVA_HOME + '\bin;' + $env:Path

flutter pub get
flutter analyze
flutter test

flutter build apk --debug --target-platform android-arm64
flutter build apk --release --target-platform android-arm64
```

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
- 本版尚未实现云同步、多套班表并存、薪酬计算、桌面小组件、导入导出、自动备份与历史版本回滚。

## 到岗提醒说明

- 班次编辑页的「到岗提醒」为 `不提醒 / 提前 5、10、15、30、60、120 分钟`。休息类型固定不提醒。
- Dart 端只生成未来约 400 天的本地计划（`ReminderPlanner`）。Android 原生层把计划保存在私有 `SharedPreferences`，用最早的一条设置精确闹钟；每次触发后再安排下一条。打开 App、授权后返回、重启、时间/时区变更时会重新对齐。
- Android 13+ 首次需要同意「通知」权限；Android 12+ 的精确闹钟属于特殊访问，需在设置中允许「闹钟和提醒」。如不允许，原生层会回退为允许休眠的**非精确**唤醒，提醒可能延后，设置页会明确显示状态。
- 提醒不依赖服务器、账号或 Google Play。它依赖系统闹钟/通知；如果用户强行停止应用或系统禁止自启动，提醒会被系统约束。本机权限状态只以 Android 的 `NotificationManager` / `AlarmManager` 返回为准。

## 工程结构

```text
lib/
  models/models.dart              班次、模板、设置与版本化数据结构
  domain/schedule_engine.dart     纯函数：基础排班、覆盖、下一班/跨夜状态
  domain/statistics.dart          纯函数：工时、夜班重叠、加班、月度聚合
  domain/reminder_planner.dart    纯函数：未来提醒计划
  data/local_store.dart           SharedPreferences JSON 持久化
  data/reminder_gateway.dart      Dart → Android 原生 MethodChannel 边界
  state/app_controller.dart       不可变数据更新、持久化、提醒同步
  theme/app_theme.dart            原创设计令牌与 Material 3 主题
  screens/                        日历/轮班/统计/设置/编辑器/底部选择面板
  widgets/                        品牌标、卡片、选择器、通用控件
android/app/src/main/kotlin/com/banlv/kcalendar/
  MainActivity.kt                 MethodChannel、通知权限、系统设置跳转
  ReminderScheduler.kt            AlarmManager 排程、通知渠道、提醒接收器、重启重排
android/app/src/main/res/          原创自适应图标、启动页、通知小图标、主题色
test/                              51 个领域/控制器/Widget 测试
tool/                              无线安装、品牌素材生成
docs/screenshots/                  真实 Flutter 渲染的界面预览
```

## 测试

`flutter test` 当前 **51 项全部通过**，`flutter analyze` 无告警。覆盖：

- 六天/四天周期、跨月、闰年、单日覆盖/显式清空/恢复、开始日前不铺班；
- 今日/下一班、倒计时、跨夜当班、班次结束整点、休息日及未来首班；
- 工时/休息扣除/夜班圆形重叠/夜班次数阈值/加班/自定义口径/月度聚合/单日调整后的统计；
- 提醒提前量、前一日触发、休息日跳过、单日改班后的提醒、未来约 400 天、计划字段；
- 本地存储完整往返、损坏回退、撤销、删除保护、权限状态刷新、重置；
- Widget 流程：首次引导 → 选模板 → 铺班 → 倒计时；点日期直接改班与撤销；快速排班笔刷连点铺班/跳过同班次/恢复模板/撤销/退出；翻月/跳回今天；统计与设置；新建班次/模板；360×800 紧凑屏（含快速排班栏）无布局溢出。

为了生成截图，临时桌面 QA 壳已从工作区删除；正式项目只交付 Android 平台。

## 后续路线

1. **桌面小组件**：最近班次与月历小组件（原生 AppWidget + Dart 数据同步）。
2. **导入 / 导出**：JSON 全量备份、CSV 工时、iCal 订阅/导出。
3. **备份与恢复**：本地 SAF 文件选择、可校验的加密备份（仍不依赖云账号）。
4. **薪酬估算**：按班次/节假日倍率、夜班津贴、小时工资估算，保持估算口径透明可关闭。
5. 更多轮班规则：多套班表并行、临时换班双方确认、模板版本与历史冻结。

---

**原创声明**：班刻是独立实现，仅参考用户描述的交互目标（月历色块、快速改班、自动轮班、倒计时、提醒与统计）。未使用、反编译、复制或再分发 Supershift 的代码、图标、名称、商标、订阅校验或私有接口；旧 Flutter 仓库仅作工具链参考，未作修改。
