---
name: parallel-ai-deep-research
description: Run AI-powered deep research using Parallel AI Task API. Use when the user asks for deep research, comprehensive research, in-depth analysis, or investigation on any topic. Asks clarifying questions to build a precise prompt, gets user approval, executes research, and returns a formatted summary with clickable citation links directly in the chat.
license: MIT
compatibility: Requires PARALLEL_API_KEY env variable and curl. Works in Docker deployments out of the box. Python optional (only for PDF export).
metadata:
  {
    "openclaw": {
      "emoji": "🔬",
      "requires": { "env": ["PARALLEL_API_KEY"] },
      "primaryEnv": "PARALLEL_API_KEY"
    }
  }
---

## Overview

Runs deep research via the Parallel AI Task API using only `curl` — no Python or special setup required. Works in any ZeroClaw or OpenClaw deployment, including Docker.

**Primary output**: A structured message in chat with bold headings, bullet points, and clickable citation links. Both Telegram and most messaging platforms render `[title](url)` as real hyperlinks.

**Secondary output**: Full report saved as a `.md` file in `~/Parallel Research/`.

**Optional output**: PDF export — requires Python + WeasyPrint (native deployment only, see README).

## Trigger Conditions

Activate when the user clearly wants to run a research task. Examples:
- "Deep Research on X"
- "Run a comprehensive analysis of Y"
- "I need in-depth research about Z"
- Equivalent requests in any language

Do NOT activate for casual mentions like "I did my own research" or "research suggests...".

## Language Rule

Always match the user's language. If the user asks in Russian, respond in Russian, ask clarifying questions in Russian, and write the research summary in Russian. The research output language should also match — unless the user explicitly requests otherwise.

---

## Step-by-Step Workflow

### Step 1 — Acknowledge

Acknowledge the request and set expectations in the user's language:
> "I'll help you run a Deep Research via Parallel AI. Let me ask a few clarifying questions first — a precise prompt produces much better results."

---

### Step 2 — Clarifying Questions

Ask in the user's language. Skip what's already obvious. Group into 1–2 messages, not a wall of text.

**Always ask at least:**
1. **Focus**: What specific aspect or angle matters most? What should the research center on?
2. **Scope**: Any geographic, time, or industry constraints? (e.g., "EU only, 2022–2025", "global market")
3. **Purpose**: What will this research be used for? (e.g., investment decision, competitive analysis, product strategy)
4. **Key questions**: What are the 2–3 specific questions this research must answer?
5. **Depth**: Short executive summary or comprehensive detailed report?

**Optional follow-ups if the topic is vague:**
- What do you already know? What gaps need to be filled?
- Should it include quantitative data, forecasts, or statistics?

---

### Step 3 — Build the Research Prompt

Construct a detailed, specific prompt. A strong prompt:
- States the research objective clearly in the first sentence
- Lists 3–5 specific subtopics or questions to cover
- Specifies constraints (geography, time range, industry)
- Mentions the intended use (shapes synthesis style)

**Strong prompt example:**
> "Create a detailed competitive analysis of B2B SaaS project management tools in Europe (2022–2025). Cover: (1) top 10 players by market share with revenue data; (2) pricing strategies and feature differentiation; (3) M&A activity during the period; (4) customer acquisition trends. Research is for a product strategy decision. Include quantitative data and forecasts where available."

**Weak prompt (avoid):**
> "Tell me about project management tools in Europe."

---

### Step 4 — Show Prompt and Get Approval

Present the prompt clearly:

```
Here is the research prompt I'll send to Parallel AI:

---
[PROMPT TEXT]
---

Does this look good, or would you like to adjust anything before I start?
```

Wait for explicit confirmation before proceeding. If the user wants changes, revise and show again.

---

### Step 5 — Processor Choice

Ask one quick question:

> "The `ultra` processor gives the deepest research (up to 45 min). Would you prefer `ultra-fast` for 2–5x faster results with slightly less depth?"

| Processor | Time | Depth |
|-----------|------|-------|
| `ultra` | up to 45 min | Maximum (default) |
| `ultra-fast` | ~10–15 min | High |
| `pro` | ~15–20 min | Good |
| `pro-fast` | ~5–8 min | Moderate |

Default if no preference: `ultra`.

---

### Step 6 — Write Prompt File and Execute

**6a.** Write the approved prompt to a plain-text file in the workspace using your file-write tool:
```
~/Parallel Research/prompt_<timestamp>.txt
```
Write only the prompt text — plain text, no JSON. The script handles escaping.

**6b.** Run the research script:
```sh
sh {baseDir}/scripts/run_research.sh \
  "$HOME/Parallel Research/prompt_<timestamp>.txt" \
  "<processor>" \
  "$HOME/Parallel Research"
```

**6c.** Inform the user right after starting:
> "Research started! Run ID: [ID]. Processor: `ultra`. Expected time: up to 45 minutes. I'll notify you when it's done."

The script prints `RESULT_FILE: /path/to/file` when complete. Note this path.

---

### Step 7 — Format and Send Summary

When the script completes:

**7a.** Read the raw JSON result file (the `RESULT_FILE` path from script output) using your file-read tool.

**7b.** The JSON structure:
```json
{
  "output": {
    "content": "# Report Title\n\n## Section...",
    "basis": [
      {"field": "...", "citations": [{"url": "...", "title": "..."}], "confidence": "high"}
    ],
    "status": "completed",
    "run_id": "trun_xxx"
  }
}
```

**7c.** Write the extracted markdown content to a clean file:
```
~/Parallel Research/research_<timestamp>.md
```

**7d.** Compose a formatted chat summary. Structure:

```
🔬 **Deep Research Complete**

**[Research topic]**
_Processor: ultra | Time: X min | Run ID: `trun_xxx`_

---

**Key Findings:**

• **[Finding 1]** — brief description. [Source](https://url.com)
• **[Finding 2]** — brief description. [Source](https://url.com)
• **[Finding 3]** — brief description. [Source](https://url.com)

---

**[Main Section 1]**
2–4 sentences with key data points.

**[Main Section 2]**
2–4 sentences.

**[Conclusions / Outlook]**
2–4 sentences.

---
_Full report saved to file. Reply "full report" for details or "pdf" to export._
```

**Formatting rules:**
- `**text**` for bold — renders natively in Telegram and most platforms
- `[title](url)` for citations — become **clickable hyperlinks** in Telegram
- 4–6 key findings max — do not dump the full report into chat
- Keep total under ~2500 characters; split into 2 messages if needed
- **Match the user's language throughout**

---

### Step 8 — Handle Follow-up Requests

**"full report" / "show everything":**
→ Read the `.md` file and send in multiple messages, split at natural section boundaries (~3000 chars each)

**"pdf" / "export to PDF":**
→ The `.md` file saved to `~/Parallel Research/` can be opened in any Markdown viewer (Obsidian, Typora, VS Code) or converted externally with any Markdown-to-PDF tool. Mention this to the user.

**"sources" / "citations" / "references":**
→ Extract the `basis` array from the raw JSON and format:
```
**Sources:**
• [Title 1](https://url1.com) — confidence: high
• [Title 2](https://url2.com) — confidence: medium
```

**"send file" / "download":**
→ If the platform supports document attachments (e.g., Telegram), include: `[DOCUMENT: ~/Parallel Research/research_<timestamp>.md]`
→ Otherwise: tell the user the file path

---

## Script Reference

### run_research.sh

```
Usage: sh run_research.sh <prompt_file> [processor] [output_dir]

Arguments:
  prompt_file   Plain text file with the research prompt (agent writes this)
  processor     ultra (default), ultra-fast, pro, pro-fast
  output_dir    Output directory (default: ~/Parallel Research)

Required env:
  PARALLEL_API_KEY

Output:
  Saves raw JSON, prints: RESULT_FILE: /path/to/raw.json
  Agent reads this file to extract and format the research content.
```

---

## Environment Variables

| Variable | Required | Description |
|----------|----------|-------------|
| `PARALLEL_API_KEY` | Yes | API key from platform.parallel.ai |

---

## Notes

- **Async** — the API returns a `run_id` immediately; research runs in the background. Script polls every 30s.
- **Cost** — `ultra` is the most expensive tier. Check pricing at parallel.ai/pricing.
- **Prompt size** — keep prompts under 15,000 characters.
- **Clickable links in Telegram** — `[title](url)` format renders as real hyperlinks. No PDF needed for most use cases.
- **Docker** — `run_research.sh` uses only `curl` and `sh`. Works in any container without changes.
- **PDF** — not included in this skill. The saved `.md` file can be opened in Obsidian, Typora, VS Code, or converted with any external Markdown-to-PDF tool.
