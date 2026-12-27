import 'package:material_ui/material_ui.dart';

/// 对战模式可选的玩家颜色（ARGB）。
///
/// 使用固定色值而非主题色，确保双方颜色在不同明暗主题下都保持可辨。
const int kBattleColor1Default = 0xFF4F9CFF;
const int kBattleColor2Default = 0xFFFF7A59;

const List<int> kBattleColorValues = <int>[
  0xFF4F9CFF, // 蓝
  0xFFFF7A59, // 橙
  0xFF34D399, // 绿
  0xFFC084FC, // 紫
  0xFFFBBF24, // 黄
  0xFF22D3EE, // 青
  0xFFF472B6, // 粉
  0xFFEF4444, // 红
];

/// 由持久化 ARGB 值还原颜色。
Color battleColorOf(int argb) => Color(argb);
