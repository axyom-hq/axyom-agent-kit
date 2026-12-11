# Axyom kit — instructions for Claude Code

This folder is an Axyom kit: `axyom` is connected here (its token lives in this folder's
`.env`, which you must never read, print or commit). The `axyom` plugin is loaded with the
`axyom-kb` skill.

- Before answering a security question (a gap, how to fix it, framework controls, a tool, a
  CVE), use the `axyom-kb` skill: `axyom kb search`, `entry`, `related`, `cve`, `ask`.
- Cite the entries you used; if Axyom's knowledge does not cover it, say so.
- If `axyom` answers `"error": "no_token"` or `"unauthorized"`, ask the user to run
  `axyom login` in this folder. Never ask them to paste the token in the chat.
