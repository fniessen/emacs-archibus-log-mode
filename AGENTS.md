# archibus-emacs-log-mode - Project Guidelines

## Context and sources

An Emacs major mode for viewing Archibus logs.

The implementation is `lisp/archibus-log.el`; usage is documented in
`README.org`. Preserve log recognition, font-lock behavior, and existing key
bindings.

## Changes and precautions

- Keep changes focused and preserve unrelated working-tree edits.
- If a file is generated from an Org/Babel source, edit that source and
  regenerate only the affected output; inspect tangle directives first.
- Check Emacs Lisp parentheses and load the changed file in a clean Emacs
  session; inspect highlighting on a representative log without connecting to
  Archibus.

## Org mode headers

- Recursively scan this Git repository's `.txt` files and prepend the
  following exact first line when missing:

  ```text
  # Hey Emacs, this is a -*- org -*- file ...
  ```

- Preserve the rest of the file and its line endings. Do not follow
  symbolic links, scan `.git`, or cross into nested Git repositories.
- For `.org` files, omit this redundant header; remove it only when it
  matches the exact first line above.

## Validation

- For documentation-only changes, review the diff and affected local
  links; run an export only when rendering is part of the change.
- Never report an unrun or unavailable validation as successful. Do not
  install new tooling solely to validate an instructions-file change.
