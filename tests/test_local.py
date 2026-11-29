from pathlib import Path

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
    assert APP_VERSION == "0.5.0"
