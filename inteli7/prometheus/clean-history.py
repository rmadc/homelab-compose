"""Delete the stored series that prometheus.yml would no longer keep.

Run it against a temporary Prometheus that has the admin API on, never against
the running one. See "Cleaning old history" in README.md.

    python clean-history.py            # only count, delete nothing
    python clean-history.py --delete   # delete, then check what survived
"""
import collections
import json
import pathlib
import re
import sys
import time
import urllib.parse
import urllib.request
import yaml

URL = "http://127.0.0.1:9099"
CONFIG = pathlib.Path(__file__).with_name("prometheus.yml")
RULES = {j["job_name"]: j.get("metric_relabel_configs", [])
         for j in yaml.safe_load(CONFIG.read_text(encoding="utf8"))["scrape_configs"]}


def kept(series):
    """Apply the job's relabel rules to a stored series, as Prometheus would."""
    # Some history carries an extra "label" added by an earlier rule; ignore it.
    labels = {k: v for k, v in series.items() if k != "label"}
    name, job = labels["__name__"], labels.get("job")
    if job not in RULES:
        return False
    if name == "up" or name.startswith("scrape_"):
        return True
    for rule in RULES[job]:
        action = rule.get("action", "replace")
        regex = re.compile("(?:%s)" % rule.get("regex", "(.*)"))
        value = rule.get("separator", ";").join(labels.get(k, "") for k in rule.get("source_labels", []))
        match = regex.fullmatch(value)
        if (action == "keep" and not match) or (action == "drop" and match):
            return False
        if action == "replace" and match:
            template = re.sub(r"\$\{?(\d+)\}?", r"\\\1", str(rule.get("replacement", "$1")))
            labels[rule["target_label"]] = match.expand(template)
        elif action == "labeldrop":
            labels = {k: v for k, v in labels.items() if not regex.fullmatch(k)}
        elif action not in ("keep", "drop", "replace"):
            sys.exit("This script does not know the relabel action " + action)
    return True


def call(path, pairs=(), post=False):
    query = urllib.parse.urlencode(list(pairs))
    request = urllib.request.Request(URL + path, data=query.encode(), method="POST") if post else URL + path + "?" + query
    body = urllib.request.urlopen(request, timeout=300).read()
    return json.loads(body)["data"] if body else None


def all_series():
    return call("/api/v1/series", [("match[]", '{__name__!=""}'), ("start", 0), ("end", time.time())], True)


def readings(names, end):
    """Number of stored readings of every series that must survive."""
    out = {}
    for name in names:
        for r in call("/api/v1/query", [("query", "count_over_time(%s[5y])" % name), ("time", end)])["result"]:
            labels = dict(r["metric"], __name__=name)
            if kept(labels):
                out[tuple(sorted(labels.items()))] = int(r["value"][1])
    return out


for attempt in range(60):
    try:
        urllib.request.urlopen(URL + "/-/ready", timeout=5)
        break
    except OSError:
        time.sleep(2)
else:
    sys.exit("No Prometheus at " + URL)

series = all_series()
by_name = collections.defaultdict(list)
for s in series:
    by_name[s["__name__"]].append(s)
unwanted = [s for s in series if not kept(s)]
print("Stored series:", len(series), "| keep:", len(series) - len(unwanted), "| delete:", len(unwanted))
for job, count in sorted(collections.Counter(s.get("job", "?") for s in unwanted).items()):
    print("  delete from job %-12s %6d" % (job, count))
if "--delete" not in sys.argv:
    sys.exit("Nothing deleted. Add --delete to do it.")

end = time.time()
keep_names = sorted({s["__name__"] for s in series if kept(s)})
before = readings(keep_names, end)

# Names with nothing to keep go by name; the rest one exact series at a time.
whole = sorted(n for n, group in by_name.items() if not any(kept(s) for s in group))
selectors = ['{__name__=~"%s"}' % "|".join(whole[i:i + 100]) for i in range(0, len(whole), 100)]
for name, group in by_name.items():
    if name in whole:
        continue
    keys = sorted({k for s in group for k in s})
    selectors += ["{%s}" % ",".join("%s=%s" % (k, json.dumps(s.get(k, ""), ensure_ascii=False)) for k in keys)
                  for s in group if not kept(s)]
print("Deleting, a couple of minutes...")
for i in range(0, len(selectors), 500):
    call("/api/v1/admin/tsdb/delete_series",
         [("match[]", s) for s in selectors[i:i + 500]] + [("start", 0), ("end", end + 3600)], True)
call("/api/v1/admin/tsdb/clean_tombstones", post=True)

after = readings(keep_names, end)
print("Series that must survive:", len(before), "| readings before:", sum(before.values()), "| after:", sum(after.values()))
if before != after:
    sys.exit("FAILED: the kept readings changed. Restore the backup.")
print("OK: every kept reading is still there.")
