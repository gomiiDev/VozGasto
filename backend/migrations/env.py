"""Migraciones desde la misma configuración que usa la API."""

from alembic import context

from app.core.config import get_settings
from app.core.database import Base, crear_engine
from app.models import categoria, limite, movimiento, usuario  # noqa: F401

settings = get_settings()

if context.is_offline_mode():
    context.configure(
        url=settings.database_url.get_secret_value(),
        target_metadata=Base.metadata,
        literal_binds=True,
        compare_type=True,
    )
    with context.begin_transaction():
        context.run_migrations()
else:
    engine = crear_engine(settings)
    with engine.connect() as conexion:
        context.configure(connection=conexion, target_metadata=Base.metadata, compare_type=True)
        with context.begin_transaction():
            context.run_migrations()
    engine.dispose()
