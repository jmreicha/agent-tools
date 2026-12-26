import importlib.util
import json
import subprocess
import sys
import tempfile
from pathlib import Path

spec = importlib.util.spec_from_file_location("eb", Path(__file__).parent / "eval-baseline.py")
eb = importlib.util.module_from_spec(spec)
spec.loader.exec_module(eb)


def run(score, graders):
    return {"score": score, "error": None, "graders": [{"name": n, "passed": p, "scored": True} for n, p in graders]}


def result(case, started, with_runs, without_runs):
    arms = {"with": with_runs}
    if without_runs is not None:
        arms["without"] = without_runs
    return {"claudeVersion": "2.1.332", "startedAt": started, "cases": [{"name": case, "arms": arms}]}


def test_summary_averages_runs_and_grader_pass_rates():
    r = result("docs-readme", "2026-11-28T01:00:00Z", [run(1.0, [("a", True)]), run(0.5, [("a", False)])], [run(0.25, [])])
    s = eb.summarize(r)["docs-readme"]
    assert s["with"] == 0.75 and s["without"] == 0.25 and s["runs"] == 2
    assert s["graders"] == {"a": 0.5}


def test_errored_runs_are_left_out_of_the_score():
    errored = {"score": 0, "error": "Not logged in", "graders": []}
    s = eb.summarize(result("x", "t", [run(1.0, []), errored], None))["x"]
    assert s["with"] == 1.0 and s["runs"] == 1 and s["without"] is None


def test_a_run_that_times_out_or_runs_out_of_turns_scores_zero():
    # The graders can pass on files written before the cut-off, but the agent never finished.
    timed_out = {"score": 1.0, "error": "timed out after 600s", "graders": [{"name": "a", "passed": True, "scored": True}]}
    out_of_turns = {"score": 1.0, "error": "exit 1: Reached maximum number of turns (30)", "graders": [{"name": "a", "passed": True, "scored": True}]}
    s = eb.summarize(result("x", "t", [run(1.0, [("a", True)]), timed_out, out_of_turns], None))["x"]
    assert s["with"] == 0.333 and s["runs"] == 3
    assert s["graders"] == {"a": 0.333}


def test_record_keeps_the_newest_result_per_case():
    old = result("x", "2026-11-27T00:00:00Z", [run(0.5, [])], None)
    new = result("x", "2026-11-28T00:00:00Z", [run(1.0, [])], None)
    assert eb.record({}, [new, old], "abc123")["x"]["with"] == 1.0


def test_compare_flags_a_drop_past_tolerance_and_names_lost_graders():
    base = {"x": {"with": 1.0, "without": 0.5, "graders": {"a": 1.0, "b": 1.0}}}
    now = {"x": {"with": 0.5, "without": 0.5, "graders": {"a": 1.0, "b": 0.0}}}
    rows, regressed = eb.compare(base, now, tolerance=0.1)
    assert regressed == ["x"]
    assert rows[0]["lost"] == ["b"]


def test_compare_ignores_noise_inside_tolerance_and_new_cases():
    base = {"x": {"with": 1.0, "without": 0.5, "graders": {}}}
    now = {"x": {"with": 0.95, "without": 0.5, "graders": {}}, "y": {"with": 0.3, "without": None, "graders": {}}}
    rows, regressed = eb.compare(base, now, tolerance=0.1)
    assert regressed == []
    assert [r["case"] for r in rows] == ["x", "y"] and rows[1]["baseline"] is None


def test_record_keeps_the_old_no_plugin_score_when_the_new_run_has_none():
    base = {"x": {"with": 1.0, "without": 0.4, "graders": {}}}
    new = result("x", "2026-11-28T00:00:00Z", [run(1.0, [])], None)
    assert eb.record(base, [new], "abc123")["x"]["without"] == 0.4


def test_compare_reports_lift_over_no_plugin_now_and_in_the_baseline():
    base = {"x": {"with": 1.0, "without": 0.4, "graders": {}}}
    now = {"x": {"with": 0.9, "without": 0.5, "graders": {}}, "y": {"with": 0.8, "without": 0.2, "graders": {}}}
    rows, _ = eb.compare(base, now, tolerance=0.1)
    assert rows[0]["lift"] == 0.4 and rows[0]["base_lift"] == 0.6
    assert rows[1]["lift"] == 0.6 and rows[1]["base_lift"] is None


def test_negative_lift_flags_only_cases_where_the_plugin_scores_below_no_plugin():
    now = {
        "hurts": {"with": 0.5, "without": 0.75},
        "ceiling": {"with": 1.0, "without": 1.0},
        "helps": {"with": 1.0, "without": 0.25},
        "ab_run": {"with": 0.5, "without": None},
    }
    assert eb.negative_lift(now) == ["hurts"]


def test_claude_keeps_the_original_baseline_file():
    assert eb.baseline_path(None) == eb.REPO / "evals" / "baseline.json"


def test_each_gateway_model_gets_its_own_baseline_file():
    assert eb.baseline_path("zai-coder/glm-5.3") == eb.REPO / "evals" / "baselines" / "zai-coder-glm-5.3.json"


def test_summary_records_the_model_that_ran():
    r = result("x", "t", [run(1.0, [])], None)
    assert eb.summarize(r)["x"]["model"] is None
    r["suite"] = {"modelOverride": "zai-coder/glm-5.3"}
    assert eb.summarize(r)["x"]["model"] == "zai-coder/glm-5.3"

def test_compare_warns_when_the_model_has_no_baseline():
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "r.json"
        f.write_text(json.dumps(result("x", "t", [run(1.0, [])], None)))
        p = subprocess.run([sys.executable, str(Path(__file__).parent / "eval-baseline.py"), "compare", str(f), "--model", "no-such-model"], capture_output=True, text=True)
    assert "No baseline" in p.stderr and "no-such-model.json" in p.stderr


if __name__ == "__main__":
    for name, fn in list(globals().items()):
        if name.startswith("test_"):
            fn()
    print("ok")
