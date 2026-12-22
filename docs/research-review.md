# Decision review (Dec 22, 2026)

Each decision was checked against what practitioners and the community were doing at the time.
Seven decisions were confirmed; two changed (agent runtime and remote channel).

| Decision | What the community does | Verdict |
| --- | --- | --- |
| Godot | Mature Godot MCP plugins (godot-ai: 120+ tools, screenshots, tested with Claude Code); indie adoption growing; Unity still more common in studio job postings | Keep; add godot-ai for the local lab |
| Agent runtime | The Claude Code creator uses it mostly out of the box: parallel sessions, CLAUDE.md updated from PR reviews, subagents, hooks, verification loops. Claude Code now has cloud scheduled tasks with GitHub triggers, background sessions and channels | **Changed:** Claude Code native; Hermes deferred |
| Work queue | Scheduled tasks trigger on issue and PR events | Keep GitHub Issues |
| Docs in repo | AGENTS.md is an open standard under the Linux Foundation's Agentic AI Foundation, alongside MCP | Keep; AGENTS.md canonical |
| Isolation | Isolated containers for agents (no credentials, network blocked by default) are common practice | Keep WSL2 + Claude Code sandbox |
| Human review | Long-running experiments report agents sustain daily coding only with review and XP practices; red/green TDD recommended | Keep; add TDD rule |
| Remote channel | Official channels: Telegram, Discord, iMessage; no WhatsApp | **Changed:** Discord; WhatsApp channel as later project |
| Replay and screenshot evidence | Sea of Thieves (GDC) built automated gameplay testing from the start; Retro City Rampage (GDC) used a deterministic engine with input record/replay | Keep |
| Local model | gpt-oss-20b remains the most cited 16 GB pick in December 2026 guides; Qwen 3.6 35B-A3B is the alternative | Keep; test Qwen 3.6 |

## Sources

- Boris Cherny's workflow (InfoQ): https://www.infoq.com/news/2026/01/claude-code-creator-workflow
- Claude Code scheduled tasks: https://code.claude.com/docs/en/routines.md
- Claude Code channels: https://code.claude.com/docs/en/channels.md
- Agentic Engineering Patterns (Simon Willison): https://simonwillison.net/guides/agentic-engineering-patterns/
- Fabio Akita on software engineering with agents: https://akitaonrails.com/en/tags/software-engineering/
- Agentic AI Foundation (Linux Foundation): https://www.linuxfoundation.org/press/linux-foundation-announces-the-formation-of-the-agentic-ai-foundation
- godot-ai MCP plugin: https://github.com/hi-godot/godot-ai
- Godot vs Unity in 2026 (Ziva): https://ziva.sh/blogs/godot-vs-unity
- Automated gameplay testing in Sea of Thieves (GDC Vault): https://gdcvault.com/play/1026366/Automated-Testing-of-Gameplay-Features
- Best local LLM by VRAM (Agentpedia): https://agentpedia.codes/blog/best-local-llm-for-coding-by-vram-2026
