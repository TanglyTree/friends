# Components

Paths are relative to `<FRIENDS_ROOT>`, the folder you choose for Friends (the author uses a dedicated data
drive). Test counts are as of December 2026.

## 1. BangleBip: the Discord bridge (`ProductionDev/discord-bridge`)

| Module | Purpose | Safety properties |
|---|---|---|
| `bridge/bot.py` | discord.py client and command dispatch | Ignores everyone except the IDs in `DISCORD_ALLOWED_USER_IDS`. Durable outbox, so a reply survives a crash. |
| `bridge/config.py` | Typed settings from environment variables | Secrets are masked in `repr`. It reads a secrets file only from the exact path in `SECRETS_FILE`, never searching for `.env`. |
| `bridge/ask.py` | `!ask`; model routing through the loopback router; `chunks()` splits replies to Discord size and converts LaTeX | Routes only to a loopback gateway. Skips models that are cooling down from rate limits. |
| `bridge/conductor.py` | `!do`: plan, steps, cross-vendor review, final answer; run queue; briefs; `NEEDS_OWNER` | Briefs are treated as data. Evaluation and held-out briefs are refused on external routes. |
| `bridge/task.py` | `!task`: isolated copy, coder chain, chunked fallback, test gate, hash-bound patch | Protected-file list. A patch's hash must match at apply time. The coder gets a minimal environment and limited tools. |
| `bridge/codemap.py` | AST code map (signatures plus first doc lines) ranked by relevance to the task | Pure AST parse; it never imports or executes the code. |
| `bridge/vault.py` | BM25 vault search, cited snippets for prompts, `!vault`, `!clip` | Refuses non-public URLs and secret-looking paths. Clipped text is redacted, labelled as data, and written only to `Clippings/`. |
| `bridge/vault_skills.py` | Adds the relevant Obsidian skill sections to prompts for vault tasks | Trusted, provenance-checked text only, within a character budget. |
| `bridge/worker_protocols.py` | Guardrails, worker operating protocol, and one deterministic skill per worker | Skills are versioned and digested. Text that tries to grant capabilities is rejected. |
| `bridge/overnight.py`, `overnight_queue.py` | Bounded unattended batches and a durable queue | Hard ceilings on workers, time and no-progress. A restart never silently relaunches a run. |
| `bridge/leakscan.py` | Redacts key and token patterns from anything stored or shown | Used by tasks, clips and logs. |
| `tools/next_do_trigger.py` | One-shot follow-up `!do` or restart after a run ends | Single-fire and self-disabling. |
| `worker_skills/*.md` | research, repo-review, engineering, code-review, knowledge-ingest, obsidian | `obsidian.md` is generated from reviewed upstream files and refuses to build if a hash changed. |

Tests: `tests/` (321 tests). Run them with `.venv\Scripts\python.exe -B -m unittest discover -s tests -p "test_*.py"`.

## 2. friends-autonomy: the engineering loop and evaluation harness

| Part | Purpose |
|---|---|
| `friends_loop.py`, `controller.py` | One frozen task at a time. Single-function boundary: AST gate plus restricted builtins. Adjudication and re-proof. |
| `worker_clawcodex.py` | ClawCodex as the coding worker, with any allowed model. It gets an isolated profile, so the host's agent skills and memory never leak into evaluations. |
| `sandbox/appcontainer` | Windows AppContainer runs for multi-file tasks: no network, staged files only. |
| `patch_validation.py`, `readiness_gate.py`, `repository_admission.py` | Gates for patches, releases and new repositories. |
| `model_registry.py`, `model-candidates.json` | Measured capability per model, used for routing. |
| `export_obsidian.py` | Generates the human-readable vault mirror and preserves notes the owner wrote. |
| `run-regression.py` | 53 suites, one line each. Raw logs and exit codes are kept for every run. |
| `media/` | Footage ingest, whisper transcription, HUD OCR, heat maps, `stratboard.py` (Valorant strat boards on official minimaps). |
| `research/` | Trading research: Alpaca paper forward test, arbitrage scanner (read-only), FX/stock studies with pre-registered criteria. |
| `scheduled/` | Scheduled-task scripts: Game Guard, paper momentum, storage management, coaching jobs. |

## 3. Models and routing

- **LM Studio** serves the local models. Coders are loaded at 32k context, because the default of 8k is too small for a multi-turn editing agent.
- **OmniRoute** is a loopback OpenAI-compatible router in front of several cloud vendors and the owner's subscriptions. Routes are named by role (`local`, `code`, `gpt`, `claude`, `gemini`), and the conductor picks per step.
- **Cooldowns:** a vendor that rate-limits is skipped until its window passes, and runs fall back down the chain.

## 4. Trading research (paper only)

- `research/alpaca/paper.py` is the **only** order path. Its host is pinned to the paper endpoint, and any other host raises an error. It caps notional value and order count per day, obeys a kill switch, and journals every order.
- `research/alpaca/forward_momentum.py` is an intraday momentum forward test. Its rule and its pass/fail thresholds are fixed in a `CRITERIA-*.txt` file before any data is seen. Changing them requires a new file and a fresh count.
- MarketNode (Docker, loopback) collects market data for research and has no order capability.

## 5. Gaming and coaching

- **Game Guard:** a scheduled task polls every 2 minutes. While a game runs, it pauses AI workloads (model loads, queued runs). It resumes quietly only the work it paused itself.
- **Coaching:** session reports, per-match heat maps, a pro-VOD library, and strat boards rendered with numbered steps and callouts from the public valorant-api.com data.

## 6. Knowledge

- The **Panolon memory store** holds verified lessons. Promoting a pattern-level lesson needs the owner's approval.
- The **Obsidian vault** is a generated mirror of status, lessons, the code map and playbooks, plus owner-editable notes, a system map canvas and a Clippings base. The vault is never a source of authorization.
