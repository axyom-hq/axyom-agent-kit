# axyom-agent-kit

Install the Axyom CLI (`axyom`) on a Linux machine — yours, a server, or an AI agent's own
computer (Grok Bot, Claude Code, Codex…) — together with the skills an agent needs to use it.

This repository holds **no credentials**. The CLI does nothing without an Axyom token, which
your Axyom admin issues for one person and one domain.

## Install and connect

```sh
git clone https://github.com/axyom-hq/axyom-agent-kit ~/axyom/acme.example
cd ~/axyom/acme.example
./install.sh        # the static binary for x86_64 or aarch64, sha256-checked, in ~/.local/bin
axyom login         # asks for your token (hidden) and checks it
```

- **One folder, one token, one domain.** `axyom login` stores the token in this folder's
  `.env` (mode 600, ignored by git); inside the folder that is the only source. For another
  domain, clone the kit into another folder.
- **Agents without a terminal prompt** (Grok Bot): store the token as a secret named
  `AXYOM_TOKEN`; `axyom login` takes it from there. Never paste it in a chat.

## Use

- **Claude Code:** `axyom claude` starts it in this folder with Axyom's skills loaded.
- **Other agents:** tell them *"Read `AGENTS.md` in the kit folder and use `axyom` for
  security questions."*
- **By hand:**

  ```sh
  axyom kb search "admin accounts without MFA"
  axyom kb entry gap_type AX-GWS-2SV
  axyom kb cve CVE-2024-3400
  axyom whoami
  ```

All commands: [`plugin/skills/kb/SKILL.md`](plugin/skills/kb/SKILL.md). Update the skills
with `git pull` and the binary with `./install.sh`.

## Security

- The token is read-only, limited per day and revocable by your Axyom admin.
- Anything the CLI returns is seen by the agent and by its model provider.
- `axyom logout` removes the token from the folder.
