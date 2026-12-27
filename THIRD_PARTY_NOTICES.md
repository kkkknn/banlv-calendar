# 第三方组件与许可

班刻的应用品牌、界面、排班引擎和原生 Android 卡片均为本项目原创实现。发布包同时使用了以下开源组件，它们的许可不改变本项目自身代码的 MIT 许可。

| 组件 | 用途 | 许可 | 来源 |
| --- | --- | --- | --- |
| [`lunar` 1.8.0](https://pub.dev/packages/lunar)（6tail） | 离线农历、节气、干支、宜忌、冲煞与法定节假日快照 | MIT | <https://github.com/6tail/lunar-flutter> |
| [Noto Sans SC](https://fonts.google.com/noto/specimen/Noto+Sans+SC) Regular / Medium / Bold | Web 内置中文字体 | SIL Open Font License 1.1 | 项目内许可全文 [`assets/fonts/OFL-NotoSansSC.txt`](assets/fonts/OFL-NotoSansSC.txt) |
| [Flutter](https://flutter.dev/) / [Dart](https://dart.dev/) | 应用框架与运行时 | BSD-3-Clause | 构建产物内的 `NOTICES` |
| `shared_preferences`、`intl`、`web` 等 Dart/Flutter 依赖 | 本地持久化、格式化与浏览器通知桥接 | 各自的开源许可（见 `pubspec.lock` 与构建产物 `NOTICES`） | pub.dev |

法定节假日与调休安排来自 `lunar` 发布版本内的数据快照，并非班刻自行定义的预测规则。传统黄历宜忌仅供民俗文化参考。
