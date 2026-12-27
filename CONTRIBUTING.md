# 参与班刻

欢迎提交 issue、设计建议和 pull request。请先确认改动：

- 保持离线优先：不引入账号、广告、埋点或强制联网依赖。
- 排班规则、农历/节假日快照要补对应测试；Java/Kotlin/AppWidget 改动请在 Android 设备或模拟器实际验证，并写明系统版本。
- 提交前运行 `flutter analyze`、`flutter test` 与 `dart format lib test`，附上行为变化或截图。
- 不要提交 `build/`、`dist/`、签名密钥、`local.properties` 或个人设备地址。

## 开发环境

- Flutter 3.29.x / Dart 3.7.x。
- Android 构建：JDK 17、Android SDK（compile/target 35）、Gradle 8.9、Gradle Plugin 8.5.2、Kotlin 1.9.0。
- Android 最低 API 26；Web 为响应式 CanvasKit 版本。

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d web-server --web-hostname=127.0.0.1 --web-port=8088
```

提交前请说明是否重新验证了 Web、Android APK 或原生 AppWidget；原生卡片的实际启动器行为因系统与品牌而异。
