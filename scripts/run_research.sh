#!/usr/bin/env sh
# run_research.sh — Run a Deep Research task via Parallel AI Task API (curl only, no Python needed)
#
# Usage:
#   run_research.sh <prompt_file> [processor] [output_dir]
#
# Arguments:
#   prompt_file   Path to a plain-text file containing the research prompt
#   processor     Processor tier: ultra (default), ultra-fast, pro, pro-fast
#   output_dir    Output directory (default: ~/Parallel Research)
#
# Required env:
#   PARALLEL_API_KEY   Your Parallel AI API key (from platform.parallel.ai)
#
# Output format: text (Markdown) — best for Telegram and optional PDF conversion
#
# The script prints: RESULT_FILE: /path/to/saved/research.md

set -e

# ── Arguments ──────────────────────────────────────────────────────────────────
PROMPT_FILE="$1"
PROCESSOR="${2:-ultra}"
OUTPUT_BASE="${3:-$HOME/Parallel Research}"

# ── Validation ─────────────────────────────────────────────────────────────────
if [ -z "$PROMPT_FILE" ]; then
    echo "ERROR: prompt_file argument is required." >&2
    echo "Usage: run_research.sh <prompt_file> [processor] [output_dir]" >&2
    exit 1
fi

if [ ! -f "$PROMPT_FILE" ]; then
    echo "ERROR: Prompt file not found: $PROMPT_FILE" >&2
    exit 1
fi

if [ -z "$PARALLEL_API_KEY" ]; then
    echo "ERROR: PARALLEL_API_KEY environment variable is not set." >&2
    echo "Get your key at: https://platform.parallel.ai/" >&2
    exit 1
fi

# ── JSON-escape helper (no jq required) ────────────────────────────────────────
# Escapes a file's content for safe embedding in a JSON string value.
# Handles: backslashes, double-quotes, newlines, carriage returns, tabs.
json_escape_file() {
    # sed pipeline: \ → \\, " → \", CR → \r, TAB → \t
    # awk: joins all lines with literal \n
    sed 's/\\/\\\\/g; s/"/\\"/g; s/\r/\\r/g; s/	/\\t/g' "$1" \
        | awk '{printf "%s", (NR>1 ? "\\n" : "") $0}'
}

# ── Build JSON request body ────────────────────────────────────────────────────
ESCAPED_INPUT=$(json_escape_file "$PROMPT_FILE")

# Use "text" output schema → Markdown report with inline citations
REQUEST_JSON="{\"input\": \"${ESCAPED_INPUT}\", \"processor\": \"${PROCESSOR}\", \"task_spec\": {\"output_schema\": {\"type\": \"text\"}}}"

# ── Create task ────────────────────────────────────────────────────────────────
echo "Creating Deep Research task..."
echo "  Processor : $PROCESSOR"
echo "  Prompt    : $(head -c 120 "$PROMPT_FILE")..."

CREATE_RESPONSE=$(curl -s -X POST "https://api.parallel.ai/v1/tasks/runs" \
    -H "x-api-key: $PARALLEL_API_KEY" \
    -H "Content-Type: application/json" \
    -d "$REQUEST_JSON")

# Extract run_id (POSIX-compatible, no jq)
RUN_ID=$(printf '%s' "$CREATE_RESPONSE" | grep -o '"run_id":"[^"]*"' | head -1 | sed 's/"run_id":"//;s/"//')

if [ -z "$RUN_ID" ]; then
    echo "ERROR: Failed to create task." >&2
    echo "Response: $CREATE_RESPONSE" >&2
    exit 1
fi

echo "Task created. Run ID: $RUN_ID"

# ── Poll for completion ────────────────────────────────────────────────────────
# ultra: up to 45 min → max 90 polls × 30s = 45 min
# ultra-fast / pro: typically 5–15 min

MAX_POLLS=90
POLL_INTERVAL=30
ATTEMPT=0

echo ""
echo "Polling every ${POLL_INTERVAL}s (max $(( MAX_POLLS * POLL_INTERVAL / 60 )) min)..."

while [ "$ATTEMPT" -lt "$MAX_POLLS" ]; do
    sleep "$POLL_INTERVAL"
    ATTEMPT=$(( ATTEMPT + 1 ))
    ELAPSED=$(( ATTEMPT * POLL_INTERVAL ))
    ELAPSED_STR="${ELAPSED}s"

    STATUS_RESPONSE=$(curl -s "https://api.parallel.ai/v1/tasks/runs/$RUN_ID" \
        -H "x-api-key: $PARALLEL_API_KEY")

    STATUS=$(printf '%s' "$STATUS_RESPONSE" | grep -o '"status":"[^"]*"' | head -1 | sed 's/"status":"//;s/"//')

    echo "  [${ELAPSED_STR}] Status: ${STATUS}"

    if [ "$STATUS" = "completed" ]; then
        break
    fi

    if [ "$STATUS" = "failed" ]; then
        ERROR=$(printf '%s' "$STATUS_RESPONSE" | grep -o '"error":"[^"]*"' | head -1 | sed 's/"error":"//;s/"//')
        echo "ERROR: Task failed: $ERROR" >&2
        exit 1
    fi

    # Progressive slowdown after 10 min
    if [ "$ELAPSED" -gt 600 ]; then
        POLL_INTERVAL=60
    fi
done

if [ "$ATTEMPT" -ge "$MAX_POLLS" ]; then
    echo "ERROR: Timed out after $(( MAX_POLLS * POLL_INTERVAL / 60 )) minutes." >&2
    exit 1
fi

# ── Save result ────────────────────────────────────────────────────────────────
# When status=completed, the same GET response contains the output.
# We fetch it one more time to get the clean final result.
echo ""
echo "Fetching final result..."

RESULT_RESPONSE=$(curl -s "https://api.parallel.ai/v1/tasks/runs/$RUN_ID" \
    -H "x-api-key: $PARALLEL_API_KEY")

# Prepare output directory
mkdir -p "$OUTPUT_BASE"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
OUTPUT_FILE="$OUTPUT_BASE/research_${TIMESTAMP}.md"

# Extract the "output" field content.
# For text schema, the output is a markdown string inside the JSON.
# Strategy: save the raw JSON first, then extract the text content.
RAW_JSON_FILE="$OUTPUT_BASE/research_${TIMESTAMP}_raw.json"
printf '%s' "$RESULT_RESPONSE" > "$RAW_JSON_FILE"

# Try to extract the markdown content from .output.content or .output
# Using grep+sed for POSIX compatibility (no jq)
#
# The Parallel AI text response structure is:
#   {"output": {"content": "## Report\n...", "basis": [...], "status": "completed", ...}}
#
# We save the raw JSON so the agent (LLM) can read and parse it directly.
# The agent should use its file-read tool to read RAW_JSON_FILE and extract content.

echo ""
echo "Results saved:"
echo "  Raw JSON : $RAW_JSON_FILE"
echo "  (Read the raw JSON to extract the markdown content)"
echo ""
echo "RESULT_FILE: $RAW_JSON_FILE"
echo "RUN_ID: $RUN_ID"
