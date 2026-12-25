#!/bin/bash
# Status line script for Claude Code
#   Opus 5.5 | ████░░░░░░ 42% of 500k ⧗ 12 min | 5h 73%↑ 1:48 · 7d 62% 3d 4h | skyvest 🔀 fix-x #131 ✓
# Segments (each hidden when it has no data):
#   model | context bar + % of the auto-compact limit | prompt-cache countdown |
#   plan limits + reset (5h always, 7d only above 50%) |
#   repo + branch (🌿 instead of 🔀 in a worktree) + PR of the branch

python3 -c '
import json, os, subprocess, sys, time

R = "\033[0m"; DIM = "\033[2m"
GREEN = "\033[32m"; YELLOW = "\033[33m"; RED = "\033[31m"
SEP = f" {DIM}|{R} "

def level_color(pct):
    return GREEN if pct < 50 else YELLOW if pct < 80 else RED

def fmt_size(tokens):
    # 1000000 -> 1M, 1500000 -> 1.5M, 200000 -> 200k
    unit, suffix = (1_000_000, "M") if tokens >= 1_000_000 else (1000, "k")
    return f"{round(tokens / unit, 1):g}{suffix}"

AUTO_LIMIT = 400_000  # what auto-compact "auto" means today on a model with a 1M window

def context_limit(data, cw, pct):
    # used_percentage counts against the auto-compact window, which the input does
    # not carry. Look it up in the settings, and trust a limit only when it agrees
    # with the token count; when none does, show no limit instead of a wrong one.
    size = cw.get("context_window_size")
    if not size:
        return None
    try:
        with open(os.path.join(os.environ.get("CLAUDE_CONFIG_DIR") or os.path.expanduser("~/.claude"), "settings.json")) as f:
            settings = json.load(f)
        model = (data.get("model") or {}).get("id", "").split("[")[0]
        own = ((settings.get("modelSettings") or {}).get(model) or {}).get("autoCompactWindow")
        saved = own or settings.get("autoCompactWindow")
        enabled = settings.get("autoCompactEnabled", True)
    except Exception:
        saved, enabled = None, True
    auto = AUTO_LIMIT if size >= 1_000_000 else size
    env = os.environ.get("CLAUDE_CODE_AUTO_COMPACT_WINDOW", "")
    candidates = [int(env) if env.isdigit() else None, saved if isinstance(saved, int) else auto, auto, size]
    if not enabled:
        candidates = [size]
    tokens = cw.get("total_input_tokens")
    for limit in candidates:
        if limit:
            limit = min(limit, size)
            if not tokens or abs(tokens * 100 / limit - pct) <= 1:
                return limit
    return None

def context_segment(data):
    cw = data.get("context_window") or {}
    pct = cw.get("used_percentage")
    if pct is None:
        return None
    width = 10
    filled = min(width, max(0, round(pct / 100 * width)))
    color = level_color(pct)
    bar = f"{color}{chr(0x2588) * filled}{R}{DIM}{chr(0x2591) * (width - filled)}{R}"
    out = f"{bar} {color}{pct:.0f}%{R}"
    limit = context_limit(data, cw, pct)
    if limit:
        out += f" {DIM}of {fmt_size(limit)}{R}"
    return out

def cache_segment(data, now):
    # Shown only while a warm cache exists; once it expires the next
    # message re-writes the whole prompt and costs several times more.
    pc = data.get("prompt_cache") or {}
    exp = pc.get("expires_at")
    if not pc.get("warm") or not exp or exp <= now:
        return None
    mins = max(1, round((exp - now) / 60))
    color = RED if mins <= 1 else YELLOW
    return f"{color}{chr(0x29D7)} {mins} min{R}"

WINDOWS = {"five_hour": 5 * 3600, "seven_day": 7 * 86400}

def fmt_reset(secs):
    secs = max(0, int(secs))
    d, rem = divmod(secs, 86400)
    h, m = divmod(rem // 60, 60)
    return f"{d}d {h}h" if d else f"{h}:{m:02d}"

WINDOW_LABELS = {"five_hour": "5h", "seven_day": "7d"}
WEEKLY_SHOW_ABOVE = 50  # the 7d window is shown only once it is past this %

def window_segment(name, w, now):
    # e.g. "5h 73%↑ 1:48"; ↑ = usage running ahead of elapsed time.
    pct, reset = w.get("used_percentage"), w.get("resets_at")
    length = WINDOWS[name]
    out = f"{DIM}{WINDOW_LABELS[name]}{R} {level_color(pct)}{pct:.0f}%"
    if reset:
        elapsed_pct = 100 * (length - (reset - now)) / length
        if pct > elapsed_pct:
            out += chr(0x2191)
        out += f"{R} {fmt_reset(reset - now)}"
    return out + R

def limit_segment(data, now):
    # The 5h window always; the 7d window too once it is past WEEKLY_SHOW_ABOVE.
    rl = data.get("rate_limits") or {}
    parts = []
    for name in WINDOWS:
        w = rl.get(name) or {}
        pct = w.get("used_percentage")
        if pct is None:
            continue
        if name == "seven_day" and pct <= WEEKLY_SHOW_ABOVE:
            continue
        parts.append(window_segment(name, w, now))
    return f" {DIM}{chr(0x00B7)}{R} ".join(parts) or None

def git_info(cwd):
    # One git call: repo root, git dirs (to spot a linked worktree), branch.
    try:
        out = subprocess.run(
            ["git", "-C", cwd, "rev-parse", "--show-toplevel", "--absolute-git-dir",
             "--git-common-dir", "--abbrev-ref", "HEAD"],
            capture_output=True, text=True, timeout=1,
        ).stdout.split("\n")
    except Exception:
        return None
    if len(out) < 4 or not out[0]:
        return None
    top, git_dir, common, branch = out[:4]
    common = os.path.realpath(os.path.join(cwd, common))
    is_worktree = os.path.realpath(git_dir) != common
    # Name the repo after the main checkout, also when inside a worktree.
    repo = os.path.basename(os.path.dirname(common)) if is_worktree and os.path.basename(common) == ".git" else os.path.basename(top)
    return repo, branch, is_worktree

def repo_segment(data):
    # repo + branch of the folder Claude is working in (follows cd), plus the branch PR.
    cwd = (data.get("workspace") or {}).get("current_dir") or os.getcwd()
    info = git_info(cwd)
    wt = data.get("worktree") or {}
    if not info and not wt:
        return None
    repo, branch, is_worktree = info or ("", "", False)
    if wt:
        branch = wt.get("branch") or wt.get("name") or branch
        is_worktree = True
    icon = chr(0x1F33F) if is_worktree else chr(0x1F500)
    out = " ".join(x for x in (repo, icon, branch) if x)
    pr = data.get("pr") or {}
    if pr.get("number"):
        state = pr.get("review_state")
        mark = {"approved": f" {GREEN}{chr(0x2713)}{R}", "changes_requested": f" {RED}{chr(0x2717)}{R}"}.get(state, "")
        num = pr.get("number")
        out += f" #{num}{mark}"
    return out

try:
    data = json.load(sys.stdin)
    now = time.time()
    model = (data.get("model") or {}).get("display_name", "Claude")
    ctx = context_segment(data)
    cache = cache_segment(data, now)
    if ctx and cache:
        ctx = f"{ctx} {cache}"
    parts = [model, ctx or cache, limit_segment(data, now), repo_segment(data)]
    print(SEP.join(p for p in parts if p))
except Exception:
    print("Claude")
'
