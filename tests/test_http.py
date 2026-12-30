import urllib.request
from urllib.parse import urlencode

from ai_stamina_kde.core import http


class _FakeResp:
    status = 200

    def read(self):
        return b'{"access_token":"new"}'

    @property
    def headers(self):
        return {"Content-Type": "application/json"}

    def __enter__(self):
        return self

    def __exit__(self, *a):
        return False


def test_http_post_form_sends_urlencoded(monkeypatch):
    captured = {}

    def fake_urlopen(req, timeout=15.0):
        captured["data"] = req.data
        captured["ctype"] = req.headers.get("Content-type")
        captured["method"] = req.get_method()
        return _FakeResp()

    monkeypatch.setattr(urllib.request, "urlopen", fake_urlopen)
    payload = {"grant_type": "refresh_token", "refresh_token": "r"}
    resp = http.http_post_form("https://example.com/token", payload,
                               {"Accept": "application/json"})
    assert captured["method"] == "POST"
    assert captured["ctype"] == "application/x-www-form-urlencoded"
    assert captured["data"] == urlencode(payload).encode()
    assert resp.status == 200
    assert resp.json()["access_token"] == "new"


def test_http_post_form_uses_rfc3986_encoding(monkeypatch):
    captured = {}

    def fake_urlopen(req, timeout=15.0):
        captured["data"] = req.data
        return _FakeResp()

    monkeypatch.setattr(urllib.request, "urlopen", fake_urlopen)
    http.http_post_form(
        "https://example.com/token",
        [("refresh_token", "a+b c&d")],
        {},
    )
    assert captured["data"] == b"refresh_token=a%2Bb%20c%26d"


def test_http_post_json_sends_compact_json(monkeypatch):
    captured = {}

    def fake_urlopen(req, timeout=15.0):
        captured["data"] = req.data
        captured["ctype"] = req.headers.get("Content-type")
        return _FakeResp()

    monkeypatch.setattr(urllib.request, "urlopen", fake_urlopen)
    http.http_post_json("https://example.com/token", {"a": "b"}, {})
    assert captured["data"] == b'{"a":"b"}'
    assert captured["ctype"] == "application/json"


def test_requests_never_use_the_python_default_user_agent(monkeypatch):
    # Anthropic's token endpoint answers "Python-urllib/3.x" with a 403.
    agents = []

    def fake_urlopen(req, timeout=15.0):
        agents.append(req.get_header("User-agent"))
        return _FakeResp()

    monkeypatch.setattr(urllib.request, "urlopen", fake_urlopen)
    http.http_post_json("https://example.com/token", {}, {"Accept": "application/json"})
    http.http_get("https://example.com/usage", {"user-agent": "custom/1"})
    assert agents == [http.DEFAULT_USER_AGENT, "custom/1"]
    assert http.DEFAULT_USER_AGENT.startswith("ai-stamina-kde/")
