# Architecture

Friends is several cooperating Python services on one Windows PC. Everything listens on loopback (`127.0.0.1`)
only. The single way in from outside is a Discord bot that obeys one owner account.

```
                    Discord (owner account only)
                               |
                               v
  +---------------------- BangleBip bridge (discord.py) -------------------------+
  |  !ask -> ask.py ------------------------------+                              |
  |  !do  -> conductor.py (plan/steps/review/final, queue, briefs)               |
  |  !task-> task.py (isolated copy, code map, coder chain, test gate, patch)    |
  |  !vault/!clip -> vault.py (BM25 search, defuddle/markitdown clipping)        |
  |  !overnight -> overnight.py (bounded batches, guardrails + worker skills)    |
  +------+------------------+-------------------+-------------------+-----------+
         |                  |                   |                   |
         v                  v                   v                   v
   OmniRoute router    Claude Code CLI     LM Studio (local)    Obsidian vault
   (loopback, many     (restricted tools)  32k-ctx coders,      (human-readable
    cloud vendors)                         JIT model loading     mirror + clippings)
         |
         v
   independent reviewer from a different vendor

  Separate services on the same PC:
  - friends-autonomy: continuous engineering loop + evaluation harness (frozen, hash-pinned)
  - MarketNode (Docker, loopback): market-data collection, paper-only
  - research/alpaca: paper forward test (scheduled task), host-pinned order client
  - media/: footage ingest, whisper transcription, HUD OCR, heat maps, strat boards
  - Game Guard: scheduled watcher that pauses AI work while a game is running
```

## Layers

The design borrows the **harness / loop / graph** split:

- **Harness:** the environment a worker gets. That is an isolated copy of the project, a generated *code map* (signatures plus first doc lines, so it reads only what it needs), a project brief, a trusted worker skill, and a fixed tool list.
- **Loop:** observe, change, verify. Failures carry named feedback, such as gate rejections or failing test names, into the next attempt. Each loop has a hard budget of rounds, time and calls, enforced by the runner rather than the prompt.
- **Graph:** the conductor routes work. The stages are plan, steps, review and final answer. A step that needs the owner goes to `NEEDS_OWNER` and stops; it is never guessed.

## Key flows

### `!do` (conductor)
1. **Plan.** A planner model receives the task, the optional brief, any relevant cited vault notes, and the Obsidian skill text when the task concerns notes. It writes numbered steps, each assigned to an agent.
2. **Steps.** Code steps go to `task.py`. Text steps go to a model through the router, with fallback when a vendor is rate-limited or down.
3. **Review.** A model from a *different vendor* checks the work. Same-model review is labelled as such and never counted as independent.
4. **Final.** A writer composes the Discord answer. LaTeX symbols are converted to plain Unicode, and code is left untouched.
5. **Queue and triggers.** Runs persist as JSON. Queued `!do` items start after the current run, and a "next do" trigger can fire a follow-up or a restart.

### `!task` (code changes)
1. Copy the project into a task folder, excluding `.git`, virtual environments, runs and secrets.
2. Build the code map, and refresh the Obsidian code-map note.
3. Run the coder chain in order: Claude Code CLI (Read/Edit/Write/Glob/Grep only), then cloud coders, then local LM Studio coders. When it falls to a weak coder, a cloud reviewer first splits the task into small ordered chunks.
4. Run the gate: AST syntax check, the registered regression suites, and the test files the patch added or changed.
5. Produce a binary git patch with its SHA-256. `!task apply <id> <hash>` applies exactly that patch. Protected files (authentication, the sandbox, approvals, secret handling, the task runner itself) need an extra `confirm-protected`.

### Continuous engineering loop (friends-autonomy)
Task packages are frozen, and their contracts and hidden tests are hashed. The loop builds each release from a
frozen config snapshot. It runs the worker, then a static AST gate, hidden tests (the reviewer sees counts only), and
one fresh evaluation. It appends to an append-only ledger. A blocked task never stops the queue; it is recorded with
its failure class. Integrity failures stop everything and write an escalation file.

## State and storage
- **Runs and tasks:** JSON under the agent workspace (`<FRIENDS_ROOT>\AgentWorkspace\conductor`, `...\tasks`).
- **Regression evidence:** one directory per run, holding a log and exit code for each suite.
- **Knowledge:** verified lessons go to the Panolon memory store and need owner approval to promote. Obsidian is a generated, human-readable mirror, not a source of authority.
- **Secrets:** user environment variables only. Code reads names such as `DISCORD_BOT_TOKEN` and `APCA_API_KEY_ID`, and never logs or prints the values.
