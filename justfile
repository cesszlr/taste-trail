set dotenv-load := true
set working-directory := 'app'

amap_web_key := env('AMAP_WEB_KEY', '')
amap_android_key := env('AMAP_ANDROID_KEY', '')
amap_ios_key := env('AMAP_IOS_KEY', '')
llm_base_url := env('LLM_BASE_URL', 'https://api.deepseek.com/v1')
llm_api_key := env('LLM_API_KEY', '')
llm_model := env('LLM_MODEL', 'deepseek-chat')

dart_defines := "--dart-define=AMAP_WEB_KEY=" + quote(amap_web_key) + " --dart-define=AMAP_ANDROID_KEY=" + quote(amap_android_key) + " --dart-define=AMAP_IOS_KEY=" + quote(amap_ios_key) + " --dart-define=LLM_BASE_URL=" + quote(llm_base_url) + " --dart-define=LLM_API_KEY=" + quote(llm_api_key) + " --dart-define=LLM_MODEL=" + quote(llm_model)

# 列出所有可用命令
default:
    @just --list

# 安装 Flutter 依赖
[group('setup')]
pub-get:
    flutter pub get

# 安装 iOS CocoaPods 依赖
[group('setup')]
pod-install:
    cd ios && pod install

# 生成 Drift 与 Riverpod 代码
[group('setup')]
gen:
    dart run build_runner build --delete-conflicting-outputs

# 监听改动并自动重新生成代码
[group('setup')]
gen-watch:
    dart run build_runner watch --delete-conflicting-outputs

# 清理构建产物
[group('setup')]
clean:
    flutter clean

# 查看可用设备或模拟器
[group('run')]
devices:
    flutter devices

# 运行 App（可传 device id，如 just run ios）
[group('run')]
run device="":
    flutter run {{ if device != "" { "-d " + quote(device) } else { "" } }} {{ dart_defines }}

# 在 iOS 设备/模拟器运行 App
[group('run')]
run-ios:
    flutter run -d ios {{ dart_defines }}

# 在 Android 设备/模拟器运行 App
[group('run')]
run-android:
    flutter run -d android {{ dart_defines }}

# 静态代码分析
[group('test')]
analyze:
    flutter analyze

# 格式化 Dart 代码
[group('test')]
format:
    dart format lib test

# 检查代码格式（不修改文件）
[group('test')]
format-check:
    dart format --output=none --set-exit-if-changed lib test

# 运行单元测试与 Widget 测试（支持传过滤参数，如 just test test/widget_test.dart）
[group('test')]
test *args:
    flutter test {{ args }}

# 执行完整质量检查（静态分析 + 测试）
[group('test')]
check: analyze test

# 构建 Android APK（默认 release 开启分 ABI + 混淆 + 符号分离 + 图标裁剪，可传 debug/profile）
[group('build')]
build-apk mode="release":
    @echo "▶ Building Android APK ({{ mode }})..."
    @flutter build apk --{{ mode }} {{ if mode == "release" { "--split-per-abi --obfuscate --split-debug-info=build/symbols/android-apk --tree-shake-icons" } else { "" } }} {{ dart_defines }}

# 构建通用单文件 Android Release APK（不拆 ABI，便于直接分发安装）
[group('build')]
build-apk-universal:
    @echo "▶ Building Universal Android APK (release)..."
    @flutter build apk --release --obfuscate --split-debug-info=build/symbols/android-apk-universal --tree-shake-icons {{ dart_defines }}

# 构建 Android App Bundle (AAB，上架 Google Play 推荐)
[group('build')]
build-aab:
    @echo "▶ Building Android App Bundle (release)..."
    @flutter build appbundle --release --obfuscate --split-debug-info=build/symbols/android-aab --tree-shake-icons {{ dart_defines }}

# 构建 iOS 应用（默认 release 开启混淆 + 符号分离 + 图标裁剪，可传 debug/profile）
[group('build')]
build-ios mode="release":
    @echo "▶ Building iOS app ({{ mode }})..."
    @flutter build ios --{{ mode }} {{ if mode == "release" { "--obfuscate --split-debug-info=build/symbols/ios --tree-shake-icons" } else { "" } }} {{ dart_defines }}

# 构建 iOS IPA 安装包
[group('build')]
build-ipa:
    @echo "▶ Building iOS IPA (release)..."
    @flutter build ipa --release --obfuscate --split-debug-info=build/symbols/ios-ipa --tree-shake-icons {{ dart_defines }}
