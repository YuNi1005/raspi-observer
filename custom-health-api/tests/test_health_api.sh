#!/bin/bash

# =========================================
# test_health_api.sh
# Custom Health API の疎通／機能テスト
# =========================================

API_URL="http://localhost:8000/health"

echo "==== Health API Test ===="
echo "Target: $API_URL"
echo ""

# 1) API が応答するか確認
echo "[1] HTTP リクエストを送信..."
HTTP_STATUS=$(curl -o /tmp/health_test.json -s -w "%{http_code}" "$API_URL")

if [ "$HTTP_STATUS" != "200" ]; then
    echo "❌ API が 200 を返しませんでした: $HTTP_STATUS"
    exit 1
else
    echo "✅ API OK (200)"
fi

# 2) JSON が正しい形式か確認
echo "[2] JSON 解析..."

CPU=$(jq '.cpu_usage' /tmp/health_test.json)
MEM=$(jq '.memory_usage' /tmp/health_test.json)
DISK=$(jq '.disk_usage' /tmp/health_test.json)

if [ -z "$CPU" ] || [ -z "$MEM" ] || [ -z "$DISK" ]; then
    echo "❌ JSON の key が不足しています"
    exit 1
else
    echo "JSON Key: cpu=$CPU, mem=$MEM, disk=$DISK"
    echo "✅ JSON フォーマット OK"
fi

# 3) 値が数字として妥当か確認
echo "[3] 値チェック..."

is_number() {
    [[ "$1" =~ ^[0-9]+(\.[0-9]+)?$ ]]
}

if ! is_number "$CPU"; then
    echo "❌ CPU 使用率が数値ではありません: $CPU"
    exit 1
fi

if ! is_number "$MEM"; then
    echo "❌ メモリ使用率が数値ではありません: $MEM"
    exit 1
fi

if ! is_number "$DISK"; then
    echo "❌ ディスク使用率が数値ではありません: $DISK"
    exit 1
fi

echo "✅ すべての値が数値として妥当です"

# 4) 結果
echo ""
echo "🎉 Health API 全テスト成功！"
exit 0
