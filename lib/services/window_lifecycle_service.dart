import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:nativeapi/nativeapi.dart';

/// 桌面端主窗口生命周期：关闭时隐藏到托盘，按需恢复显示或真正退出。
///
/// 通过 `nativeapi` 的关闭请求机制拦截主窗口关闭：未进入退出流程时取消本次
/// 关闭并隐藏窗口；托盘「退出」调用原生应用退出，销毁窗口并结束消息循环。
class WindowLifecycleService {
  Window? _window;
  ListenerId? _listenerId;
  bool _quitting = false;
  bool _disposed = false;

  /// 桌面 runner 在 Windows / Linux / macOS 上统一设置的窗口标题。
  static const String _windowTitle = 'Magic Sudoku';

  /// 是否已绑定到主窗口并开始拦截关闭。
  bool get isAttached => _window != null;

  /// 查找并绑定应用主窗口。首帧渲染前窗口可能尚不可见，因此按需轮询。
  Future<bool> attach({Duration timeout = const Duration(seconds: 8)}) async {
    if (_window != null || _disposed) return _window != null;
    if (!Window.isCloseSupported()) return false;
    final Window? window = await _resolveWindow(timeout);
    if (window == null) return false;
    if (_disposed) {
      window.dispose();
      return false;
    }
    _window = window;
    _listenerId = window.addListener(_handleWindowEvent);
    return true;
  }

  Future<Window?> _resolveWindow(Duration timeout) async {
    final Stopwatch stopwatch = Stopwatch()..start();
    while (!_disposed && stopwatch.elapsed < timeout) {
      final Window? window = _findWindow();
      if (window != null) return window;
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    return null;
  }

  Window? _findWindow() {
    final Window? current = WindowManager.instance.getCurrent();
    if (current != null && _matches(current)) return current;
    for (final Window window in WindowManager.instance.getAll()) {
      if (_matches(window)) return window;
    }
    return null;
  }

  bool _matches(Window window) => window.title == _windowTitle;

  void _handleWindowEvent(WindowEvent event) {
    if (_disposed || _quitting) return;
    if (event is! WindowCloseRequestedEvent) return;
    final Window? window = _window;
    if (window == null) return;
    // 取消关闭并隐藏到托盘；托盘「显示窗体」可恢复。
    event.request.cancel();
    try {
      window.hide();
    } catch (error) {
      debugPrint('WindowLifecycleService hide failed: $error');
    }
  }

  /// 从托盘恢复主窗口并激活到前台。
  void show() {
    final Window? window = _window;
    if (window == null || _quitting || _disposed) return;
    try {
      if (window.isMinimized) window.restore();
      window.show();
      window.focus();
    } catch (error) {
      debugPrint('WindowLifecycleService show failed: $error');
    }
  }

  /// 退出应用：交给原生应用退出流程销毁窗口并结束桌面 runner 的消息循环。
  void quit() {
    if (_disposed) return;
    _quitting = true;
    try {
      Application.instance.quit(0);
    } catch (error) {
      debugPrint('WindowLifecycleService application quit failed: $error');
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    final Window? window = _window;
    final ListenerId? listenerId = _listenerId;
    if (window != null) {
      if (listenerId != null) {
        try {
          window.removeListener(listenerId);
        } catch (_) {
          // 窗口可能已随退出销毁。
        }
      }
      window.dispose();
    }
    _window = null;
    _listenerId = null;
  }
}
