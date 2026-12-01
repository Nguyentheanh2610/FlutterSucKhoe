# GĐ8.6 – Android Release Readiness (`g8_6_android_release_readiness.md`)

## 1. Cấu hình Android đã kiểm tra
- `android/app/src/main/AndroidManifest.xml`: Đã khai báo `POST_NOTIFICATIONS` cho Android 13+.
- `android/app/build.gradle.kts`:
  - `namespace = "com.example.fittrack_vn"`, `applicationId = "com.example.fittrack_vn"`.
  - Java 17 + Kotlin `JVM_17`.
  - **Đã sửa trong GĐ8**: Bật `isCoreLibraryDesugaringEnabled = true` và thêm `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")` vì `:flutter_local_notifications` yêu cầu desugaring khi build APK.

## 2. Platform Guards
- `NotificationService.isSupportedPlatform` chỉ bật native scheduling trên Android/iOS; Web và Desktop được chặn an toàn không crash.
