#!/bin/env python3

import os
import socket
import subprocess
import sys

print(f"argv: {sys.argv}")
HOST = os.environ.get("SSH_CLIENT", "Not set")
PORT = 6821
WAIT_PORT = 6822  # imlistening.py TCP: 끝날 때까지 기다린다
CONNECT_FAILED = 255  # -w 연결 실패 (arx_run이 Enter 대기 방식으로 대신한다)


def usage():
    print("usage(있는 그대로 원격 명령): eee [-w] <cmd args...>")
    print("\t-w: 원격 프로그램이 끝날 때까지 기다리고 그 종료 코드로 끝난다")
    sys.exit(1)


def send_and_wait(ipaddr, cmd):
    """TCP로 명령을 보내고 원격 프로그램의 종료 코드를 돌려준다."""
    try:
        s = socket.create_connection((ipaddr, WAIT_PORT), timeout=5)
    except OSError as e:
        print(f"eee -w: {ipaddr}:{WAIT_PORT} 연결 실패: {e}", file=sys.stderr)
        sys.exit(CONNECT_FAILED)

    with s:
        s.settimeout(None)  # 원격 프로그램이 끝날 때까지 기다린다
        s.sendall(cmd.encode())
        s.shutdown(socket.SHUT_WR)  # 명령 끝(EOF)
        reply = b""
        while chunk := s.recv(64):
            reply += chunk

    try:
        rc = int(reply)
    except ValueError:
        print(f"eee -w: 응답이 이상합니다: {reply!r}", file=sys.stderr)
        return 1
    print("rc:", rc)
    # 실행 실패(-1) 등은 1로, 255는 연결 실패용으로 남겨 둔다
    return rc if 0 <= rc < CONNECT_FAILED else 1


# arg1 cmd, arg2 args
wait = len(sys.argv) > 1 and sys.argv[1] == "-w"
args = sys.argv[2:] if wait else sys.argv[1:]
if not args:
    usage()
cmd = " ".join(args)

if HOST == "Not set":
    if wait:
        sys.exit(subprocess.run(cmd, check=False).returncode)
    print("->>", subprocess.Popen(cmd).pid)
else:
    ipaddr = HOST.split()[0]
    if wait:
        print("Sent:", cmd)
        sys.exit(send_and_wait(ipaddr, cmd))
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.sendto(cmd.encode(), 0, (ipaddr, PORT))
    s.close()
    print("Sent:", cmd)
