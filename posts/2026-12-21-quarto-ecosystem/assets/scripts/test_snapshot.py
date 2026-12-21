import json

from snapshot import display_name, fetch_creators


def test_display_name_uses_name():
    assert display_name({"login": "x", "name": "X Y"}) == "X Y"


def test_display_name_falls_back_to_login():
    assert display_name({"login": "x", "name": None}) == "x"
    assert display_name({"login": "x", "name": ""}) == "x"


def test_creators_keys_are_lower_case(tmp_path):
    def runner(login):
        return {"login": "EmilHvitfeldt", "name": "Emil Hvitfeldt"}

    out = tmp_path / "creators.json"
    result = fetch_creators(["emilhvitfeldt"], out, runner=runner)
    assert result == {"emilhvitfeldt": "Emil Hvitfeldt"}
    assert json.loads(out.read_text()) == result
