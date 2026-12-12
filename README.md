# Friends

A local-first, single-owner AI operations system for Windows. You drive it from Discord. It plans multi-step work
across several AI models, writes code changes in isolated copies and gates them behind tests and your approval. It
also runs paper-only trading research, reviews Valorant and CS2 gameplay footage, and keeps a readable Obsidian vault.

> **Status: active personal project (December 2026).** This repository is documentation of a working
> implementation, written so others can understand and rebuild it. It is not a packaged product.
> Every result quoted here comes from the author's own machine; see [docs/RESULTS.md](docs/RESULTS.md) for what was
> measured and what was not.

## What it does

| You type in Discord | What happens |
|---|---|
| `!ask <question>` | One answer from the best available model (no tools, no files). |
| `!do <task>` | A *conductor* plans steps, assigns each to a model, runs them, gets an independent review from a second vendor, and writes the final answer. Runs queue; long input goes in a "brief" file. |
| `!task <project> <change>` | A coding agent edits an **isolated copy** of the project. Tests run, and you get a hash-bound patch. Nothing changes until you type `!task apply <id> <hash>`. |
| `!vault <words>` / `!clip <url or file>` | Search your Obsidian vault locally, or convert a web page or document into a vault note. |
| `!overnight ...` | Bounded unattended research or engineering batches with hard limits and stop commands. |

Behind that:

- **Local models** run through LM Studio, plus cloud models through a loopback router. A coder chain falls back from strong cloud coders to local ones. When it falls back, a cloud reviewer splits the task into small chunks the weaker local coders can handle.
- **A continuous engineering loop** works through frozen task packages. Every result goes through a static gate, hidden tests and a fresh evaluation before it counts.
- **Paper-trading research.** Forward tests are pre-registered and orders go only through a paper-host-pinned client, with caps and a kill switch.
- **Gameplay coaching.** Footage ingest, local speech transcription, HUD reading, heat maps, and rendered strat boards.
- **Game Guard** pauses AI workloads while the owner is gaming.

## Install

Double-click `installer\Install-Friends.cmd` and tick the parts you want: see [docs/SETUP.md](docs/SETUP.md).

## Documentation

| Doc | For |
|---|---|
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | How the pieces fit, with diagrams |
| [docs/COMPONENTS.md](docs/COMPONENTS.md) | Every component: purpose, key files, safety properties, tests |
| [docs/SETUP.md](docs/SETUP.md) | Step-by-step rebuild on your own Windows PC |
| [docs/SECURITY.md](docs/SECURITY.md) | Threat model and the boundaries that enforce it |
| [docs/RESULTS.md](docs/RESULTS.md) | Measured results, honestly labelled |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Known gaps and next steps |
| [CREDITS.md](CREDITS.md) | Every third-party project used, reviewed or borrowed from, with licence |

## Credit where it is due

Friends is glue and guardrails around other people's excellent work. LM Studio, OmniRoute, ClawCodex, Claude
Code, Codex CLI, discord.py, faster-whisper, defuddle, markitdown, obsidian-skills, Alpaca, valorant-api.com and
more are listed with links and licences in [CREDITS.md](CREDITS.md). Their code is **not** copied into this repository;
install them from their own sources.

## Publishing hygiene

[tools/sanitize_check.py](tools/sanitize_check.py) refuses a commit containing IP addresses, API keys or tokens,
e-mail addresses, Discord IDs, user-profile paths, or any term in a local, never-committed deny-list (names,
machine names, account numbers). Run it before every push.

## Licence

Friends' own code and documentation are released under the [MIT License](LICENSE). Third-party projects keep
their own licences; see [CREDITS.md](CREDITS.md).
