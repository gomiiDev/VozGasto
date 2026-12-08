"""Esquema inicial persistente: cuentas, sesiones y categorías privadas."""

import sqlalchemy as sa
from alembic import op

revision = "0001"
down_revision = None
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        "usuarios",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("nombre", sa.String(80), nullable=False),
        sa.Column("correo", sa.String(254), nullable=False),
        sa.Column("contrasena_hash", sa.String(255), nullable=False),
        sa.Column("rol", sa.String(20), nullable=False),
        sa.Column("activo", sa.Boolean(), nullable=False),
        sa.Column("creado_en", sa.DateTime(timezone=True), nullable=False),
        sa.Column("intentos_fallidos", sa.Integer(), nullable=False),
        sa.Column("bloqueado_hasta", sa.DateTime(timezone=True)),
    )
    op.create_index("ix_usuarios_correo", "usuarios", ["correo"], unique=True)
    op.create_table(
        "sesiones",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("usuario_id", sa.Integer(), sa.ForeignKey("usuarios.id"), nullable=False),
        sa.Column("refresh_hash", sa.String(64), nullable=False, unique=True),
        sa.Column("expira_en", sa.DateTime(timezone=True), nullable=False),
        sa.Column("creada_en", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_sesiones_usuario_id", "sesiones", ["usuario_id"])
    op.create_table(
        "categorias",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("nombre", sa.String(40), nullable=False),
        sa.Column("predefinida", sa.Boolean(), nullable=False),
        sa.Column("usuario_id", sa.Integer(), sa.ForeignKey("usuarios.id")),
        sa.Column(
            "estado", sa.Enum("ACTIVA", "ELIMINADA", native_enum=False, length=20), nullable=False
        ),
        sa.CheckConstraint(
            "(predefinida AND usuario_id IS NULL) OR (NOT predefinida AND usuario_id IS NOT NULL)",
            name="ck_categoria_propietario",
        ),
    )
    op.create_index("ix_categorias_usuario_id", "categorias", ["usuario_id"])


def downgrade():
    op.drop_table("categorias")
    op.drop_table("sesiones")
    op.drop_table("usuarios")
