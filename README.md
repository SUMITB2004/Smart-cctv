# ShopGuard AI — Android APK Build Package

This package wraps the interactive ShopGuard AI companion UI in a Flutter Android app and includes a GitHub Actions workflow to compile an installable `.apk` without needing Android Studio locally.

## Option 1: Build `.apk` in the cloud (no local SDK required)
1. Create a new GitHub repository and upload all files from this folder (including `.github/workflows/build-apk.yml`).
2. Open the **Actions** tab on GitHub and wait for **Build Android APK** to finish (or click **Run workflow**).
3. Download **`shopguard-ai-release-apk`** from the workflow run artifacts to get `app-release.apk`.
4. Transfer `app-release.apk` to your Android phone and install it.

## Option 2: Build locally with Flutter
Run these commands inside this folder:
```bash
flutter create --org com.shopguard --project-name shopguard_ai --platforms=android .
flutter pub get
flutter build apk --release
```
The output APK will be created at:
`build/app/outputs/flutter-apk/app-release.apk`
