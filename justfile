# magic-sudoku —— Flutter 数独应用（4×4 / 6×6 / 9×9）
#
#   常用：just test · just analyze · just run · just check
#   列表：直接执行 just（不带参数）

set shell := ["bash", "-uc"]
# Windows 上直接用 cmd.exe + .bat，避免 sh/bash 混用 MSYS 与 WSL
set windows-shell := ["cmd.exe", "/c"]

root := justfile_directory()

flutter := if os() == "windows" { "flutter.bat" } else { "flutter" }
dart := if os() == "windows" { "dart.bat" } else { "dart" }
python := if os() == "windows" { "python" } else { "python3" }

# ---------------------------------------------------------------- 默认
# 列出全部命令
default:
    @just --list

# ---------------------------------------------------------------- 开发
# 拉取依赖
[group('开发')]
deps:
    @{{flutter}} pub get

# 升级依赖
[group('开发')]
upgrade:
    @{{flutter}} pub upgrade

# 运行应用，可附加参数：just run -d windows
[group('开发')]
run *args:
    @{{flutter}} run {{args}}

# 在当前桌面平台调试运行（Windows / macOS / Linux）
[group('开发')]
dev *args:
    @{{flutter}} run -d {{ if os() == "windows" { "windows" } else if os() == "macos" { "macos" } else { "linux" } }} {{args}}

# 在 Windows 桌面调试
[group('开发')]
windows:
    @{{flutter}} run -d windows

# 在 Linux 桌面调试
[group('开发')]
linux:
    @{{flutter}} run -d linux

# 在 macOS 桌面调试
[group('开发')]
macos:
    @{{flutter}} run -d macos

# 在 Android 设备 / 模拟器调试
[group('开发')]
android *args:
    @{{flutter}} run -d android -t lib/main_mobile.dart {{args}}

# 在 iOS 设备 / 模拟器调试
[group('开发')]
ios *args:
    @{{flutter}} run -d ios -t lib/main_mobile.dart {{args}}

# 列出可用设备
[group('开发')]
devices:
    @{{flutter}} devices

# 查看环境诊断
[group('开发')]
doctor:
    @{{flutter}} doctor

# ---------------------------------------------------------------- 质量
# 静态分析
[group('质量')]
analyze:
    @{{flutter}} analyze

# 格式化源码
[group('质量')]
fmt:
    @{{dart}} format lib test

# 检查格式（不修改文件）
[group('质量')]
fmt-check:
    @{{dart}} format --output=none --set-exit-if-changed lib test

# 全部测试，可按名称过滤：just test 解锁
[group('质量')]
test filter="":
    @{{flutter}} test {{ if filter == "" { "" } else { "--name \"" + filter + "\"" } }}

# 数独规则与生成逻辑测试
[group('质量')]
test-logic:
    @{{flutter}} test test/sudoku_logic_test.dart

# 数据模型与控制器测试
[group('质量')]
test-state:
    @{{flutter}} test test/app_data_test.dart test/controllers_test.dart

# 界面与交互测试
[group('质量')]
test-widget:
    @{{flutter}} test test/widget_test.dart

# 生成覆盖率数据（coverage/lcov.info）
[group('质量')]
cover:
    @{{flutter}} test --coverage
    @echo "覆盖率报告：coverage/lcov.info"

# 提交前检查：格式 + 分析 + 测试 + 图标
[group('质量')]
check: fmt-check analyze test icons-check
    @echo "[ok] all checks passed"

# ---------------------------------------------------------------- 构建
# 构建 Android APK
[group('构建')]
build-apk:
    @{{flutter}} build apk --release -t lib/main_mobile.dart

# 打包并安装 APK 到已连接设备，可附加安装参数：just apk -d <设备>
[group('构建')]
apk *args:
    @{{flutter}} build apk --release -t lib/main_mobile.dart
    @{{flutter}} install --release --use-application-binary=build/app/outputs/flutter-apk/app-release.apk {{args}}

# 构建 Windows 桌面版
[group('构建')]
build-windows:
    @{{flutter}} build windows --release

# 构建 Linux 桌面版
[group('构建')]
build-linux:
    @{{flutter}} build linux --release

# 构建 macOS 桌面版
[group('构建')]
build-macos:
    @{{flutter}} build macos --release

# 构建 iOS 包（未签名）
[group('构建')]
build-ios:
    @{{flutter}} build ios --release --no-codesign -t lib/main_mobile.dart

# ---------------------------------------------------------------- 工具
# 本地预览 docs 官网并自动打开浏览器，可指定端口：just website 9000
[group('工具')]
website *args:
    @{{python}} tool/serve_docs.py {{args}}

# 重新生成各平台应用图标（Android / iOS / macOS / Windows / Linux）
[group('工具')]
icons:
    @{{python}} tool/generate_icons.py

# 检查图标产物是否齐全
[group('工具')]
icons-check:
    @{{python}} tool/generate_icons.py --check

# 清理构建产物
[group('工具')]
[confirm('确定清理 build/、.dart_tool/、coverage/ 吗？')]
clean:
    @{{flutter}} clean
    @{{python}} -c "import shutil; [shutil.rmtree(p, ignore_errors=True) for p in ('build', '.dart_tool', 'coverage')]"
    @echo "[ok] cleaned"

# 查看可升级依赖
[group('工具')]
outdated:
    @{{flutter}} pub outdated
