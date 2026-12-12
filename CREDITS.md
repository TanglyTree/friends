# Credits and third-party projects

Friends is built on, and learned from, the projects below. **None of their code is copied into this repository.**
Install each from its own source and follow its licence. Licences were read from each project's repository or
package registry in December 2026; check the source for the current terms.

How each one is used:
- **Runtime:** Friends runs it as a separate program or library.
- **Skill:** reviewed Markdown instructions, installed as-is with the source commit and file hashes recorded.
- **Reviewed:** evaluated and documented, not adopted.
- **Inspiration:** an idea re-implemented in Friends' own words and code.

## Models, inference and routing
| Project | Use | Licence |
|---|---|---|
| [LM Studio](https://lmstudio.ai) and [lms CLI](https://github.com/lmstudio-ai/lms) | Runtime: local model server | LM Studio app terms; lms MIT |
| [OmniRoute](https://github.com/cheaper-inference/OmniRoute) | Runtime: loopback OpenAI-compatible router to cloud vendors | MIT |
| Open-weight models (gpt-oss, Qwen family, others) | Runtime: local coders and reviewers | Each model's own licence |
| [Claude Code](https://claude.com/claude-code) | Runtime: primary coding agent (restricted tool set) | Anthropic commercial terms |
| [Codex CLI](https://github.com/openai/codex) | Reviewed and benchmarked as a local coder | Apache-2.0 |
| [ClawCodex](https://github.com/agentforce314/clawcodex) | Runtime: coding worker in the evaluation harness | MIT |
| [OpenClaw](https://github.com/openclaw/openclaw) | Reviewed (isolated evaluation install) | MIT |

## Bridge and services
| Project | Use | Licence |
|---|---|---|
| [discord.py](https://github.com/Rapptz/discord.py) | Runtime: Discord client | MIT |
| [aiohttp](https://github.com/aio-libs/aiohttp) | Runtime: HTTP | Apache-2.0 |
| [python-dotenv](https://github.com/theskumar/python-dotenv) | Runtime: optional secrets file | BSD-3-Clause |
| [DuckDB](https://github.com/duckdb/duckdb) | Runtime: market-data storage (MarketNode) | MIT |
| [Docker Desktop](https://www.docker.com/products/docker-desktop/) | Runtime: MarketNode container | Docker subscription terms |

## Knowledge and Obsidian
| Project | Use | Licence |
|---|---|---|
| [Obsidian](https://obsidian.md) | The owner's notes app (vault mirror) | Obsidian terms |
| [obsidianmd/obsidian-skills](https://github.com/obsidianmd/obsidian-skills) | Skill: obsidian-markdown, json-canvas, obsidian-bases, obsidian-cli, defuddle; compiled into Friends' `obsidian` worker skill with source commit pinned | MIT |
| [JSON Canvas](https://github.com/obsidianmd/jsoncanvas) | Format used for the system map | MIT |
| [defuddle](https://github.com/kepano/defuddle) | Runtime: web page to Markdown for `!clip` | MIT |
| [markitdown](https://github.com/microsoft/markitdown) | Runtime: PDF/Office to Markdown for `!clip` | MIT |
| [qmd](https://github.com/tobi/qmd) | Inspiration: local vault search (Friends uses its own small BM25 search) | MIT |
| [mcpvault](https://github.com/bitbonsai/mcpvault) | Inspiration: safe vault access | MIT |
| Andrej Karpathy's "LLM wiki" idea | Inspiration: the model maintains a linked wiki | n/a |

## Agent skills and methods
| Project | Use | Licence |
|---|---|---|
| [anthropics/skills](https://github.com/anthropics/skills) | Skill: frontend-design, mcp-builder, webapp-testing | See repository (per-skill terms) |
| [obra/superpowers](https://github.com/obra/superpowers) | Skill: systematic-debugging, verification-before-completion, receiving-code-review; inspiration for Friends' debugging worker skill | MIT |
| [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) | Skill: security-and-hardening | MIT |
| [mattpocock/skills](https://github.com/mattpocock/skills) | Skill: grilling, wizard, git-guardrails, improve-codebase-architecture | MIT |
| [sybil-solutions/inference-optimisation-skill](https://github.com/sybil-solutions/inference-optimisation-skill) | Skill: inference hill-climbing method | MIT |
| "Harness, loops and graphs" agent-design write-ups | Inspiration: the layer split in ARCHITECTURE.md | n/a |
| Differential-review practice (security-first patch review) | Inspiration: Friends' differential-review worker skill | n/a |

## Media and gaming
| Project | Use | Licence |
|---|---|---|
| [faster-whisper](https://github.com/SYSTRAN/faster-whisper) and [CTranslate2](https://github.com/OpenNMT/CTranslate2) | Runtime: local speech transcription | MIT |
| [FFmpeg](https://ffmpeg.org) | Runtime: audio/video processing | LGPL/GPL (build dependent) |
| [OpenCV](https://github.com/opencv/opencv-python) | Runtime: frame analysis | Apache-2.0 / MIT |
| [RapidOCR](https://github.com/RapidAI/RapidOCR) | Runtime: HUD text reading | Apache-2.0 |
| [Pillow](https://github.com/python-pillow/Pillow) | Runtime: strat-board rendering | MIT-CMU |
| [PySceneDetect](https://github.com/Breakthrough/PySceneDetect) | Reviewed / scene cuts | BSD-3-Clause |
| [valorant-api.com](https://valorant-api.com) | Runtime: minimaps, callouts and agent icons, downloaded at render time and never redistributed here | Community API; game assets belong to Riot Games ([Legal Jibber Jabber](https://www.riotgames.com/en/legal)) |
| Public pro playbooks and VODs | Reference material for the owner's private notes; not redistributed | Their authors |

## Trading research
| Project | Use | Licence |
|---|---|---|
| [Alpaca](https://alpaca.markets) and [alpaca-py](https://github.com/alpacahq/alpaca-py) | Runtime: market data and **paper** orders through Friends' own pinned client | Apache-2.0 (SDK); Alpaca terms |
| Kalshi / Polymarket public APIs | Runtime: read-only research collectors | Their API terms |

If you see your work here described wrongly, or used without credit, please open an issue: it will be fixed.
