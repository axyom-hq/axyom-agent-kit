# Axyom kit — instructions for agents

You have the `axyom` CLI, connected in this folder. It gives you Axyom's security knowledge
base. Run it from this folder; do not ask for the token, never print it and never read `.env`.

- **Before answering a security question** (a gap, how to fix it, framework controls, a tool,
  a CVE), look it up with `axyom kb`. How: [`plugin/skills/kb/SKILL.md`](plugin/skills/kb/SKILL.md).
- Cite the entries you used; if Axyom's knowledge does not cover it, say so.
- If `axyom` is not on `PATH`, it is in `~/.local/bin/axyom`.
- If it answers `"error": "no_token"` or `"unauthorized"`: the user (or you, if the token is
  in your secrets as `AXYOM_TOKEN`) runs `axyom login` in this folder.
