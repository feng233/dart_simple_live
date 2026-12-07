# 构建与发布说明

本仓库使用一条 GitHub Actions 工作流 [`.github/workflows/build-all.yml`](.github/workflows/build-all.yml) 编译全部平台并自动发布 Release。

## 触发方式

| 方式 | 行为 |
| --- | --- |
| 推送 `v*` 标签（如 `v1.11.4`） | 编译全部平台 → 自动创建同名 Release 并上传所有产物 |
| Actions 页面 → `build-all-platforms` → Run workflow | `version` 留空：只编译，产物在本次运行的 Artifacts 里；填 `v1.11.4`：编译并发布 Release |

发版示例：

```bash
git tag v1.11.4
git push origin v1.11.4
```

## 产物清单

| 平台 | Runner | 产物 |
| --- | --- | --- |
| Android | `macos-15-intel` | `SimpleLive-android-{arm64-v8a,armeabi-v7a,x86_64,universal}.apk` |
| iOS | `macos-15-intel` | `SimpleLive-ios-unsigned.ipa`（未签名，需自签） |
| macOS | `macos-15-intel` | `simple_live_app-<版本>-macos-<架构>.dmg` / `.zip` |
| Windows | `windows-2022` | `simple_live_app-<版本>-windows-<架构>.msix` / `.zip` |
| Linux | `ubuntu-24.04` | `simple_live_app-<版本>-linux-<架构>.deb` / `.zip` |
| Android TV | `ubuntu-24.04` | `SimpleLiveTV-android-{arm64-v8a,armeabi-v7a,x86_64,universal}.apk` |
| TV Windows | `windows-2022` | `SimpleLiveTV-windows-x64.zip`（解压即用） |

所有产物集中在一个 Release 里发布，由工作流最后的 `release` job 汇总上传，`GITHUB_TOKEN` 授权即可，**不需要任何私有 secret**。

## 可选：固定 Android 签名

默认情况下 CI 每次运行都会生成一次性签名证书（不同次构建的 APK 无法互相覆盖安装）。若要使用你自己的签名证书，在仓库 `Settings → Secrets and variables → Actions` 添加：

| Secret | 说明 |
| --- | --- |
| `KEYSTORE_BASE64` | 主 App keystore 的 base64：`openssl base64 -A -in keystore.jks` |
| `STORE_PASSWORD` | keystore 密码 |
| `KEY_ALIAS` | key 别名 |
| `KEY_PASSWORD` | key 密码 |
| `TV_KEYSTORE_BASE64` / `TV_STORE_PASSWORD` / `TV_KEY_ALIAS` / `TV_KEY_PASSWORD` | TV 端同上（可选） |

配置后工作流会自动优先使用 secret 中的证书，参见 [`scripts/ci/prepare_android_signing.sh`](scripts/ci/prepare_android_signing.sh)。

## 说明与限制

- 上游原有的 4 个 workflow（`publish_app_*.y*ml`、`publish_tv_app_*.yaml`）依赖上游私有 secrets（`TOKEN`、`KEYSTORE_BASE64` 等），在 fork 中必然失败，已移除并由本工作流统一替代。
- 所有产物均为**未签名**构建：iOS 需要自签；macOS 首次打开需 `xattr -dr com.apple.quarantine Simple\ Live.app` 或右键打开；Windows MSIX 需要开启侧载，或直接用 ZIP 版。
- 工作流覆盖 Flutter 已支持的 5 个平台（Android / iOS / macOS / Windows / Linux），这两个 App 都没有 Web 平台工程，因此不含 Web 产物。
- 首次在 fork 中运行前，需要在仓库 `Actions` 标签页点击一次 **"I understand my workflows, go ahead and enable them"**（fork 默认禁用 Actions）。
