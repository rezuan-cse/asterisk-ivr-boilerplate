#!/usr/bin/env python3

import socket
import time
import re
from http.server import HTTPServer, BaseHTTPRequestHandler

AMI_HOST = '127.0.0.1'
AMI_PORT = 5038
AMI_USER = 'YOUR_AMI_USER'
AMI_PASS = 'YOUR_AMI_SECRET'
METRICS_PORT = 9100


def ami_connect():
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    s.settimeout(5)
    s.connect((AMI_HOST, AMI_PORT))
    s.recv(1024)
    login = f"Action: Login\r\nUsername: {AMI_USER}\r\nSecret: {AMI_PASS}\r\n\r\n"
    s.send(login.encode())
    s.recv(1024)
    return s


def get_channel_count(s):
    s.send(b"Action: CoreShowChannels\r\n\r\n")
    time.sleep(0.5)
    data = b""
    s.settimeout(2)
    try:
        while True:
            chunk = s.recv(4096)
            if not chunk:
                break
            data += chunk
    except socket.timeout:
        pass
    count = data.decode(errors='ignore').count('Event: CoreShowChannel\r\n')
    return count


def get_sip_peer_status(s):
    s.send(b"Action: SIPpeers\r\n\r\n")
    time.sleep(0.5)
    data = b""
    s.settimeout(2)
    try:
        while True:
            chunk = s.recv(4096)
            if not chunk:
                break
            data += chunk
    except socket.timeout:
        pass
    text = data.decode(errors='ignore')
    online = len(re.findall(r'Status: OK', text))
    total = len(re.findall(r'Event: PeerEntry', text))
    return online, total


def collect_metrics():
    metrics = []
    try:
        s = ami_connect()
        channels = get_channel_count(s)
        peers_online, peers_total = get_sip_peer_status(s)
        s.close()

        metrics.append(f'asterisk_active_channels {channels}')
        metrics.append(f'asterisk_sip_peers_online {peers_online}')
        metrics.append(f'asterisk_sip_peers_total {peers_total}')
        metrics.append(f'asterisk_up 1')
    except Exception:
        metrics.append(f'asterisk_up 0')
        metrics.append(f'asterisk_active_channels 0')
        metrics.append(f'asterisk_sip_peers_online 0')
        metrics.append(f'asterisk_sip_peers_total 0')

    return '\n'.join(metrics) + '\n'


class MetricsHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/metrics':
            output = collect_metrics()
            self.send_response(200)
            self.send_header('Content-Type', 'text/plain; version=0.0.4')
            self.end_headers()
            self.wfile.write(output.encode())
        else:
            self.send_response(404)
            self.end_headers()

    def log_message(self, format, *args):
        pass


if __name__ == '__main__':
    server = HTTPServer(('0.0.0.0', METRICS_PORT), MetricsHandler)
    print(f"Asterisk metrics exporter running on port {METRICS_PORT}")
    server.serve_forever()
