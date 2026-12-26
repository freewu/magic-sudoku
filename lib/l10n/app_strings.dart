import '../sudoku/sudoku_data.dart';
import '../sudoku/variant_data.dart';
import 'app_language.dart';

/// 应用级文案（导航、入门页、游戏页、排行、设置）。
///
/// 五种语言各实现一份，新增文案时五个实现都要补齐。
abstract class AppStrings {
  const AppStrings();

  /// 当前语言对应的文案表。
  static AppStrings of(AppLanguage language) => switch (language) {
    AppLanguage.zhHans => const _ZhHansStrings(),
    AppLanguage.zhHant => const _ZhHantStrings(),
    AppLanguage.en => const _EnStrings(),
    AppLanguage.ja => const _JaStrings(),
    AppLanguage.es => const _EsStrings(),
  };

  // ---- 应用与导航 ----
  String get appTitle;
  String get navLearn;
  String get navAdvanced;
  String get navRanking;
  String get navSettings;

  // ---- 首次进入欢迎弹窗 ----
  String get welcomeTitle;
  String get welcomeSubtitle;
  String get welcomeStep1Title;
  String get welcomeStep1Desc;
  String get welcomeStep2Title;
  String get welcomeStep2Desc;
  String get welcomeStep3Title;
  String get welcomeStep3Desc;
  String get welcomeStep4Title;
  String get welcomeStep4Desc;
  String get welcomeGetStarted;

  // ---- 入门页 ----
  String get learnTitle;
  String get learnSubtitle;
  String get learnUnlockHint;
  String gridTitle(int size);
  String gridShapeHint(int size);
  String get unlockedLabel;
  String get lockedLabel;
  String winsCount(int wins);
  String winsProgress(int wins, int need);
  String unlockNeed(int prevSize, int need);
  String unlockRemaining(int remaining, int nextSize);
  String get allUnlocked;
  String get inProgress;
  String get continueLabel;
  String get startLabel;
  String get bestLabel;
  String get learnTipsTitle;
  String get tipSelect;
  String get tipNotes;
  String get tipHint;
  String get tipUndo;
  String get tipConflicts;
  String get tipSave;

  // ---- 难度 ----
  String difficultyLabel(Difficulty difficulty);

  // ---- 游戏页 ----
  String gameTitle(int size);
  String get timeLabel;
  String get bestLabelShort;
  String get emptyLabel;
  String get notesLabel;
  String get eraseLabel;
  String get hintLabel;
  String get undoLabel;
  String get restartLabel;
  String get newGameLabel;
  String get backLabel;
  String get notesModeOn;
  String get notesModeOff;
  String get notesModeTag;
  String get undoDone;
  String get nothingToHint;
  String get restartDone;
  String get solvedTitle;
  String solvedTime(String time);
  String get solvedNewRecord;
  String solvedCurrentBest(String best);
  String solvedUnlock(int size);
  String get playAgain;
  String get backToLearn;
  String get keyboardHint;
  String get conflictHint;
  String get uniqueHint;
  String get saveHint;
  String get confirmNewTitle;
  String get confirmNewBody;
  String get confirmRestartTitle;
  String get confirmRestartBody;
  String get cancelLabel;
  String get confirmNewAction;
  String get confirmRestartAction;

  // ---- 高阶页 ----
  String get advancedTitle;
  String get advancedSubtitle;
  String variantName(SudokuVariant variant);
  String variantDesc(SudokuVariant variant);

  // ---- 对战模式 ----
  String get battleMode;
  String get battleButton;
  String get battleSetupTitle;
  String get battleSetupHint;
  String get battleDifficulty;
  String battlePlayer(int player);
  String get battleColorHint;
  String get battleColorsTitle;
  String get battleColorsHint;
  String get battleStartAction;
  String get battleLoading;
  String get battleStepsLabel;
  String get battleCompletedWaiting;
  String battleStatLine(String time, int steps);
  String get battleResultTitle;
  String battleWinner(String player);
  String get battleTie;
  String get battleWinReasonTime;
  String get battleWinReasonSteps;
  String get battleTieReason;
  String get battleWinReasonFirst;
  String get battleAgain;
  String get battleExitTitle;
  String get battleExitBody;
  String get battleExitAction;
  String get battleDebugEnabled;

  // ---- 排行页 ----
  String get rankingTitle;
  String get rankingSubtitle;
  String get bestTimesTitle;
  String get variantBestTimesTitle;
  String get progressTitle;
  String get recentTitle;
  String get noRecords;
  String get noBestLabel;
  String totalWins(int count);
  String get localOnlyNote;

  // ---- 设置页 ----
  String get settingsTitle;
  String get settingsSubtitle;
  String get settingsAppearance;
  String get themeSystem;
  String get themeLight;
  String get themeDark;
  String get settingsLanguage;
  String get settingsLanguageHint;
  String get settingsGame;
  String get defaultDifficulty;
  String get defaultDifficultyHint;
  String get highlightSame;
  String get highlightSameHint;
  String get highlightPeers;
  String get highlightPeersHint;
  String get settingsData;
  String get clearBestTimes;
  String get clearBestTimesHint;
  String get clearBestTimesConfirmTitle;
  String get clearBestTimesConfirmBody;
  String get resetProgress;
  String get resetProgressHint;
  String get resetProgressConfirmTitle;
  String get resetProgressConfirmBody;
  String get confirmClearAction;
  String get confirmResetAction;
  String get clearedBestToast;
  String get resetProgressToast;
  String get settingsAbout;
  String get aboutDescription;
  String get aboutVersion;
  String get unlockCodeTitle;
  String get unlockCodeHint;
  String get unlockCodeAction;
  String get unlockCodeInvalid;
  String get unlockCodeSuccess;
  String get settingsFootnote;
  String get trayVersion;
  String get trayShowWindow;
  String get trayQuit;
}

class _ZhHansStrings extends AppStrings {
  const _ZhHansStrings();

  @override
  String get appTitle => 'Magic 数独';
  @override
  String get navLearn => '入门';
  @override
  String get navAdvanced => '高阶';
  @override
  String get navRanking => '排行';
  @override
  String get navSettings => '设置';

  @override
  String get welcomeTitle => '欢迎来到 Magic 数独';
  @override
  String get welcomeSubtitle => '4×4 起步，逐步解锁 6×6 与 9×9';
  @override
  String get welcomeStep1Title => '填数与候选';
  @override
  String get welcomeStep1Desc => '点击格子后输入数字；按 N 切换候选模式记录可能的数字。';
  @override
  String get welcomeStep2Title => '冲突高亮';
  @override
  String get welcomeStep2Desc => '同行、同列或同宫出现重复数字时会标红提醒。';
  @override
  String get welcomeStep3Title => '提示与撤销';
  @override
  String get welcomeStep3Desc => '卡住时按 H 获取提示，按 U / Ctrl+Z 撤销上一步。';
  @override
  String get welcomeStep4Title => '解锁更多宫格';
  @override
  String get welcomeStep4Desc => '完成 4×4 宫格 5 局解锁 6×6，再完成 5 局解锁 9×9。';
  @override
  String get welcomeGetStarted => '开始游戏';

  @override
  String get learnTitle => '入门';
  @override
  String get learnSubtitle => '从 4×4 开始，完成 5 局逐步解锁 6×6 与 9×9';
  @override
  String get learnUnlockHint => '每完成当前宫格 5 局，即可解锁下一档宫格';
  @override
  String gridTitle(int size) => '$size×$size 宫格';
  @override
  String gridShapeHint(int size) => switch (size) {
    4 => '2×2 宫 · 填入 1–4',
    6 => '2 行 3 列宫 · 填入 1–6',
    _ => '3×3 宫 · 填入 1–9',
  };
  @override
  String get unlockedLabel => '已解锁';
  @override
  String get lockedLabel => '未解锁';
  @override
  String winsCount(int wins) => '已通关 $wins 局';
  @override
  String winsProgress(int wins, int need) => '已通关 $wins / $need 局';
  @override
  String unlockNeed(int prevSize, int need) =>
      '完成 $prevSize×$prevSize 宫格 $need 局后解锁';
  @override
  String unlockRemaining(int remaining, int nextSize) =>
      '再完成 $remaining 局解锁 $nextSize×$nextSize 宫格';
  @override
  String get allUnlocked => '已解锁全部宫格';
  @override
  String get inProgress => '有未完成的对局';
  @override
  String get continueLabel => '继续';
  @override
  String get startLabel => '开始';
  @override
  String get bestLabel => '最佳';
  @override
  String get learnTipsTitle => '玩法提示';
  @override
  String get tipSelect => '点击格子后输入数字，或直接按键盘数字键填入';
  @override
  String get tipNotes => 'N 切换候选模式，在空格中记录可能的数字';
  @override
  String get tipHint => 'H 提示：随机填入一个正确数字';
  @override
  String get tipUndo => 'U / Ctrl+Z 撤销上一步';
  @override
  String get tipConflicts => '同行 / 同列 / 同宫重复数字会标红提示';
  @override
  String get tipSave => '对局进度自动保存在本机，退出后会继续当前对局';

  @override
  String difficultyLabel(Difficulty difficulty) => switch (difficulty) {
    Difficulty.easy => '简单',
    Difficulty.medium => '中等',
    Difficulty.hard => '困难',
    Difficulty.expert => '专家',
  };

  @override
  String gameTitle(int size) => '$size×$size 数独';
  @override
  String get timeLabel => '用时';
  @override
  String get bestLabelShort => '最佳';
  @override
  String get emptyLabel => '剩余空格';
  @override
  String get notesLabel => '候选';
  @override
  String get eraseLabel => '擦除';
  @override
  String get hintLabel => '提示';
  @override
  String get undoLabel => '撤销';
  @override
  String get restartLabel => '重新开始';
  @override
  String get newGameLabel => '新游戏';
  @override
  String get backLabel => '返回';
  @override
  String get notesModeOn => '候选模式: 开启';
  @override
  String get notesModeOff => '候选模式: 关闭';
  @override
  String get notesModeTag => '候选模式';
  @override
  String get undoDone => '已撤销上一步';
  @override
  String get nothingToHint => '没有可提示的格子';
  @override
  String get restartDone => '已恢复初始题面';
  @override
  String get solvedTitle => '恭喜完成!';
  @override
  String solvedTime(String time) => '用时 $time';
  @override
  String get solvedNewRecord => '刷新了最佳纪录!';
  @override
  String solvedCurrentBest(String best) => '目前最佳 $best';
  @override
  String solvedUnlock(int size) => '已解锁 $size×$size 宫格!';
  @override
  String get playAgain => '再来一局';
  @override
  String get backToLearn => '返回入门';
  @override
  String get keyboardHint =>
      '方向键移动选中格 · 数字键填数 · Backspace / 0 擦除 · N 候选 · H 提示 · U / Ctrl+Z 撤销';
  @override
  String get conflictHint => '同行 / 同列 / 同宫的重复数字会标红提示';
  @override
  String get uniqueHint => '所有题目均为唯一解，填错不会锁死，可以随时改成正确数字';
  @override
  String get saveHint => '对局进度自动保存在本机，退出后会继续当前对局';
  @override
  String get confirmNewTitle => '开始新游戏？';
  @override
  String get confirmNewBody => '当前对局的进度将被放弃。';
  @override
  String get confirmRestartTitle => '重新开始？';
  @override
  String get confirmRestartBody => '已填写的数字和候选将清空，题目保持不变。';
  @override
  String get cancelLabel => '取消';
  @override
  String get confirmNewAction => '开始新游戏';
  @override
  String get confirmRestartAction => '重新开始';

  @override
  String get advancedTitle => '高阶';
  @override
  String get advancedSubtitle => '十四种 9×9 变体玩法，完成题目同样记录最佳用时';
  @override
  String variantName(SudokuVariant variant) => switch (variant) {
    SudokuVariant.killer => '杀手数独',
    SudokuVariant.product => '乘积数独',
    SudokuVariant.sandwich => '三明治数独',
    SudokuVariant.arrow => '箭头数独',
    SudokuVariant.diagonal => '对角线数独',
    SudokuVariant.jigsaw => '拼图数独',
    SudokuVariant.thermo => '温度计数独',
    SudokuVariant.antiKnight => '无马数独',
    SudokuVariant.antiKing => '无王数独',
    SudokuVariant.nonConsecutive => '连续数独',
    SudokuVariant.kropki => 'Kropki 数独',
    SudokuVariant.vx => 'V/X 数独',
    SudokuVariant.germanWhisper => '德语耳语数独',
    SudokuVariant.mixed => '混合数独',
  };
  @override
  String variantDesc(SudokuVariant variant) => switch (variant) {
    SudokuVariant.killer => '虚线笼内的数字之和等于笼左上角的目标值',
    SudokuVariant.product => '虚线笼内数字之积等于笼左上角的目标值',
    SudokuVariant.sandwich => '边缘数字表示该行 / 列中 1 与 9 之间所有数字之和',
    SudokuVariant.arrow => '圆圈中的数字等于其箭头经过格子内数字之和',
    SudokuVariant.diagonal => '两条主对角线上的数字也必须为 1–9 且不重复',
    SudokuVariant.jigsaw => '用 9 个不规则连通区域代替 3×3 宫，每区仍须含 1–9',
    SudokuVariant.thermo => '温度计线上的数字从球端到尖端必须严格递增',
    SudokuVariant.antiKnight => '任意两个马步位置上的数字不能相同',
    SudokuVariant.antiKing => '任意两个相邻（含对角）格子的数字不能相同',
    SudokuVariant.nonConsecutive => '上下左右相邻格子的数字不能相差 1',
    SudokuVariant.kropki => '白点两侧数字差 1，黑点两侧数字成两倍关系',
    SudokuVariant.vx => 'V 标记两侧数字和为 5，X 标记两侧数字和为 10',
    SudokuVariant.germanWhisper => '耳语线上相邻格子的数字之差至少为 5',
    SudokuVariant.mixed => '同时叠加杀手笼、温度计、箭头与无马规则，推理难度成倍增加',
  };

  @override
  String get battleMode => '对战模式';
  @override
  String get battleButton => '对战';
  @override
  String get battleSetupTitle => '对战设置';
  @override
  String get battleSetupHint => '两位玩家在同一台平板上挑战同一道题，独立计时与计步，先完成者更快。';
  @override
  String get battleDifficulty => '对战难度';
  @override
  String battlePlayer(int player) => '玩家 $player';
  @override
  String get battleColorHint => '选择自己棋盘的强调色';
  @override
  String get battleColorsTitle => '对战颜色';
  @override
  String get battleColorsHint => '设置本地双人对战时玩家 1 与玩家 2 的棋盘强调色';
  @override
  String get battleStartAction => '开始对战';
  @override
  String get battleLoading => '正在生成对战题目…';
  @override
  String get battleStepsLabel => '步骤';
  @override
  String get battleCompletedWaiting => '已完成，等待对手';
  @override
  String battleStatLine(String time, int steps) => '用时 $time · 步骤 $steps';
  @override
  String get battleResultTitle => '对战结束';
  @override
  String battleWinner(String player) => '$player 获胜！';
  @override
  String get battleTie => '平局！';
  @override
  String get battleWinReasonTime => '用时更少';
  @override
  String get battleWinReasonSteps => '用时相同，步骤更少';
  @override
  String get battleTieReason => '双方用时与步骤完全相同';
  @override
  String get battleWinReasonFirst => '率先完成';
  @override
  String get battleAgain => '再来一局';
  @override
  String get battleExitTitle => '退出对战？';
  @override
  String get battleExitBody => '当前对战进度不会保存。';
  @override
  String get battleExitAction => '退出';
  @override
  String get battleDebugEnabled => '已激活对战调试模式';

  @override
  String get rankingTitle => '排行';
  @override
  String get rankingSubtitle => '本机最佳纪录与通关进度';
  @override
  String get bestTimesTitle => '最佳用时';
  @override
  String get variantBestTimesTitle => '高阶最佳用时';
  @override
  String get progressTitle => '解锁进度';
  @override
  String get recentTitle => '最近通关';
  @override
  String get noRecords => '暂无通关记录，快去完成第一局吧';
  @override
  String get noBestLabel => '尚未通关';
  @override
  String totalWins(int count) => '累计通关 $count 局';
  @override
  String get localOnlyNote => '所有纪录只保存在本机';

  @override
  String get settingsTitle => '设置';
  @override
  String get settingsSubtitle => '外观、语言与游戏偏好';
  @override
  String get settingsAppearance => '外观';
  @override
  String get themeSystem => '跟随系统';
  @override
  String get themeLight => '浅色';
  @override
  String get themeDark => '深色';
  @override
  String get settingsLanguage => '界面语言';
  @override
  String get settingsLanguageHint => '切换后界面文案与布局立即更新';
  @override
  String get settingsGame => '游戏';
  @override
  String get defaultDifficulty => '默认难度';
  @override
  String get defaultDifficultyHint => '从入门页或高阶页开始新对局时使用的难度，对局中可随时切换';
  @override
  String get highlightSame => '高亮相同数字';
  @override
  String get highlightSameHint => '选中格子后，高亮棋盘上相同数字的格子';
  @override
  String get highlightPeers => '高亮关联格';
  @override
  String get highlightPeersHint => '选中格子后，高亮同行 / 同列 / 同宫的关联格';
  @override
  String get settingsData => '数据';
  @override
  String get clearBestTimes => '清空最佳纪录';
  @override
  String get clearBestTimesHint => '清空全部最佳用时与最近通关记录，不影响解锁进度';
  @override
  String get clearBestTimesConfirmTitle => '清空最佳纪录？';
  @override
  String get clearBestTimesConfirmBody => '最佳用时与最近通关记录将被清空，且无法恢复。';
  @override
  String get resetProgress => '重置进度与纪录';
  @override
  String get resetProgressHint => '清空解锁进度、全部最佳纪录和当前对局存档，回到初始状态';
  @override
  String get resetProgressConfirmTitle => '重置全部进度？';
  @override
  String get resetProgressConfirmBody => '通关进度、最佳纪录和未完成的对局都将被清空，且无法恢复。';
  @override
  String get confirmClearAction => '清空';
  @override
  String get confirmResetAction => '重置';
  @override
  String get clearedBestToast => '已清空最佳纪录';
  @override
  String get resetProgressToast => '已重置全部进度';
  @override
  String get settingsAbout => '关于';
  @override
  String get aboutDescription => '支持 4×4 / 6×6 / 9×9 宫格与多档难度，完全离线运行，所有题目保证唯一解。';
  @override
  String get aboutVersion => '版本';
  @override
  String get trayVersion => '版本号';
  @override
  String get trayShowWindow => '显示窗体';
  @override
  String get trayQuit => '退出';
  @override
  String get unlockCodeTitle => '输入口令';
  @override
  String get unlockCodeHint => '输入口令';
  @override
  String get unlockCodeAction => '确定';
  @override
  String get unlockCodeInvalid => '口令不正确';
  @override
  String get unlockCodeSuccess => '已解除全部限制';
  @override
  String get settingsFootnote => '所有数据只保存在本机';
}

class _ZhHantStrings extends AppStrings {
  const _ZhHantStrings();

  @override
  String get appTitle => 'Magic 數獨';
  @override
  String get navLearn => '入門';
  @override
  String get navAdvanced => '高階';
  @override
  String get navRanking => '排行';
  @override
  String get navSettings => '設定';

  @override
  String get welcomeTitle => '歡迎來到 Magic 數獨';
  @override
  String get welcomeSubtitle => '4×4 起步，逐步解鎖 6×6 與 9×9';
  @override
  String get welcomeStep1Title => '填數與候選';
  @override
  String get welcomeStep1Desc => '點擊格子後輸入數字；按 N 切換候選模式記錄可能的數字。';
  @override
  String get welcomeStep2Title => '衝突高亮';
  @override
  String get welcomeStep2Desc => '同行、同列或同宮出現重複數字時會標紅提醒。';
  @override
  String get welcomeStep3Title => '提示與復原';
  @override
  String get welcomeStep3Desc => '卡住時按 H 取得提示，按 U / Ctrl+Z 復原上一步。';
  @override
  String get welcomeStep4Title => '解鎖更多宮格';
  @override
  String get welcomeStep4Desc => '完成 4×4 宮格 5 局解鎖 6×6，再完成 5 局解鎖 9×9。';
  @override
  String get welcomeGetStarted => '開始遊戲';

  @override
  String get learnTitle => '入門';
  @override
  String get learnSubtitle => '從 4×4 開始，完成 5 局逐步解鎖 6×6 與 9×9';
  @override
  String get learnUnlockHint => '每完成目前宮格 5 局，即可解鎖下一檔宮格';
  @override
  String gridTitle(int size) => '$size×$size 宮格';
  @override
  String gridShapeHint(int size) => switch (size) {
    4 => '2×2 宮 · 填入 1–4',
    6 => '2 列 3 欄宮 · 填入 1–6',
    _ => '3×3 宮 · 填入 1–9',
  };
  @override
  String get unlockedLabel => '已解鎖';
  @override
  String get lockedLabel => '未解鎖';
  @override
  String winsCount(int wins) => '已通關 $wins 局';
  @override
  String winsProgress(int wins, int need) => '已通關 $wins / $need 局';
  @override
  String unlockNeed(int prevSize, int need) =>
      '完成 $prevSize×$prevSize 宮格 $need 局後解鎖';
  @override
  String unlockRemaining(int remaining, int nextSize) =>
      '再完成 $remaining 局解鎖 $nextSize×$nextSize 宮格';
  @override
  String get allUnlocked => '已解鎖全部宮格';
  @override
  String get inProgress => '有未完成的對局';
  @override
  String get continueLabel => '繼續';
  @override
  String get startLabel => '開始';
  @override
  String get bestLabel => '最佳';
  @override
  String get learnTipsTitle => '玩法提示';
  @override
  String get tipSelect => '點擊格子後輸入數字，或直接按鍵盤數字鍵填入';
  @override
  String get tipNotes => 'N 切換候選模式，在空格中記錄可能的數字';
  @override
  String get tipHint => 'H 提示：隨機填入一個正確數字';
  @override
  String get tipUndo => 'U / Ctrl+Z 復原上一步';
  @override
  String get tipConflicts => '同行 / 同列 / 同宮重複數字會標紅提示';
  @override
  String get tipSave => '對局進度自動儲存在本機，退出後會繼續目前對局';

  @override
  String difficultyLabel(Difficulty difficulty) => switch (difficulty) {
    Difficulty.easy => '簡單',
    Difficulty.medium => '中等',
    Difficulty.hard => '困難',
    Difficulty.expert => '專家',
  };

  @override
  String gameTitle(int size) => '$size×$size 數獨';
  @override
  String get timeLabel => '用時';
  @override
  String get bestLabelShort => '最佳';
  @override
  String get emptyLabel => '剩餘空格';
  @override
  String get notesLabel => '候選';
  @override
  String get eraseLabel => '擦除';
  @override
  String get hintLabel => '提示';
  @override
  String get undoLabel => '復原';
  @override
  String get restartLabel => '重新開始';
  @override
  String get newGameLabel => '新遊戲';
  @override
  String get backLabel => '返回';
  @override
  String get notesModeOn => '候選模式: 開啟';
  @override
  String get notesModeOff => '候選模式: 關閉';
  @override
  String get notesModeTag => '候選模式';
  @override
  String get undoDone => '已復原上一步';
  @override
  String get nothingToHint => '沒有可提示的格子';
  @override
  String get restartDone => '已恢復初始題面';
  @override
  String get solvedTitle => '恭喜完成!';
  @override
  String solvedTime(String time) => '用時 $time';
  @override
  String get solvedNewRecord => '刷新了最佳紀錄!';
  @override
  String solvedCurrentBest(String best) => '目前最佳 $best';
  @override
  String solvedUnlock(int size) => '已解鎖 $size×$size 宮格!';
  @override
  String get playAgain => '再來一局';
  @override
  String get backToLearn => '返回入門';
  @override
  String get keyboardHint =>
      '方向鍵移動選取格 · 數字鍵填數 · Backspace / 0 擦除 · N 候選 · H 提示 · U / Ctrl+Z 復原';
  @override
  String get conflictHint => '同行 / 同列 / 同宮的重複數字會標紅提示';
  @override
  String get uniqueHint => '所有題目均為唯一解，填錯不會鎖死，可以隨時改成正確數字';
  @override
  String get saveHint => '對局進度自動儲存在本機，退出後會繼續目前對局';
  @override
  String get confirmNewTitle => '開始新遊戲？';
  @override
  String get confirmNewBody => '目前對局的進度將被放棄。';
  @override
  String get confirmRestartTitle => '重新開始？';
  @override
  String get confirmRestartBody => '已填寫的數字和候選將清空，題目保持不變。';
  @override
  String get cancelLabel => '取消';
  @override
  String get confirmNewAction => '開始新遊戲';
  @override
  String get confirmRestartAction => '重新開始';

  @override
  String get advancedTitle => '高階';
  @override
  String get advancedSubtitle => '十四種 9×9 變體玩法，完成題目同樣記錄最佳用時';
  @override
  String variantName(SudokuVariant variant) => switch (variant) {
    SudokuVariant.killer => '殺手數獨',
    SudokuVariant.product => '乘積數獨',
    SudokuVariant.sandwich => '三明治數獨',
    SudokuVariant.arrow => '箭頭數獨',
    SudokuVariant.diagonal => '對角線數獨',
    SudokuVariant.jigsaw => '拼圖數獨',
    SudokuVariant.thermo => '溫度計數獨',
    SudokuVariant.antiKnight => '無馬數獨',
    SudokuVariant.antiKing => '無王數獨',
    SudokuVariant.nonConsecutive => '連續數獨',
    SudokuVariant.kropki => 'Kropki 數獨',
    SudokuVariant.vx => 'V/X 數獨',
    SudokuVariant.germanWhisper => '德語耳語數獨',
    SudokuVariant.mixed => '混合數獨',
  };
  @override
  String variantDesc(SudokuVariant variant) => switch (variant) {
    SudokuVariant.killer => '虛線籠內的數字之和等於籠左上角的目標值',
    SudokuVariant.product => '虛線籠內數字之積等於籠左上角的目標值',
    SudokuVariant.sandwich => '邊緣數字表示該行 / 列中 1 與 9 之間所有數字之和',
    SudokuVariant.arrow => '圓圈中的數字等於其箭頭經過格子內數字之和',
    SudokuVariant.diagonal => '兩條主對角線上的數字也必須為 1–9 且不重複',
    SudokuVariant.jigsaw => '用 9 個不規則連通區域代替 3×3 宮，每區仍須含 1–9',
    SudokuVariant.thermo => '溫度計線上的數字從球端到尖端必須嚴格遞增',
    SudokuVariant.antiKnight => '任意兩個馬步位置上的數字不能相同',
    SudokuVariant.antiKing => '任意兩個相鄰（含對角）格子的數字不能相同',
    SudokuVariant.nonConsecutive => '上下左右相鄰格子的數字不能相差 1',
    SudokuVariant.kropki => '白點兩側數字差 1，黑點兩側數字成兩倍關係',
    SudokuVariant.vx => 'V 標記兩側數字和為 5，X 標記兩側數字和為 10',
    SudokuVariant.germanWhisper => '耳語線上相鄰格子的數字之差至少為 5',
    SudokuVariant.mixed => '同時疊加殺手籠、溫度計、箭頭與無馬規則，推理難度成倍增加',
  };

  @override
  String get battleMode => '對戰模式';
  @override
  String get battleButton => '對戰';
  @override
  String get battleSetupTitle => '對戰設定';
  @override
  String get battleSetupHint => '兩位玩家在同一台平板上挑戰同一道題，獨立計時與計步，先完成者更快。';
  @override
  String get battleDifficulty => '對戰難度';
  @override
  String battlePlayer(int player) => '玩家 $player';
  @override
  String get battleColorHint => '選擇自己棋盤的強調色';
  @override
  String get battleColorsTitle => '對戰顏色';
  @override
  String get battleColorsHint => '設定本地雙人對戰時玩家 1 與玩家 2 的棋盤強調色';
  @override
  String get battleStartAction => '開始對戰';
  @override
  String get battleLoading => '正在產生對戰題目…';
  @override
  String get battleStepsLabel => '步驟';
  @override
  String get battleCompletedWaiting => '已完成，等待對手';
  @override
  String battleStatLine(String time, int steps) => '用時 $time · 步驟 $steps';
  @override
  String get battleResultTitle => '對戰結束';
  @override
  String battleWinner(String player) => '$player 獲勝！';
  @override
  String get battleTie => '平局！';
  @override
  String get battleWinReasonTime => '用時更少';
  @override
  String get battleWinReasonSteps => '用時相同，步驟更少';
  @override
  String get battleTieReason => '雙方用時與步驟完全相同';
  @override
  String get battleWinReasonFirst => '率先完成';
  @override
  String get battleAgain => '再來一局';
  @override
  String get battleExitTitle => '退出對戰？';
  @override
  String get battleExitBody => '目前對戰進度不會儲存。';
  @override
  String get battleExitAction => '退出';
  @override
  String get battleDebugEnabled => '已啟用對戰偵錯模式';

  @override
  String get rankingTitle => '排行';
  @override
  String get rankingSubtitle => '本機最佳紀錄與通關進度';
  @override
  String get bestTimesTitle => '最佳用時';
  @override
  String get variantBestTimesTitle => '高階最佳用時';
  @override
  String get progressTitle => '解鎖進度';
  @override
  String get recentTitle => '最近通關';
  @override
  String get noRecords => '暫無通關紀錄，快去完成第一局吧';
  @override
  String get noBestLabel => '尚未通關';
  @override
  String totalWins(int count) => '累計通關 $count 局';
  @override
  String get localOnlyNote => '所有紀錄只儲存在本機';

  @override
  String get settingsTitle => '設定';
  @override
  String get settingsSubtitle => '外觀、語言與遊戲偏好';
  @override
  String get settingsAppearance => '外觀';
  @override
  String get themeSystem => '跟隨系統';
  @override
  String get themeLight => '淺色';
  @override
  String get themeDark => '深色';
  @override
  String get settingsLanguage => '介面語言';
  @override
  String get settingsLanguageHint => '切換後介面文案與版面立即更新';
  @override
  String get settingsGame => '遊戲';
  @override
  String get defaultDifficulty => '預設難度';
  @override
  String get defaultDifficultyHint => '從入門頁或高階頁開始新對局時使用的難度，對局中可隨時切換';
  @override
  String get highlightSame => '高亮相同數字';
  @override
  String get highlightSameHint => '選取格子後，高亮棋盤上相同數字的格子';
  @override
  String get highlightPeers => '高亮關聯格';
  @override
  String get highlightPeersHint => '選取格子後，高亮同行 / 同列 / 同宮的關聯格';
  @override
  String get settingsData => '資料';
  @override
  String get clearBestTimes => '清空最佳紀錄';
  @override
  String get clearBestTimesHint => '清空全部最佳用時與最近通關紀錄，不影響解鎖進度';
  @override
  String get clearBestTimesConfirmTitle => '清空最佳紀錄？';
  @override
  String get clearBestTimesConfirmBody => '最佳用時與最近通關紀錄將被清空，且無法恢復。';
  @override
  String get resetProgress => '重置進度與紀錄';
  @override
  String get resetProgressHint => '清空解鎖進度、全部最佳紀錄和目前對局存檔，回到初始狀態';
  @override
  String get resetProgressConfirmTitle => '重置全部進度？';
  @override
  String get resetProgressConfirmBody => '通關進度、最佳紀錄和未完成的對局都將被清空，且無法恢復。';
  @override
  String get confirmClearAction => '清空';
  @override
  String get confirmResetAction => '重置';
  @override
  String get clearedBestToast => '已清空最佳紀錄';
  @override
  String get resetProgressToast => '已重置全部進度';
  @override
  String get settingsAbout => '關於';
  @override
  String get aboutDescription => '支援 4×4 / 6×6 / 9×9 宮格與多檔難度，完全離線執行，所有題目保證唯一解。';
  @override
  String get aboutVersion => '版本';
  @override
  String get trayVersion => '版本號';
  @override
  String get trayShowWindow => '顯示視窗';
  @override
  String get trayQuit => '退出';
  @override
  String get unlockCodeTitle => '輸入口令';
  @override
  String get unlockCodeHint => '輸入口令';
  @override
  String get unlockCodeAction => '確定';
  @override
  String get unlockCodeInvalid => '口令不正確';
  @override
  String get unlockCodeSuccess => '已解除全部限制';
  @override
  String get settingsFootnote => '所有資料只儲存在本機';
}

class _EnStrings extends AppStrings {
  const _EnStrings();

  @override
  String get appTitle => 'Magic Sudoku';
  @override
  String get navLearn => 'Learn';
  @override
  String get navAdvanced => 'Advanced';
  @override
  String get navRanking => 'Ranking';
  @override
  String get navSettings => 'Settings';

  @override
  String get welcomeTitle => 'Welcome to Magic Sudoku';
  @override
  String get welcomeSubtitle => 'Start with 4×4 and unlock 6×6 and 9×9';
  @override
  String get welcomeStep1Title => 'Digits and notes';
  @override
  String get welcomeStep1Desc =>
      'Tap a cell to enter a digit; press N to switch to notes mode and pencil in candidates.';
  @override
  String get welcomeStep2Title => 'Conflict highlights';
  @override
  String get welcomeStep2Desc =>
      'Duplicate digits in a row, column or box are highlighted in red.';
  @override
  String get welcomeStep3Title => 'Hint and undo';
  @override
  String get welcomeStep3Desc =>
      'Stuck? Press H for a hint, or U / Ctrl+Z to undo the last move.';
  @override
  String get welcomeStep4Title => 'Unlock more grids';
  @override
  String get welcomeStep4Desc =>
      'Finish 5 games of 4×4 to unlock 6×6, then 5 more to unlock 9×9.';
  @override
  String get welcomeGetStarted => 'Start playing';

  @override
  String get learnTitle => 'Learn';
  @override
  String get learnSubtitle =>
      'Start with 4×4 and unlock 6×6 and 9×9 by finishing 5 games';
  @override
  String get learnUnlockHint =>
      'Finish 5 games of the current grid to unlock the next one';
  @override
  String gridTitle(int size) => '$size×$size grid';
  @override
  String gridShapeHint(int size) => switch (size) {
    4 => '2×2 boxes · digits 1–4',
    6 => '2×3 boxes · digits 1–6',
    _ => '3×3 boxes · digits 1–9',
  };
  @override
  String get unlockedLabel => 'Unlocked';
  @override
  String get lockedLabel => 'Locked';
  @override
  String winsCount(int wins) => '$wins wins';
  @override
  String winsProgress(int wins, int need) => '$wins / $need wins';
  @override
  String unlockNeed(int prevSize, int need) =>
      'Finish $need games of $prevSize×$prevSize to unlock';
  @override
  String unlockRemaining(int remaining, int nextSize) =>
      '$remaining more to unlock $nextSize×$nextSize';
  @override
  String get allUnlocked => 'All grid sizes unlocked';
  @override
  String get inProgress => 'Game in progress';
  @override
  String get continueLabel => 'Continue';
  @override
  String get startLabel => 'Start';
  @override
  String get bestLabel => 'Best';
  @override
  String get learnTipsTitle => 'How to play';
  @override
  String get tipSelect => 'Tap a cell and pick a digit, or use the number keys';
  @override
  String get tipNotes =>
      'Press N to toggle notes mode and pencil in possible digits';
  @override
  String get tipHint =>
      'Press H for a hint: a random correct digit is filled in';
  @override
  String get tipUndo => 'Press U or Ctrl+Z to undo the last move';
  @override
  String get tipConflicts =>
      'Duplicate digits in a row, column or box are highlighted in red';
  @override
  String get tipSave =>
      'Your game is saved on this device and resumes when you come back';

  @override
  String difficultyLabel(Difficulty difficulty) => switch (difficulty) {
    Difficulty.easy => 'Easy',
    Difficulty.medium => 'Medium',
    Difficulty.hard => 'Hard',
    Difficulty.expert => 'Expert',
  };

  @override
  String gameTitle(int size) => '$size×$size Sudoku';
  @override
  String get timeLabel => 'Time';
  @override
  String get bestLabelShort => 'Best';
  @override
  String get emptyLabel => 'Empty';
  @override
  String get notesLabel => 'Notes';
  @override
  String get eraseLabel => 'Erase';
  @override
  String get hintLabel => 'Hint';
  @override
  String get undoLabel => 'Undo';
  @override
  String get restartLabel => 'Restart';
  @override
  String get newGameLabel => 'New game';
  @override
  String get backLabel => 'Back';
  @override
  String get notesModeOn => 'Notes mode: on';
  @override
  String get notesModeOff => 'Notes mode: off';
  @override
  String get notesModeTag => 'Notes mode';
  @override
  String get undoDone => 'Undid the last move';
  @override
  String get nothingToHint => 'Nothing left to hint';
  @override
  String get restartDone => 'Board reset to the original puzzle';
  @override
  String get solvedTitle => 'Puzzle solved!';
  @override
  String solvedTime(String time) => 'Time $time';
  @override
  String get solvedNewRecord => 'New best time!';
  @override
  String solvedCurrentBest(String best) => 'Current best $best';
  @override
  String solvedUnlock(int size) => '$size×$size grid unlocked!';
  @override
  String get playAgain => 'Play again';
  @override
  String get backToLearn => 'Back to Learn';
  @override
  String get keyboardHint =>
      'Arrows move · number keys fill · Backspace / 0 erase · N notes · H hint · U / Ctrl+Z undo';
  @override
  String get conflictHint =>
      'Duplicate digits in a row, column or box are highlighted in red';
  @override
  String get uniqueHint =>
      'Every puzzle has a unique solution — a wrong digit never locks the board, just change it';
  @override
  String get saveHint =>
      'Your game is saved on this device and resumes when you come back';
  @override
  String get confirmNewTitle => 'Start a new game?';
  @override
  String get confirmNewBody => 'The progress of the current game will be lost.';
  @override
  String get confirmRestartTitle => 'Restart this puzzle?';
  @override
  String get confirmRestartBody =>
      'Filled digits and notes will be cleared; the puzzle stays the same.';
  @override
  String get cancelLabel => 'Cancel';
  @override
  String get confirmNewAction => 'Start new game';
  @override
  String get confirmRestartAction => 'Restart';

  @override
  String get advancedTitle => 'Advanced';
  @override
  String get advancedSubtitle =>
      'Fourteen 9×9 variant modes with separate best times and saves';
  @override
  String variantName(SudokuVariant variant) => switch (variant) {
    SudokuVariant.killer => 'Killer Sudoku',
    SudokuVariant.product => 'Product Sudoku',
    SudokuVariant.sandwich => 'Sandwich Sudoku',
    SudokuVariant.arrow => 'Arrow Sudoku',
    SudokuVariant.diagonal => 'Diagonal Sudoku',
    SudokuVariant.jigsaw => 'Jigsaw Sudoku',
    SudokuVariant.thermo => 'Thermo Sudoku',
    SudokuVariant.antiKnight => 'Anti-Knight Sudoku',
    SudokuVariant.antiKing => 'Anti-King Sudoku',
    SudokuVariant.nonConsecutive => 'Non-consecutive Sudoku',
    SudokuVariant.kropki => 'Kropki Sudoku',
    SudokuVariant.vx => 'V/X Sudoku',
    SudokuVariant.germanWhisper => 'German Whisper Sudoku',
    SudokuVariant.mixed => 'Mixed Sudoku',
  };
  @override
  String variantDesc(SudokuVariant variant) => switch (variant) {
    SudokuVariant.killer =>
      'Digits in each dashed cage sum to its top-left target',
    SudokuVariant.product =>
      'Digits in each dashed cage multiply to its top-left target',
    SudokuVariant.sandwich =>
      'Edge clues give the sum of digits between 1 and 9 in that row or column',
    SudokuVariant.arrow =>
      'A circle digit equals the sum of digits along its arrow',
    SudokuVariant.diagonal =>
      'Both main diagonals must also contain 1–9 without repeats',
    SudokuVariant.jigsaw =>
      'Nine irregular connected regions replace the 3×3 boxes, each with 1–9',
    SudokuVariant.thermo => 'Digits strictly increase from the bulb to the tip along each thermo line',
    SudokuVariant.antiKnight =>
      'Identical digits cannot be a knight’s move apart',
    SudokuVariant.antiKing => 'Identical digits cannot touch, even diagonally',
    SudokuVariant.nonConsecutive =>
      'Orthogonally adjacent cells cannot hold consecutive digits',
    SudokuVariant.kropki => 'White dots join digits differing by 1; black dots join double/half pairs',
    SudokuVariant.vx =>
      'V marks adjacent digits summing to 5; X marks digits summing to 10',
    SudokuVariant.germanWhisper =>
      'Adjacent digits on a whisper line differ by at least 5',
    SudokuVariant.mixed => 'Killer cages, thermometers, arrows and anti-knight rules combined — difficulty multiplies',
  };

  @override
  String get battleMode => 'Battle Mode';
  @override
  String get battleButton => 'Battle';
  @override
  String get battleSetupTitle => 'Battle Setup';
  @override
  String get battleSetupHint =>
      'Two players share this tablet and race on the same puzzle with separate timers and step counts.';
  @override
  String get battleDifficulty => 'Battle Difficulty';
  @override
  String battlePlayer(int player) => 'Player $player';
  @override
  String get battleColorHint => 'Pick an accent color for your board';
  @override
  String get battleColorsTitle => 'Battle Colors';
  @override
  String get battleColorsHint =>
      'Set the board accent colors for Player 1 and Player 2 in local two-player battles';
  @override
  String get battleStartAction => 'Start Battle';
  @override
  String get battleLoading => 'Generating battle puzzle…';
  @override
  String get battleStepsLabel => 'Steps';
  @override
  String get battleCompletedWaiting => 'Finished — waiting for opponent';
  @override
  String battleStatLine(String time, int steps) => 'Time $time · $steps steps';
  @override
  String get battleResultTitle => 'Battle Over';
  @override
  String battleWinner(String player) => '$player wins!';
  @override
  String get battleTie => 'Draw!';
  @override
  String get battleWinReasonTime => 'Faster time';
  @override
  String get battleWinReasonSteps => 'Same time, fewer steps';
  @override
  String get battleTieReason => 'Both players have the same time and steps';
  @override
  String get battleWinReasonFirst => 'Finished first';
  @override
  String get battleAgain => 'Play Again';
  @override
  String get battleExitTitle => 'Leave battle?';
  @override
  String get battleExitBody => 'Current battle progress will not be saved.';
  @override
  String get battleExitAction => 'Leave';
  @override
  String get battleDebugEnabled => 'Battle debug mode enabled';

  @override
  String get rankingTitle => 'Ranking';
  @override
  String get rankingSubtitle => 'Personal bests and progress on this device';
  @override
  String get bestTimesTitle => 'Best times';
  @override
  String get variantBestTimesTitle => 'Advanced best times';
  @override
  String get progressTitle => 'Unlock progress';
  @override
  String get recentTitle => 'Recent wins';
  @override
  String get noRecords => 'No wins yet — go finish your first puzzle!';
  @override
  String get noBestLabel => 'Not solved yet';
  @override
  String totalWins(int count) => '$count total wins';
  @override
  String get localOnlyNote => 'All records are stored on this device only';

  @override
  String get settingsTitle => 'Settings';
  @override
  String get settingsSubtitle => 'Appearance, language and game preferences';
  @override
  String get settingsAppearance => 'Appearance';
  @override
  String get themeSystem => 'System';
  @override
  String get themeLight => 'Light';
  @override
  String get themeDark => 'Dark';
  @override
  String get settingsLanguage => 'Language';
  @override
  String get settingsLanguageHint =>
      'Texts and layout update immediately after switching';
  @override
  String get settingsGame => 'Game';
  @override
  String get defaultDifficulty => 'Default difficulty';
  @override
  String get defaultDifficultyHint =>
      'Used when starting a new game from Learn or Advanced; you can change it in game';
  @override
  String get highlightSame => 'Highlight matching digits';
  @override
  String get highlightSameHint =>
      'Highlight every cell holding the same digit as the selected cell';
  @override
  String get highlightPeers => 'Highlight peers';
  @override
  String get highlightPeersHint =>
      'Highlight the row, column and box peers of the selected cell';
  @override
  String get settingsData => 'Data';
  @override
  String get clearBestTimes => 'Clear best times';
  @override
  String get clearBestTimesHint =>
      'Clear all best times and recent wins; unlock progress is kept';
  @override
  String get clearBestTimesConfirmTitle => 'Clear best times?';
  @override
  String get clearBestTimesConfirmBody =>
      'Best times and recent wins will be cleared and cannot be restored.';
  @override
  String get resetProgress => 'Reset progress and records';
  @override
  String get resetProgressHint =>
      'Clear unlock progress, all records and saved games, returning to the initial state';
  @override
  String get resetProgressConfirmTitle => 'Reset all progress?';
  @override
  String get resetProgressConfirmBody =>
      'Win progress, best times and unfinished games will be cleared and cannot be restored.';
  @override
  String get confirmClearAction => 'Clear';
  @override
  String get confirmResetAction => 'Reset';
  @override
  String get clearedBestToast => 'Best times cleared';
  @override
  String get resetProgressToast => 'All progress reset';
  @override
  String get settingsAbout => 'About';
  @override
  String get aboutDescription =>
      'A Sudoku app supporting 4×4 / 6×6 / 9×9 grids and four difficulty levels. Runs fully offline with a unique solution for every puzzle.';
  @override
  String get aboutVersion => 'Version';
  @override
  String get trayVersion => 'Version';
  @override
  String get trayShowWindow => 'Show Window';
  @override
  String get trayQuit => 'Quit';
  @override
  String get unlockCodeTitle => 'Enter code';
  @override
  String get unlockCodeHint => 'Enter code';
  @override
  String get unlockCodeAction => 'Confirm';
  @override
  String get unlockCodeInvalid => 'Incorrect code';
  @override
  String get unlockCodeSuccess => 'All restrictions removed';
  @override
  String get settingsFootnote => 'All data stays on this device';
}

class _JaStrings extends AppStrings {
  const _JaStrings();

  @override
  String get appTitle => 'マジック数独';
  @override
  String get navLearn => '入門';
  @override
  String get navAdvanced => '上級';
  @override
  String get navRanking => 'ランキング';
  @override
  String get navSettings => '設定';

  @override
  String get welcomeTitle => 'マジック数独へようこそ';
  @override
  String get welcomeSubtitle => '4×4 から始めて 6×6・9×9 を解放';
  @override
  String get welcomeStep1Title => '数字とメモ';
  @override
  String get welcomeStep1Desc => 'マスをタップして数字を入力。N でメモモードに切り替え候補を記録できます。';
  @override
  String get welcomeStep2Title => '重複のハイライト';
  @override
  String get welcomeStep2Desc => '行・列・ボックス内で重複した数字は赤く表示されます。';
  @override
  String get welcomeStep3Title => 'ヒントと戻す';
  @override
  String get welcomeStep3Desc => '行き詰まったら H でヒント、U / Ctrl+Z で 1 手戻せます。';
  @override
  String get welcomeStep4Title => '盤面の解放';
  @override
  String get welcomeStep4Desc => '4×4 を 5 回クリアで 6×6、さらに 5 回で 9×9 が解放されます。';
  @override
  String get welcomeGetStarted => 'はじめる';

  @override
  String get learnTitle => '入門';
  @override
  String get learnSubtitle => '4×4 から始めて、5 回クリアするごとに 6×6・9×9 を解放';
  @override
  String get learnUnlockHint => '現在の盤面を 5 回クリアすると次の盤面が解放されます';
  @override
  String gridTitle(int size) => '$size×$size 盤面';
  @override
  String gridShapeHint(int size) => switch (size) {
    4 => '2×2 ボックス · 1〜4 を記入',
    6 => '2 行 3 列ボックス · 1〜6 を記入',
    _ => '3×3 ボックス · 1〜9 を記入',
  };
  @override
  String get unlockedLabel => '解放済み';
  @override
  String get lockedLabel => '未解放';
  @override
  String winsCount(int wins) => 'クリア $wins 回';
  @override
  String winsProgress(int wins, int need) => 'クリア $wins / $need 回';
  @override
  String unlockNeed(int prevSize, int need) =>
      '$prevSize×$prevSize を $need 回クリアで解放';
  @override
  String unlockRemaining(int remaining, int nextSize) =>
      'あと $remaining 回で $nextSize×$nextSize を解放';
  @override
  String get allUnlocked => 'すべての盤面が解放されました';
  @override
  String get inProgress => '進行中の対局があります';
  @override
  String get continueLabel => '続ける';
  @override
  String get startLabel => '開始';
  @override
  String get bestLabel => 'ベスト';
  @override
  String get learnTipsTitle => '遊び方';
  @override
  String get tipSelect => 'マスをタップして数字を入力、または数字キーで入力';
  @override
  String get tipNotes => 'N でメモモードを切替、候補の数字を記録';
  @override
  String get tipHint => 'H でヒント：空きマスに正しい数字を 1 つ入力';
  @override
  String get tipUndo => 'U または Ctrl+Z で 1 手戻す';
  @override
  String get tipConflicts => '行・列・ボックス内の重複数字は赤く表示されます';
  @override
  String get tipSave => '対局はこの端末に保存され、次回続きから再開できます';

  @override
  String difficultyLabel(Difficulty difficulty) => switch (difficulty) {
    Difficulty.easy => 'かんたん',
    Difficulty.medium => 'ふつう',
    Difficulty.hard => 'むずかしい',
    Difficulty.expert => 'エキスパート',
  };

  @override
  String gameTitle(int size) => '$size×$size 数独';
  @override
  String get timeLabel => '時間';
  @override
  String get bestLabelShort => 'ベスト';
  @override
  String get emptyLabel => '残りマス';
  @override
  String get notesLabel => 'メモ';
  @override
  String get eraseLabel => '消去';
  @override
  String get hintLabel => 'ヒント';
  @override
  String get undoLabel => '戻す';
  @override
  String get restartLabel => 'やり直す';
  @override
  String get newGameLabel => '新しいゲーム';
  @override
  String get backLabel => '戻る';
  @override
  String get notesModeOn => 'メモモード: オン';
  @override
  String get notesModeOff => 'メモモード: オフ';
  @override
  String get notesModeTag => 'メモモード';
  @override
  String get undoDone => '1 手戻しました';
  @override
  String get nothingToHint => 'ヒントできるマスがありません';
  @override
  String get restartDone => '初期の問題に戻しました';
  @override
  String get solvedTitle => 'クリアおめでとう！';
  @override
  String solvedTime(String time) => '時間 $time';
  @override
  String get solvedNewRecord => 'ベスト記録を更新しました！';
  @override
  String solvedCurrentBest(String best) => '現在のベスト $best';
  @override
  String solvedUnlock(int size) => '$size×$size 盤面を解放しました！';
  @override
  String get playAgain => 'もう一局';
  @override
  String get backToLearn => '入門に戻る';
  @override
  String get keyboardHint =>
      '矢印キーで移動 · 数字キーで入力 · Backspace / 0 で消去 · N メモ · H ヒント · U / Ctrl+Z 戻す';
  @override
  String get conflictHint => '行・列・ボックス内の重複数字は赤く表示されます';
  @override
  String get uniqueHint => 'すべての問題は唯一解です。間違えても詰まらず、いつでも直せます';
  @override
  String get saveHint => '対局はこの端末に保存され、次回続きから再開できます';
  @override
  String get confirmNewTitle => '新しいゲームを開始しますか？';
  @override
  String get confirmNewBody => '現在の対局の進行状況は破棄されます。';
  @override
  String get confirmRestartTitle => 'やり直しますか？';
  @override
  String get confirmRestartBody => '入力した数字とメモは消去され、問題はそのままです。';
  @override
  String get cancelLabel => 'キャンセル';
  @override
  String get confirmNewAction => '新しいゲーム';
  @override
  String get confirmRestartAction => 'やり直す';

  @override
  String get advancedTitle => '上級';
  @override
  String get advancedSubtitle => '14 種類の 9×9 バリエーション。ベストタイムや続きからも個別に保存されます';
  @override
  String variantName(SudokuVariant variant) => switch (variant) {
    SudokuVariant.killer => 'キラー数独',
    SudokuVariant.product => '積算数独',
    SudokuVariant.sandwich => 'サンドイッチ数独',
    SudokuVariant.arrow => 'アロー数独',
    SudokuVariant.diagonal => '対角線数独',
    SudokuVariant.jigsaw => 'ジグソー数独',
    SudokuVariant.thermo => 'サーモ数独',
    SudokuVariant.antiKnight => 'アンチナイト数独',
    SudokuVariant.antiKing => 'アンチキング数独',
    SudokuVariant.nonConsecutive => '連続数独',
    SudokuVariant.kropki => 'クロプキ数独',
    SudokuVariant.vx => 'V/X 数独',
    SudokuVariant.germanWhisper => 'ジャーマンウィスパー数独',
    SudokuVariant.mixed => 'ミックス数独',
  };
  @override
  String variantDesc(SudokuVariant variant) => switch (variant) {
    SudokuVariant.killer => '点線のケージ内の数字の合計が左上のターゲット値と一致します',
    SudokuVariant.product => '点線のケージ内の数字の積が左上のターゲット値と一致します',
    SudokuVariant.sandwich => '端の数字は、その行 / 列で 1 と 9 に挟まれた数字の合計です',
    SudokuVariant.arrow => '丸の中の数字は、矢印が通るマスの数字の合計と一致します',
    SudokuVariant.diagonal => '2 本の主対角線にも 1〜9 が重複なく入ります',
    SudokuVariant.jigsaw => '9 個の不規則な連結領域が 3×3 ボックスを置き換え、各領域に 1〜9 が入ります',
    SudokuVariant.thermo => '温度計ラインの数字は丸から先端に向かって必ず大きくなります',
    SudokuVariant.antiKnight => 'ナイトの動きで移動できる位置に同じ数字は入れられません',
    SudokuVariant.antiKing => '斜めを含む隣接マスに同じ数字は入れられません',
    SudokuVariant.nonConsecutive => '上下左右に隣り合うマスの数字は 1 違いになってはいけません',
    SudokuVariant.kropki => '白い点の両側は差が 1、黒い点の両側は 2 倍の関係です',
    SudokuVariant.vx => 'V は両側の和が 5、X は両側の和が 10 になる印です',
    SudokuVariant.germanWhisper => 'ささやきライン上の隣接マスは数字の差が 5 以上です',
    SudokuVariant.mixed => 'キラー籠・温度計・矢印・アンチナイトを同時に適用。推論の難しさが何倍にもなります',
  };

  @override
  String get battleMode => '対戦モード';
  @override
  String get battleButton => '対戦';
  @override
  String get battleSetupTitle => '対戦設定';
  @override
  String get battleSetupHint => '同じタブレットで同じ問題に挑み、タイムと手数を個別に記録します。';
  @override
  String get battleDifficulty => '対戦難易度';
  @override
  String battlePlayer(int player) => 'プレイヤー $player';
  @override
  String get battleColorHint => '盤面のアクセントカラーを選択';
  @override
  String get battleColorsTitle => '対戦カラー';
  @override
  String get battleColorsHint => 'ローカル対戦時のプレイヤー1・2の盤面アクセントカラーを設定';
  @override
  String get battleStartAction => '対戦開始';
  @override
  String get battleLoading => '対戦問題を生成中…';
  @override
  String get battleStepsLabel => '手数';
  @override
  String get battleCompletedWaiting => '完了・相手を待っています';
  @override
  String battleStatLine(String time, int steps) => 'タイム $time · 手数 $steps';
  @override
  String get battleResultTitle => '対戦終了';
  @override
  String battleWinner(String player) => '$player の勝ち！';
  @override
  String get battleTie => '引き分け！';
  @override
  String get battleWinReasonTime => 'タイムが短い';
  @override
  String get battleWinReasonSteps => 'タイムが同じで手数が少ない';
  @override
  String get battleTieReason => '両者のタイムと手数が同じ';
  @override
  String get battleWinReasonFirst => '最初に完成';
  @override
  String get battleAgain => 'もう一度';
  @override
  String get battleExitTitle => '対戦を終了しますか？';
  @override
  String get battleExitBody => '現在の対戦進行は保存されません。';
  @override
  String get battleExitAction => '終了';
  @override
  String get battleDebugEnabled => '対戦デバッグモードを有効にしました';

  @override
  String get rankingTitle => 'ランキング';
  @override
  String get rankingSubtitle => 'この端末のベスト記録と進行状況';
  @override
  String get bestTimesTitle => 'ベストタイム';
  @override
  String get variantBestTimesTitle => '上級ベストタイム';
  @override
  String get progressTitle => '解放状況';
  @override
  String get recentTitle => '最近のクリア';
  @override
  String get noRecords => 'まだクリア記録がありません。まず 1 局クリアしましょう';
  @override
  String get noBestLabel => '未クリア';
  @override
  String totalWins(int count) => '累計クリア $count 回';
  @override
  String get localOnlyNote => '記録はこの端末にのみ保存されます';

  @override
  String get settingsTitle => '設定';
  @override
  String get settingsSubtitle => '外観・言語・ゲーム設定';
  @override
  String get settingsAppearance => '外観';
  @override
  String get themeSystem => 'システム';
  @override
  String get themeLight => 'ライト';
  @override
  String get themeDark => 'ダーク';
  @override
  String get settingsLanguage => '表示言語';
  @override
  String get settingsLanguageHint => '切り替えると文言とレイアウトがすぐ更新されます';
  @override
  String get settingsGame => 'ゲーム';
  @override
  String get defaultDifficulty => 'デフォルト難易度';
  @override
  String get defaultDifficultyHint => '入門または上級から新しいゲームを始めるときの難易度。対局中も変更可能';
  @override
  String get highlightSame => '同じ数字をハイライト';
  @override
  String get highlightSameHint => 'マスを選ぶと、同じ数字のマスをまとめてハイライト';
  @override
  String get highlightPeers => '関連マスをハイライト';
  @override
  String get highlightPeersHint => 'マスを選ぶと、同じ行・列・ボックスのマスをハイライト';
  @override
  String get settingsData => 'データ';
  @override
  String get clearBestTimes => 'ベスト記録を消去';
  @override
  String get clearBestTimesHint => 'ベストタイムと最近のクリア記録を消去（解放状況は維持）';
  @override
  String get clearBestTimesConfirmTitle => 'ベスト記録を消去しますか？';
  @override
  String get clearBestTimesConfirmBody => 'ベストタイムと最近のクリア記録は消去され、元に戻せません。';
  @override
  String get resetProgress => '進行状況と記録をリセット';
  @override
  String get resetProgressHint => '解放状況・全記録・保存中の対局を消去して初期状態に戻す';
  @override
  String get resetProgressConfirmTitle => 'すべての進行状況をリセットしますか？';
  @override
  String get resetProgressConfirmBody => 'クリア状況・ベスト記録・未完了の対局はすべて消去され、元に戻せません。';
  @override
  String get confirmClearAction => '消去';
  @override
  String get confirmResetAction => 'リセット';
  @override
  String get clearedBestToast => 'ベスト記録を消去しました';
  @override
  String get resetProgressToast => 'すべての進行状況をリセットしました';
  @override
  String get settingsAbout => 'このアプリについて';
  @override
  String get aboutDescription =>
      '4×4 / 6×6 / 9×9 盤面と 4 段階の難易度に対応した数独アプリ。完全オフラインで動作します。すべての問題は唯一解です。';
  @override
  String get aboutVersion => 'バージョン';
  @override
  String get trayVersion => 'バージョン';
  @override
  String get trayShowWindow => 'ウィンドウを表示';
  @override
  String get trayQuit => '終了';
  @override
  String get unlockCodeTitle => 'コードを入力';
  @override
  String get unlockCodeHint => 'コードを入力';
  @override
  String get unlockCodeAction => '確認';
  @override
  String get unlockCodeInvalid => 'コードが正しくありません';
  @override
  String get unlockCodeSuccess => 'すべての制限を解除しました';
  @override
  String get settingsFootnote => 'すべてのデータはこの端末にのみ保存されます';
}

class _EsStrings extends AppStrings {
  const _EsStrings();

  @override
  String get appTitle => 'Magic Sudoku';
  @override
  String get navLearn => 'Aprender';
  @override
  String get navAdvanced => 'Avanzado';
  @override
  String get navRanking => 'Ranking';
  @override
  String get navSettings => 'Ajustes';

  @override
  String get welcomeTitle => 'Bienvenido a Magic Sudoku';
  @override
  String get welcomeSubtitle => 'Empieza con 4×4 y desbloquea 6×6 y 9×9';
  @override
  String get welcomeStep1Title => 'Números y notas';
  @override
  String get welcomeStep1Desc =>
      'Toca una casilla para escribir un número; pulsa N para activar las notas y anotar candidatos.';
  @override
  String get welcomeStep2Title => 'Conflictos resaltados';
  @override
  String get welcomeStep2Desc =>
      'Los números repetidos en fila, columna o caja se marcan en rojo.';
  @override
  String get welcomeStep3Title => 'Pista y deshacer';
  @override
  String get welcomeStep3Desc =>
      '¿Atascado? Pulsa H para una pista o U / Ctrl+Z para deshacer.';
  @override
  String get welcomeStep4Title => 'Desbloquea más tableros';
  @override
  String get welcomeStep4Desc =>
      'Completa 5 partidas de 4×4 para desbloquear 6×6 y otras 5 para 9×9.';
  @override
  String get welcomeGetStarted => 'Empezar a jugar';

  @override
  String get learnTitle => 'Aprender';
  @override
  String get learnSubtitle =>
      'Empieza con 4×4 y desbloquea 6×6 y 9×9 completando 5 partidas';
  @override
  String get learnUnlockHint =>
      'Completa 5 partidas del tablero actual para desbloquear el siguiente';
  @override
  String gridTitle(int size) => 'Tablero $size×$size';
  @override
  String gridShapeHint(int size) => switch (size) {
    4 => 'Cajas 2×2 · dígitos 1–4',
    6 => 'Cajas 2×3 · dígitos 1–6',
    _ => 'Cajas 3×3 · dígitos 1–9',
  };
  @override
  String get unlockedLabel => 'Desbloqueado';
  @override
  String get lockedLabel => 'Bloqueado';
  @override
  String winsCount(int wins) => '$wins victorias';
  @override
  String winsProgress(int wins, int need) => '$wins / $need victorias';
  @override
  String unlockNeed(int prevSize, int need) =>
      'Completa $need partidas de $prevSize×$prevSize para desbloquear';
  @override
  String unlockRemaining(int remaining, int nextSize) =>
      'Faltan $remaining para desbloquear $nextSize×$nextSize';
  @override
  String get allUnlocked => 'Todos los tableros desbloqueados';
  @override
  String get inProgress => 'Partida en curso';
  @override
  String get continueLabel => 'Continuar';
  @override
  String get startLabel => 'Empezar';
  @override
  String get bestLabel => 'Mejor';
  @override
  String get learnTipsTitle => 'Cómo jugar';
  @override
  String get tipSelect =>
      'Toca una casilla y elige un número, o usa las teclas numéricas';
  @override
  String get tipNotes =>
      'Pulsa N para activar las notas y anotar números posibles';
  @override
  String get tipHint =>
      'Pulsa H para una pista: se rellena una casilla con el número correcto';
  @override
  String get tipUndo => 'Pulsa U o Ctrl+Z para deshacer el último movimiento';
  @override
  String get tipConflicts =>
      'Los números repetidos en fila, columna o caja se marcan en rojo';
  @override
  String get tipSave =>
      'La partida se guarda en este dispositivo y continúa donde la dejaste';

  @override
  String difficultyLabel(Difficulty difficulty) => switch (difficulty) {
    Difficulty.easy => 'Fácil',
    Difficulty.medium => 'Medio',
    Difficulty.hard => 'Difícil',
    Difficulty.expert => 'Experto',
  };

  @override
  String gameTitle(int size) => 'Sudoku $size×$size';
  @override
  String get timeLabel => 'Tiempo';
  @override
  String get bestLabelShort => 'Mejor';
  @override
  String get emptyLabel => 'Vacías';
  @override
  String get notesLabel => 'Notas';
  @override
  String get eraseLabel => 'Borrar';
  @override
  String get hintLabel => 'Pista';
  @override
  String get undoLabel => 'Deshacer';
  @override
  String get restartLabel => 'Reiniciar';
  @override
  String get newGameLabel => 'Nueva partida';
  @override
  String get backLabel => 'Volver';
  @override
  String get notesModeOn => 'Modo notas: activado';
  @override
  String get notesModeOff => 'Modo notas: desactivado';
  @override
  String get notesModeTag => 'Modo notas';
  @override
  String get undoDone => 'Último movimiento deshecho';
  @override
  String get nothingToHint => 'No hay casillas para dar pista';
  @override
  String get restartDone => 'Tablero restablecido al puzzle original';
  @override
  String get solvedTitle => '¡Puzzle resuelto!';
  @override
  String solvedTime(String time) => 'Tiempo $time';
  @override
  String get solvedNewRecord => '¡Nuevo mejor tiempo!';
  @override
  String solvedCurrentBest(String best) => 'Mejor actual $best';
  @override
  String solvedUnlock(int size) => '¡Tablero $size×$size desbloqueado!';
  @override
  String get playAgain => 'Jugar otra vez';
  @override
  String get backToLearn => 'Volver a Aprender';
  @override
  String get keyboardHint =>
      'Flechas mover · números rellenar · Backspace / 0 borrar · N notas · H pista · U / Ctrl+Z deshacer';
  @override
  String get conflictHint =>
      'Los números repetidos en fila, columna o caja se marcan en rojo';
  @override
  String get uniqueHint =>
      'Todos los puzzles tienen solución única: un número incorrecto no bloquea el tablero';
  @override
  String get saveHint =>
      'La partida se guarda en este dispositivo y continúa donde la dejaste';
  @override
  String get confirmNewTitle => '¿Empezar una nueva partida?';
  @override
  String get confirmNewBody => 'Se perderá el progreso de la partida actual.';
  @override
  String get confirmRestartTitle => '¿Reiniciar este puzzle?';
  @override
  String get confirmRestartBody =>
      'Se borrarán los números y notas introducidos; el puzzle no cambia.';
  @override
  String get cancelLabel => 'Cancelar';
  @override
  String get confirmNewAction => 'Nueva partida';
  @override
  String get confirmRestartAction => 'Reiniciar';

  @override
  String get advancedTitle => 'Avanzado';
  @override
  String get advancedSubtitle =>
      'Catorce variantes 9×9 con mejores tiempos y partidas guardadas propias';
  @override
  String variantName(SudokuVariant variant) => switch (variant) {
    SudokuVariant.killer => 'Sudoku Killer',
    SudokuVariant.product => 'Sudoku Producto',
    SudokuVariant.sandwich => 'Sudoku Sándwich',
    SudokuVariant.arrow => 'Sudoku Flecha',
    SudokuVariant.diagonal => 'Sudoku Diagonal',
    SudokuVariant.jigsaw => 'Sudoku Jigsaw',
    SudokuVariant.thermo => 'Sudoku Termo',
    SudokuVariant.antiKnight => 'Sudoku Anti-Caballo',
    SudokuVariant.antiKing => 'Sudoku Anti-Rey',
    SudokuVariant.nonConsecutive => 'Sudoku No Consecutivo',
    SudokuVariant.kropki => 'Sudoku Kropki',
    SudokuVariant.vx => 'Sudoku V/X',
    SudokuVariant.germanWhisper => 'Sudoku Susurro Alemán',
    SudokuVariant.mixed => 'Sudoku Mixto',
  };
  @override
  String variantDesc(SudokuVariant variant) => switch (variant) {
    SudokuVariant.killer => 'Los números de cada jaula discontinua suman el objetivo de arriba a la izquierda',
    SudokuVariant.product => 'Los números de cada jaula discontinua multiplican el objetivo de arriba a la izquierda',
    SudokuVariant.sandwich => 'Las pistas del borde dan la suma entre el 1 y el 9 en esa fila o columna',
    SudokuVariant.arrow =>
      'El número del círculo es la suma de los números a lo largo de su flecha',
    SudokuVariant.diagonal =>
      'Las dos diagonales principales también deben contener 1–9 sin repetir',
    SudokuVariant.jigsaw => 'Nueve regiones conectadas irregulares sustituyen a las cajas 3×3, cada una con 1–9',
    SudokuVariant.thermo =>
      'Los números aumentan estrictamente del bulbo a la punta en cada termo',
    SudokuVariant.antiKnight =>
      'Dos números iguales no pueden estar a un salto de caballo',
    SudokuVariant.antiKing =>
      'Dos números iguales no pueden tocarse, ni siquiera en diagonal',
    SudokuVariant.nonConsecutive =>
      'Las casillas adyacentes en línea no pueden tener números consecutivos',
    SudokuVariant.kropki =>
      'Punto blanco: diferencia 1; punto negro: uno es el doble del otro',
    SudokuVariant.vx =>
      'La V indica suma 5 entre dos casillas; la X indica suma 10',
    SudokuVariant.germanWhisper =>
      'En una línea de susurro, los números adyacentes difieren al menos 5',
    SudokuVariant.mixed => 'Combina jaulas asesinas, termómetros, flechas y anti-caballo: la dificultad se multiplica',
  };

  @override
  String get battleMode => 'Modo batalla';
  @override
  String get battleButton => 'Batalla';
  @override
  String get battleSetupTitle => 'Ajustes de batalla';
  @override
  String get battleSetupHint =>
      'Dos jugadores comparten esta tableta y compiten con el mismo puzzle, con tiempo y pasos independientes.';
  @override
  String get battleDifficulty => 'Dificultad de batalla';
  @override
  String battlePlayer(int player) => 'Jugador $player';
  @override
  String get battleColorHint => 'Elige un color de acento para tu tablero';
  @override
  String get battleColorsTitle => 'Colores de batalla';
  @override
  String get battleColorsHint =>
      'Define los colores de acento del Jugador 1 y el Jugador 2 en las batallas locales';
  @override
  String get battleStartAction => 'Iniciar batalla';
  @override
  String get battleLoading => 'Generando puzzle de batalla…';
  @override
  String get battleStepsLabel => 'Pasos';
  @override
  String get battleCompletedWaiting => 'Terminado — esperando al rival';
  @override
  String battleStatLine(String time, int steps) =>
      'Tiempo $time · $steps pasos';
  @override
  String get battleResultTitle => 'Fin de la batalla';
  @override
  String battleWinner(String player) => '¡Gana $player!';
  @override
  String get battleTie => '¡Empate!';
  @override
  String get battleWinReasonTime => 'Menos tiempo';
  @override
  String get battleWinReasonSteps => 'Mismo tiempo, menos pasos';
  @override
  String get battleTieReason =>
      'Ambos jugadores tienen el mismo tiempo y los mismos pasos';
  @override
  String get battleWinReasonFirst => 'Terminó primero';
  @override
  String get battleAgain => 'Otra vez';
  @override
  String get battleExitTitle => '¿Salir de la batalla?';
  @override
  String get battleExitBody =>
      'El progreso de la batalla actual no se guardará.';
  @override
  String get battleExitAction => 'Salir';
  @override
  String get battleDebugEnabled => 'Modo de depuración de batalla activado';

  @override
  String get rankingTitle => 'Ranking';
  @override
  String get rankingSubtitle => 'Mejores marcas y progreso en este dispositivo';
  @override
  String get bestTimesTitle => 'Mejores tiempos';
  @override
  String get variantBestTimesTitle => 'Mejores tiempos avanzados';
  @override
  String get progressTitle => 'Progreso de desbloqueo';
  @override
  String get recentTitle => 'Victorias recientes';
  @override
  String get noRecords => 'Aún no hay victorias: ¡completa tu primer puzzle!';
  @override
  String get noBestLabel => 'Sin resolver';
  @override
  String totalWins(int count) => '$count victorias en total';
  @override
  String get localOnlyNote =>
      'Todos los registros se guardan solo en este dispositivo';

  @override
  String get settingsTitle => 'Ajustes';
  @override
  String get settingsSubtitle => 'Apariencia, idioma y preferencias de juego';
  @override
  String get settingsAppearance => 'Apariencia';
  @override
  String get themeSystem => 'Sistema';
  @override
  String get themeLight => 'Claro';
  @override
  String get themeDark => 'Oscuro';
  @override
  String get settingsLanguage => 'Idioma';
  @override
  String get settingsLanguageHint =>
      'Los textos y el diseño se actualizan al instante';
  @override
  String get settingsGame => 'Juego';
  @override
  String get defaultDifficulty => 'Dificultad predeterminada';
  @override
  String get defaultDifficultyHint =>
      'Se usa al iniciar una partida desde Aprender o Avanzado; se puede cambiar en juego';
  @override
  String get highlightSame => 'Resaltar números iguales';
  @override
  String get highlightSameHint =>
      'Resalta las casillas con el mismo número que la casilla seleccionada';
  @override
  String get highlightPeers => 'Resaltar casillas relacionadas';
  @override
  String get highlightPeersHint =>
      'Resalta las casillas de la misma fila, columna y caja';
  @override
  String get settingsData => 'Datos';
  @override
  String get clearBestTimes => 'Borrar mejores tiempos';
  @override
  String get clearBestTimesHint =>
      'Borra todos los mejores tiempos y victorias recientes; no afecta al desbloqueo';
  @override
  String get clearBestTimesConfirmTitle => '¿Borrar mejores tiempos?';
  @override
  String get clearBestTimesConfirmBody =>
      'Los mejores tiempos y las victorias recientes se borrarán y no se podrán recuperar.';
  @override
  String get resetProgress => 'Restablecer progreso y registros';
  @override
  String get resetProgressHint =>
      'Borra el desbloqueo, todos los registros y las partidas guardadas, volviendo al estado inicial';
  @override
  String get resetProgressConfirmTitle => '¿Restablecer todo el progreso?';
  @override
  String get resetProgressConfirmBody =>
      'El progreso, los mejores tiempos y las partidas sin terminar se borrarán y no se podrán recuperar.';
  @override
  String get confirmClearAction => 'Borrar';
  @override
  String get confirmResetAction => 'Restablecer';
  @override
  String get clearedBestToast => 'Mejores tiempos borrados';
  @override
  String get resetProgressToast => 'Todo el progreso restablecido';
  @override
  String get settingsAbout => 'Acerca de';
  @override
  String get aboutDescription =>
      'Aplicación de sudoku compatible con tableros 4×4 / 6×6 / 9×9 y cuatro niveles de dificultad. Funciona sin conexión y todos los puzzles tienen solución única.';
  @override
  String get aboutVersion => 'Versión';
  @override
  String get trayVersion => 'Versión';
  @override
  String get trayShowWindow => 'Mostrar ventana';
  @override
  String get trayQuit => 'Salir';
  @override
  String get unlockCodeTitle => 'Ingresar código';
  @override
  String get unlockCodeHint => 'Ingresa el código';
  @override
  String get unlockCodeAction => 'Confirmar';
  @override
  String get unlockCodeInvalid => 'Código incorrecto';
  @override
  String get unlockCodeSuccess => 'Todas las restricciones fueron eliminadas';
  @override
  String get settingsFootnote =>
      'Todos los datos se guardan solo en este dispositivo';
}
