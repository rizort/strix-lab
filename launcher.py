"""Validate configuration without contacting the target or model provider."""
import math
import os
import shutil
import sys
from importlib.metadata import version
from pathlib import Path
from urllib.parse import urlsplit


def fail(message):
    print(f"Ошибка: {message}", file=sys.stderr)
    raise SystemExit(1)


def validate_common():
    for name in ("STRIX_LLM", "LLM_API_KEY"):
        if not os.environ.get(name, "").strip():
            fail(f"заполните {name} в .env")
    scope = Path("/work/scope.md")
    if not scope.is_file() or not scope.read_text(encoding="utf-8").strip():
        fail("заполните scope.md")
    if "REPLACE_THIS_TEMPLATE" in scope.read_text(encoding="utf-8"):
        fail("заполните scope.md и удалите строку REPLACE_THIS_TEMPLATE")


def validate_scan():
    target = os.environ.get("TARGET", "").strip()
    try:
        parsed = urlsplit(target)
        valid_url = (
            parsed.scheme in ("http", "https")
            and bool(parsed.hostname)
            and parsed.username is None
            and parsed.password is None
            and not any(c.isspace() or ord(c) < 32 for c in target)
            and (parsed.port is None or 0 < parsed.port < 65536)
        )
    except ValueError:
        valid_url = False
    if not valid_url:
        fail("TARGET должен быть HTTP(S) URL без логина и пароля")
    budget = os.environ.get("BUDGET", "")
    try:
        amount = float(budget)
    except ValueError:
        fail("BUDGET должен быть положительным числом в USD")
    if not math.isfinite(amount) or amount <= 0:
        fail("BUDGET должен быть положительным числом в USD")
    mode = os.environ.get("WRAPPER_SCAN_MODE", "")
    if mode not in ("quick", "standard", "deep"):
        fail("WRAPPER_SCAN_MODE должен быть quick, standard или deep")
    return target, budget, mode


def main():
    action = sys.argv[1] if len(sys.argv) == 2 else ""
    if action not in ("check", "scan"):
        fail("ожидалась команда check или scan")
    validate_common()
    if action == "check":
        if not shutil.which("docker"):
            fail("Docker CLI отсутствует в контейнере; пересоберите образ через make setup")
        import docker
        try:
            client = docker.from_env()
            client.ping()
            client.images.get(os.environ["STRIX_IMAGE"])
        except docker.errors.ImageNotFound:
            fail("образ sandbox отсутствует; выполните make setup")
        except docker.errors.DockerException as exc:
            fail(f"контейнер не может подключиться к Docker daemon: {exc}")
        finally:
            if 'client' in locals():
                client.close()
        print(f"Strix {version('strix-agent')}: конфигурация и Docker доступны. "
              "LLM и сайт не проверялись.")
        return
    target, budget, mode = validate_scan()
    os.execvp("strix", ["strix", "-n", "--target", target, "--scan-mode", mode,
                         "--max-budget", budget, "--instruction-file", "/work/scope.md"])


if __name__ == "__main__":
    main()
