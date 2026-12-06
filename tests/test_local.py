import json
from pathlib import Path
import tomllib
import xml.etree.ElementTree as ET

from foto_upload import create_app
from foto_upload_local.app import APP_VERSION, local_ip


def test_embedded_server_starts(tmp_path: Path):
    app = create_app({"TESTING": True, "DATA_DIR": str(tmp_path), "MIN_FREE_BYTES": 0})
    response = app.test_client().get("/health")
    assert response.status_code == 200
    assert response.get_json()["ok"] is True


def test_local_ip_is_an_address():
    assert len(local_ip().split(".")) == 4


def test_local_version_is_exposed():
    assert APP_VERSION == "0.6.0"


def test_release_versions_match():
    root = Path(__file__).parents[1]
    project = tomllib.loads((root / "pyproject.toml").read_text(encoding="utf-8"))
    metadata = json.loads(
        (root / "plasmoid/package/metadata.json").read_text(encoding="utf-8")
    )
    appstream = ET.parse(root / "data/org.thoms263.FotoUploadLocal.metainfo.xml")
    latest_release = appstream.getroot().find("./releases/release")

    assert project["project"]["version"] == APP_VERSION
    assert metadata["KPlugin"]["Version"] == APP_VERSION
    assert latest_release is not None
    assert latest_release.attrib["version"] == APP_VERSION
