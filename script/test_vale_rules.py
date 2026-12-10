"""Fixture checks on the docs skill's Vale rules, so a regex change can't silently stop a rule firing."""

import json
import shutil
import subprocess
import tempfile
from pathlib import Path

STYLES = Path(__file__).parent.parent / "skills" / "docs" / "vale"


def alerts(text):
    # Only the Docs style, so the repo's other packages can't mask or add alerts.
    with tempfile.TemporaryDirectory() as tmp:
        ini = Path(tmp) / ".vale.ini"
        ini.write_text(f"StylesPath = {STYLES}\nMinAlertLevel = suggestion\n[*.md]\nBasedOnStyles = Docs\n")
        out = subprocess.run(
            ["vale", f"--config={ini}", "--ext=.md", "--output=JSON"],
            input=text, capture_output=True, text=True,
        ).stdout
    return [a["Check"] for file in json.loads(out or "{}").values() for a in file]


LONG = (
    "When you have finished the installation and confirmed that the service starts, open the settings page, "
    "choose the account you want to connect, and then paste the token you copied into the field.\n"
)


def test_sentence_length():
    assert "Docs.SentenceLength" in alerts(LONG)
    assert "Docs.SentenceLength" not in alerts("Open the settings page. Paste the token into the field.\n")
    # Exactly 30 words: the limit is inclusive, so a long single thought passes.
    assert "Docs.SentenceLength" not in alerts(
        "When the service starts, open the settings page, choose the account that you want to connect, "
        "and paste the token that you copied from the previous page into the field.\n"
    )


if __name__ == "__main__":
    if not shutil.which("vale"):
        print("skip: vale not installed")
    else:
        test_sentence_length()
        print("ok")
