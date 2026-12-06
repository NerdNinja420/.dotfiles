# setup/ — install scripts and lessons

`scripts/` installs and configures the machine: run `scripts/main.sh`, which sources the topic
scripts in order. Each topic script also runs on its own, e.g. `scripts/python.sh` after a
pull on the other machine. `lessons/` holds what the scripts cannot: why things are built
the way they are, the steps a script cannot do, and the recipes for later. Start a new machine
with `lessons/reinstall.md`.

**What belongs in `scripts/`:** every step a fresh machine needs that can run unattended and be
re-run safely — package installs, config files, service enables, symlinks, source builds.

**What does not:** anything needing a secret, a GUI, a router, or a decision. The script does not
attempt those; it prints a `warn` naming the lesson that has the manual checklist.

A command lives in exactly one place. Automatable → `scripts/`, and the lesson names the script.
Manual → the lesson, and the script names the lesson.

## Script layout

Every script, including the topic scripts `main.sh` sources and the hook scripts elsewhere in
the repo that it installs, starts the same way:

```zsh
#!/usr/bin/env zsh
# name.sh — what it does, in one line
#
# How it is run (sourced by main.sh, by a pacman hook, on its own), what it expects to
# exist, and the lesson that explains it. Two to five lines.

code
```

- The shebang comes first even in a sourced script: it names the shell the code is written for
  (zsh for `scripts/`; the pacman and mkinitcpio hook scripts are bash).
- Sections inside a script are `# ─── Title ───…` rules, padded to 80 columns.
- Other comments are one line, only where a step is surprising, and say *why*.

## Lesson layout

One topic per file, in this order (leave out sections that would be empty):

```md
# Title

One paragraph: what it is, which machine, when it was set up, and which script does the work.

## Why
The constraints that forced the approach — what is impossible to reconstruct from the script
six months later.

## Manual checklist
Numbered steps the scripts cannot do: secrets, GUIs, routers, per-machine decisions.

## Recurring operations
Update, rollback and debugging recipes.
```

Topics that need finer structure use `###` subsections inside these three. Never repeat a
command a script already runs; name the script instead.
