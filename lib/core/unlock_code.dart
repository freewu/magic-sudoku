import 'dart:convert';

/// 隐藏口令校验：只保存加盐摘要，不在代码中保存明文。
///
/// 使用 32 位分段运算，Dart VM / Web 上结果一致。
const int _mask = 0xFFFFFFFF;
const int _seedA = 0x811C9DC5;
const int _seedB = 0x9E3779B9;
const int _prime = 65599;
const int _digestA = 0xE6963479;
const int _digestB = 0xA73548FA;

int _mix(int hash, int value) {
  final int mixed = (hash ^ value) & _mask;
  return (mixed * _prime) & _mask;
}

/// 判断输入是否匹配隐藏口令（忽略首尾空白）。
bool verifyUnlockCode(String input) {
  final List<int> bytes = utf8.encode(input.trim());
  if (bytes.isEmpty) return false;
  int a = _seedA;
  int b = _seedB;
  for (final int byte in bytes) {
    a = _mix(a, byte);
    b = _mix(b, byte ^ 0x5A);
  }
  for (int i = 0; i < 4; i++) {
    a = _mix(a, b & 0xFF);
    b = _mix(b, a & 0xFF);
    a = _mix(a, i);
  }
  return a == _digestA && b == _digestB;
}
