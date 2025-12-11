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