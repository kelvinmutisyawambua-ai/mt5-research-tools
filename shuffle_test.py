"""Shuffle (placebo) test for intraday trading rules scored on an outcome file.

outcomes.csv comes from OutcomeDump.mq5: one row per day x decision time x side with the
result of a paper trade in units of the stop (rA = at the first hold, rB = at the second).
A rule is a set of (day, decision time) signals. The test asks: how often does the same
number of signals, moved to random days, look as good as the real rule?
"""
import numpy as np, pandas as pd

def load_outcomes(path, side, col="rB"):
    x = pd.read_csv(path); x = x[x.side == side]
    days = sorted(x.day.unique()); times = sorted(x.dm.unique())
    di = {d: i for i, d in enumerate(days)}; ti = {t: i for i, t in enumerate(times)}
    r = np.full((len(days), len(times)), np.nan)
    r[x.day.map(di).values, x.dm.map(ti).values] = x[col].values
    return r, days, times

def score(r, mask):
    """total result (in stops), trades and win rate per decision time for a signal mask [days, times]"""
    m = mask & ~np.isnan(r); q = np.where(m, r, 0.0)
    n = m.sum(0); return q.sum(0), n, ((q > 0) & m).sum(0) / np.maximum(n, 1)

def longest_run(ok):
    best = run = 0
    for v in ok:
        run = run + 1 if v else 0; best = max(best, run)
    return best

def shuffle_test(r, mask, passes, n_shuffles=300, seed=0):
    """passes(total, n, win) -> bool array per time. Returns the real longest run of adjacent
    passing times and the share of shuffles (signal days permuted) that match or beat it."""
    real = longest_run(passes(*score(r, mask))); rng = np.random.RandomState(seed)
    hits = sum(longest_run(passes(*score(r, mask[rng.permutation(len(mask))]))) >= real for _ in range(n_shuffles))
    return real, hits / n_shuffles

if __name__ == "__main__":
    import sys
    r, days, times = load_outcomes(sys.argv[1], side=-1)
    mask = np.zeros(r.shape, bool); mask[::3] = True          # toy rule: every third day
    print(shuffle_test(r, mask, lambda tot, n, win: (tot > 5) & (win > 0.55)))
