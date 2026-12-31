"""The scaffold's CI and release scripts stop on a commit that cocogitto can't read. Uses the real cog, and stubs for the rest."""

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

BASE = Path(__file__).parent.parent / "skills/scaffold/files/base"
# `mise exec <tool> -- <command>`: run the real cog, and pretend every other tool passed.
MISE = '#!/bin/sh\nwhile [ "$1" != "--" ]; do shift; done\nshift\n[ "$1" = cog ] || exit 0\nexec "$@"\n'
GH = '#!/bin/sh\necho "$*" >>"$GH_LOG"\n[ "$2" != view ]\n'


class Repo:
    def __init__(self, root):
        self.dir, self.log = root / "repo", root / "gh.log"
        stubs = root / "bin"
        for d in (self.dir / "script", stubs):
            d.mkdir(parents=True)
        for name, text in (("mise", MISE), ("gh", GH)):
            (stubs / name).write_text(text)
            (stubs / name).chmod(0o755)
        self.log.touch()
        self.env = {**os.environ, "PATH": f"{stubs}:{os.environ['PATH']}", "GH_LOG": str(self.log)}
        for name in ("cibuild", "release"):
            shutil.copy(BASE / "script" / name, self.dir / "script" / name)
        shutil.copy(BASE / "cog.toml", self.dir)
        self.git("init", "-q", "-b", "main")
        for key, value in (("user.name", "t"), ("user.email", "t@example.com"), ("core.hooksPath", "/dev/null")):
            self.git("config", key, value)
        self.git("add", "-A")
        self.commit("chore: init")
        self.git("init", "-q", "--bare", str(root / "origin.git"))
        self.git("remote", "add", "origin", str(root / "origin.git"))

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.dir, check=True, capture_output=True, text=True).stdout.strip()

    def commit(self, message):
        self.git("commit", "-q", "--allow-empty", "-m", message)

    def run(self, name, cwd=None):
        done = subprocess.run([f"script/{name}"], cwd=cwd or self.dir, env=self.env, capture_output=True, text=True)
        return done.returncode, done.stdout + done.stderr


def test_cibuild_fails_on_a_bad_commit_since_the_last_tag(repo):
    repo.git("tag", "v0.1.0")
    repo.commit("feat: good")
    repo.commit("Update stuff")
    code, out = repo.run("cibuild")
    assert code != 0 and "Update stuff" in out and "git rebase" in out, out


def test_cibuild_passes_on_good_and_merge_commits(repo):
    repo.git("tag", "v0.1.0")
    repo.git("switch", "-q", "-c", "topic")
    repo.commit("fix(api): retry on 502")
    repo.git("switch", "-q", "main")
    repo.git("merge", "-q", "--no-ff", "-m", "Merge pull request #1 from topic", "topic")
    code, out = repo.run("cibuild")
    assert code == 0, out


def test_cibuild_ignores_commits_before_the_last_tag(repo):
    repo.commit("Update stuff")
    repo.git("tag", "v0.1.0")
    repo.commit("fix: good")
    assert repo.run("cibuild")[0] == 0


def test_cibuild_skips_the_commit_check_before_the_first_tag(repo):
    repo.commit("Update stuff")
    code, out = repo.run("cibuild")
    assert code == 0 and "No version tag yet" in out, out


def test_cibuild_still_checks_in_a_repo_with_many_tags(repo):
    # Enough tag names to fill a pipe, which kills `git tag` when grep stops at the first match.
    head = repo.git("rev-parse", "HEAD")
    refs = "".join(f"create refs/tags/v0.{minor}.{patch} {head}\n" for minor in range(100) for patch in range(200))
    subprocess.run(["git", "update-ref", "--stdin"], cwd=repo.dir, input=refs, text=True, check=True)
    repo.commit("Update stuff")
    code, out = repo.run("cibuild")
    assert code != 0 and "No version tag yet" not in out, out


def test_cibuild_skips_the_commit_check_without_cocogitto(repo):
    repo.git("tag", "v0.1.0")
    repo.git("rm", "-q", "cog.toml")
    repo.commit("Update stuff")
    assert repo.run("cibuild")[0] == 0


def test_cibuild_fails_on_a_shallow_checkout(repo):
    repo.git("tag", "v0.1.0")
    repo.commit("Update stuff")
    shallow = repo.dir.parent / "shallow"
    repo.git("clone", "-q", "--depth", "1", f"file://{repo.dir}", str(shallow))
    code, out = repo.run("cibuild", cwd=shallow)
    # A shallow clone has no tags, so without this the check would skip and pass.
    assert code != 0 and "fetch-depth: 0" in out, out


def test_release_fails_when_cog_cannot_read_the_commits(repo):
    repo.git("tag", "v0.1.0")
    repo.commit("Fix the login crash")
    code, out = repo.run("release")
    assert code != 0 and "Nothing to release" not in out, out
    assert "create" not in repo.log.read_text()


def test_release_passes_when_no_commit_calls_for_one(repo):
    repo.git("tag", "v0.1.0")
    repo.commit("docs: explain retries")
    code, out = repo.run("release")
    assert code == 0 and "Nothing to release" in out, out


def test_release_tags_and_publishes_the_next_version(repo):
    repo.git("tag", "v0.1.0")
    repo.commit("feat: retry")
    code, out = repo.run("release")
    assert code == 0, out
    assert "release create v0.2.0" in repo.log.read_text()
    assert "v0.2.0" in repo.git("ls-remote", "--tags", "origin")


def test_release_makes_the_first_version(repo):
    repo.commit("feat: retry")
    code, out = repo.run("release")
    assert code == 0 and "release create v0.1.0" in repo.log.read_text(), out


def test_tagging_past_a_bad_commit_unblocks_the_release(repo):
    repo.git("tag", "v0.1.0")
    repo.commit("Fix the login crash")
    repo.git("tag", "v0.1.1")
    code, out = repo.run("cibuild")
    assert code == 0, out
    code, out = repo.run("release")
    assert code == 0 and "release create v0.1.1" in repo.log.read_text(), out


if __name__ == "__main__":
    if not shutil.which("cog"):
        print("skipped: cog isn't installed")
        sys.exit(0)
    failed = 0
    for name, test in list(globals().items()):
        if name.startswith("test_"):
            with tempfile.TemporaryDirectory() as root:
                try:
                    test(Repo(Path(root)))
                except AssertionError as e:
                    failed += 1
                    print(f"FAIL {name}: {str(e)[-400:]}")
    print(f"{failed} failed" if failed else "ok")
    sys.exit(bool(failed))
