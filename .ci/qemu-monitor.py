#!/usr/bin/python3
"""Send one command to a QEMU monitor socket and print its answer.

    .ci/qemu-monitor.py /tmp/qmon.sock "screendump /tmp/shot.ppm"

Kept in a file rather than a shell pipeline so the quoting is obvious and the
same code runs for sendkey, screendump and quit.
"""
import socket
import sys
import time

sock_path, command = sys.argv[1], sys.argv[2]
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(10)
s.connect(sock_path)
time.sleep(0.2)
s.sendall((command + "\n").encode())
time.sleep(0.4)
chunks = []
try:
    while True:
        data = s.recv(65536)
        if not data:
            break
        chunks.append(data)
        if len(b"".join(chunks)) > 4096:
            break
except socket.timeout:
    pass
s.close()
sys.stdout.write(b"".join(chunks).decode("utf-8", "replace"))
