# 知拾后续工作与交接说明

本文用于换电脑后继续开发，记录当前项目状态、已知问题、优化方向和推荐工作顺序。

## 当前状态

- 项目类型：Flutter 离线本地刷题 App。
- 数据层：SQLite，本地离线存储，不依赖服务器。
- 已实现模块：题库导入/导出、题目 CRUD、练习模式、错题本、学习统计、个人中心、备份恢复、引导页。
- UI 状态：已按 Material 3 重新设计，主色为 `#8B5CF6`，辅助色为 `#EC4899`，背景为 `#FDF5F9`。
- 滚动体验：已全局关闭 Android overscroll 拉伸/发光效果，并降低列表卡片阴影开销。
- APK 产物：`build/app/outputs/flutter-apk/app-release.apk`。
- 预览截图：`screenshots/zhishi-ui-polished-*.png`。

## 关键文件

- `lib/config/colors.dart`：颜色、4dp 间距、圆角 token。
- `lib/theme/app_theme.dart`：全局 Material 3 主题、字体层级、按钮/输入框/Chip/导航栏样式。
- `lib/theme/app_scroll_behavior.dart`：全局禁用 Android 滚动拉伸效果。
- `lib/widgets/soft_panel.dart`：统一 16dp 卡片容器。
- `lib/screens/*`：主要页面 UI 与业务交互。
- `lib/repositories/question_repository.dart`：核心数据读写与答题记录逻辑。
- `lib/services/question_file_service.dart`：题库导入导出、备份恢复。
- `third_party/file_picker`：本地覆盖的 `file_picker 11.0.2`，用于兼容当前 Flutter/AGP 9 Android 构建。

## 已验证命令

```bash
flutter pub get
dart analyze
```

Android release 构建命令：

```bash
JAVA_HOME='/Applications/Android Studio.app/Contents/jbr/Contents/Home' \
JAVA_TOOL_OPTIONS='-Dhttp.proxyHost=127.0.0.1 -Dhttp.proxyPort=3128 -Dhttps.proxyHost=127.0.0.1 -Dhttps.proxyPort=3128' \
FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn \
flutter build apk --release
```

如果新电脑网络不需要代理，可以去掉 `JAVA_TOOL_OPTIONS`。如果无法下载 Flutter artifacts，保留 `FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`。

## 换电脑接手步骤

1. 安装 Flutter 3.44.x 或兼容 stable 版本。
2. 安装 Android Studio、Android SDK、JDK 17+。
3. 克隆仓库：

```bash
git clone https://github.com/duzitian-code/ZiShi.git
cd ZiShi
```

4. 拉取依赖并验证：

```bash
flutter pub get
dart analyze
flutter build apk --release
```

5. 如 Android 构建出现 `file_picker` / Kotlin / AGP 9 相关错误，先确认 `pubspec.yaml` 中的 `dependency_overrides.file_picker.path` 仍指向 `third_party/file_picker`。

## 已知问题

- `flutter test test/question_model_test.dart --no-pub` 在当前机器上会卡在 `+0`，此前已多次复现；现阶段不是断言失败，而是 Flutter test runner/本机环境问题。
- macOS 桌面预览依赖完整 Xcode；当前机器缺少 `xcodebuild`，所以 macOS target 跑不起来。
- Android release 目前使用 debug signing 配置，仅适合本机安装测试；正式发布前必须配置正式签名。
- App 图标仍是基础资源，Android adaptive icon 和启动页品牌感可以继续优化。
- 题库导入对复杂 DOC/DOCX 的兼容性有限，复杂格式建议先转成标准 Excel/TXT。

## 优先级路线图

### P0：稳定性与体验

- 继续实机验证滚动手感，重点看首页、题库、错题本、个人中心长列表。
- 给 `RefreshIndicator` 页面确认下拉刷新阈值是否自然，必要时只在真正需要刷新数据的页面保留。
- 添加导入失败的错误分类提示：格式错误、空文件、字段缺失、权限失败。
- 完善备份恢复前的确认弹窗，避免误覆盖数据。
- 配置正式 Android 签名，拆分 debug/release 签名配置。

### P1：UI 细节

- 进一步打磨教育类视觉：空状态插画、导入流程状态页、练习结果页动效。
- 给题库列表增加更清晰的信息层级：题型、难度、章节、更新时间。
- 给错题本增加复习优先级视觉提示，例如高频错题、临近复习。
- 优化小屏适配，重点检查 360dp 宽度设备的按钮换行和 Tab 文案。
- 生成 Android adaptive icon，替换默认 launcher 图标。

### P2：功能扩展

- 题库模板下载：提供标准 Excel/TXT 模板。
- 题库批量编辑：批量设置标签、章节、难度。
- 练习策略：按章节、标签、难度组卷。
- 错题复习算法：按错误次数和最近复习时间计算下一次复习日期。
- 题目收藏：区别于错题本，支持主动收藏重点题。
- 数据导入预览：导入前展示解析出的题目数量和错误行。

### P3：质量工程

- 增加 repository 层单元测试，覆盖插入、分页、错题状态、备份恢复事务。
- 给导入解析器加样例文件测试。
- 配置 CI：`flutter pub get`、`dart analyze`、关键测试。
- 增加 release checklist：版本号、签名、混淆、备份兼容性、隐私说明。

## Git 工作流建议

```bash
git status
git add .
git commit -m "Polish Zhishi app UI and Android build setup"
git push -u origin main
```

后续建议使用分支开发：

```bash
git checkout -b feature/import-preview
```

每次改动至少跑：

```bash
dart analyze
flutter build apk --release
```

## 近期提交说明建议

本次提交可概括为：

- 完成离线刷题 App 核心功能。
- 引入 Material 3 UI 设计规范和统一主题 token。
- 优化 Android 滚动体验，禁用 overscroll 拉伸并降低阴影开销。
- 修复 Flutter/AGP 9 下 `file_picker` Android release 构建兼容性。
- 补充环境文档、数据库 SQL、用户指南和后续路线图。
