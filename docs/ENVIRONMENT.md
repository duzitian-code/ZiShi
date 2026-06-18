# 环境配置

## Flutter

- Flutter 3.44.2 stable
- Dart 3.12.2，随 Flutter 安装
- Flutter SDK 路径：`/Users/QXZ440H/development/flutter`
- Android SDK 路径：`/Users/QXZ440H/Library/Android/sdk`
- Android 构建使用 Android Studio JBR：`/Applications/Android Studio.app/Contents/jbr/Contents/Home`

当前 Android APK 构建依赖本地网络代理和 Flutter 国内镜像：

```bash
export FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn
export JAVA_HOME='/Applications/Android Studio.app/Contents/jbr/Contents/Home'
export JAVA_TOOL_OPTIONS='-Dhttp.proxyHost=127.0.0.1 -Dhttp.proxyPort=3128 -Dhttps.proxyHost=127.0.0.1 -Dhttps.proxyPort=3128'
```

Gradle Wrapper 使用腾讯云镜像下载 Gradle 9.1.0，配置位于 `android/gradle/wrapper/gradle-wrapper.properties`。

## 初始化命令

```bash
flutter pub get
dart analyze
flutter run
```

项目通过 `dependency_overrides` 使用 `third_party/file_picker` 中的本地 `file_picker 11.0.2` 副本。该副本仅修改 Android Gradle 配置：在 Flutter/AGP 9 兼容模式关闭 built-in Kotlin 时显式应用 Kotlin Gradle Plugin，确保 Android release 构建能编译插件 Kotlin 源码。

## 打包 APK

```bash
JAVA_HOME='/Applications/Android Studio.app/Contents/jbr/Contents/Home' \
JAVA_TOOL_OPTIONS='-Dhttp.proxyHost=127.0.0.1 -Dhttp.proxyPort=3128 -Dhttps.proxyHost=127.0.0.1 -Dhttps.proxyPort=3128' \
FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn \
flutter build apk --release
```

产物路径通常为：

```text
build/app/outputs/flutter-apk/app-release.apk
```

当前验证结果：

- `dart analyze`：通过，无问题
- `flutter build apk --release`：通过，已生成 `build/app/outputs/flutter-apk/app-release.apk`
- `flutter test test/question_model_test.dart --no-pub`：测试 runner 在本机卡在 `+0`，5 分钟无进展后已终止；该现象此前也可复现，不是断言失败输出

## 说明

当前交付代码为纯离线本地应用，不配置任何网络 API，也不收集用户信息。若要发布到应用商店，请按目标平台补充签名文件、隐私说明和应用图标适配资源。
