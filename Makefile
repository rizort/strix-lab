.DEFAULT_GOAL := help
.PHONY: help setup check scan scan-standard scan-deep reports

WRAPPER_SCAN_MODE ?= quick
export WRAPPER_SCAN_MODE

help:
	@printf '%s\n' 'make setup                 Создать шаблоны и собрать образы' 'make check                 Проверить конфигурацию без сканирования' 'make scan [TARGET=https://...] [BUDGET=10]' 'make scan-standard [TARGET=https://...] [BUDGET=10]' 'make scan-deep [TARGET=https://...] [BUDGET=10]' 'make reports               Показать сохранённые файлы'

setup:
	@umask 077; if [ ! -e .env ]; then cp .env.example .env; fi
	@umask 077; if [ ! -e scope.md ]; then cp scope.example.md scope.md; fi
	@mkdir -p strix_runs
	docker compose build
	docker pull ghcr.io/usestrix/strix-sandbox:1.4.2
	@printf '%s\n' 'Заполните .env и scope.md, затем выполните make check.'

check:
	@docker info >/dev/null || { printf '%s\n' 'Нет доступа к Docker daemon.' >&2; exit 1; }
	@docker compose config --quiet
	@docker compose run --rm --no-deps strix check

scan:
	@docker compose run --rm --no-deps strix scan

scan-standard: override WRAPPER_SCAN_MODE=standard
scan-standard: scan

scan-deep: override WRAPPER_SCAN_MODE=deep
scan-deep: scan

reports:
	@if [ -d strix_runs ]; then find strix_runs -type f -print; else printf '%s\n' 'Отчётов пока нет.'; fi
