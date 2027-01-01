import importlib.util
import json
import subprocess
import sys
import tempfile
from datetime import date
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


def make_case(root, name="docs-x", fired_arm=""):
    graders = root / name / "graders"
    graders.mkdir(parents=True)
    (root / name / "prompt.md").write_text("hi")
    (graders / "skill-fired.md").write_text(f"---\ntype: tool_used\ntool: Skill\n{fired_arm}---\n")
    (graders / "a.md").write_text("---\ntype: regex\npattern: x\n---\n")
    return root


def weighted(score, graders):
    r = run(score, [(n, p) for n, p, _ in graders])
    for g, (_, _, w) in zip(r["graders"], graders):
        g["weight"] = w
    return r


def test_without_a_no_plugin_arm_the_skill_fired_grader_leaves_the_score():
    # claude plugin eval counts that grader only when the no-plugin arm is off, so the two scores wouldn't match.
    one_arm = result("docs-x", "t", [weighted(0.75, [("a", False, 1), ("skill-fired", True, 3)])], None)
    with tempfile.TemporaryDirectory() as d:
        s = eb.summarize(one_arm, make_case(Path(d)))["docs-x"]
    assert s["with"] == 0.0 and s["graders"] == {"a": 0.0, "skill-fired": 1.0}


def test_a_skill_fired_grader_set_to_both_arms_stays_in_the_score():
    one_arm = result("docs-x", "t", [weighted(0.75, [("a", False, 1), ("skill-fired", True, 3)])], None)
    with tempfile.TemporaryDirectory() as d:
        assert eb.summarize(one_arm, make_case(Path(d), fired_arm="arm: both\n"))["docs-x"]["with"] == 0.75


def test_a_two_arm_score_is_taken_as_reported():
    two_arms = result("docs-x", "t", [weighted(0.4, [("a", False, 1), ("skill-fired", True, 3)])], [run(0.1, [])])
    with tempfile.TemporaryDirectory() as d:
        assert eb.summarize(two_arms, make_case(Path(d)))["docs-x"]["with"] == 0.4


TODAY = date(2027, 1, 31)


def entry(cases, **changes):
    return {"without": 0.5, "without_runs": 3, "without_recorded": "2027-01-10", "without_case": eb.fingerprint("docs-x", cases), **changes}


def test_a_no_plugin_score_is_reused_until_the_case_changes_or_it_gets_old():
    with tempfile.TemporaryDirectory() as d:
        cases = make_case(Path(d))
        ok = lambda e, runs=3: eb.reusable(e, "docs-x", runs, cases=cases, today=TODAY)
        assert ok(entry(cases))
        assert not ok(None)
        assert not ok({"without": 0.5})
        assert not ok(entry(cases, without=None))
        assert not ok(entry(cases, without_runs=1))
        assert ok(entry(cases, without_runs=1), runs=1)
        assert not ok(entry(cases, without_recorded="2026-12-31"))
        before = entry(cases)
        (cases / "docs-x" / "graders" / "a.md").write_text("---\ntype: regex\npattern: y\n---\n")
        assert not ok(before)


def test_record_dates_the_no_plugin_score_by_the_run_that_earned_it():
    both = result("x", "2026-11-28T00:00:00Z", [run(1.0, [])], [run(0.5, []), run(0.3, [])])
    first = eb.record({}, [both], "abc123")["x"]
    assert first["without_runs"] == 2 and first["without_recorded"] == date.today().isoformat() and first["without_case"]
    old = {"x": {**first, "without_recorded": "2026-01-01", "without_case": "old"}}
    kept = eb.record(old, [result("x", "2026-11-29T00:00:00Z", [run(0.9, [])], None)], "def456")["x"]
    assert (kept["with"], kept["without"], kept["without_runs"]) == (0.9, 0.4, 2)
    assert (kept["without_recorded"], kept["without_case"]) == ("2026-01-01", "old")


def test_reused_scores_fill_the_lift_and_can_still_flag_harm():
    with tempfile.TemporaryDirectory() as d:
        cases = make_case(Path(d))
        now = {"docs-x": {"with": 0.25, "without": None, "graders": {}}, "new": {"with": 1.0, "without": None, "graders": {}}}
        filled, reused = eb.fill_without(now, {"docs-x": entry(cases)}, cases=cases, today=TODAY)
    assert reused == ["docs-x"] and filled["docs-x"]["without"] == 0.5 and filled["new"]["without"] is None
    assert eb.negative_lift(filled) == ["docs-x"]


def named_result(case, skill, with_runs):
    r = result(case, "t2", with_runs, None)
    r["cases"][0]["promptMarkdown"] = f"/agent-tools:{skill} do it"
    return r


def test_loads_is_how_often_the_model_picked_the_skill_itself():
    fired = lambda ok: run(1.0, [("a", True), ("skill-fired", ok)])
    with tempfile.TemporaryDirectory() as d:
        cases = make_case(Path(d))
        s = eb.summarize(result("docs-x", "t", [fired(True), fired(False)], [run(0, [])]), cases)["docs-x"]
        assert s["loads"] == 0.5 and not s["named"]
        (cases / "docs-x" / "graders" / "skill-fired.md").write_text("---\ntype: tool_used\ntool: Skill\nmax: 0\n---\n")
        assert eb.summarize(result("docs-x", "t", [fired(True)], None), cases)["docs-x"]["loads"] is None


def test_a_case_whose_own_prompt_names_the_skill_says_nothing_about_loading():
    with tempfile.TemporaryDirectory() as d:
        cases = make_case(Path(d))
        (cases / "docs-x" / "prompt.md").write_text("---\ntags: [docs]\n---\n\n/agent-tools:docs do it")
        s = eb.summarize(named_result("docs-x", "docs", [run(1.0, [("skill-fired", True)])]), cases)["docs-x"]
    assert s["loads"] is None and not s["named"]


def test_a_run_told_which_skill_to_use_is_marked_and_scored_as_loaded():
    # The slash command loads the skill without a Skill call, so the fired graders fail even though it loaded.
    runs = [weighted(0.25, [("a", True, 1), ("skill-fired", False, 3)])]
    with tempfile.TemporaryDirectory() as d:
        with_only = eb.summarize(named_result("docs-x", "docs", runs), make_case(Path(d) / "1"))["docs-x"]
        both = eb.summarize(named_result("docs-x", "docs", runs), make_case(Path(d) / "2", fired_arm="arm: both\n"))["docs-x"]
    for s in (with_only, both):
        assert s["named"] and s["with"] == 1.0 and s["loads"] is None


def test_record_keeps_the_natural_load_rate_when_a_named_run_replaces_the_score():
    old = {"docs-x": {"with": 0.1, "without": 0.4, "graders": {}, "loads": 0.0}}
    new = eb.record(old, [named_result("docs-x", "docs", [run(0.9, [])])], "abc")["docs-x"]
    assert (new["with"], new["without"], new["loads"], new["named"]) == (0.9, 0.4, 0.0, True)


def test_compare_gives_no_delta_between_a_named_and_a_natural_run():
    base = {"x": {"with": 1.0, "without": 0.5, "graders": {}, "named": True}}
    now = {"x": {"with": 0.2, "without": 0.5, "graders": {}, "named": False}}
    rows, regressed = eb.compare(base, now, 0.1)
    assert regressed == [] and rows[0]["delta"] is None


def test_a_run_out_of_turns_scores_zero_but_still_counts_as_loading_the_skill():
    capped = {**run(1.0, [("a", True), ("skill-fired", True)]), "error": "exit 1: Reached maximum number of turns (30)"}
    with tempfile.TemporaryDirectory() as d:
        s = eb.summarize(result("docs-x", "t", [capped], [run(0, [])]), make_case(Path(d)))["docs-x"]
    assert s["with"] == 0 and s["loads"] == 1.0


if __name__ == "__main__":
    for name, fn in list(globals().items()):
        if name.startswith("test_"):
            fn()
    print("ok")
