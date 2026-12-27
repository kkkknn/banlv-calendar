# 班刻 · BanKe

[![License: MIT](https://img.shields.io/badge/License-MIT-2E7D65.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.29-02569B.svg)](https://flutter.dev)
[![Release](https://img.shields.io/github/v/release/kkkknn/banlv-calendar)](https://github.com/kkkknn/banlv-calendar/releases)

> 把日子，排成自己喜欢的节奏。

**班刻**是一款原创、离线优先的开源轮班日历。选一套轮班模板，它会自动铺好班表；临时改班、快速排班、工时统计、农历节假日和到岗通知都在一个应用里。支持 Flutter Web 与 Android，应用本身不需要账号、订阅或广告。

![班刻 Web 版月历](docs/screenshots/web_preview.png)

## 主要功能

- **轮班日历**：模板默认留空，按自己的上下班节奏创建班次循环；支持单日改班、快速排班、恢复模板与当天备忘。
- **清爽的月历**：左右滑动切换月份，上下滑动专用于浏览页面；班制只显示为日期格里的袖珍色块，不铺满格子、不改背景，有备忘的日期带黄点；同时显示农历、节气、法定节假日「休」和调休「班」。
- **当日黄历**：顶部展示今日农历、干支、宜忌与冲煞，选中任意日期还能查看完整黄历，离线可用。
- **班次与模板编辑**：深松绿实时预览、主题化配色与表单。
- **到岗通知**：普通通知提醒，不需要精确闹钟权限；Web 版在页面打开期间生效。
- **工时统计**：月度工时、夜班、加班与每日分布。
- **Android 原生卡片**：默认 4×3，可放大到 4×4；显示今日班次与倒计时、完整的本周和下周排班，以及当天备忘。

| 新建班次 | 下周日历与节假日 |
| --- | --- |
| ![新建班次](docs/screenshots/web_shift_editor.png) | ![节假日与农历](docs/screenshots/web_lunar_holidays.png) |

| 当日黄历 | Android 桌面卡片 |
| --- | --- |
| ![当日黄历](docs/screenshots/web_almanac.png) | ![Android 卡片](docs/screenshots/android_widget_closeup.png) |

## 下载

- **[GitHub Releases](https://github.com/kkkknn/banlv-calendar/releases)**：APK 与 Web 静态包。
- **Android**：`banlv-1.0.0-arm64-release.apk`，约 38.8 MB，arm64-v8a，最低 Android 8.0。使用本地 Android Debug 证书签名，安装时按系统提示允许「安装未知应用」。
- **Web**：`banlv-1.0.0-web-release.zip`，解压后用任意静态文件服务器托管。

## 本地运行

需要 Flutter 3.29.x；构建 Android 还需要 JDK 17 与 Android SDK（`JAVA_HOME`、`ANDROID_HOME`）。

```powershell
flutter pub get
flutter analyze
flutter test

# 浏览器调试（http://127.0.0.1:8088）
flutter run -d web-server --web-hostname=127.0.0.1 --web-port=8088

# 产物
flutter build web --release
flutter build apk --release --target-platform android-arm64
```

Windows 也可以直接运行 `.\tool\run_web.ps1`。无线安装脚本用法见 `tool/install_wireless.ps1 -PhoneIp <手机IP>`。

## 目录

```text
lib/                  Flutter 应用：模型、排班/统计/农历、界面与组件
android/              Android 工程与原生 Kotlin：通知、桌面卡片
web/                  Web 入口与 PWA 图标
test/                 领域、控制器、组件与卡片快照测试
docs/screenshots/     Web、Android 卡片与历史真机截图
tool/                 调试启动、无线安装与品牌素材脚本
```

## 许可

代码以 [MIT License](LICENSE) 开源。第三方组件及许可见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)：农历与节假日来自 MIT 许可的 [`lunar`](https://pub.dev/packages/lunar)，内置 Noto Sans SC 字体采用 SIL OFL 1.1。欢迎 issue 与 pull request，开发约定见 [CONTRIBUTING.md](CONTRIBUTING.md)。
