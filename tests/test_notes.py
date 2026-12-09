def test_health(client):
    assert client.get("/health").get_json() == {"status": "ok"}


def test_create_and_get(client):
    r = client.post("/notes", json={"title": "Réunion", "body": "Ordre du jour"})
    assert r.status_code == 201
    note_id = r.get_json()["id"]
    assert client.get(f"/notes/{note_id}").get_json()["title"] == "Réunion"


def test_title_required(client):
    assert client.post("/notes", json={"body": "sans titre"}).status_code == 400


def test_not_found(client):
    assert client.get("/notes/999").status_code == 404


def test_search(client):
    client.post("/notes", json={"title": "Courses"})
    client.post("/notes", json={"title": "Cours DevSecOps"})
    client.post("/notes", json={"title": "Sport"})
    titles = [n["title"] for n in client.get("/notes/search?q=Cour").get_json()]
    assert titles == ["Courses", "Cours DevSecOps"]


def test_import_yaml(client):
    payload = "- title: Note A\n  body: texte\n- title: Note B\n"
    r = client.post("/notes/import", data=payload)
    assert r.status_code == 201
    assert r.get_json() == {"imported": 2}
    assert len(client.get("/notes").get_json()) == 2


def test_search_sqli_blocked(client):
    client.post("/notes", json={"title": "Secret Note"})
    client.post("/notes", json={"title": "Public Note"})
    res = client.get("/notes/search", query_string={"q": "x' OR '1'='1"})
    assert res.status_code == 200
    assert res.get_json() == []


def test_import_invalid_yaml(client):
    res = client.post("/notes/import", data="title: [unclosed")
    assert res.status_code == 400


def test_security_headers(client):
    res = client.get("/health")
    assert res.status_code == 200
    assert "default-src 'none'" in res.headers["Content-Security-Policy"]
    assert res.headers["X-Frame-Options"] == "DENY"
    assert res.headers["X-Content-Type-Options"] == "nosniff"
    assert res.headers["Referrer-Policy"] == "no-referrer"
    assert res.headers["Cache-Control"] == "no-store"
