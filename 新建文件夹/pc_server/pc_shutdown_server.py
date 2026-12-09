import json
import os
import platform
import socket
import subprocess
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
CONFIG_PATH = BASE_DIR / "config.json"


def load_config():
    default_cfg = {
        "port": 8899,
        "token": "change_me_123",
        "shutdown_delay_seconds": 3,
    }
    if CONFIG_PATH.exists():
        try:
            data = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
            default_cfg.update(data)
        except Exception as exc:
            print(f"读取 config.json 失败，使用默认配置: {exc}")
    return default_cfg


CONFIG = load_config()


class ShutdownHandler(BaseHTTPRequestHandler):
    def _send_json(self, code: int, payload: dict):
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _is_authorized(self) -> bool:
        token = self.headers.get("X-Auth-Token", "")
        return token == CONFIG["token"]

    def do_GET(self):
        if not self._is_authorized():
            self._send_json(403, {"error": "密钥错误 (Forbidden)"})
            return

        if self.path == "/ping":
            self._send_json(
                200,
                {
                    "status": "ok",
                    "os": platform.system(),
                    "hostname": socket.gethostname(),
                },
            )
        else:
            self._send_json(404, {"error": "未知接口"})

    def do_POST(self):
        if not self._is_authorized():
            self._send_json(403, {"error": "密钥错误 (Forbidden)"})
            return

        sys_name = platform.system()
        delay = int(CONFIG.get("shutdown_delay_seconds", 3))

        if self.path == "/shutdown":
            self._send_json(200, {"status": "ok", "message": f"电脑将在 {delay} 秒后关机"})
            if sys_name == "Windows":
                subprocess.Popen(["shutdown", "/s", "/t", str(delay)])
            elif sys_name == "Darwin":
                subprocess.Popen(["sudo", "shutdown", "-h", "now"])
            else:
                subprocess.Popen(["sudo", "shutdown", "-h", "now"])

        elif self.path == "/restart":
            self._send_json(200, {"status": "ok", "message": f"电脑将在 {delay} 秒后重启"})
            if sys_name == "Windows":
                subprocess.Popen(["shutdown", "/r", "/t", str(delay)])
            else:
                subprocess.Popen(["sudo", "shutdown", "-r", "now"])

        elif self.path == "/sleep":
            self._send_json(200, {"status": "ok", "message": "电脑正在进入睡眠"})
            if sys_name == "Windows":
                subprocess.Popen(["rundll32.exe", "powrprof.dll,SetSuspendState", "0,1,0"])
            elif sys_name == "Darwin":
                subprocess.Popen(["pmset", "sleepnow"])
            else:
                subprocess.Popen(["systemctl", "suspend"])

        elif self.path == "/cancel":
            if sys_name == "Windows":
                subprocess.Popen(["shutdown", "/a"])
                self._send_json(200, {"status": "ok", "message": "已尝试取消关机/重启计划"})
            else:
                self._send_json(400, {"error": "当前系统不支持远程取消"})

        else:
            self._send_json(404, {"error": "未知接口"})

    def log_message(self, format, *args):
        # 静默或简洁日志输出
        print(f"[{self.client_address[0]}] {format % args}")


if __name__ == "__main__":
    port = int(CONFIG["port"])
    server = ThreadingHTTPServer(("0.0.0.0", port), ShutdownHandler)
    print(f"局域网远程关机服务已启动，监听端口: {port}")
    print(f"当前系统: {platform.system()} | 主机名: {socket.gethostname()}")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n服务已停止")
        server.server_close()
