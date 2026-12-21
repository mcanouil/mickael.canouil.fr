"""Build the data snapshot of the Quarto ecosystem post."""

import argparse
import json
import subprocess
import urllib.request
from collections.abc import Callable
from pathlib import Path

from ecosystem import OWNER_MERGE, load, write_figures

EXTENSIONS_URL = "https://m.canouil.dev/quarto-extensions/extensions.json"

Runner = Callable[[str], dict]


def fetch_extensions(url: str, out: Path) -> int:
    """Download the extensions JSON to `out` and return the entry count."""
    with urllib.request.urlopen(url, timeout=60) as response:
        data = json.load(response)
    out.write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    return len(data)


def display_name(user: dict) -> str:
    """Return the GitHub display name, or the login when it is empty."""
    return user.get("name") or user["login"]


def gh_user(login: str) -> dict:
    """Fetch a GitHub user with the `gh` command line tool."""
    result = subprocess.run(
        ["gh", "api", f"users/{login}"],
        check=True,
        capture_output=True,
        text=True,
    )
    return json.loads(result.stdout)


def fetch_creators(
    logins: list[str], out: Path, runner: Runner = gh_user
) -> dict[str, str]:
    """Map lower-cased logins to display names and write them to `out`."""
    creators = {login.lower(): display_name(runner(login)) for login in logins}
    out.write_text(
        json.dumps(creators, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    return creators


def owners(extensions_file: Path) -> list[str]:
    """List the distinct lower-cased owners, with merged owners folded in."""
    data = json.loads(extensions_file.read_text(encoding="utf-8"))
    names = {entry["owner"].lower() for entry in data.values()}
    return sorted(names - set(OWNER_MERGE))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--date", required=True, help="Snapshot date, YYYY-MM-DD.")
    parser.add_argument(
        "--skip-extensions",
        action="store_true",
        help="Reuse the committed extensions file instead of downloading it.",
    )
    args = parser.parse_args()
    data_dir = Path(__file__).resolve().parent.parent / "data"
    extensions_file = data_dir / f"extensions-{args.date}.json"
    if not args.skip_extensions:
        count = fetch_extensions(EXTENSIONS_URL, extensions_file)
        print(f"{count} extensions written to {extensions_file}")
    creators = fetch_creators(
        owners(extensions_file), data_dir / f"creators-{args.date}.json"
    )
    print(f"{len(creators)} creators written")
    write_figures(load(extensions_file), creators, data_dir / "figures.json")
    print(f"Figures written to {data_dir / 'figures.json'}")


if __name__ == "__main__":
    main()
