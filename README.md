# Raspberry Pi Monitoring System  
**Uptime-Kuma + Custom Health API（CPU/メモリ/ディスク監視）構築マニュアル**  
— *Raspberry Pi OS インストール直後から CLI のみで構築可能*

---

# 1. Overview（概要）

本リポジトリは **Raspberry Pi を用いた軽量監視システム** の完全構築手順と、必要な設定ファイル・スクリプト類をまとめたものです。

本システムは以下の 2 つの監視機能を統合しています：

---

## ① Uptime-Kuma（死活監視 / サービス監視）

- Ping（ICMP）
- HTTP / HTTPS（レスポンスコード・キーワードチェック対応）
- TCP Port（SSH / DB / DNS 等）
- SSL 有効期限監視
- Discord / Slack / LINE Notify / Email による通知

---

## ② Custom Health API（Raspberry Pi 自身のリソース監視）

- CPU 使用率（％）
- メモリ使用率（％）
- ディスク使用率（％）
- systemd による常駐起動
- Kuma による HTTP モニターで稼働状態のリアルタイム監視

---

# 1.1 Architecture（全体構成図）

```mermaid
flowchart TD

    PI[Raspberry Pi OS]
    Docker[Docker Engine]
    Kuma[Uptime Kuma Docker Container]
    HealthAPI[Custom Health API Service]
    Client[Web Browser or Client Device]

    PI --> Docker
    Docker --> Kuma
    PI --> HealthAPI

    Client -->|Access Dashboard| Kuma
    Kuma -->|HTTP Polling| HealthAPI
    HealthAPI -->|JSON Status| Kuma
```

---

# 2. Repository Structure（フォルダ構成）

```
raspi-observer/
├── README.md
├── LICENSE
├── .gitignore
│
├── uptime-kuma/
│   ├── docker-compose.yml
│   └── data/
│
├── custom-health-api/
│   ├── health_api.py
│   ├── requirements.txt
│   ├── systemd/
│   │   └── health-api.service
│   └── tests/
│       └── test_health_api.sh
│
├── scripts/
│   ├── install_docker.sh
│   ├── setup_health_api.sh
│   ├── enable_systemd_services.sh
│   └── check_status.sh
│
└── docs/
    ├── architecture.md
    ├── monitoring-flow.md
    ├── api-design.md
    └── images/
```

---

# 3. System Requirements（動作環境）

- Raspberry Pi 4
- Raspberry Pi OS（64bit）
- Docker / Docker Compose
- Python3（Flask / psutil 用）
- 事前ネットワーク接続が必要

---

# 4. Setup Guide（初期状態からの完全手順）

以下では Raspberry Pi OS インストール直後の状態から開始します。

---

# 4.1 OS 初期設定

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y git curl python3 python3-pip ufw
```

---

# 4.2 Docker / Docker Compose インストール

```bash
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER
```

再ログインが必要。

Docker Compose:

```bash
sudo apt install -y docker-compose
```

---

# 5. Uptime-Kuma の構築（Docker）

## 5.1 ディレクトリ作成

```bash
mkdir -p ~/raspi-observer/uptime-kuma/data
cd ~/raspi-observer/uptime-kuma
```

## 5.2 docker-compose.yml

```yaml
version: "3"

services:
  uptime-kuma:
    image: louislam/uptime-kuma:1
    container_name: uptime-kuma
    ports:
      - "3001:3001"
    volumes:
      - ./data:/app/data
    restart: unless-stopped
```

## 5.3 起動

```bash
docker-compose up -d
```

## 5.4 アクセス

```
http://<RaspberryPi-IP>:3001
```

---

# 6. Custom Health API（CPU/メモリ/ディスク監視）

## 6.1 ディレクトリ作成

```bash
mkdir -p ~/raspi-observer/custom-health-api/systemd
mkdir -p ~/raspi-observer/custom-health-api/tests
cd ~/raspi-observer/custom-health-api
```

---

# 6.2 health_api.py（監視 API 本体）

```python
from flask import Flask, jsonify
import psutil

app = Flask(__name__)

@app.route("/health", methods=["GET"])
def health_check():
    cpu = psutil.cpu_percent(interval=1)
    memory = psutil.virtual_memory().percent
    disk = psutil.disk_usage("/").percent

    status = "ok"
    if cpu > 90 or memory > 90 or disk > 90:
        status = "warning"
    if cpu > 95 or memory > 95 or disk > 95:
        status = "critical"

    return jsonify({
        "status": status,
        "cpu": cpu,
        "memory": memory,
        "disk": disk
    })

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8888)
```

---

# 6.3 requirements.txt

```
flask
psutil
```

インストール：

```bash
pip3 install -r requirements.txt
```

---

# 6.4 systemd で常駐化

## systemd/health-api.service

```ini
[Unit]
Description=Custom Health Check API
After=network.target

[Service]
ExecStart=/usr/bin/python3 /home/pi/raspi-observer/custom-health-api/health_api.py
WorkingDirectory=/home/pi/raspi-observer/custom-health-api
Restart=always
User=pi

[Install]
WantedBy=multi-user.target
```

### systemd 登録

```bash
sudo cp systemd/health-api.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable health-api
sudo systemctl start health-api
```

---

# 6.5 動作確認

```bash
curl http://localhost:8888/health
```

---

# 6.6 Health API Sequence（シーケンス図）

```mermaid
sequenceDiagram
    participant Kuma as Uptime-Kuma
    participant API as Custom Health API
    participant SYS as System (CPU/MEM/DISK)

    Kuma->>API: GET /health
    API->>SYS: Collect system metrics
    SYS-->>API: Return CPU/MEM/DISK
    API-->>Kuma: JSON {status, cpu, memory, disk}
```

---

# 7. Uptime-Kuma に Custom Health API を登録

1. Kuma Web UI →「New Monitor」
2. 設定項目：

| 項目 | 内容 |
|------|------|
| Monitor Type | HTTP(s) |
| URL | `http://<raspi-ip>:8888/health` |
| Status Code | `200` |
| Keyword | `"ok"` |

---

# 7.1 Monitoring Flow（監視フロー図）

```mermaid
flowchart TD
    Kuma[Uptime-Kuma] -->|polls| API[Custom Health API]
    API --> CPU[CPU Usage]
    API --> MEM[Memory Usage]
    API --> DISK[Disk Usage]
    Kuma --> Notify[Alerts: Discord / Email / Slack]
```

---

# 8. Firewall（UFW）設定

```bash
sudo ufw allow 22
sudo ufw allow 3001/tcp
sudo ufw allow 8888/tcp
sudo ufw enable
```

---

# 9. Health API テスト

## tests/test_health_api.sh

```bash
#!/bin/bash
curl -s http://localhost:8888/health | jq .
```

実行：

```bash
bash tests/test_health_api.sh
```

---

# 10. 自動セットアップスクリプト集

## scripts/install_docker.sh

```bash
#!/bin/bash
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER
```

---

## scripts/setup_health_api.sh

```bash
#!/bin/bash
cd ~/raspi-observer/custom-health-api
pip3 install -r requirements.txt
sudo cp systemd/health-api.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable health-api
sudo systemctl restart health-api
```

---

## scripts/enable_systemd_services.sh

```bash
#!/bin/bash
sudo systemctl enable health-api
sudo systemctl start health-api
```

---

## scripts/check_status.sh

```bash
#!/bin/bash
echo "=== Systemd Status ==="
systemctl status health-api --no-pager

echo "=== Docker Containers ==="
docker ps -a
```

---

# 11. Documentation（技術資料）

## docs/architecture.md（アーキテクチャ）

`````markdown
# Architecture (System Overview)

```mermaid
flowchart LR
    Client --> Kuma
    Kuma --> API
    API --> CPU
    API --> MEM
    API --> DISK
```
`````

---

## docs/monitoring-flow.md（監視フロー）

```markdown
# Monitoring Flow

1. Uptime-Kuma が `/health` を定期ポーリング
2. API が CPU / メモリ / ディスクを取得
3. 閾値に応じて ok → warning → critical に変化
4. Kuma が通知（Discord / Slack / Email）
```

---

## docs/api-design.md（API 仕様書）

```markdown
# Custom Health API Spec

GET /health

Response:
{
  "status": "ok|warning|critical",
  "cpu": <int>,
  "memory": <int>,
  "disk": <int>
}
```

---

# 12. Troubleshooting

| 現象 | 原因 | 解決策 |
|------|------|--------|
| Kuma が起動しない | ポート競合 | `sudo lsof -i :3001` |
| API が 500 エラー | psutil 未インストール | `pip3 install psutil` |
| HTTP モニターが NG | health API 停止 | `sudo systemctl restart health-api` |

---

# 13. 完成

これで Raspberry Pi 1 台で **死活監視 + リソース監視 + Web UI 管理** が可能な監視サーバが完成します。

---

# License

MIT License

