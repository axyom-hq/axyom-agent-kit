---
name: axyom-kb
description: Look up Axyom's security knowledge base from the terminal with the `axyom kb` CLI — security gaps, remediation actions, playbooks, framework controls (ISO 27001, ENS, NIS2…), their mappings, tools and CVEs. Use it before answering a security question, so the answer rests on Axyom's published entries instead of memory.
---

# axyom kb — Axyom's security knowledge base

`axyom` is installed and connected (`axyom login` in the kit folder). Run it from the kit folder. Every command prints
one line of JSON. Exit code 0 = done, 1 = the service said no (read `message`), 2 = no token,
no network or wrong usage.

## When to use it

- Before answering anything about a security gap, how to fix it, which controls of a framework
  apply, which tool detects it, or a CVE.
- Cite the entries you used (`kind` + `key` + `rev`). If the knowledge base does not cover the
  question, say so instead of guessing.

## Commands

| Need | Command |
|---|---|
| Find entries | `axyom kb search "<english terms>" [--kind gap_type] [--limit 10]` |
| Read one entry | `axyom kb entry <kind> <key> [--rev N]` |
| What an entry is linked to (its action, controls, detecting tool) | `axyom kb related <kind> <key> [--kind framework_control]` |
| A CVE: description, products, CVSS, today's EPSS, KEV | `axyom kb cve CVE-2024-3400` |
| A drafted answer with citations | `axyom kb ask "<question>"` |
| Who the token is | `axyom whoami` |

Common kinds: `gap_type`, `playbook`, `action_type`, `framework`, `framework_control`,
`framework_mapping`, `tool`.

## Rules

- **Search in English.** The knowledge is stored in English; translate the user's terms first.
- **Prefer `search` → `entry` → `related`.** They are exact and unlimited. `ask` uses a model,
  has a **daily limit per token**, and is best for questions that cross several entries.
- **Never put customer data in a query**: no emails, public IPs, hostnames, names or secrets.
  The service rejects them.
- **Never print, paste or commit the token**, and never read the kit's `.env`: the CLI reads
  it by itself.
- On `"error": "forbidden"` the token does not cover that command; on `"ask_limit"` keep
  going with `search`; on `"unauthorized"` the token is wrong or revoked: tell the user to get
  a new one from their Axyom admin and run `axyom login` again.

## Example

```sh
axyom kb search "admin accounts without MFA" --kind gap_type --limit 3
axyom kb entry gap_type AX-GWS-2SV
axyom kb related gap_type AX-GWS-2SV --kind framework_control
```
