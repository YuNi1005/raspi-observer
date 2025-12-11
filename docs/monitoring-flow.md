# Monitoring Flow

1. Uptime-Kuma が `/health` を定期ポーリング
2. API が CPU / メモリ / ディスクを取得
3. 閾値に応じて ok → warning → critical に変化
4. Kuma が通知（Discord / Slack / Email）