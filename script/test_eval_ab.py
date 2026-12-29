import importlib.util
from pathlib import Path

spec = importlib.util.spec_from_file_location("ab", Path(__file__).parent / "eval-ab.py")
ab = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ab)


def test_each_arm_runs_the_same_cases_with_only_the_plugin_dir_changed():
    a = ab.build_cmd("/repo", "diagram-*", runs="2", concurrency="3", out="a.json", extra=[])
    b = ab.build_cmd("/variant", "diagram-*", runs="2", concurrency="3", out="b.json", extra=[])
    assert a[3] == "/repo" and b[3] == "/variant"
    strip = lambda c: [x for x in c if x not in ("/repo", "/variant", "a.json", "b.json")]
    assert strip(a) == strip(b)


def test_arms_skip_the_no_plugin_run_since_both_sides_have_a_plugin():
    cmd = ab.build_cmd("/repo", "x", runs="1", concurrency="2", out="a.json", extra=[])
    assert cmd[cmd.index("--ablation") + 1] == "none"


def test_report_flags_cases_where_b_is_worse_past_tolerance():
    a = {"x": {"with": 1.0, "without": None, "graders": {"g": 1.0}}, "y": {"with": 0.5, "without": None, "graders": {}}}
    b = {"x": {"with": 0.5, "without": None, "graders": {"g": 0.0}}, "y": {"with": 1.0, "without": None, "graders": {}}}
    rows, worse = ab.diff(a, b, tolerance=0.1)
    assert worse == ["x"]
    assert {r["case"]: r["delta"] for r in rows} == {"x": -0.5, "y": 0.5}
    assert rows[0]["lost"] == ["g"]


def test_command_judges_with_the_same_model_as_eval_changed():
    cmd = ab.build_cmd("/repo", "x", runs="1", concurrency="2", out="a.json", extra=[])
    assert cmd[cmd.index("--judge-model") + 1] == "sonnet"


def test_arms_run_and_judge_with_a_gateway_model():
    cmd = ab.build_cmd("/repo", "x", runs="1", concurrency="2", out="a.json", extra=[], model="zai-coder/glm-5.3")
    assert cmd[cmd.index("--model") + 1] == "zai-coder/glm-5.3"
    assert cmd[cmd.index("--judge-model") + 1] == "zai-coder/glm-5.3"

def test_an_explicit_judge_wins_over_the_model_under_test():
    cmd = ab.build_cmd("/repo", "x", runs="1", concurrency="2", out="a.json", extra=[], model="opus", judge_model="sonnet")
    assert cmd[cmd.index("--judge-model") + 1] == "sonnet"


if __name__ == "__main__":
    for name, fn in list(globals().items()):
        if name.startswith("test_"):
            fn()
    print("ok")


def test_command_grants_the_same_tools_as_eval_changed():
    cmd = ab.build_cmd("/repo", "x", runs="1", concurrency="2", out="a.json", extra=[])
    assert cmd[cmd.index("--allow-tools") + 1 : cmd.index("--json")] == list(ab.ec.GRANTED_TOOLS)
