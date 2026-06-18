import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../config/colors.dart';
import '../services/question_file_service.dart';
import '../widgets/soft_panel.dart';

/// Settings and local data management page.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('个人中心')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(ZhishiSpacing.lg, ZhishiSpacing.xs,
            ZhishiSpacing.lg, ZhishiSpacing.xl),
        children: [
          SoftPanel(
            padding: const EdgeInsets.all(ZhishiSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(ZhishiRadii.card)),
                  child: Icon(Icons.favorite, color: theme.colorScheme.primary),
                ),
                const SizedBox(width: ZhishiSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('专属学习空间', style: theme.textTheme.headlineSmall),
                      const SizedBox(height: ZhishiSpacing.xxs),
                      Text('本地离线保存，安心刷题复盘',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: ZhishiColors.auxiliary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: ZhishiSpacing.md),
          SoftPanel(
            padding: const EdgeInsets.all(ZhishiSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('学习提醒', style: theme.textTheme.titleLarge),
                const SizedBox(height: ZhishiSpacing.sm),
                Row(
                  children: [
                    const Icon(Icons.self_improvement_outlined),
                    const SizedBox(width: ZhishiSpacing.sm),
                    Expanded(
                        child: Text('每日目标 ${settings.dailyGoalMinutes} 分钟')),
                  ],
                ),
                Slider(
                  value: settings.dailyGoalMinutes.toDouble(),
                  min: 10,
                  max: 180,
                  divisions: 17,
                  label: '${settings.dailyGoalMinutes}',
                  onChanged: (value) =>
                      settings.updateDailyGoalMinutes(value.round()),
                ),
              ],
            ),
          ),
          const SizedBox(height: ZhishiSpacing.md),
          SoftPanel(
            padding: const EdgeInsets.all(ZhishiSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('主题颜色', style: theme.textTheme.titleLarge),
                const SizedBox(height: ZhishiSpacing.sm),
                Wrap(
                  spacing: ZhishiSpacing.sm,
                  runSpacing: ZhishiSpacing.sm,
                  children: const [
                    ZhishiColors.primary,
                    ZhishiColors.secondary,
                    Color(0xFF06B6D4),
                    Color(0xFF10B981),
                    Color(0xFFF97316),
                  ].map((color) {
                    final selected =
                        settings.seedColor.toARGB32() == color.toARGB32();
                    return InkWell(
                      onTap: () => settings.updateSeedColor(color),
                      borderRadius: BorderRadius.circular(ZhishiRadii.pill),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color:
                                  selected ? ZhishiColors.title : Colors.white,
                              width: selected ? 4 : 2),
                          boxShadow: [
                            BoxShadow(
                                color: color.withValues(alpha: 0.12),
                                blurRadius: 8,
                                offset: const Offset(0, 4))
                          ],
                        ),
                        child: selected
                            ? const Icon(Icons.check, color: Colors.white)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: ZhishiSpacing.md),
          SoftPanel(
            padding: const EdgeInsets.all(ZhishiSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('数据备份', style: theme.textTheme.titleLarge),
                const SizedBox(height: ZhishiSpacing.sm),
                _ProfileAction(
                    icon: Icons.upload_file,
                    title: '导出本地备份',
                    onTap: () => _exportBackup(context)),
                const SizedBox(height: ZhishiSpacing.xs),
                _ProfileAction(
                    icon: Icons.restore,
                    title: '恢复本地备份',
                    onTap: () => _restoreBackup(context)),
              ],
            ),
          ),
          const SizedBox(height: ZhishiSpacing.md),
          SoftPanel(
            padding: const EdgeInsets.all(ZhishiSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('关于知拾', style: theme.textTheme.titleLarge),
                const SizedBox(height: ZhishiSpacing.xs),
                Text('离线刷题、错题复盘、学习统计。所有数据保存在本机，不上传服务器。',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: ZhishiColors.auxiliary)),
                const SizedBox(height: ZhishiSpacing.sm),
                Text('版本 1.0.0',
                    style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportBackup(BuildContext context) async {
    try {
      final path = await BackupService.instance.exportBackup();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('已导出到 $path')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _restoreBackup(BuildContext context) async {
    try {
      final count = await BackupService.instance.restoreBackup();
      if (!context.mounted || count == null) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('已恢复 $count 道题')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }
}

/// Full-width settings action that keeps profile controls visually consistent.
class _ProfileAction extends StatelessWidget {
  const _ProfileAction(
      {required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Align(alignment: Alignment.centerLeft, child: Text(title)),
      style: FilledButton.styleFrom(
        alignment: Alignment.centerLeft,
        minimumSize: const Size.fromHeight(56),
      ),
    );
  }
}
