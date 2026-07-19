FILTER = draft-mark.lua
INPUTS = $(wildcard test/input/*.md)
FORMATS = html latex context typst
PANDOC ?= pandoc

.PHONY: test test-quarto generate-tests clean

test-quarto: PANDOC = quarto pandoc
test-quarto: test

test:
	@failed=0; \
	for f in $(INPUTS); do \
		name=$$(basename $$f .md); \
		for fmt in $(FORMATS); do \
			$(PANDOC) --lua-filter=$(FILTER) $$f -t $$fmt \
				> /tmp/dm_$${name}_$${fmt}.out \
				2>/tmp/dm_$${name}_$${fmt}.err; \
			if [ "$$fmt" = "latex" ]; then \
				perl -0777 -pi -e \
					's/\\hypertarget\{[^}]*\}\{%\n(\\\w+\{.*?\\label\{[^}]*\})\}/$$1/g' \
					/tmp/dm_$${name}_$${fmt}.out; \
			fi; \
			stdout_ok=1; stderr_ok=1; \
			if ! diff -q /tmp/dm_$${name}_$${fmt}.out \
					test/expected/$${name}-$${fmt}.out \
					> /dev/null 2>&1; then \
				echo "FAIL: $$name ($$fmt stdout)"; \
				diff /tmp/dm_$${name}_$${fmt}.out \
					test/expected/$${name}-$${fmt}.out; \
				stdout_ok=0; failed=1; \
			fi; \
			if [ -f test/expected/$${name}-$${fmt}.err ]; then \
				if ! diff -q /tmp/dm_$${name}_$${fmt}.err \
						test/expected/$${name}-$${fmt}.err \
						> /dev/null 2>&1; then \
					echo "FAIL: $$name ($$fmt stderr)"; \
					diff /tmp/dm_$${name}_$${fmt}.err \
						test/expected/$${name}-$${fmt}.err; \
					stderr_ok=0; failed=1; \
				fi; \
			elif [ -s /tmp/dm_$${name}_$${fmt}.err ]; then \
				echo "FAIL: $$name ($$fmt unexpected stderr)"; \
				cat /tmp/dm_$${name}_$${fmt}.err; \
				stderr_ok=0; failed=1; \
			fi; \
			[ $$stdout_ok -eq 1 ] && [ $$stderr_ok -eq 1 ] \
				&& echo "PASS: $$name ($$fmt)"; \
		done; \
	done; \
	exit $$failed

generate-tests:
	@mkdir -p test/expected
	@for f in $(INPUTS); do \
		name=$$(basename $$f .md); \
		for fmt in $(FORMATS); do \
			pandoc --lua-filter=$(FILTER) $$f -t $$fmt \
				> test/expected/$${name}-$${fmt}.out \
				2>test/expected/$${name}-$${fmt}.err.tmp; \
			if [ -s test/expected/$${name}-$${fmt}.err.tmp ]; then \
				mv test/expected/$${name}-$${fmt}.err.tmp \
					test/expected/$${name}-$${fmt}.err; \
			else \
				rm -f test/expected/$${name}-$${fmt}.err.tmp; \
			fi; \
			echo "Generated: $$name ($$fmt)"; \
		done; \
	done

clean:
	rm -f /tmp/dm_*.out /tmp/dm_*.err
