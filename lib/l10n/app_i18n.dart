import 'app_language.dart';
import 'app_strings.dart';

export '../core/template.dart';
export 'app_language.dart';
export 'app_strings.dart';

/// 当前生效的语言与文案。
///
/// 与 [AppColors] 的思路一致：由 `MagicSudokuApp` 在构建 `MaterialApp`
/// 之前调用 [applyAppLanguage]，随后整棵树重建，任何位置的代码都能直接
/// 读到当前语言的文案，不必层层传 `BuildContext`。
AppLanguage _language = AppLanguage.zhHans;

/// 当前语言。
AppLanguage get appLanguage => _language;

/// 切换当前语言（只改数据，重建由调用方负责）。
void applyAppLanguage(AppLanguage language) => _language = language;

/// 当前语言的界面文案。
AppStrings get t => AppStrings.of(_language);
