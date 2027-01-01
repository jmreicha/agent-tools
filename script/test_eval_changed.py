import importlib.util
import tempfile
from pathlib import Path

spec = importlib.util.spec_from_file_location("ec", Path(__file__).parent / "eval-changed.py")
ec = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ec)

CASES = {
    "docs-readme": {"docs"},
    "docs-skips-code-fix": {"docs", "diagram", "negative"},
    "diagram-mermaid": {"diagram"},
}


def test_skill_change_selects_cases_tagged_with_it():
    assert ec.select_cases(["skills/diagram/SKILL.md"], CASES) == ["diagram-mermaid", "docs-skips-code-fix"]


def test_case_change_selects_only_that_case():
    assert ec.select_cases(["evals/docs-readme/graders/x.md"], CASES) == ["docs-readme"]


def test_unrelated_change_selects_nothing():
    assert ec.select_cases(["README.md", "skills/terraform/SKILL.md", "evals/README.md"], CASES) == []


def test_command_grants_web_tools_for_research_cases():
    cmd = ec.build_cmd("x", runs="1", max_cost="5", concurrency="2", out="o.json", extra=[])
    granted = cmd[cmd.index("--allow-tools") + 1 : cmd.index("--json")]
    assert {"WebFetch", "WebSearch"} <= set(granted)


def test_runs_three_per_case_by_default():
    assert ec.parse_args([])[0].runs == "3"


def test_tags_parse_from_prompt_frontmatter():
    text = "---\ndescription: x\ntags: [docs, negative]\nmax_turns: 5\n---\n\nprompt\n"
    assert ec.parse_tags(text) == {"docs", "negative"}


def test_command_runs_both_arms_at_once_and_writes_its_result():
    cmd = ec.build_cmd("docs-readme", runs="1", max_cost="5", concurrency="2", out="evals/results/docs-readme.json", extra=[])
    assert cmd[cmd.index("--concurrency") + 1] == "2"
    assert cmd[cmd.index("--json") + 1] == "evals/results/docs-readme.json"


def test_command_judges_with_the_default_model():
    cmd = ec.build_cmd("docs-readme", runs="1", max_cost="5", concurrency="2", out="o.json", extra=[], judge_model=ec.JUDGE_MODEL)
    assert cmd[cmd.index("--judge-model") + 1] == "sonnet"


def test_eval_home_links_claude_login_but_not_cloud_credentials():
    real = Path(tempfile.mkdtemp())
    for name in (".claude", ".aws", ".config", "Library"):
        (real / name).mkdir()
    (real / ".claude.json").write_text("{}")
    home = Path(tempfile.mkdtemp())
    ec.eval_home(real, home)
    assert sorted(p.name for p in home.iterdir()) == [".claude", ".claude.json", "Library"]
    assert all((home / n).is_symlink() for n in (".claude", ".claude.json", "Library"))


def test_eval_env_points_home_at_the_eval_home():
    env = ec.eval_env(Path("/tmp/eval-home"))
    assert env["HOME"] == "/tmp/eval-home" and "PATH" in env


def test_command_runs_the_default_model_when_none_is_given():
    cmd = ec.build_cmd("x", runs="1", max_cost="5", concurrency="2", out="o.json", extra=[])
    assert "--model" not in cmd and cmd[cmd.index("--judge-model") + 1] == "sonnet"


def test_command_runs_and_judges_with_a_gateway_model():
    cmd = ec.build_cmd("x", runs="1", max_cost="5", concurrency="2", out="o.json", extra=[], model="zai-coder/glm-5.3")
    assert cmd[cmd.index("--model") + 1] == "zai-coder/glm-5.3"
    assert cmd[cmd.index("--judge-model") + 1] == "zai-coder/glm-5.3"

def test_an_explicit_judge_wins_over_the_model_under_test():
    cmd = ec.build_cmd("x", runs="1", max_cost="5", concurrency="2", out="o.json", extra=[], judge_model="sonnet", model="opus")
    assert cmd[cmd.index("--model") + 1] == "opus"
    assert cmd[cmd.index("--judge-model") + 1] == "sonnet"


def test_reused_cases_skip_the_no_plugin_arm_and_the_rest_run_both():
    plan = ec.plan_arms(["a", "b"], {"a": {}, "b": {}}, 3, extra=[], reusable=lambda e, case, runs: case == "a")
    assert plan == {"a": ["--ablation", "none"], "b": []}


def test_fresh_or_an_explicit_ablation_turns_reuse_off():
    always = lambda e, case, runs: True
    assert ec.plan_arms(["a"], {"a": {}}, 3, extra=[], fresh=True, reusable=always) == {"a": []}
    assert ec.plan_arms(["a"], {"a": {}}, 3, extra=["--ablation", "with-without"], reusable=always) == {"a": []}
    assert ec.plan_arms(["a"], {"a": {}}, 3, extra=["--ablation=none"], reusable=always) == {"a": []}


def test_session_count_covers_runs_and_arms():
    assert ec.session_count({"a": ["--ablation", "none"], "b": []}, 3) == 9


def test_naming_the_skill_puts_its_command_in_front_of_the_prompt():
    text = "---\ntags: [terraform]\n---\n\nPin the version.\n"
    assert ec.name_skill(text, "terraform") == "---\ntags: [terraform]\n---\n\n/agent-tools:terraform Pin the version.\n"


def test_only_cases_that_expect_a_skill_can_have_it_named():
    prompts = {"docs-a": "---\ntags: [docs]\n---\n\nhi", "docs-skips": "---\ntags: [docs, negative]\n---\n\nhi", "sdlc-a": "---\ntags: [sdlc]\n---\n\n/agent-tools:sdlc hi", "odd": "---\ntags: [docs]\n---\n\nhi"}
    assert ec.nameable(prompts, ["docs", "sdlc"]) == {"docs-a": "docs"}


def test_a_named_copy_drops_the_graders_a_slash_command_can_never_pass():
    with tempfile.TemporaryDirectory() as d:
        plugin = ec.named_plugin(Path(d) / "p", {"docs-pr-body": "docs"})
        case = plugin / "evals" / "docs-pr-body"
        assert "\n/agent-tools:docs " in (case / "prompt.md").read_text()
        left = {f.stem for f in (case / "graders").glob("*.md")}
    everything = {f.stem for f in (ec.EVALS / "docs-pr-body" / "graders").glob("*.md")}
    assert everything - left == {"skill-fired"}


if __name__ == "__main__":
    for name, fn in list(globals().items()):
        if name.startswith("test_"):
            fn()
    print("ok")
