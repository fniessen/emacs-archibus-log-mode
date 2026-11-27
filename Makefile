EMACS ?= emacs

.PHONY: help test check-parens

# Show available targets.
help:
	@printf '%s\n' "Usage: make TARGET" "" "Targets:"
	@awk '\
	/^[[:space:]]*#[[:space:]]/ { \
		description = $$0; \
		sub(/^[[:space:]]*#[[:space:]]*/, "", description); \
		next; \
	} \
	/^[a-zA-Z0-9_-]+:/ { \
		target = $$0; \
		sub(/:.*/, "", target); \
		printf "  %-15s %s\n", target, description; \
		description = ""; \
		next; \
	} \
	{ description = "" }' [Mm]akefile

# Run all project tests.
test: check-parens

# Check Emacs Lisp files for unbalanced parentheses.
check-parens:
	$(EMACS) --batch --quick --eval '(with-temp-buffer (emacs-lisp-mode) (insert-file-contents "lisp/archibus-log.el") (check-parens))'
