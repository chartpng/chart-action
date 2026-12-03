# ChartPNG chart action

Draws a PNG chart from a CSV in your repository, or from a Chart.js config, and commits it. Put the
image in your README once and it stays up to date: star history, benchmark results, download counts,
anything a step can write as a row of a CSV.

The chart is drawn on the runner by [`@chartpng/render`](https://www.npmjs.com/package/@chartpng/render)
(MIT), the engine behind [chartpng.dev](https://chartpng.dev). No account, no API key, no network call
to a chart service, and no watermark.

![A line chart drawn by this action from sample numbers, not real star counts](examples/stars.png)

*The chart above is drawn from sample numbers.*

## Star history in five minutes

Copy [`examples/star-history.yml`](examples/star-history.yml) to `.github/workflows/`, run it once from
the Actions tab, and add this line to your README:

```markdown
![Star history](.github/charts/stars.png)
```

Every day it reads the star count. When the count changed since the last row, it appends a row to
`.github/charts/stars.csv`, draws the last 30 rows and commits both files. On a day with the same
count nothing changes and nothing is committed, so the workflow does not wake your CI or deploys.

## npm downloads

[`examples/npm-downloads.yml`](examples/npm-downloads.yml) reads the npm registry's public download
counts for a package (no token) every Monday, writes the last 30 days to
`.github/charts/downloads.csv` and draws them. Set `PACKAGE` to your package's name.

![npm downloads per day of chart.js, 3 Nov to 2 Dec 2026, drawn by this action from the registry's counts](examples/downloads.png)

*Real counts for chart.js from api.npmjs.org, read on 3 Dec 2026 ([the CSV](examples/chartjs-downloads.csv)).*

## Benchmark results

[`examples/benchmark.yml`](examples/benchmark.yml) runs a command after every push to `main`, appends
the number it prints to `.github/charts/bench.csv` with the short commit id, and draws the last 20.
A step that prints anything but a number fails, so a broken benchmark does not draw a wrong chart.

![A benchmark line chart drawn by this action from sample numbers](examples/bench.png)

*The chart above is drawn from sample numbers ([the CSV](examples/bench-sample.csv)).*

## From a CSV

```yaml
permissions:
  contents: write
steps:
  - uses: actions/checkout@v7
  - uses: chartpng/chart-action@v1
    with:
      table: bench/results.csv
      type: bar          # bar, horizontal, line, pie, doughnut, ranking
      title: Requests per second
      output: docs/bench.png
```

The table is read the way [chartpng.dev/make](https://chartpng.dev/make) reads a paste: commas, tabs or
semicolons; a header row when there is one; dot or comma decimals. The first column holds the labels
and every numeric column becomes a series, up to 50 rows and 6 series. What it assumed is printed in
the log.

## From a Chart.js config

```yaml
  - uses: chartpng/chart-action@v1
    with:
      config: charts/revenue.json
      preset: kpi
      output: charts/revenue.png
```

The config is a Chart.js v4 config. It may also be the almost-JSON a language model writes, with
single quotes, unquoted keys, trailing commas or a code fence: it is repaired before drawing. It is
always read as data, and no function in it runs.

## Inputs

| Input | Meaning | Default |
|---|---|---|
| `table` | path to a CSV, TSV or semicolon table; use this or `config` | |
| `type` | with `table`: `bar`, `horizontal`, `line`, `pie`, `doughnut`, `ranking` | `bar` |
| `title` | with `table`: title above the chart, up to 60 characters | |
| `last` | with `table`: keep only the last n rows, 1 to 50 | all |
| `config` | path to a Chart.js config; use this or `table` | |
| `output` | where to write the PNG | required |
| `width`, `height` | size in pixels, 50 to 2000 | 800 by 400 |
| `dpr` | 1, or 2 for retina screens | 2 |
| `theme` | `default`, `editorial`, `mono`, `colorblind`, `vivid`, `ocean`, `false` | `default` |
| `palette` | brand colours, comma-separated hex | |
| `preset` | `kpi`, `ranking`, `comparison`, `funnel`, `gauge`, `email`, `slack` | |
| `background` | any CSS colour, or `transparent` | white |
| `commit` | commit and push the PNG when it changed | `true` |
| `add-paths` | other files to commit with it, one per line | |
| `commit-message` | message of that commit | `Update chart` |
| `version` | version of `@chartpng/render` | pinned |

Outputs: `path`, `alt` (a description of a table chart for alt text) and `changed`.

With `commit: true` the job needs `permissions: contents: write`. The commit is made as
`github-actions[bot]` and only when the image or a file in `add-paths` changed. A step that writes
a new row every run (a date, say) always changes the file and so always commits: write a row only
when the value changed, as the star-history example does.

## Licence

MIT. The action calls only `actions/setup-node` and npm.
