# Logbook

This workspace uses a local, uncommitted `logbook/` directory as the working
memory for the current conversation topic.

## Files

- Path: `logbook/NN-hyphenated-lowercase-title.md`
- Two-digit prefix, hyphenated lowercase title, `.md` suffix
- Example: `logbook/01-minimal-dictation-fork.md`
- `logbook/` is gitignored. Never stage or commit it.

## How to use it

- At session start, list `logbook/` and read the current (highest-numbered)
  document before planning or editing.
- While we stay on a topic, write and iterate in that same file. Update it as
  decisions land. It is the source of truth for the active thread, not a
  transcript dump.
- When the user says to increment, or we move to a clearly different topic,
  create the next number with an appropriate title and work from there. Do not
  reuse an earlier number.
- Keep entries concrete: keep/cut decisions, open questions, next actions.
  Skip recap padding.

## Do not

- Do not put logbook notes in `AGENTS.md`, specs, or committed docs unless the
  user asks to promote a decision.
- Do not recreate this convention from scratch in later sessions.
