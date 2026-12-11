# Axyom agent kit — instructions for agents

You have the `axyom` CLI. It gives you Axyom's security knowledge base with a token that is
already configured. Do not ask the user for the token and never print it.

- **Before answering a security question** (a gap, how to fix it, framework controls, a tool,
  a CVE), look it up with `axyom kb`. How: [`skills/kb/SKILL.md`](skills/kb/SKILL.md).
- Cite the entries you used; if Axyom's knowledge does not cover it, say so.
- If `axyom` is not on `PATH`, it is in `~/.local/bin/axyom`.
- If it answers `"error": "no_token"` or `"unauthorized"`, ask the user to run `./install.sh`
  again with a valid token (stored in your secrets as `AXYOM_TOKEN`, never in the chat).
