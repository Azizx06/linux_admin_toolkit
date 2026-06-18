.PHONY: check test lint

check:
	./scripts/check.sh

test:
	bats tests

lint:
	shellcheck bin/lat install.sh lib/*.sh modules/*.sh scripts/*.sh tests/*.bash
