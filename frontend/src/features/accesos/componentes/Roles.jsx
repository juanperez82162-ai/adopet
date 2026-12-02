import { useEffect, useState } from 'react';
import { useSesion } from '../../../hooks/useSesion.js';
import { IconoCandado } from '../../../componentes/Iconos.jsx';
import { obtenerRoles, crearRol, renombrarRol, cambiarEstadoRol } from '../accesos.api.js';
import { nombreRol } from '../accesos.formatos.js';

// Pestaña Roles: el rol dice qué es la persona para la fundación.
// STAFF y ADOPTANTE son de base (el sistema depende de ellos); los demás
// agrupan perfiles y se pueden renombrar o desactivar.
export function Roles() {
    const { tienePermiso } = useSesion();
    const puedeCrear = tienePermiso('ACCESOS', 'crear');
    const puedeModificar = tienePermiso('ACCESOS', 'modificar');
    const puedeDesactivar = tienePermiso('ACCESOS', 'eliminar');

    const [roles, setRoles] = useState(null);
    const [aviso, setAviso] = useState(null);
    const [creando, setCreando] = useState(false);

    useEffect(() => {
        obtenerRoles()
            .then(setRoles)
            .catch((err) => setAviso({ tipo: 'error', texto: err.message }));
    }, []);

    function actualizar(nuevos, texto) {
        setRoles(nuevos);
        setAviso(texto ? { tipo: 'exito', texto } : null);
    }

    if (!roles) {
        return aviso
            ? <p className={`aviso aviso-${aviso.tipo}`}>{aviso.texto}</p>
            : <p className="mensaje-carga">Cargando...</p>;
    }

    return (
        <>
            {creando ? (
                <FormularioNuevoRol
                    alCancelar={() => setCreando(false)}
                    alCrear={(nuevos) => {
                        setCreando(false);
                        actualizar(nuevos, 'Rol creado. Ahora puedes crearle perfiles en la pestaña Permisos.');
                    }}
                />
            ) : (
                puedeCrear && (
                    <button type="button" className="boton boton-secundario boton-nuevo-perfil" onClick={() => setCreando(true)}>
                        + Nuevo rol
                    </button>
                )
            )}

            <div className="tarjeta">
                <p className="nota">
                    Los roles marcados con el candado <IconoCandado tamano={14} /> son de base: el sistema está programado
                    sobre ellos y no se renombran ni se desactivan. Un rol con perfiles activos tampoco se desactiva.
                </p>

                <div className="tabla-contenedor">
                    <table className="tabla">
                        <thead>
                            <tr>
                                <th>Rol</th>
                                <th>Perfiles</th>
                                <th>Estado</th>
                                <th className="columna-acciones">Acciones</th>
                            </tr>
                        </thead>
                        <tbody>
                            {roles.map((rol) => (
                                <FilaRol
                                    key={rol.id}
                                    rol={rol}
                                    puedeModificar={puedeModificar}
                                    puedeDesactivar={puedeDesactivar}
                                    alCambiar={actualizar}
                                    alFallar={(texto) => setAviso({ tipo: 'error', texto })}
                                />
                            ))}
                        </tbody>
                    </table>
                </div>

                {aviso && <p className={`aviso aviso-${aviso.tipo}`}>{aviso.texto}</p>}
            </div>
        </>
    );
}

function FilaRol({ rol, puedeModificar, puedeDesactivar, alCambiar, alFallar }) {
    const [renombrando, setRenombrando] = useState(false);
    const [nombre, setNombre] = useState(nombreRol(rol.nombre));
    const [error, setError] = useState('');
    const [ocupado, setOcupado] = useState(false);

    async function guardarNombre(evento) {
        evento.preventDefault();
        setError('');
        setOcupado(true);

        try {
            const nuevos = await renombrarRol(rol.id, nombre);
            setRenombrando(false);
            alCambiar(nuevos, 'El rol se renombró.');
        } catch (err) {
            setError(err.detalles?.nombre || err.message);
        } finally {
            setOcupado(false);
        }
    }

    async function cambiarEstado(activo) {
        setOcupado(true);

        try {
            alCambiar(await cambiarEstadoRol(rol.id, activo), activo ? 'El rol se activó.' : 'El rol se desactivó.');
        } catch (err) {
            alFallar(err.message);
        } finally {
            setOcupado(false);
        }
    }

    const perfiles = rol.totalPerfiles === 1 ? '1 perfil' : `${rol.totalPerfiles} perfiles`;

    return (
        <tr className={rol.activo ? '' : 'fila-inactiva'}>
            <td>
                {renombrando ? (
                    <form className="renombrar" onSubmit={guardarNombre} noValidate>
                        <label className={error ? 'campo campo-con-error' : 'campo'}>
                            <input value={nombre} onChange={(e) => setNombre(e.target.value)} maxLength={30} autoFocus aria-label="Nombre del rol" />
                            {error && <small className="campo-error">{error}</small>}
                        </label>
                        <button type="submit" className="boton boton-pequeno" disabled={ocupado}>Guardar</button>
                        <button
                            type="button"
                            className="boton boton-secundario boton-pequeno"
                            onClick={() => { setRenombrando(false); setNombre(nombreRol(rol.nombre)); setError(''); }}
                        >
                            Cancelar
                        </button>
                    </form>
                ) : (
                    <span className="modulo-nombre">
                        {nombreRol(rol.nombre)}
                        {rol.base && (
                            <span className="modulo-protegido" title="Rol de base" aria-label="Rol de base">
                                <IconoCandado tamano={14} />
                            </span>
                        )}
                    </span>
                )}
            </td>
            <td>{perfiles}{rol.totalPerfiles > 0 && ` (${rol.perfilesActivos} activos)`}</td>
            <td>
                <span className={rol.activo ? 'insignia' : 'insignia insignia-perfil-vetado'}>
                    {rol.activo ? 'Activo' : 'Desactivado'}
                </span>
            </td>
            <td className="columna-acciones">
                {!rol.base && !renombrando && (
                    <div className="datos-perfil-botones">
                        {puedeModificar && (
                            <button type="button" className="boton boton-secundario boton-pequeno" onClick={() => setRenombrando(true)}>
                                Renombrar
                            </button>
                        )}
                        {puedeDesactivar && (
                            rol.activo ? (
                                <button type="button" className="boton boton-peligro boton-pequeno" onClick={() => cambiarEstado(false)} disabled={ocupado}>
                                    Desactivar
                                </button>
                            ) : (
                                <button type="button" className="boton boton-pequeno" onClick={() => cambiarEstado(true)} disabled={ocupado}>
                                    Activar
                                </button>
                            )
                        )}
                    </div>
                )}
            </td>
        </tr>
    );
}

function FormularioNuevoRol({ alCrear, alCancelar }) {
    const [nombre, setNombre] = useState('');
    const [error, setError] = useState('');
    const [guardando, setGuardando] = useState(false);

    async function crear(evento) {
        evento.preventDefault();

        if (nombre.trim().length < 3) {
            setError('Escribe un nombre de al menos 3 letras.');
            return;
        }

        setError('');
        setGuardando(true);

        try {
            const { roles } = await crearRol(nombre);
            alCrear(roles);
        } catch (err) {
            setError(err.detalles?.nombre || err.message);
        } finally {
            setGuardando(false);
        }
    }

    return (
        <form className="tarjeta formulario nuevo-perfil" onSubmit={crear} noValidate>
            <h2>Nuevo rol</h2>
            <p className="texto-suave">
                El rol agrupa perfiles. Lo que cada perfil puede hacer se define en la pestaña Permisos.
            </p>

            <label className={error ? 'campo campo-con-error' : 'campo'}>
                Nombre
                <input value={nombre} onChange={(e) => setNombre(e.target.value)} maxLength={30} placeholder="Ej: Voluntario" autoFocus />
                {error && <small className="campo-error">{error}</small>}
            </label>

            <div className="acciones-accesos">
                <button type="button" className="boton boton-secundario" onClick={alCancelar} disabled={guardando}>Cancelar</button>
                <button type="submit" className="boton" disabled={guardando}>{guardando ? 'Creando...' : 'Crear rol'}</button>
            </div>
        </form>
    );
}
