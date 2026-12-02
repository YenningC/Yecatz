#!/usr/bin/env python3
"""Run the compiled Swift controller test against a temporary localhost relay."""
import argparse
from pathlib import Path
import socket
import subprocess
import tempfile
import time

parser = argparse.ArgumentParser()
parser.add_argument("--croc", required=True)
parser.add_argument("--test-binary", required=True)
args = parser.parse_args()
sockets = []
for _ in range(5):
    sock = socket.socket(); sock.bind(("127.0.0.1", 0)); sockets.append(sock)
ports = [sock.getsockname()[1] for sock in sockets]
for sock in sockets:
    sock.close()
with tempfile.TemporaryDirectory(prefix="yecatz-swift-relay-") as tmp:
    with (Path(tmp) / "relay.log").open("wb") as log:
        relay = subprocess.Popen([str(Path(args.croc).resolve()), "relay", "--host", "127.0.0.1", "--ports", ",".join(map(str, ports))],
                                 stdin=subprocess.DEVNULL, stdout=log, stderr=log)
        try:
            for attempt in range(100):
                try:
                    with socket.create_connection(("127.0.0.1", ports[0]), timeout=.1): break
                except OSError:
                    if attempt == 99: raise
                    time.sleep(.05)
            subprocess.run([str(Path(args.test_binary).resolve()), str(Path(args.croc).resolve()), f"127.0.0.1:{ports[0]}"], check=True, timeout=55)
        finally:
            relay.kill(); relay.wait()
