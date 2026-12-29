# mt5-research-tools

Small tools for testing MetaTrader 5 trading ideas at scale, with a control against data-mining.

Early release. No trading strategies are included.

## What is here

| File | What it does |
|---|---|
| `mt5_batch_runner.ps1` | Runs Strategy Tester jobs one at a time on a dedicated MT5 install. Drop `.ini` (+ `.set`) files into `jobs/`; reports land in `out/`. Compiles anything in `src/` first. |
| `OutcomeDump.mq5` | Tester-only, sends no orders. In one real-tick pass it records the result of a paper buy and a paper sell opened at every decision time of every day (fixed stop, break-even, two time exits). Any "on these days, at this time, buy or sell" idea can then be scored from the file in seconds. |
| `BarDump.mq5` | Tester-only. Writes the M5 bars of the tested symbol to a CSV in the common folder, for reading other markets' history outside MT5. |
| `shuffle_test.py` | Scores a rule on the outcome file and compares it with the same signals moved to random days. Reports how often chance does as well. |

## Why

A single backtest cannot tell an edge from luck. Scoring thousands of ideas is only safe if each one is compared with what random signals achieve on the same data. These tools make that cheap on a normal PC.

## Use

1. Install a second MetaTrader 5 used only for testing. Never point the runner at a terminal that trades.
2. `powershell -File mt5_batch_runner.ps1 -TerminalDir "<tester install>" -DataDir "<its data folder>"`
3. Put `OutcomeDump.mq5` in `src/`, queue a job for your symbol and period, then run `python shuffle_test.py <common files>/outcomes.csv`.

## Status

Works on Windows with MT5 build 6416. Not financial advice. MIT licence.
