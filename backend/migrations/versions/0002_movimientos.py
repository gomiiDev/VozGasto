"""Movimientos: ingresos y gastos."""

import sqlalchemy as sa
from alembic import op

revision = "0002"
down_revision = "0001"
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        "movimientos",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("usuario_id", sa.Integer(), sa.ForeignKey("usuarios.id"), nullable=False),
        sa.Column("categoria_id", sa.Integer(), sa.ForeignKey("categorias.id")),
        sa.Column(
            "tipo", sa.Enum("INGRESO", "GASTO", native_enum=False, length=10), nullable=False
        ),
        sa.Column("monto", sa.Numeric(7, 2), nullable=False),
        sa.Column("fecha", sa.Date(), nullable=False),
        sa.Column("fuente", sa.String(60)),
        sa.Column("descripcion", sa.String(80)),
        sa.Column("origen", sa.Enum("MANUAL", "VOZ", native_enum=False, length=10), nullable=False),
        sa.Column("creado_en", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint(
            "(tipo = 'GASTO' AND categoria_id IS NOT NULL AND fuente IS NULL) OR "
            "(tipo = 'INGRESO' AND categoria_id IS NULL AND fuente IS NOT NULL)",
            name="ck_movimiento_tipo",
        ),
        sa.CheckConstraint("monto > 0 AND monto <= 10000", name="ck_movimiento_monto"),
    )
    op.create_index("ix_movimientos_usuario_fecha", "movimientos", ["usuario_id", "fecha"])
    op.create_index("ix_movimientos_categoria_id", "movimientos", ["categoria_id"])


def downgrade():
    op.drop_table("movimientos")
