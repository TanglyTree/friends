# Security model

Friends runs AI agents that can write code, browse and touch a brokerage API on the owner's own PC. The design
assumes that **models make mistakes and that any text they read may be hostile**: web pages, documents, briefs,
tool output. The defences are structural, not prompt-based.

## Who can do what

| Actor | Can | Cannot |
|---|---|---|
| Owner (one Discord account) | Run every command; apply patches by hash; approve lessons | Nothing is automatic; even the owner applies patches explicitly |
| Anyone else on Discord | Nothing; their messages are ignored before parsing | |
| Planner and step models | Produce text | Run code, touch files, call brokers |
| Coder agents | Edit an **isolated copy** with a fixed tool list | Touch the live project, run shell commands (Claude CLI coder), use extra MCP servers |
| Overnight workers | Work inside an authorized workspace with a fixed tool profile | Widen their own tools, workspace or limits; skills cannot grant capabilities |
| Paper-trading code | Place paper orders through one pinned client, under caps | Reach any live-money host; the code refuses anything else |

## Boundaries

1. **Loopback only.** Every local service (model server, router, gateways, market data) binds to `127.0.0.1`. The Discord bot is the only path in from outside, and it connects outward.
2. **Hash-bound changes.** Patches, task packages, config snapshots and evaluation code are hashed. A change to a hash invalidates the approval or the run.
3. **Protected files.** Authentication, approval, sandbox, secret-handling and task-runner files need a second explicit confirmation to change.
4. **Isolated evaluation.** Hidden test cases never leave the validator, and the reviewer sees only counts. Evaluation workers get a clean profile, so host skills and memory can't leak in. Prompts are never tuned against an evaluation's acceptance cases.
5. **Secrets.**
   - Secrets live only in user environment variables, or a file whose exact path is given by `SECRETS_FILE`.
   - Settings objects mask them, and `leakscan` redacts known patterns from logs, tasks and clips.
   - Agents are told never to read the secrets folder, and the copy step excludes it.
6. **Untrusted content.** Clipped pages, briefs and vault notes are wrapped and labelled as data. Clipping refuses private and loopback addresses, so a URL can't reach internal services.
7. **Third-party intake.** New skills and tools get a static review without running any code. Installation copies only the chosen files and records the source commit and the SHA-256 of each file. No plugin hooks, no `curl | sh`, no `npx @latest`.
8. **Money.** Trading is paper only and research is pre-registered. Any live-money capability would be a separate project with separate approval.

## Known weaknesses

- **One machine, one owner.** Anyone with the owner's Discord account or Windows session has full control.
- **Partly pinned dependencies.** The bridge's `requirements.txt` is not version-pinned, although tools installed later (markitdown, defuddle) are. See [ROADMAP.md](ROADMAP.md).
- **Prompt-injection defences are layered, not proven.** The structural limits (isolated copies, fixed tools, hash-bound apply) are what actually contain a compromised model.

## Pre-publication scan (December 2026)

Before any source is published, the whole codebase and the bridge's git history were scanned with
`tools/sanitize_check.py` plus vendor key patterns:

- **Hard-coded secrets:** none found. Keys and tokens are read from hidden prompts or environment variables. `.env.example` holds placeholders only.
- **Git history:** no key or token patterns found.
- **Must be parameterised before source release:** the owner's Discord user ID in launcher scripts and connector config; a private-network address in the gateway client; absolute user-profile paths in generated artifacts.
- **Must be excluded from any source release:** runtime state (conductor inbox, outbox, notifications, connector history, task copies, run evidence). These hold message and user IDs.
