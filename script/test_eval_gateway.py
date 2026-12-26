import os
import subprocess
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).parent / "eval-gateway"


def gateway(*args, **env):
    base = {"PATH": os.environ["PATH"], "HOME": os.environ.get("HOME", "/tmp")}
    return subprocess.run([str(SCRIPT), *args], env={**base, **env}, capture_output=True, text=True)


def test_points_claude_code_at_the_gateway_for_every_model_tier():
    key = Path(tempfile.mkdtemp()) / "vk"
    key.write_text("sk-bf-test\n")
    p = gateway("zai-coder/glm-5.3", "env", EVAL_GATEWAY_URL="https://gw.example/anthropic", EVAL_GATEWAY_KEY_FILE=str(key))
    env = dict(line.split("=", 1) for line in p.stdout.splitlines() if "=" in line)
    assert p.returncode == 0, p.stderr
    assert env["ANTHROPIC_BASE_URL"] == "https://gw.example/anthropic"
    assert env["ANTHROPIC_AUTH_TOKEN"] == "sk-bf-test"
    for tier in ("ANTHROPIC_MODEL", "ANTHROPIC_DEFAULT_OPUS_MODEL", "ANTHROPIC_DEFAULT_SONNET_MODEL", "ANTHROPIC_DEFAULT_HAIKU_MODEL", "EVAL_MODEL"):
        assert env[tier] == "zai-coder/glm-5.3", tier


def test_refuses_to_run_without_a_gateway_url():
    p = gateway("zai-coder/glm-5.3", "true", EVAL_GATEWAY_KEY="sk-bf-test")
    assert p.returncode != 0 and "EVAL_GATEWAY_URL" in p.stderr


def test_refuses_to_run_without_a_key():
    p = gateway("zai-coder/glm-5.3", "true", EVAL_GATEWAY_URL="https://gw.example/anthropic")
    assert p.returncode != 0 and "key" in p.stderr.lower()


def test_keeps_the_anthropic_key_away_from_the_gateway():
    # Claude Code sends ANTHROPIC_API_KEY as x-api-key even when an auth token is set.
    p = gateway("zai-coder/glm-5.3", "env", EVAL_GATEWAY_URL="https://gw.example/anthropic", EVAL_GATEWAY_KEY="sk-bf-test", ANTHROPIC_API_KEY="dummy")
    assert p.returncode == 0, p.stderr
    assert "ANTHROPIC_API_KEY=" not in p.stdout


if __name__ == "__main__":
    for name, fn in list(globals().items()):
        if name.startswith("test_"):
            fn()
    print("ok")
