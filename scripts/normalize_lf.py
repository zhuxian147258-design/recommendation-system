"""把仓库里的文本文件统一成 LF：容器 bind mount 的 shell 脚本不能带 CRLF。"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EXTS = {".sh", ".py", ".sql", ".yaml", ".yml", ".json", ".md", ".html", ".css", ".js", ".txt", ".env", ".example"}
SKIP_DIRS = {".git", ".venv", ".idea", "runtime", "__pycache__", "node_modules"}

changed = []
for p in ROOT.rglob("*"):
    if not p.is_file():
        continue
    if any(part in SKIP_DIRS for part in p.parts):
        continue
    if p.name.startswith(".") and p.name not in {".env", ".env.example", ".gitattributes", ".dockerignore", ".gitignore"}:
        continue
    if p.suffix.lower() not in EXTS and p.name not in {"Dockerfile", ".dockerignore", ".gitignore", ".env"}:
        continue
    try:
        data = p.read_bytes()
    except OSError:
        continue
    if b"\r\n" in data:
        p.write_bytes(data.replace(b"\r\n", b"\n"))
        changed.append(str(p.relative_to(ROOT)))

print(f"normalized {len(changed)} files to LF")
for c in changed:
    print("  ", c)
