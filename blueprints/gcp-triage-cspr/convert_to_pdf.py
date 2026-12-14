#!/usr/bin/env python3
"""CSPR Markdown to Formatted HTML & PDF Converter.

Converts a CSPR Remediation Plan Markdown document into a styled HTML document
and print-ready PDF using Pandoc and Headless Chrome/Chromium.
"""

import argparse
import contextlib
import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path


def find_repo_root(start_dir: str) -> str:
    """Walks upward from start_dir to locate the repository root."""
    current = os.path.abspath(start_dir)
    while True:
        if os.path.exists(os.path.join(current, ".git")) or os.path.isdir(
            os.path.join(current, "workspace")
        ):
            return current
        parent = os.path.dirname(current)
        if parent == current:
            return os.path.abspath(os.path.join(start_dir, "..", ".."))
        current = parent


SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = find_repo_root(SCRIPT_DIR)

DEFAULT_MD_PATH = os.path.join(
    REPO_ROOT,
    "workspace",
    "outputs",
    "CSPR_Remediation_Plan.md",
)
WORKSPACE_CSS_PATH = os.path.join(REPO_ROOT, "workspace", "outputs", "style.css")
BUNDLED_CSS_PATH = os.path.join(SCRIPT_DIR, "style.css")
DEFAULT_CSS_PATH = (
    WORKSPACE_CSS_PATH if os.path.exists(WORKSPACE_CSS_PATH) else BUNDLED_CSS_PATH
)


def find_chrome_binary() -> str | None:
    """Auto-detects Chrome or Chromium executable across macOS and Linux."""
    mac_paths = [
        "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
        "/Applications/Google Chrome Canary.app/Contents/MacOS/Google Chrome Canary",
        "/Applications/Chromium.app/Contents/MacOS/Chromium",
        os.path.expanduser(
            "~/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
        ),
    ]
    for path in mac_paths:
        if os.path.exists(path) and os.access(path, os.X_OK):
            return path

    for bin_name in [
        "google-chrome",
        "google-chrome-stable",
        "chromium",
        "chromium-browser",
        "chrome",
    ]:
        found = shutil.which(bin_name)
        if found:
            return found

    return None


def convert_md_to_html(md_path: str, css_path: str, html_path: str) -> bool:
    """Converts a Markdown file to styled HTML using Pandoc."""
    if not os.path.exists(md_path):
        print(f"[ERROR] Input Markdown file not found: {md_path}", file=sys.stderr)
        return False

    pandoc_bin = shutil.which("pandoc")
    if not pandoc_bin:
        print(
            "[ERROR] 'pandoc' is not installed or not in PATH. Please install pandoc.",
            file=sys.stderr,
        )
        return False

    if not os.path.isfile(css_path):
        print(f"[ERROR] CSS stylesheet not found: {css_path}", file=sys.stderr)
        return False

    css_dir = os.path.dirname(os.path.abspath(html_path))
    if css_dir:
        os.makedirs(css_dir, exist_ok=True)

    csp_meta = (
        '<meta http-equiv="Content-Security-Policy" '
        "content=\"default-src 'none'; script-src 'none'; object-src 'none'; "
        "base-uri 'none'; style-src 'self' 'unsafe-inline' "
        "https://fonts.googleapis.com; font-src https://fonts.gstatic.com; "
        "img-src 'self' data:;\">\n"
    )
    css_abs = os.path.abspath(css_path)
    css_arg = os.path.relpath(css_abs, css_dir)

    print("[HTML] Converting Markdown to HTML with Pandoc...", flush=True)
    start_time = time.time()
    csp_header_path = None
    try:
        with tempfile.NamedTemporaryFile(
            mode="w",
            encoding="utf-8",
            suffix=".html",
            delete=False,
        ) as hdr_f:
            hdr_f.write(csp_meta)
            csp_header_path = hdr_f.name

        cmd = [
            pandoc_bin,
            "-f",
            "gfm-yaml_metadata_block",
            "-c",
            css_arg,
            "--include-in-header",
            csp_header_path,
            os.path.abspath(md_path),
            "-s",
            "-o",
            os.path.abspath(html_path),
        ]
        print(f"       Command: {' '.join(cmd)}", flush=True)
        subprocess.run(
            cmd,
            cwd=css_dir,
            check=True,
            capture_output=True,
            text=True,
        )
        elapsed = time.time() - start_time
        html_size = os.path.getsize(html_path) / (1024 * 1024)
        print(
            f"[HTML] Successfully generated: {html_path} "
            f"({html_size:.2f} MB in {elapsed:.1f}s)"
        )
        return True
    except subprocess.CalledProcessError as exc:
        print(f"[ERROR] Pandoc conversion failed: {exc.stderr}", file=sys.stderr)
        return False
    finally:
        if csp_header_path and os.path.exists(csp_header_path):
            with contextlib.suppress(OSError):
                os.unlink(csp_header_path)


def convert_html_to_pdf(
    html_path: str,
    pdf_path: str,
    chrome_path: str | None = None,
    no_sandbox: bool = False,
) -> bool:
    """Converts an HTML file to PDF using Headless Chrome."""
    if not os.path.exists(html_path):
        print(f"[ERROR] HTML file not found: {html_path}", file=sys.stderr)
        return False

    chrome_bin = chrome_path or find_chrome_binary()
    if not chrome_bin:
        print(
            "[ERROR] Google Chrome / Chromium executable not found on system.",
            file=sys.stderr,
        )
        print(
            "        Please install Google Chrome or pass "
            "--chrome-path /path/to/chrome",
            file=sys.stderr,
        )
        return False

    html_abs = os.path.abspath(html_path)
    pdf_abs = os.path.abspath(pdf_path)
    pdf_dir = os.path.dirname(pdf_abs)
    if pdf_dir:
        os.makedirs(pdf_dir, exist_ok=True)
    file_url = Path(html_abs).as_uri()

    cmd = [
        chrome_bin,
        "--headless",
        "--disable-gpu",
        "--disable-extensions",
        "--disable-background-networking",
        "--disable-default-apps",
        "--no-pdf-header-footer",
        f"--print-to-pdf={pdf_abs}",
    ]
    if no_sandbox or getattr(os, "geteuid", lambda: -1)() == 0:
        cmd.append("--no-sandbox")
    cmd.append(file_url)

    print("[PDF] Exporting HTML to PDF using Headless Chrome...")
    print(f"      Chrome: {chrome_bin}")
    print(f"      Target: {pdf_path}")
    start_time = time.time()
    try:
        subprocess.run(
            cmd,
            check=True,
            capture_output=True,
            text=True,
        )
        elapsed = time.time() - start_time
        if os.path.exists(pdf_path):
            pdf_size = os.path.getsize(pdf_path) / (1024 * 1024)
            print(
                f"[PDF] Successfully generated: {pdf_path} "
                f"({pdf_size:.2f} MB in {elapsed:.1f}s)"
            )
            return True
        print("[ERROR] PDF file was not created by Chrome.", file=sys.stderr)
        return False
    except subprocess.CalledProcessError as exc:
        print(f"[ERROR] Chrome PDF conversion failed: {exc.stderr}", file=sys.stderr)
        return False


def main() -> None:
    """CLI entrypoint for Markdown to HTML and PDF conversion."""
    parser = argparse.ArgumentParser(
        description=(
            "Convert CSPR Remediation Plan Markdown into styled HTML "
            "and print-ready PDF."
        )
    )
    parser.add_argument(
        "--md",
        type=str,
        default=DEFAULT_MD_PATH,
        help=f"Path to input Markdown file (default: {DEFAULT_MD_PATH})",
    )
    parser.add_argument(
        "--css",
        type=str,
        default=DEFAULT_CSS_PATH,
        help=f"Path to style.css file (default: {DEFAULT_CSS_PATH})",
    )
    parser.add_argument(
        "--html",
        type=str,
        default=None,
        help="Path to output HTML file (default: alongside --md with .html extension)",
    )
    parser.add_argument(
        "--pdf",
        type=str,
        default=None,
        help="Path to output PDF file (default: alongside --md with .pdf extension)",
    )
    parser.add_argument(
        "--chrome-path",
        type=str,
        default=None,
        help="Optional path to Google Chrome or Chromium binary",
    )
    parser.add_argument(
        "--html-only",
        action="store_true",
        help="Convert to HTML only, skipping PDF generation",
    )
    parser.add_argument(
        "--no-sandbox",
        action="store_true",
        help="Pass --no-sandbox to Chrome (only for restricted container environments)",
    )

    args = parser.parse_args()

    md_stem, _ = os.path.splitext(args.md)
    html_path = args.html or f"{md_stem}.html"
    pdf_path = args.pdf or f"{md_stem}.pdf"

    print("=" * 80)
    print("[CONVERT] CSPR Report HTML & PDF Generator Starting...")
    print(f"Input MD:    {os.path.abspath(args.md)}")
    print(f"CSS File:    {os.path.abspath(args.css)}")
    print(f"Output HTML: {os.path.abspath(html_path)}")
    print(f"Output PDF:  {os.path.abspath(pdf_path)}")
    print("=" * 80)

    html_success = convert_md_to_html(args.md, args.css, html_path)
    if not html_success:
        sys.exit(1)

    if args.html_only:
        print("[SUCCESS] HTML generation complete (--html-only specified).")
        sys.exit(0)

    pdf_success = convert_html_to_pdf(
        html_path, pdf_path, args.chrome_path, no_sandbox=args.no_sandbox
    )
    if not pdf_success:
        sys.exit(1)

    print("=" * 80)
    print("ALL EXPORTS COMPLETED SUCCESSFULLY!")
    print(f"  - HTML: {os.path.abspath(html_path)}")
    print(f"  - PDF:  {os.path.abspath(pdf_path)}")
    print("=" * 80)


if __name__ == "__main__":
    main()
