"""Structural checks on skills/, so a rename or a dead link fails before an agent hits it."""

import re
from pathlib import Path

SKILLS = Path(__file__).parent.parent / "skills"
FRONTMATTER = re.compile(r"^---\n(.*?)\n---", re.DOTALL)
SKILL_REF = re.compile(r"agent-tools:([a-z0-9-]+)")
LOCAL_LINK = re.compile(r"\]\((?![a-z]+:|#|/)([^)#]+)")


def skill_files():
    return sorted(SKILLS.glob("*/SKILL.md"))


def field(f, key):
    meta = FRONTMATTER.match(f.read_text())
    value = meta and re.search(rf"^{key}:\s*(.+)", meta.group(1), re.M)
    assert value, f"{f}: no {key} in frontmatter"
    return value.group(1)


# Kept by choice; add a name here only with the owner's approval.
MULTI_WORD_OK = set()


def test_name_is_one_word_matching_folder():
    for f in skill_files():
        name = field(f, "name")
        # One word keeps /agent-tools:<name> short and the folder and name in sync.
        one_word = re.fullmatch(r"[a-z0-9]+", name) or name in MULTI_WORD_OK
        assert one_word, f"{f}: name {name!r} is not one word"
        assert name == f.parent.name, f"{f}: name {name!r} != folder"


def test_description_fits():
    for f in skill_files():
        desc = field(f, "description")
        # Claude Code truncates longer descriptions, which hurts triggering.
        assert 20 <= len(desc) <= 1024, f"{f}: description is {len(desc)} chars"


def listing_chars(f):
    extra = re.search(r"^when_to_use:\s*(.+)", FRONTMATTER.match(f.read_text()).group(1), re.M)
    return len(field(f, "description")) + (len(extra.group(1)) if extra else 0)


def test_listing_text_fits():
    for f in skill_files():
        total = listing_chars(f)
        # The skill listing cuts description plus when_to_use at 1,536 characters.
        assert total <= 1536, f"{f}: description and when_to_use are {total} chars"


# Claude Code gives all skills about 8,000 characters on a 200k context, and drops the least used descriptions past that.
# This holds today's total. Lower it with each trim until it reaches 8,000, and never raise it.
LISTING_BUDGET = 13_200


def over_budget(sizes, budget):
    total = sum(sizes.values())
    if total <= budget:
        return None
    longest = ", ".join(f"{name} ({size})" for name, size in sorted(sizes.items(), key=lambda s: -s[1])[:5])
    return f"skill descriptions total {total} chars, {total - budget} over the budget of {budget}. Trim the longest: {longest}"


def test_over_budget_names_the_longest_skills():
    assert over_budget({"a": 5, "b": 5}, 10) is None
    assert over_budget({"a": 5, "b": 7}, 10) == "skill descriptions total 12 chars, 2 over the budget of 10. Trim the longest: b (7), a (5)"


def test_all_descriptions_fit_the_listing_budget():
    problem = over_budget({f.parent.name: listing_chars(f) for f in skill_files()}, LISTING_BUDGET)
    assert not problem, problem


def test_skill_references_resolve():
    names = {f.parent.name for f in skill_files()}
    for f in SKILLS.rglob("*.md"):
        for ref in SKILL_REF.findall(f.read_text()):
            assert ref in names, f"{f}: agent-tools:{ref} has no skill folder"


def test_local_links_resolve():
    for f in SKILLS.rglob("*.md"):
        # Links inside code are examples, not navigation.
        prose = re.sub(r"```.*?```|`[^`\n]*`", "", f.read_text(), flags=re.DOTALL)
        for target in LOCAL_LINK.findall(prose):
            if "{{" in target:
                continue  # A template variable, filled in when the template renders.
            assert (f.parent / target).exists(), f"{f}: broken link {target}"


def test_kubernetes_yaml_rules_match_the_shared_copy():
    rules = (SKILLS / "conventions/references/yaml.md").read_text().split("## Rules")[1].split("\n## ")[0]
    k8s = (SKILLS / "kubernetes/SKILL.md").read_text()
    # Inline so the agent can't skip them; this test keeps the two copies identical.
    for line in (l for l in rules.splitlines() if l.startswith("- ")):
        assert line in k8s, f"kubernetes/SKILL.md is missing the YAML rule: {line[:60]}"


def test_eval_prompts_call_skills_by_plugin_name():
    names = {f.parent.name for f in skill_files()}
    for f in sorted((SKILLS.parent / "evals").glob("*/prompt.md")):
        for word in re.findall(r"^/([a-z0-9-]+)\b", f.read_text(), re.M):
            # A bare /sdlc doesn't resolve in an eval run, so the skill never loads.
            assert word not in names, f"{f}: /{word} must be /agent-tools:{word}"


def test_scaffold_types_extend_base():
    # common-repo can't merge these without losing comments, so each type repeats base and adds to the end.
    files = SKILLS / "scaffold" / "files"
    types = [d for d in files.iterdir() if d.is_dir() and d.name != "base"]
    assert types, f"{files}: no repo types"
    for t in types:
        for name in (".pre-commit-config.yaml", ".gitignore", "mise.toml"):
            if not (t / name).exists():
                continue
            base = (files / "base" / name).read_text()
            assert (t / name).read_text().startswith(base), f"{t / name}: doesn't start with base/{name}"


if __name__ == "__main__":
    for name, fn in list(globals().items()):
        if name.startswith("test_"):
            fn()
    print("ok")
