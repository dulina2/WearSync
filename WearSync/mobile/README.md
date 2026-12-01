# WearSync Mobile (Phase 2 Setup)

This directory contains the Flutter Material 3 mobile client for WearSync.

## 1. Verify Flutter & Dart Tooling

Run these commands inside `WearSync/mobile/`:

```bash
flutter --version
dart --version
flutter doctor -v
```

## 2. Generate Platform Scaffolding (If Creating Fresh Local Platforms)

If you need fresh native runner boilerplate (`MainActivity.kt`, iOS Xcode project files) generated for your installed Flutter version, run from `WearSync/mobile/`:

```bash
flutter create --org com.wearsync --project-name wearsync .
```

> Do not overwrite `AndroidManifest.xml`, `build.gradle.kts`, `Info.plist`, `pubspec.yaml`, or `lib/main.dart` after creating them—preserve the WearSync permissions and configuration already placed in those files.

## 3. Configure Environment & Install Packages

```bash
cp .env.example .env
flutter pub get
flutter analyze
```

## 4. Run & Test

```bash
# Run unit tests
flutter test

# Run on a connected Android emulator or device
flutter run
```
