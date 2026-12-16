"""Acceso a datos de Categoría. No contiene reglas de negocio."""

from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from app.models.categoria import Categoria, EstadoCategoria
from app.models.usuario import Usuario


class CategoriaRepository:
    def __init__(self, sesion: Session) -> None:
        self._sesion = sesion

    @staticmethod
    def _visibles_para(usuario_id: int):
        # Un usuario ve las predefinidas y las suyas, nunca las de otro usuario (RN6).
        return or_(Categoria.predefinida.is_(True), Categoria.usuario_id == usuario_id)

    def listar(self, usuario_id: int, estado: EstadoCategoria | None = None) -> list[Categoria]:
        consulta = select(Categoria).where(self._visibles_para(usuario_id))
        if estado is not None:
            consulta = consulta.where(Categoria.estado == estado)
        return list(self._sesion.scalars(consulta.order_by(Categoria.id)))

    def buscar_visible(self, categoria_id: int, usuario_id: int) -> Categoria | None:
        consulta = select(Categoria).where(
            Categoria.id == categoria_id, self._visibles_para(usuario_id)
        )
        return self._sesion.scalars(consulta).first()

    def existe_nombre_activo(
        self, nombre: str, usuario_id: int, excluir_id: int | None = None
    ) -> bool:
        # Serializa escrituras de una misma cuenta en PostgreSQL, incluso si se
        # envían dos creaciones simultáneas con el mismo nombre normalizado.
        self._sesion.execute(select(Usuario.id).where(Usuario.id == usuario_id).with_for_update())
        consulta = select(Categoria.nombre).where(
            Categoria.estado == EstadoCategoria.ACTIVA,
            self._visibles_para(usuario_id),
        )
        if excluir_id is not None:
            consulta = consulta.where(Categoria.id != excluir_id)
        # Un usuario tiene pocas categorías (8 predefinidas + las suyas), así que se comparan
        # en memoria con la misma normalización en SQLite y en PostgreSQL.
        buscada = Categoria.clave(nombre)
        return any(
            Categoria.clave(existente) == buscada for existente in self._sesion.scalars(consulta)
        )

    def buscar_predefinida(self, nombre: str) -> Categoria | None:
        consulta = select(Categoria).where(
            Categoria.predefinida.is_(True), Categoria.nombre == nombre
        )
        return self._sesion.scalars(consulta.limit(1)).first()

    def existe_predefinida(self, nombre: str) -> bool:
        consulta = select(Categoria.id).where(
            Categoria.predefinida.is_(True), Categoria.nombre == nombre
        )
        return self._sesion.scalars(consulta.limit(1)).first() is not None

    def guardar(self, categoria: Categoria) -> Categoria:
        self._sesion.add(categoria)
        self._sesion.flush()
        return categoria

    def confirmar(self) -> None:
        self._sesion.commit()
