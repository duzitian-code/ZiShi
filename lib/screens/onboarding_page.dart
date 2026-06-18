import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../config/colors.dart';
import '../widgets/soft_panel.dart';
import 'main_shell.dart';

/// First-run onboarding that explains the local study workflow.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  var _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pages = const [
      _GuideSlide(
          icon: Icons.upload_file,
          title: '导入题库',
          body: 'Excel、TXT、DOCX 都可以导入，数据只保存在本机。'),
      _GuideSlide(
          icon: Icons.play_circle_outline,
          title: '开始练习',
          body: '顺序、随机、错题重练和模拟考试都支持自定义题量与时长。'),
      _GuideSlide(
          icon: Icons.insights_outlined,
          title: '持续复盘',
          body: '错题会自动记录，统计图帮助你看见每天的进步。'),
    ];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(ZhishiSpacing.lg, ZhishiSpacing.xl,
              ZhishiSpacing.lg, ZhishiSpacing.xl),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                      child: Text('知拾',
                          style: theme.textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w900))),
                  ElevatedButton(onPressed: _finish, child: const Text('跳过')),
                ],
              ),
              const SizedBox(height: ZhishiSpacing.xl),
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (index) => setState(() => _index = index),
                  children: pages,
                ),
              ),
              const SizedBox(height: ZhishiSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  pages.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: _index == index ? 24 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(
                        horizontal: ZhishiSpacing.xxs),
                    decoration: BoxDecoration(
                        color: theme.colorScheme.primary
                            .withValues(alpha: _index == index ? 1 : 0.25),
                        borderRadius: BorderRadius.circular(ZhishiRadii.pill)),
                  ),
                ),
              ),
              const SizedBox(height: ZhishiSpacing.lg),
              FilledButton.icon(
                onPressed: _index == pages.length - 1
                    ? _finish
                    : () => _controller.nextPage(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic),
                icon: Icon(_index == pages.length - 1
                    ? Icons.check
                    : Icons.arrow_forward),
                label: Text(_index == pages.length - 1 ? '开始使用' : '下一步'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _finish() async {
    await AppScope.of(context).markOnboardingSeen();
    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => const MainShell()));
  }
}

/// Individual onboarding slide with icon, title, and concise copy.
class _GuideSlide extends StatelessWidget {
  const _GuideSlide(
      {required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: const Alignment(0, -0.22),
      child: SoftPanel(
        padding: const EdgeInsets.all(ZhishiSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(ZhishiRadii.card)),
              child: Icon(icon, size: 48, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: ZhishiSpacing.xl),
            Text(title,
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w900)),
            const SizedBox(height: ZhishiSpacing.sm),
            Text(body,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge
                    ?.copyWith(color: ZhishiColors.auxiliary)),
          ],
        ),
      ),
    );
  }
}
