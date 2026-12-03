# AGENTS.md

Notes for coding agents (and people) working on this action.

## What it is

A composite GitHub Action that draws a PNG chart from a CSV or a Chart.js v4 config with [`@chartpng/render`](https://www.npmjs.com/package/@chartpng/render) on the runner, and commits it when it changed. No network call to a chart service, no key, no watermark.

- `action.yml`: the inputs and their defaults. `version` is the engine version `npx` installs; it moves with each engine release.
- `draw.sh`: everything the action does. Inputs arrive as `INPUT_*` environment variables, never interpolated into `run:` lines, so an input cannot inject shell code. Keep it that way.
- `examples/`: workflows to copy (star history, npm downloads, benchmark results, a CSV on push) and the images shown in the README. Each image caption says whether its numbers are real or sample data.
- `.github/workflows/test.yml`: runs the action from the current commit on `examples/sample.csv` and `examples/config.json` without committing, and checks the PNGs and outputs.

## How changes land

This repository is generated from a private one, where `draw.sh` and the example steps are tested (fake `gh`, `curl` and git repositories) before a release. A pull request here is welcome; the maintainer applies it upstream, and the next sync replaces these files. Releases are tags `v1.0.x`, with `v1` moved to the newest.

## Running it locally

```sh
INPUT_TABLE=examples/sample.csv INPUT_TYPE=line INPUT_OUTPUT=out/test.png INPUT_COMMIT=false \
GITHUB_OUTPUT=/dev/stdout bash draw.sh
```

`CHARTPNG_RENDER_BIN=/path/to/chartpng-render` makes `draw.sh` use a local engine CLI instead of `npx`. `out/` is git-ignored.

## Behaviour to keep

- `changed` is true only when the PNG's bytes differ from the committed file; an output in a git-ignored path counts as changed, and `commit: true` refuses it.
- With `commit: true` it commits the PNG and every path in `add-paths`, and pushes; with nothing changed it makes no commit, so a quiet run wakes no CI.
- Example workflows append a data row only when the value changed (star history), or rewrite the CSV from a public source (npm downloads), so the chart's history stays honest.
- Configs are data: functions are dropped by the engine, and time axes are refused (send dates as labels).
