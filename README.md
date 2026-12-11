# axyom-agent-kit

Install the Axyom CLI (`axyom`) on a Linux machine — yours, a server, or an AI agent's own
computer (Grok Bot, Claude Code, Codex…) — and give the agent the instructions to use it.

This repository holds **no credentials**. The CLI does nothing without an Axyom token, which
your Axyom admin issues for one person and one domain.

## Install

1. Store your token as a secret named `AXYOM_TOKEN` (in Grok Bot: a secret card; elsewhere:
   an environment variable). Never paste it in a chat.
2. Run:

   ```sh
   git clone https://github.com/axyom-hq/axyom-agent-kit
   cd axyom-agent-kit && ./install.sh
   ```

   Without `AXYOM_TOKEN` in the environment, `install.sh` asks for it with hidden input.

3. Tell the agent: *"Read `axyom-agent-kit/AGENTS.md` and use `axyom` for security
   questions."*

`install.sh` downloads the static binary for your architecture (x86_64 or aarch64) from this
repository's releases, checks its sha256, installs it in `~/.local/bin`, stores the token in
`~/.config/axyom/` with mode 600 and runs `axyom whoami`.

## Use

```sh
axyom kb search "admin accounts without MFA"
axyom kb entry gap_type AX-GWS-2SV
axyom kb cve CVE-2024-3400
axyom whoami
```

See [`skills/kb/SKILL.md`](skills/kb/SKILL.md) for all commands.

## Security

- The token is read-only, limited per day and revocable by your Axyom admin.
- Anything the CLI returns is seen by the agent and by its model provider.
- Report security issues to your Axyom contact.
