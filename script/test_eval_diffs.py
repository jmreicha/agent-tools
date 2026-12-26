import re
from pathlib import Path

EVALS = Path(__file__).parent.parent / "evals"
HUNK = re.compile(r"^@@ -\d+(?:,(\d+))? \+\d+(?:,(\d+))? @@")


def scaffold_diffs():
    for script in sorted(EVALS.glob("*/scaffold.sh")):
        for body in re.findall(r"<<'DIFF'\n(.*?)\nDIFF\n", script.read_text(), re.S):
            yield script.parent.name, body.splitlines()


def bad_hunks(lines):
    # A model that runs git apply on a corrupt patch grades it risky, which tests the scaffold, not the skill.
    bad, i = [], 0
    while i < len(lines):
        m = HUNK.match(lines[i])
        if not m:
            i += 1
            continue
        want_old, want_new = int(m[1] or 1), int(m[2] or 1)
        old = new = 0
        i += 1
        while i < len(lines) and lines[i][:1] in (" ", "-", "+", "") and not lines[i].startswith(("---", "+++", "@@")):
            tag = lines[i][:1]
            old += tag in (" ", "", "-")
            new += tag in (" ", "", "+")
            i += 1
        if (old, new) != (want_old, want_new):
            bad.append(f"{m[0]} has {old} old and {new} new lines")
    return bad


def test_hunk_counter_catches_a_header_that_overstates_the_body():
    assert bad_hunks(["@@ -3,7 +3,7 @@", "-a", "+b"])
    assert not bad_hunks(["@@ -3 +3 @@", "-a", "+b"])


def test_scaffold_diffs_apply():
    bad = {name: b for name, lines in scaffold_diffs() if (b := bad_hunks(lines))}
    assert not bad, bad


if __name__ == "__main__":
    for name, fn in list(globals().items()):
        if name.startswith("test_"):
            fn()
            print("ok", name)
