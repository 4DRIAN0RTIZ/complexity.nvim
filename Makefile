SPECS ?= $(wildcard tests/*_spec.lua)

.PHONY: test
test:
	@for spec in $(SPECS); do nvim --headless -u NONE -l $$spec || exit 1; echo; done
