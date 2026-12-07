"""Portal de Trazabilidad Agroindustrial — Grupo Sierra Verde S.A. de C.V."""
import os
from flask import Flask, jsonify, redirect, session, url_for
from authlib.integrations.flask_client import OAuth
import psycopg2

app = Flask(__name__)
app.secret_key = os.environ.get("FLASK_SECRET_KEY", "dev-secret")

DATABASE_URL = os.environ.get("DATABASE_URL")
KEYCLOAK_URL = os.environ.get("KEYCLOAK_URL", "http://10.10.10.10:8080")
KEYCLOAK_REALM = os.environ.get("KEYCLOAK_REALM", "sierraverde")

oauth = OAuth(app)
oauth.register(
    name="keycloak",
    client_id=os.environ.get("OIDC_CLIENT_ID", "portal-trazabilidad"),
    client_secret=os.environ.get("OIDC_CLIENT_SECRET", ""),
    server_metadata_url=f"{KEYCLOAK_URL}/realms/{KEYCLOAK_REALM}/.well-known/openid-configuration",
    client_kwargs={"scope": "openid profile email"},
)


def init_db():
    if not DATABASE_URL:
        return
    with psycopg2.connect(DATABASE_URL) as conn:
        with conn.cursor() as cur:
            cur.execute("""
                CREATE TABLE IF NOT EXISTS lotes (
                    id SERIAL PRIMARY KEY,
                    codigo VARCHAR(50) UNIQUE NOT NULL,
                    sede VARCHAR(50) NOT NULL,
                    producto VARCHAR(100) NOT NULL,
                    estado VARCHAR(30) NOT NULL
                );
            """)
            cur.execute("""
                INSERT INTO lotes (codigo, sede, producto, estado)
                VALUES
                    ('LOT-2026-001', 'Coatepec', 'Café Altura Arábica', 'Aprobado'),
                    ('LOT-2026-002', 'Huatusco', 'Café Pergamino', 'En tránsito'),
                    ('LOT-2026-003', 'Córdoba', 'Caña Procesada', 'Empacado')
                ON CONFLICT (codigo) DO NOTHING;
            """)
        conn.commit()


@app.route("/health")
def health():
    return jsonify({"status": "ok", "servicio": "portal-trazabilidad"})


@app.route("/")
def index():
    init_db()
    user = session.get("user")
    with psycopg2.connect(DATABASE_URL) as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT codigo, sede, producto, estado FROM lotes ORDER BY id;")
            lotes = cur.fetchall()
    return jsonify({
        "sistema": "NEXO Trazabilidad Agroindustrial — Grupo Sierra Verde",
        "usuario_sso": user.get("preferred_username") if user else "anonimo (iniciar en /login)",
        "lotes": [
            {"codigo": r[0], "sede": r[1], "producto": r[2], "estado": r[3]}
            for r in lotes
        ],
    })


@app.route("/login")
def login():
    redirect_uri = url_for("auth_callback", _external=True)
    return oauth.keycloak.authorize_redirect(redirect_uri)


@app.route("/auth/callback")
def auth_callback():
    token = oauth.keycloak.authorize_access_token()
    session["user"] = token.get("userinfo")
    return redirect("/")


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
