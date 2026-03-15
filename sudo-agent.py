#!/usr/bin/env python3
import http.server
import json
import subprocess
import pyotp
import logging
import threading
import uuid
import socketserver

# config
SECRET_FILE = "agent-secret.txt"
LOG_FILE = "/var/log/sudo-agent.log"
PORT = 9999
BIND = "127.0.0.1"

# logging
logging.basicConfig(
    filename=LOG_FILE,
    level=logging.INFO,
    format="%(asctime)s %(message)s"
)

# results 
jobs = {}
jobs_lock = threading.Lock()

def verify_pin(pin: str) -> bool:
    try:
        secret = open(SECRET_FILE).read().strip()
        totp = pyotp.TOTP(secret)
        return totp.verify(pin, valid_window=1)
    except Exception as e:
        logging.error(f"PIN verification error: {e}")
        return False

def run_job(job_id, command):
    with jobs_lock:
        jobs[job_id]["status"] = "running"

    logging.info(f"EXECUTING [{job_id}]: {command}")
    try:
        result = subprocess.run(
            command,
            shell=True,
            capture_output=True,
            text=True,
            timeout=None
        )
        output = (result.stdout + result.stderr).strip() or "Command completed with no output"
        returncode = result.returncode
        logging.info(f"RESULT [{job_id}] (rc={returncode}): {output[:200]}")
    except Exception as e:
        output = f"Error: {str(e)}"
        returncode = 1
        logging.error(f"ERROR [{job_id}]: {e}")

    with jobs_lock:
        jobs[job_id]["status"] = "done"
        jobs[job_id]["output"] = output
        jobs[job_id]["returncode"] = returncode

class AgentHandler(http.server.BaseHTTPRequestHandler):

    def log_message(self, format, *args):
        pass

    def send_json(self, code, data):
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(json.dumps(data).encode())

    def do_POST(self):
        try:
            if self.client_address[0] != "127.0.0.1":
                self.send_error(403, "Forbidden")
                logging.warning(f"REJECTED request from {self.client_address[0]}")
                return

            length = int(self.headers.get("Content-Length", 0))
            body = self.rfile.read(length)

            try:
                data = json.loads(body)
            except json.JSONDecodeError:
                self.send_error(400, "Invalid JSON")
                return

            pin = data.get("pin", "")
            command = data.get("command", "")

            if not pin or not command:
                self.send_json(400, {"error": "Missing pin or command"})
                return

            if not verify_pin(str(pin)):
                logging.warning(f"INVALID PIN attempt for command: {command}")
                self.send_json(401, {"error": "Invalid PIN"})
                return

            job_id = str(uuid.uuid4())[:8]
            with jobs_lock:
                jobs[job_id] = {"status": "queued", "output": "", "returncode": None, "command": command}

            # Spawn a new thread per job
            t = threading.Thread(target=run_job, args=(job_id, command), daemon=True)
            t.start()

            logging.info(f"QUEUED [{job_id}]: {command}")
            self.send_json(200, {"job_id": job_id, "status": "queued"})

        except Exception as e:
            logging.error(f"POST handler error: {e}")
            try:
                self.send_json(500, {"error": str(e)})
            except:
                pass

    def do_GET(self):
        try:
            if self.client_address[0] != "127.0.0.1":
                self.send_error(403, "Forbidden")
                return

            path = self.path.strip("/").split("/")
            if len(path) != 2 or path[0] != "job":
                self.send_error(404, "Not found")
                return

            job_id = path[1]
            with jobs_lock:
                job = jobs.get(job_id)

            if not job:
                self.send_json(404, {"error": "Job not found"})
                return

            self.send_json(200, job)

        except Exception as e:
            logging.error(f"GET handler error: {e}")
            try:
                self.send_json(500, {"error": str(e)})
            except:
                pass

class ThreadedHTTPServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True

if __name__ == "__main__":
    logging.info(f"Sudo agent started on {BIND}:{PORT}")
    print(f"Sudo agent running on {BIND}:{PORT}")

    server = ThreadedHTTPServer((BIND, PORT), AgentHandler)
    server.serve_forever()
