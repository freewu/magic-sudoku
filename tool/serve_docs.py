#!/usr/bin/env python3
"""本地预览 docs 官网。

用法：
    python tool/serve_docs.py [port] [--no-open]
    just website [port]
"""

from __future__ import annotations

import argparse
import functools
import http.server
import sys
import threading
import webbrowser
from pathlib import Path
from typing import Callable

PREFERRED_PORT = 8080
PORT_SCAN_RANGE = range(PREFERRED_PORT, PREFERRED_PORT + 20)


class PreviewHandler(http.server.SimpleHTTPRequestHandler):
    """在默认访问日志前加上 [site] 前缀，便于区分。"""

    def log_message(self, format: str, *args: object) -> None:
        sys.stdout.write(f"[site] {self.address_string()} - {format % args}\n")
        sys.stdout.flush()


class PreviewServer(http.server.ThreadingHTTPServer):
    daemon_threads = True
    # Windows 的 SO_REUSEADDR 允许重复绑定同一端口，关闭以确保端口冲突能被发现。
    allow_reuse_address = sys.platform != "win32"


def configure_stdio() -> None:
    """统一使用 UTF-8 输出，避免 Windows 管道下中文乱码。"""
    for stream in (sys.stdout, sys.stderr):
        reconfigure = getattr(stream, "reconfigure", None)
        if reconfigure is not None:
            reconfigure(encoding="utf-8", errors="replace")


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="本地预览 docs 官网")
    parser.add_argument(
        "port",
        nargs="?",
        type=int,
        default=None,
        help=f"监听端口；省略时优先 {PREFERRED_PORT}，被占用则自动选择其他端口",
    )
    parser.add_argument(
        "--no-open",
        action="store_true",
        help="不自动打开浏览器",
    )
    return parser.parse_args()


def bind_server(
    handler: Callable[..., http.server.BaseHTTPRequestHandler],
    port: int | None,
) -> PreviewServer:
    if port is not None:
        return PreviewServer(("127.0.0.1", port), handler)

    last_error: OSError | None = None
    for candidate in PORT_SCAN_RANGE:
        try:
            return PreviewServer(("127.0.0.1", candidate), handler)
        except OSError as exc:
            last_error = exc
    # 所有常见端口都被占用时交给系统分配一个空闲端口。
    try:
        return PreviewServer(("127.0.0.1", 0), handler)
    except OSError:
        if last_error is not None:
            raise last_error
        raise


def main() -> int:
    configure_stdio()
    args = parse_args()
    if args.port is not None and not 1 <= args.port <= 65535:
        print(f"端口无效：{args.port}（应在 1-65535 之间）", file=sys.stderr)
        return 1

    docs_dir = Path(__file__).resolve().parent.parent / "docs"
    index_file = docs_dir / "index.html"
    if not index_file.is_file():
        print(f"找不到官网入口：{index_file}", file=sys.stderr)
        return 1

    handler = functools.partial(PreviewHandler, directory=str(docs_dir))
    try:
        server = bind_server(handler, args.port)
    except OSError as exc:
        print(
            f"无法监听 127.0.0.1:{args.port}：{exc}\n"
            f"端口可能已被占用，请换一个端口：just website {args.port + 1}",
            file=sys.stderr,
        )
        return 1

    actual_port = server.server_address[1]
    url = f"http://127.0.0.1:{actual_port}/"
    print(f"官网目录：{docs_dir}")
    print(f"预览地址：{url}")
    if not args.no_open:
        timer = threading.Timer(0.4, lambda: webbrowser.open(url))
        timer.daemon = True
        timer.start()
    print("按 Ctrl+C 停止预览。")
    sys.stdout.flush()

    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n已停止官网预览。")
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
