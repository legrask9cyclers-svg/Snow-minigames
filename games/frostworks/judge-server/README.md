# Optional host judge

Without configuration, each host uses the same local rubric as Practice. Size, Shape, Balance, Finish and completion caps are always calculated in Godot. A configured service can replace only the 0–15 Design score and add one short design comment per snowman. The service receives an anonymous batch of validated build facts, so it can assess accessories and inferred composition. It does not see screenshots.

## Local setup

The Node.js 22+ service uses the built-in HTTP server and fetch API. It listens on `127.0.0.1:24572`, using a different port from the ENet game. LAN guests never contact the judge endpoint or receive API credentials.

For a free local demonstration, run this from the Snowman-Challenge folder in PowerShell.

```powershell
$env:FROSTWORKS_JUDGE_MODE = 'mock'
node judge-server/server.mjs
```

Start the Godot host from another terminal with the local endpoint configured in that process.

```powershell
$env:FROSTWORKS_JUDGE_URL = 'http://127.0.0.1:24572/judge'
# Launch Godot and open this project from the same shell.
```

The mock deliberately labels results as a test judge. To use OpenAI instead, start the judge service in `openai` mode with its environment configured with both `OPENAI_API_KEY` and `FROSTWORKS_OPENAI_MODEL`. Choose a model that supports [Responses API Structured Outputs](https://developers.openai.com/api/docs/guides/structured-outputs). Keep the secret in the server environment or approved secret storage, never in Godot or committed files. The service accepts `FROSTWORKS_JUDGE_PORT` if the default HTTP port is occupied.

Each completed full match sends at most one OpenAI Responses API request when the live mode is configured. No live calls occur in mock mode or when the endpoint is unset. The current project has not been deployed and its live provider connection has not been exercised.

The Godot host waits up to 12 seconds for a complete response. A timeout, invalid score, missing contestant or unavailable endpoint causes the entire lobby to use the offline rubric, with an explicit unavailable label. The local objective score and completion cap remain in force.

## Endpoint contract

`POST /judge` accepts `application/json`. The request contains `schema_version: 1` and `contestants`, an array of exactly four or twelve entries. Each entry has a sequential anonymous `id`, `build` (the validated builder snapshot), `objective_scores` (`size`, `shape`, `balance`, `finish`), and `completion_cap`. The builder snapshot may include `arm_variants` with `left` and `right` integer IDs from 0 to 31. The design instructions prioritize memorable ideas and originality. The host remains authoritative over any special creativity award.

Success returns `schema_version: 1`, `source` (`openai` or `mock`), and a `designs` array with exactly one entry per submitted ID. Each decision contains integer `id`, integer `design` in 0–15 and a printable `comment` of 1–180 characters. Missing, duplicate or invalid IDs cause the host to discard the whole assessment.

The endpoint returns 400 for invalid data, 413 for oversized requests, 503 for missing live configuration and 502 for an unavailable or malformed provider response. It does not accept or emit player names, account data, network IDs or client-provided scores.

## Checks

```powershell
node --test --test-isolation=none judge-server/server.test.mjs
# From Godot's project directory, using the Godot 4.7 console executable:
godot --headless --audio-driver Dummy --script res://tests/ai_judge.gd
godot --headless --audio-driver Dummy --script res://tests/network.gd
```

The Node tests stub provider I/O and cover the Responses request and its schema. The Godot checks exercise local HTTP success, invalid batches, timeout fallback and human-only ENet ranking. They never call the paid API.
