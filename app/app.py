import os
import socket
import time

from flask import Flask, jsonify

app = Flask(__name__)
STARTED = time.time()


@app.get("/")
def index():
    return jsonify(
        app="pulse",
        version=os.getenv("APP_VERSION", "dev"),
        environment=os.getenv("APP_ENV", "local"),
        host=socket.gethostname(),
    )


@app.get("/healthz")
def healthz():
    return jsonify(status="ok", uptime_seconds=round(time.time() - STARTED, 1))
