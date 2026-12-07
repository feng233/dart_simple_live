#!/usr/bin/env bash
# 为 Android release 构建准备签名信息。
#
# 用法: prepare_android_signing.sh <app_dir>
#   app_dir 例如 simple_live_app / simple_live_tv_app
#
# 环境变量：
#   KEYSTORE_BASE64  可选。GitHub Secrets 里 base64 编码的 keystore；为空时自动生成临时证书。
#   STORE_PASSWORD   可选。keystore 密码
#   KEY_ALIAS        可选。key 别名
#   KEY_PASSWORD     可选。key 密码
#
# 说明：上游 build.gradle.kts 在缺少 key.properties 时会因 null 强转而失败，
# 因此 CI 必须先生成 key.properties。
set -euo pipefail

APP_DIR="${1:?用法: prepare_android_signing.sh <app_dir>}"
ANDROID_DIR="$APP_DIR/android"

if [ ! -d "$ANDROID_DIR" ]; then
  echo "找不到 $ANDROID_DIR" >&2
  exit 1
fi

# 先转成绝对路径，后面无论怎么 cd 都不会指错
ANDROID_DIR="$(cd "$ANDROID_DIR" && pwd)"
cd "$ANDROID_DIR"

STORE_PASSWORD="${STORE_PASSWORD:-simple_live_ci}"
KEY_ALIAS="${KEY_ALIAS:-simple_live}"
KEY_PASSWORD="${KEY_PASSWORD:-$STORE_PASSWORD}"

if [ -n "${KEYSTORE_BASE64:-}" ]; then
  echo "==> 使用 Secrets 中的 keystore（KEYSTORE_BASE64）"
  printf '%s' "$KEYSTORE_BASE64" | openssl base64 -d -A > keystore.jks
else
  echo "==> 未提供 KEYSTORE_BASE64，自动生成一次性签名证书"
  echo "    提示：不同 workflow 运行之间签名不同，设备上无法互相覆盖安装；"
  echo "    如需固定签名，请在仓库 Secrets 中设置 KEYSTORE_BASE64 / STORE_PASSWORD / KEY_ALIAS / KEY_PASSWORD。"
  rm -f keystore.jks
  keytool -genkeypair \
    -keystore keystore.jks \
    -storetype JKS \
    -keyalg RSA \
    -keysize 2048 \
    -validity 10000 \
    -alias "$KEY_ALIAS" \
    -storepass "$STORE_PASSWORD" \
    -keypass "$KEY_PASSWORD" \
    -dname "CN=Simple Live CI, OU=CI, O=SimpleLive, L=NA, ST=NA, C=CN" >/dev/null 2>&1
fi

# 注意：build.gradle.kts 里的 file(storeFile) 以 android/app 为基准解析，
# 这里写绝对路径，避免相对路径指到 android/app/keystore.jks 而找不到文件。
STORE_FILE="$ANDROID_DIR/keystore.jks"

printf 'storeFile=%s\nstorePassword=%s\nkeyPassword=%s\nkeyAlias=%s\n' \
  "$STORE_FILE" "$STORE_PASSWORD" "$KEY_PASSWORD" "$KEY_ALIAS" > key.properties

echo "==> 已写入 $ANDROID_DIR/key.properties"
