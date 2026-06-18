# 知拾

知拾是一款 Flutter 3.x 离线本地刷题 APP，支持题库导入、练习、错题管理、学习统计、主题设置和本地备份恢复。数据全部保存在设备本地 SQLite 数据库中，不依赖服务器。

## 接续开发

- 后续工作、优化路线图和换电脑接手步骤见 [docs/NEXT_STEPS.md](docs/NEXT_STEPS.md)。
- 本机环境与 Android 打包命令见 [docs/ENVIRONMENT.md](docs/ENVIRONMENT.md)。
- 用户使用说明见 [docs/USER_GUIDE.md](docs/USER_GUIDE.md)。

## 功能范围

- 题库管理：Excel、TXT、DOCX 导入，手动增删改查，按关键词、难度、标签、章节筛选，Excel 导出。
- 刷题模式：顺序练习、随机练习、错题重练、模拟考试，可设置题目数量和每题时长。
- 错题管理：自动记录错题，未掌握/已掌握状态，复习提醒日期，错题 Excel 导出。
- 学习统计：今日题数、今日正确率、累计题数、累计时长、每日趋势图、错题分布图。
- 个人中心：每日学习目标、练习默认值、主题色选择、JSON 本地备份/恢复、关于信息。

## 导入格式

Excel 第一行建议使用以下表头：

| 题目 | 题型 | 正确答案 | 解析 | 难度 | 标签 | 章节 |

支持的题型：`single`/单选、`multiple`/多选、`true_false`/判断、`describe`/简答。

TXT 可使用管道表格，或用空行分隔题目块：

```text
题目: 下面哪个选项正确？
A. 选项一
B. 选项二
题型: single
正确答案: A
解析: 这里写解析
难度: easy
标签: 基础,重点
章节: 第一章
```

DOCX 会读取正文文本后按 TXT 规则解析。旧版 `.doc` 会进行文本抽取式解析，不同来源兼容性差异较大，复杂文档建议先转为 `.docx`。

## 本地运行

当前机器若未安装 Flutter，请先安装 Flutter 3.x，然后在项目根目录执行：

```bash
flutter pub get
dart analyze
flutter run
```

当前主要验证目标为 Android。完整 Android 构建命令和本机代理/JDK 配置见 [docs/ENVIRONMENT.md](docs/ENVIRONMENT.md)。
