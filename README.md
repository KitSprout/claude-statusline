# claude-statusline

A status line for Claude Code, written in POSIX `sh`.

```
[Sonnet 5.5·medium] ctx:12% | 5h:34%(2h15m,61%) | hit:88%(58m) | $0.18 | ~/project
```

| Segment | Meaning |
|---|---|
| `[model·effort]` | Model name and effort level |
| `ctx` | Context window used |
| `5h` | 5-hour usage; in parentheses: time until reset, then 7-day usage. Falls back to `7d:N%(reset)` when no 5-hour data is provided |
| `hit` | Prompt cache hit ratio; in parentheses: time until the cache expires, or `cold` |
| `$` | Session cost |
| `▸ path` | Working directory, `$HOME` shown as `~`. Shown in full up to 40 characters; longer paths keep only the last two directories (`…/agent_files/claude-statusline`). Set apart by two spaces instead of a separator |

Segments whose data is missing are skipped.

## Requirements

`sh`, `jq`, `awk`, `date`.

## Install

1. Copy `statusline-command.sh` to `~/.claude/statusline-command.sh`.
2. Merge this into `~/.claude/settings.json` (do not overwrite the file), using the absolute path to the script:

   ```json
   "statusLine": {
     "type": "command",
     "command": "sh /absolute/path/to/.claude/statusline-command.sh"
   }
   ```

3. Check the output:

   ```sh
   echo '{"model":{"display_name":"Claude Sonnet 5.5"},"effort":{"level":"medium"},"cwd":"/tmp"}' \
     | sh ~/.claude/statusline-command.sh
   ```

   Expected: `[Sonnet 5.5·medium]` followed by `/tmp`.
