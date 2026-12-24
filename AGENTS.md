# AGENTS.md

本文件记录本仓库的协作与发布约定。

## 每次开发完成的流程

每次完成代码修改后必须执行：

1. 运行 `just check`，确保格式化、静态分析、测试与图标检查全部通过。
2. 检查 `git status`，确认未把构建产物、临时文件或调试文件纳入版本控制。
3. 使用中文简要说明提交内容并提交：
   ```bash
   git add <修改的文件>
   git commit -m "<中文简要说明>"
   ```
4. 推送到远程仓库，保持本地与远端同步：
   ```bash
   git push origin main
   ```

## 收到「修改版本号」指令时的发布流程

除完成上面的开发流程外，还必须发布新版本：

1. 同步更新两处版本号：
   - `pubspec.yaml` 的 `version: X.Y.Z+N`（`N` 为递增的构建号）；
   - `lib/core/app_info.dart` 的 `const String kAppVersion = 'X.Y.Z';`。
2. 运行 `just check` 并确保全部通过。
3. 提交版本变更：
   ```bash
   git commit -m "发布 vX.Y.Z"
   ```
4. 创建 Git 标签（tag）并推送代码与标签：
   ```bash
   git tag -a vX.Y.Z -m "vX.Y.Z"
   git push origin main --follow-tags
   ```
5. 标签 `v*` 推送会自动触发 `.github/workflows/release.yml`，由 GitHub Actions 构建以下五个平台的可执行文件 / 安装包，并发布为 GitHub Release：
   - Windows：`magic-sudoku-windows-x64.zip`
   - Linux：`magic-sudoku-linux-x64.tar.gz`
   - macOS：`magic-sudoku-macos.zip`
   - iOS：`magic-sudoku-ios-unsigned.ipa`
   - Android：`magic-sudoku-android.apk`
6. 检查 GitHub Actions 运行状态；若自动生成的 Release 说明不完整，汇总本版本开发内容后补充发布说明：
   ```bash
   gh release edit vX.Y.Z --notes-file <说明文件>
   ```
   发布说明只包含对外可公开的版本变更内容。
7. 如需手动触发构建，可在 GitHub Actions 手动运行 `Build Release` workflow，并填写对应的 `tag`（例如 `v1.0.0`）。

## 版本号与标签约定

- 版本号格式为 `X.Y.Z`（语义化版本），Git 标签统一使用 `vX.Y.Z`。
- `pubspec.yaml` 的 `version`、`kAppVersion` 与 Git 标签三处版本号必须一致。
- GitHub Release 与五平台构建产物由标签触发的工作流统一生成。
