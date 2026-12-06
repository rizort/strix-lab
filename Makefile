.DEFAULT_GOAL := help
.PHONY: help setup check scan scan-standard scan-deep reports cleanup fix-reports

WRAPPER_SCAN_MODE ?= quick
export WRAPPER_SCAN_MODE

help:
	@printf '%s\n' 'make setup                 Создать шаблоны и собрать образы' 'make check                 Проверить конфигурацию без сканирования' 'make scan [TARGET=https://...] [BUDGET=10]' 'make scan-standard [TARGET=https://...] [BUDGET=10]' 'make scan-deep [TARGET=https://...] [BUDGET=10]' 'make reports               Показать сохранённые файлы' 'make fix-reports           Исправить владельца отчётов' 'make cleanup               Удалить контейнеры запуска и исправить отчёты'

setup:
	@umask 077; if [ ! -e .env ]; then cp .env.example .env; fi
	@umask 077; if [ ! -e scope.md ]; then cp scope.example.md scope.md; fi
	@mkdir -p strix_runs
	docker compose build
	docker pull ghcr.io/usestrix/strix-sandbox@sha256:3f1bf575830745935d8102aadcf70de66e4c3df174ecc375c715c51bf81ca719
	@printf '%s\n' 'Заполните .env и scope.md, затем выполните make check.'

check:
	@docker info >/dev/null || { printf '%s\n' 'Нет доступа к Docker daemon.' >&2; exit 1; }
	@docker compose config --quiet
	@docker compose run --rm --no-deps strix check

scan:
	@status=0; trap 'if [ -d strix_runs ]; then docker compose run --rm --no-deps --user 0 --entrypoint chown strix -R "$$(id -u):$$(id -g)" /work/strix_runs >/dev/null 2>&1 || true; fi' EXIT; docker compose run --rm --no-deps strix scan || status=$$?; exit $$status

scan-standard: override WRAPPER_SCAN_MODE=standard
scan-standard: scan

scan-deep: override WRAPPER_SCAN_MODE=deep
scan-deep: scan

reports:
	@if [ -d strix_runs ]; then find strix_runs -type f -print; else printf '%s\n' 'Отчётов пока нет.'; fi

fix-reports:
	@if [ -d strix_runs ]; then \
		docker compose run --rm --no-deps --user 0 --entrypoint chown strix -R "$$(id -u):$$(id -g)" /work/strix_runs; \
	fi

cleanup: fix-reports
	@docker compose rm --force --stop >/dev/null 2>&1 || true
