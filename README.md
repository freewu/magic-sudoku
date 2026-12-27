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
- **高阶**：固定 9×9 棋盘的十四种变体玩法，同样支持四档难度、候选数、提示、撤销与自动存档：
  - **杀手数独**：虚线笼内数字之和等于笼左上角目标值。
  - **乘积数独**：虚线笼内数字之积等于笼左上角目标值。
  - **三明治数独**：边缘提示等于该行 / 列中 1 与 9 之间所有数字之和。
  - **箭头数独**：圆圈数字等于箭头经过格子内数字之和。
  - **对角线数独（X 数独）**：两条主对角线上的数字也必须为 1–9 且不重复。
  - **拼图数独（Jigsaw）**：用 9 个不规则连通区域代替 3×3 宫，每区仍须包含 1–9。
  - **温度计数独**：温度计线上的数字从球端到尖端严格递增。
  - **反马数独**：任意呈国际象棋「马步」位置的两格数字不能相同。
  - **反王数独**：任意相邻（含斜向）的两格数字不能相同。
  - **连续数独**：任意相邻两格的数字不能连续（差不能为 1）。
  - **Kropki 数独**：白点两侧数字相差 1，黑点两侧数字成两倍关系。
  - **V/X 数独**：V 两侧数字之和为 5，X 两侧数字之和为 10。
  - **德国耳语数独**：耳语线相邻两格的数字之差至少为 5。
  - **混合数独**：同时叠加杀手笼、温度计、箭头与无马规则，推理难度成倍增加。
  - 每种变体独立记录最佳用时、累计通关数与未完成对局，通关记录同步出现在排行页。
- **系统托盘**（桌面端）：托盘右键菜单提供 **外观**（跟随系统 / 浅色 / 深色）、
  **界面语言**（五种语言）、**版本号** 三个入口，每个菜单项都配有对应图标，切换后立即生效并持久化。
- **本地双人对战**（iPad / Android 平板）：入门与高阶变体均支持同屏分区对战，竖屏时上下分区、横屏时左右分区，玩家一（上方 / 左侧）整个对战区域（棋盘、玩家名称、计时计步与操作按钮）旋转 180° 倒置展示，玩家二正常展示，双方各解同一道题并独立计时、计步；任一方率先完成即结束对战，弹出结果弹窗并以获胜方颜色提示，可选择「重新开始」或「退出」；可自定义双方棋盘强调色。
- **排行**：各宫格各难度的最佳用时、解锁进度与最近通关记录。
- **设置**
  - 外观：跟随系统 / 浅色 / 深色。
  - 语言：简体中文、繁體中文、English、日本語、Español。
  - 默认难度、同数字高亮、同行列宫格高亮、清空最佳纪录、重置进度。
  - 对战颜色：在 iPad / Android 平板上自定义双方棋盘强调色。
- **首次启动**：展示一次欢迎引导，说明玩法与解锁规则。
- **键盘操作**（桌面端）：方向键移动选中格，数字键填数，`Backspace` / `Delete` / `0` 擦除，
  `N` 切换候选模式，`H` 提示，`U` 或 `Ctrl+Z` / `Cmd+Z` 撤销。

## 官网与截图

> 静态官网位于 `docs/index.html`，支持简体中文 / 繁體中文 / English / 日本語 / Español 与浅色 / 深色主题；界面截图按语言与主题存放在 `docs/assets/screens/`。本地预览运行 `just website`（自动打开浏览器，可指定端口：`just website 9000`）。

## 支持平台

| 平台 | 说明 |
| --- | --- |
| Windows | 桌面端，支持键盘操作 |
| Linux | 桌面端，支持键盘操作 |
| macOS | 桌面端，支持键盘操作 |
| Android | 手机 / 平板触控操作 |
| iOS | iPhone / iPad 触控操作 |

## 数据存储

应用不依赖第三方存储插件，使用 `dart:io` 将设置、解锁进度、经典与高阶变体的最佳成绩、最近记录与未完成对局
保存为一个 JSON 文件：

- Windows：`%APPDATA%\magic-sudoku\settings.json`
- macOS：`~/Library/Application Support/magic-sudoku/settings.json`
- Linux：`$XDG_CONFIG_HOME/magic-sudoku/settings.json`（未设置时使用 `~/.config/...`）
- Android / iOS：应用文档目录下的 `magic-sudoku/settings.json`

存档写入失败不会影响游戏进行；读取或解析失败时会回退到默认数据。

## 开发

环境要求：Flutter 3.47+ / Dart 3.13+。项目依赖 Flutter SDK、图标库 `cupertino_icons`、Material 组件库 `material_ui` 与桌面托盘库 `tray_manager`（其底层使用 `nativeapi`）。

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
just apk               # 打包并安装 Android APK（可加 -d <设备> 指定目标）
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
  sudoku/                    纯 Dart 数独逻辑（经典 + 高阶变体生成、唯一解校验、规则、状态、格式化）
  state/                     AppData 数据模型、SettingsController、GameController
  services/                  设置持久化（SettingsStore / FileSettingsStore）与桌面系统托盘（TrayService）
  theme/                     深浅两套配色与 ThemeData
  ui/                        主页、入门、对局、高阶、排行、设置页面及通用组件
test/
  sudoku_logic_test.dart     数独规则 / 题目生成 / 序列化测试
  variant_logic_test.dart    高阶变体规则 / 生成 / 存档与控制器测试
  app_data_test.dart         解锁链 / 最佳成绩 / 存档模型测试
  controllers_test.dart      存储、设置控制器与对局控制器测试
  widget_test.dart           导航、对局交互、通关、排行与设置界面测试
tool/
  generate_icons.py          生成 Android / iOS / macOS / Windows / Linux 应用图标
```

## 许可

本项目基于 [MIT License](LICENSE) 开源。
