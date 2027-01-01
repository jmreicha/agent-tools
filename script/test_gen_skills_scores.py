import importlib.util
import json
import tempfile
from pathlib import Path

spec = importlib.util.spec_from_file_location("gen", Path(__file__).parent / "gen-skills-scores.py")
gen = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gen)


def score(with_, without, runs=3, recorded="2026-01-02"):
    return {"with": with_, "without": without, "runs": runs, "recorded": recorded}


def make_repo(root, skills, cases, baseline):
    for s in skills:
        (root / "skills" / s).mkdir(parents=True)
        (root / "skills" / s / "SKILL.md").write_text("---\nname: x\n---\n")
    for c in cases:
        (root / "evals" / c).mkdir(parents=True)
        (root / "evals" / c / "prompt.md").write_text("hi")
    (root / "evals" / "baseline.json").write_text(json.dumps(baseline))


def test_skill_row_averages_its_cases():
    rows = gen.score_rows(["docs"], {"docs-a": score(1.0, 0.5), "docs-b": score(0.8, 0.1)})
    assert rows == [("[docs](docs/SKILL.md)", "2", "-", "30%", "90%", "+60")]


def test_case_goes_to_the_longest_matching_skill_name():
    rows = gen.score_rows(["ci", "ci-lint"], {"ci-lint-a": score(1.0, 0.0)})
    assert [r[1] for r in rows] == ["0", "1"]


def test_skill_without_scores_shows_dashes():
    assert gen.score_rows(["labels"], {}) == [("[labels](labels/SKILL.md)", "0", "-", "-", "-", "-")]


def test_half_points_round_up_in_both_arms():
    assert gen.score_rows(["clean"], {"clean-a": score(0.875, 0.625)})[0][3:] == ("63%", "88%", "+25")


def test_worse_with_the_skill_shows_a_negative_lift():
    assert gen.score_rows(["docs"], {"docs-a": score(0.5, 0.75)})[0][5] == "-25"


def test_render_skips_deleted_cases_and_cases_missing_an_arm():
    with tempfile.TemporaryDirectory() as d:
        root = Path(d)
        baseline = {
            "docs-a": score(1.0, 0.5, runs=1),
            "docs-b": score(1.0, None),
            "docs-gone": score(0.0, 0.0),
        }
        make_repo(root, ["docs"], ["docs-a", "docs-b"], baseline)
        out = gen.render(root)
    assert "| [docs](docs/SKILL.md) |     1 |                - |           50% |       100% |  +50 |" in out
    assert "1 case," in out and "1 run " in out


def test_header_reports_ranges_from_the_json():
    out = gen.describe({"a": score(1, 0, 1, "2026-01-02"), "b": score(1, 0, 3, "2026-03-04")})
    assert "2 cases" in out and "1 to 3 runs" in out and "2026-01-02 to 2026-03-04" in out


def test_each_other_model_gets_its_own_table_with_only_its_skills():
    with tempfile.TemporaryDirectory() as d:
        root = Path(d)
        make_repo(root, ["docs", "pr"], ["docs-a"], {"docs-a": score(1.0, 0.5)})
        assert "Other models" not in gen.render(root)
        (root / "evals" / "baselines").mkdir()
        (root / "evals" / "baselines" / "acme-m1.json").write_text(json.dumps({"docs-a": {**score(0.9, 0.2), "model": "acme/m1"}}))
        out = gen.render(root)
    other = out.split("## Other models")[1]
    assert "### `acme/m1`" in other and "+70" in other and "[pr]" not in other


def test_loads_column_averages_only_cases_that_measure_it():
    base = {"docs-a": {**score(1.0, 0.0), "loads": 0.5}, "docs-b": {**score(1.0, 0.0), "loads": 1.0}, "docs-c": {**score(1.0, 0.0), "loads": None}}
    assert gen.score_rows(["docs"], base)[0][2] == "75%"


def test_a_model_that_was_told_which_skill_to_use_says_so():
    told = {"docs-a": {**score(0.9, 0.2), "named": True, "loads": 0.0}, "docs-b": {**score(0.9, 0.2), "loads": 1.0}}
    note = gen.named_note(told)
    assert "1 of 2 cases" in note and "50%" in note
    assert gen.named_note({"docs-b": told["docs-b"]}) == ""


if __name__ == "__main__":
    for name, fn in list(globals().items()):
        if name.startswith("test_"):
            fn()
    print("ok")
