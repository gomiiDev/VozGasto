"""Límites mensuales por categoría."""

import sqlalchemy as sa
from alembic import op

revision = "0003"
down_revision = "0002"
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        "limites_categoria",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("usuario_id", sa.Integer(), sa.ForeignKey("usuarios.id"), nullable=False),
        sa.Column("categoria_id", sa.Integer(), sa.ForeignKey("categorias.id"), nullable=False),
        sa.Column("mes", sa.Date(), nullable=False),
        sa.Column("monto_limite", sa.Numeric(7, 2), nullable=False),
        sa.UniqueConstraint("usuario_id", "categoria_id", "mes", name="uq_limite_categoria_mes"),
        sa.CheckConstraint("monto_limite > 0", name="ck_limite_positivo"),
    )
    op.create_index("ix_limites_categoria_usuario_id", "limites_categoria", ["usuario_id"])


def downgrade():
    op.drop_table("limites_categoria")
