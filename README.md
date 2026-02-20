# Parallel AI Deep Research Skill

An [AgentSkills](https://agentskills.io/)-compatible skill for running AI-powered deep research via the [Parallel AI](https://parallel.ai) Task API.

Compatible with **ZeroClaw**, **OpenClaw**, and any AgentSkills-compatible agent.

## What it does

1. Triggers when the user asks for deep research or comprehensive analysis on any topic
2. Asks clarifying questions to build a precise research prompt
3. Shows the prompt and waits for approval before starting
4. Calls Parallel AI Task API (`ultra` processor by default)
5. Polls for results — research can take up to 45 min with `ultra`
6. Sends a formatted summary with **clickable citation links** directly in chat
7. Saves the full report as a `.md` file to `~/Parallel Research/`
8. Optionally exports to PDF (requires Python — see below)

## Output options

| Option | Docker? | Requirements |
|--------|---------|--------------|
| Formatted chat summary with clickable citation links | ✅ Yes | `PARALLEL_API_KEY` |
| Full `.md` report saved to workspace | ✅ Yes | `PARALLEL_API_KEY` |

**Why chat links work:** Telegram and most messaging platforms render `[text](url)` as real clickable hyperlinks. The agent formats all citations this way — no PDF needed for everyday use.

## Prerequisites

- **`PARALLEL_API_KEY`** — get at [platform.parallel.ai](https://platform.parallel.ai/)
- **`curl`** — available in all environments (already in ZeroClaw `allowed_commands`)

Set the env variable before starting your agent:
```bash
export PARALLEL_API_KEY=your_key_here
```

## Installation

Clone into your agent's skills folder:

**ZeroClaw:**
```bash
cd ~/.zeroclaw/workspace/skills
git clone https://github.com/YOUR_ORG/parallel-ai-deep-research.git parallel-ai-deep-research
```

**OpenClaw:**
```bash
cd ~/.openclaw/workspace/skills
git clone https://github.com/YOUR_ORG/parallel-ai-deep-research.git parallel-ai-deep-research
```

Start a new agent session — the skill is auto-detected.

## Usage

Just say to your agent (in any language):
- `"Deep Research: competitive landscape of B2B HR software in Europe"`
- `"Run a comprehensive analysis of the EdTech market in Russia 2023–2025"`
- `"I need in-depth research on AI adoption in radiology"`

The agent guides you through clarifying questions, builds a precise prompt, confirms it with you, then runs the research.

## ZeroClaw Docker deployment

The skill works **out of the box** in Docker — `run_research.sh` uses only `curl` and `sh`.

Add `PARALLEL_API_KEY` to your setup:

**`.env` file:**
```env
PARALLEL_API_KEY=your_key_here
```

**`docker-compose.yml`:**
```yaml
services:
  zeroclaw-bot1:
    environment:
      - PARALLEL_API_KEY=${PARALLEL_API_KEY}
```

No changes to `allowed_commands` needed — `curl` is already there.

## PDF export

Not included in this skill. The full report is saved as a `.md` file — open it in Obsidian, Typora, VS Code, or convert with any Markdown-to-PDF tool of your choice.

## Skill structure

```
parallel-ai-deep-research/
├── SKILL.md                  # Agent instructions (AgentSkills format)
├── README.md                 # This file
└── scripts/
    ├── run_research.sh       # Calls Parallel AI API via curl, polls for results
```

## run_research.sh usage

```bash
# 1. Write your prompt to a plain text file
echo "Comprehensive analysis of global EV battery market 2020–2025" > /tmp/prompt.txt

# 2. Run research
sh scripts/run_research.sh /tmp/prompt.txt ultra "~/my-research"

# Output: RESULT_FILE: /path/to/research_TIMESTAMP_raw.json
```

## License

MIT
