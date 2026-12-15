"""Contrato de identidad: aislamiento, permisos, rotación y revocación reales."""

from datetime import timedelta

import jwt
import pytest
from sqlalchemy import select

from app.models.usuario import Sesion, Usuario, ahora

DATOS = {"nombre": "Antonio", "correo": "antonio@example.com", "contrasena": "Segura12345"}


def registro(cliente, correo="antonio@example.com"):
    respuesta = cliente.post("/api/auth/registro", json={**DATOS, "correo": correo})
    assert respuesta.status_code == 201, respuesta.text
    return respuesta.json()


def cabeceras(sesion):
    return {"Authorization": f"Bearer {sesion['access_token']}"}


def test_registro_guarda_hash_y_devuelve_solo_datos_publicos(cliente_anonimo):
    datos = registro(cliente_anonimo)
    assert datos["usuario"]["rol"] == "USUARIO"
    assert "categorias:escribir" in datos["usuario"]["permisos"]
    assert "contrasena" not in datos["usuario"]
    with cliente_anonimo.app.state.fabrica_sesiones() as db:
        usuario = db.scalar(select(Usuario))
        assert usuario.contrasena_hash.startswith("$argon2")
        assert DATOS["contrasena"] not in usuario.contrasena_hash
        assert db.scalar(select(Sesion)).refresh_hash != datos["refresh_token"]


def test_correo_no_distingue_mayusculas(cliente_anonimo):
    registro(cliente_anonimo)
    assert (
        cliente_anonimo.post(
            "/api/auth/registro",
            json={
                **DATOS,
                "correo": "ANTONIO@example.com",
            },
        ).status_code
        == 409
    )
    assert (
        cliente_anonimo.post(
            "/api/auth/login",
            json={
                "correo": "ANTONIO@example.com",
                "contrasena": DATOS["contrasena"],
            },
        ).status_code
        == 200
    )


@pytest.mark.parametrize("extra", [{"rol": "ADMIN"}, {"permisos": ["todo"]}, {"id": 99}])
def test_no_se_pueden_asignar_roles_o_identidades(cliente_anonimo, extra):
    assert cliente_anonimo.post("/api/auth/registro", json={**DATOS, **extra}).status_code == 400


@pytest.mark.parametrize(
    "cambio",
    [
        {"contrasena": "corta"},
        {"correo": "incorrecto"},
        {"nombre": " "},
        {"contrasena": "x" * 129},
    ],
)
def test_registro_valida_entrada(cliente_anonimo, cambio):
    assert cliente_anonimo.post("/api/auth/registro", json={**DATOS, **cambio}).status_code == 400


@pytest.mark.parametrize("correo", ["antonio@example.com", "noexiste@example.com"])
def test_login_fallido_no_revela_si_existe_el_correo(cliente_anonimo, correo):
    registro(cliente_anonimo)
    respuesta = cliente_anonimo.post(
        "/api/auth/login",
        json={
            "correo": correo,
            "contrasena": "Incorrecta123",
        },
    )
    assert respuesta.status_code == 401
    assert respuesta.json()["detail"] == "Correo o contraseña incorrectos"
    assert respuesta.headers["WWW-Authenticate"] == "Bearer"
    assert respuesta.headers["Cache-Control"] == "no-store"


def test_bloqueo_temporal_tras_cinco_fallos(cliente_anonimo):
    registro(cliente_anonimo)
    for _ in range(5):
        cliente_anonimo.post(
            "/api/auth/login",
            json={
                "correo": DATOS["correo"],
                "contrasena": "incorrecta",
            },
        )
    login = {"correo": DATOS["correo"], "contrasena": DATOS["contrasena"]}
    assert cliente_anonimo.post("/api/auth/login", json=login).status_code == 401
    with cliente_anonimo.app.state.fabrica_sesiones() as db:
        db.scalar(select(Usuario)).bloqueado_hasta = ahora() - timedelta(seconds=1)
        db.commit()
    assert cliente_anonimo.post("/api/auth/login", json=login).status_code == 200


def test_categorias_exigen_autenticacion(cliente_anonimo):
    assert cliente_anonimo.get("/api/categorias").status_code == 401
    assert cliente_anonimo.post("/api/categorias", json={"nombre": "Viajes"}).status_code == 401
    assert cliente_anonimo.get("/api/salud").status_code == 200


def test_categorias_aisladas_entre_cuentas_incluso_en_escritura(cliente_anonimo):
    cuenta_a = registro(cliente_anonimo)
    cuenta_b = registro(cliente_anonimo, "otra@example.com")
    privada = cliente_anonimo.post(
        "/api/categorias", json={"nombre": "Privada"}, headers=cabeceras(cuenta_a)
    ).json()
    headers = cabeceras(cuenta_b)
    assert "Privada" not in str(cliente_anonimo.get("/api/categorias", headers=headers).json())
    ruta = f"/api/categorias/{privada['id']}"
    assert cliente_anonimo.get(ruta, headers=headers).status_code == 404
    assert cliente_anonimo.put(ruta, json={"nombre": "Robada"}, headers=headers).status_code == 404
    assert cliente_anonimo.patch(f"{ruta}/baja", headers=headers).status_code == 404
    assert (
        cliente_anonimo.post(
            "/api/categorias", json={"nombre": "Privada"}, headers=headers
        ).status_code
        == 201
    )


def test_refresh_rota_y_rechaza_reutilizacion(cliente_anonimo):
    original = registro(cliente_anonimo)
    peticion = {"refresh_token": original["refresh_token"]}
    renovada = cliente_anonimo.post("/api/auth/refresh", json=peticion)
    assert renovada.status_code == 200
    assert renovada.json()["refresh_token"] != original["refresh_token"]
    assert cliente_anonimo.post("/api/auth/refresh", json=peticion).status_code == 401
    assert (
        cliente_anonimo.get("/api/auth/me", headers=cabeceras(renovada.json())).status_code == 200
    )


def test_logout_revoca_access_y_refresh(cliente_anonimo):
    cuenta = registro(cliente_anonimo)
    headers = cabeceras(cuenta)
    assert cliente_anonimo.post("/api/auth/logout", headers=headers).status_code == 204
    assert cliente_anonimo.get("/api/auth/me", headers=headers).status_code == 401
    assert (
        cliente_anonimo.post(
            "/api/auth/refresh",
            json={
                "refresh_token": cuenta["refresh_token"],
            },
        ).status_code
        == 401
    )


def test_cambio_contrasena_revoca_todas_las_sesiones(cliente_anonimo):
    cuenta = registro(cliente_anonimo)
    segunda = cliente_anonimo.post(
        "/api/auth/login",
        json={
            "correo": DATOS["correo"],
            "contrasena": DATOS["contrasena"],
        },
    ).json()
    respuesta = cliente_anonimo.put(
        "/api/auth/contrasena",
        headers=cabeceras(cuenta),
        json={
            "contrasena_actual": DATOS["contrasena"],
            "contrasena_nueva": "OtraSegura123",
        },
    )
    assert respuesta.status_code == 204
    for sesion in (cuenta, segunda):
        assert cliente_anonimo.get("/api/auth/me", headers=cabeceras(sesion)).status_code == 401
    assert (
        cliente_anonimo.post(
            "/api/auth/login",
            json={
                "correo": DATOS["correo"],
                "contrasena": "OtraSegura123",
            },
        ).status_code
        == 200
    )


@pytest.mark.parametrize(
    "actual,nueva,codigo",
    [
        ("incorrecta", "OtraSegura123", 401),
        (DATOS["contrasena"], DATOS["contrasena"], 409),
    ],
)
def test_cambio_contrasena_rechazado_no_revoca_sesion(cliente_anonimo, actual, nueva, codigo):
    cuenta = registro(cliente_anonimo)
    headers = cabeceras(cuenta)
    assert (
        cliente_anonimo.put(
            "/api/auth/contrasena",
            headers=headers,
            json={
                "contrasena_actual": actual,
                "contrasena_nueva": nueva,
            },
        ).status_code
        == codigo
    )
    assert cliente_anonimo.get("/api/auth/me", headers=headers).status_code == 200


def test_perfil_y_permisos_solo_de_la_cuenta(cliente_anonimo):
    cuenta = registro(cliente_anonimo)
    headers = cabeceras(cuenta)
    respuesta = cliente_anonimo.patch(
        "/api/auth/me", json={"nombre": "Nuevo nombre"}, headers=headers
    )
    assert respuesta.json()["nombre"] == "Nuevo nombre"
    assert (
        cliente_anonimo.patch("/api/auth/me", json={"rol": "ADMIN"}, headers=headers).status_code
        == 400
    )
    permisos = cliente_anonimo.get("/api/auth/permisos", headers=headers).json()
    assert permisos["rol"] == "USUARIO"
    assert len(permisos["permisos"]) == 8
    assert "movimientos:escribir" in permisos["permisos"]
    assert "presupuesto:escribir" in permisos["permisos"]


def test_tokens_manipulados_expirados_y_roles_desconocidos(cliente_anonimo):
    cuenta = registro(cliente_anonimo)
    settings = cliente_anonimo.app.state.settings
    claims = jwt.decode(cuenta["access_token"], options={"verify_signature": False})
    for cambio in ({"exp": 0}, {"type": "refresh"}, {"sub": "invalido"}, {"aud": "otra"}):
        token = jwt.encode({**claims, **cambio}, settings.jwt_secreto.get_secret_value(), "HS256")
        assert (
            cliente_anonimo.get(
                "/api/categorias",
                headers={
                    "Authorization": f"Bearer {token}",
                },
            ).status_code
            == 401
        )
    with cliente_anonimo.app.state.fabrica_sesiones() as db:
        db.scalar(select(Usuario)).rol = "DESCONOCIDO"
        db.commit()
    assert cliente_anonimo.get("/api/categorias", headers=cabeceras(cuenta)).status_code == 403


def test_sesion_expirada_o_cuenta_inactiva_no_tiene_acceso(cliente_anonimo):
    cuenta = registro(cliente_anonimo)
    with cliente_anonimo.app.state.fabrica_sesiones() as db:
        db.scalar(select(Sesion)).expira_en = ahora() - timedelta(seconds=1)
        db.commit()
    assert cliente_anonimo.get("/api/auth/me", headers=cabeceras(cuenta)).status_code == 401
    assert (
        cliente_anonimo.post(
            "/api/auth/refresh",
            json={
                "refresh_token": cuenta["refresh_token"],
            },
        ).status_code
        == 401
    )
