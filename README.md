# magic-sudoku

<img src="assets/icon/app_icon.png" width="112" align="right" alt="Magic Sudoku 图标" />

使用 Flutter 开发的跨平台数独应用，支持 **Windows / Linux / macOS / iOS / Android**。
纯本地运行、离线可玩，无需账号，不收集任何数据。

## 功能

- **入门**：4×4、6×6、9×9 三种宫格，每种宫格均可选择简单 / 普通 / 困难 / 专家四个难度。
- **解锁机制**：完成 4×4 共 **5 局** 后解锁 6×6，完成 6×6 共 **5 局** 后解锁 9×9。
- **对局体验**
  - 随机生成且保证唯一解，支持候选数（笔记）、擦除、撤销（最多 200 步）、提示与重新开始。
  - 冲突数字实时高亮；同数字高亮、同行列宫格高亮可在设置中开关。
  - 自动累计用时；退出对局自动存档，下次进入可从原进度继续。
  - 顶部显示已用时间、最佳成绩与剩余空格数。
- **高阶**：预留给后续玩法（当前为占位页）。
- **排行**：各宫格各难度的最佳用时、解锁进度与最近通关记录。
- **设置**
  - 外观：跟随系统 / 浅色 / 深色。
  - 语言：简体中文、繁體中文、English、日本語、Español。
  - 默认难度、同数字高亮、同行列宫格高亮、清空最佳纪录、重置进度。
- **首次启动**：展示一次欢迎引导，说明玩法与解锁规则。
- **键盘操作**（桌面端）：方向键移动选中格，数字键填数，`Backspace` / `Delete` / `0` 擦除，
  `N` 切换候选模式，`H` 提示，`U` 或 `Ctrl+Z` / `Cmd+Z` 撤销。

## 截图

> 后续可补充 `docs/screenshots/` 下的界面截图。

## 支持平台

| 平台 | 说明 |
| --- | --- |
| Windows | 桌面端，支持键盘操作 |
| Linux | 桌面端，支持键盘操作 |
| macOS | 桌面端，支持键盘操作 |
| Android | 手机 / 平板触控操作 |
| iOS | iPhone / iPad 触控操作 |

## 数据存储

应用不依赖第三方存储插件，使用 `dart:io` 将设置、解锁进度、最佳成绩、最近记录与未完成对局
保存为一个 JSON 文件：

- Windows：`%APPDATA%\magic-sudoku\settings.json`
- macOS：`~/Library/Application Support/magic-sudoku/settings.json`
- Linux：`$XDG_CONFIG_HOME/magic-sudoku/settings.json`（未设置时使用 `~/.config/...`）
- Android / iOS：应用文档目录下的 `magic-sudoku/settings.json`

存档写入失败不会影响游戏进行；读取或解析失败时会回退到默认数据。

## 开发

环境要求：Flutter 3.47+ / Dart 3.13+。项目仅依赖 Flutter SDK 与 `cupertino_icons`。

```bash
flutter pub get        # 拉取依赖
flutter run            # 运行（可加 -d windows / -d linux / -d macos / -d android / -d ios）
flutter analyze        # 静态分析
flutter test           # 全部测试
dart format lib test   # 格式化
```

也可使用 [just](https://github.com/casey/just)：

```bash
just dev               # 当前桌面平台调试运行（Windows / macOS / Linux）
just run -d windows    # 运行
just test              # 全部测试；just test 关键字 可按名称过滤
just analyze           # 静态分析
just check             # 提交前检查：格式 + 分析 + 测试 + 图标
just build-windows     # 构建 Windows 版
just build-apk         # 构建 Android APK
just build-linux       # 构建 Linux 版
just build-macos       # 构建 macOS 版
just build-ios         # 构建 iOS 包（未签名）
just icons             # 重新生成各平台图标（需 Pillow）
```

> 在 WSL 中 `flutter` / `dart` 是 Windows 程序，可通过 `cmd.exe //c "cd /d E:\path\to\magic-sudoku && D:\flutter\bin\flutter test"` 执行。

## 项目结构

```text
lib/
  main.dart                  启动入口：初始化存储与设置控制器
  app.dart                   根组件：解析主题与语言并生成 MaterialApp
  core/                      应用信息与字符串模板工具
  l10n/                      五种语言的文案与语言枚举
  sudoku/                    纯 Dart 数独逻辑（生成、唯一解校验、规则、状态、格式化）
  state/                     AppData 数据模型、SettingsController、GameController
  services/                  设置持久化（SettingsStore / FileSettingsStore）
  theme/                     深浅两套配色与 ThemeData
  ui/                        主页、入门、对局、高阶、排行、设置页面及通用组件
test/
  sudoku_logic_test.dart     数独规则 / 题目生成 / 序列化测试
  app_data_test.dart         解锁链 / 最佳成绩 / 存档模型测试
  controllers_test.dart      存储、设置控制器与对局控制器测试
  widget_test.dart           导航、对局交互、通关、排行与设置界面测试
tool/
  generate_icons.py          生成 Android / iOS / macOS / Windows / Linux 应用图标
```

## 许可

本项目基于 [MIT License](LICENSE) 开源。
