import 'dart:convert';
import 'dart:io';

/// 应用数据持久化接口：读写一个 JSON 文件。
///
/// 不引入 `path_provider` / `shared_preferences`，桌面端与移动端都
/// 直接落到各平台标准的配置目录，Web 端不在本期目标内。
abstract class SettingsStore {
  factory SettingsStore() = FileSettingsStore;

  /// 读取保存的 JSON 文本；文件不存在或读取失败返回 null。
  Future<String?> read();

  /// 写入 JSON 文本（覆盖）。
  Future<void> write(String contents);

  /// 删除存档。
  Future<void> clear();
}

/// 基于 `dart:io` 的 JSON 文件存储。
class FileSettingsStore implements SettingsStore {
  FileSettingsStore({String? directory}) : _directoryOverride = directory;

  final String? _directoryOverride;

  File? _file;

  static String get _fileName => 'settings.json';

  /// 解析当前平台的配置目录：
  /// - Windows: `%APPDATA%\magic-sudoku`
  /// - macOS: `~/Library/Application Support/magic-sudoku`
  /// - iOS: `$HOME/Library/Application Support/magic-sudoku`
  /// - Android: 应用私有 `files/magic-sudoku`
  /// - Linux: `$XDG_CONFIG_HOME/magic-sudoku` 或 `~/.config/magic-sudoku`
  static String? defaultDirectory() {
    final Map<String, String> env = Platform.environment;
    if (Platform.isWindows) {
      final String? appData = env['APPDATA'];
      if (appData != null && appData.isNotEmpty) {
        return '$appData${Platform.pathSeparator}magic-sudoku';
      }
      final String? profile = env['USERPROFILE'];
      if (profile != null && profile.isNotEmpty) {
        return '$profile${Platform.pathSeparator}AppData'
            '${Platform.pathSeparator}Roaming${Platform.pathSeparator}magic-sudoku';
      }
      return null;
    }
    if (Platform.isMacOS || Platform.isIOS) {
      final String? home = env['HOME'];
      if (home != null && home.isNotEmpty) {
        return '$home${Platform.pathSeparator}Library'
            '${Platform.pathSeparator}Application Support'
            '${Platform.pathSeparator}magic-sudoku';
      }
      return null;
    }
    if (Platform.isAndroid) {
      final Directory temp = Directory.systemTemp;
      // 通常为 /data/user/0/<pkg>/cache，上一级即应用私有目录。
      return '${temp.parent.path}${Platform.pathSeparator}files'
          '${Platform.pathSeparator}magic-sudoku';
    }
    final String? xdg = env['XDG_CONFIG_HOME'];
    if (xdg != null && xdg.isNotEmpty) {
      return '$xdg${Platform.pathSeparator}magic-sudoku';
    }
    final String? home = env['HOME'];
    if (home != null && home.isNotEmpty) {
      return '$home${Platform.pathSeparator}.config'
          '${Platform.pathSeparator}magic-sudoku';
    }
    return null;
  }

  File? _resolveFile() {
    if (_file != null) return _file;
    final String? directory = _directoryOverride ?? defaultDirectory();
    if (directory == null) return null;
    return _file = File('$directory${Platform.pathSeparator}$_fileName');
  }

  @override
  Future<String?> read() async {
    try {
      final File? file = _resolveFile();
      if (file == null || !await file.exists()) return null;
      return await file.readAsString();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String contents) async {
    try {
      final File? file = _resolveFile();
      if (file == null) return;
      await file.parent.create(recursive: true);
      await file.writeAsString(contents, flush: true);
    } catch (_) {
      // 存储失败不应影响游戏本身，下次修改会重试。
    }
  }

  @override
  Future<void> clear() async {
    try {
      final File? file = _resolveFile();
      if (file != null && await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // 忽略删除失败。
    }
  }

  /// 把数据编码为 JSON 文本。
  static String encode(Object? data) =>
      const JsonEncoder.withIndent('  ').convert(data);
}
