/// 用 `{0}` / `{name}` 占位符填充模板字符串。
String fill(String template, [Map<String, Object?>? vars]) {
  if (vars == null || vars.isEmpty) return template;
  return template.replaceAllMapped(RegExp(r'\{(\w+)\}'), (Match m) {
    final String key = m.group(1)!;
    if (!vars.containsKey(key)) return m.group(0)!;
    return vars[key]?.toString() ?? '';
  });
}
