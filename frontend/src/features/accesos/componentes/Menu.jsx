import { useEffect, useState } from 'react';
import { useSesion } from '../../../hooks/useSesion.js';
import { IconoModulo, IconoCandado } from '../../../componentes/Iconos.jsx';
import { obtenerMenu, crearOpcionMenu, editarOpcionMenu, cambiarEstadoOpcionMenu } from '../accesos.api.js';

// Pestaña Menú: cómo se llama cada módulo, en qué orden sale y si está
// activo. Una opción nueva nace sin permisos y muestra "Página pendiente"
// hasta que se programe su pantalla.
export function Menu() {
    const { tienePermiso, refrescarMenu } = useSesion();
    const puedeCrear = tienePermiso('ACCESOS', 'crear');
    const [creando, setCreando] = useState(false);
    const puedeModificar = tienePermiso('ACCESOS', 'modificar');
    const puedeDesactivar = tienePermiso('ACCESOS', 'eliminar');

    const [opciones, setOpciones] = useState(null);
    const [aviso, setAviso] = useState(null);

    useEffect(() => {
        obtenerMenu()
            .then(setOpciones)
            .catch((err) => setAviso({ tipo: 'error', texto: err.message }));
    }, []);

    // El menú de la izquierda cambia de inmediato para quien está aquí.
    async function actualizar(nuevas, texto) {
        setOpciones(nuevas);
        setAviso({ tipo: 'exito', texto });
        await refrescarMenu();
    }

    if (!opciones) {
        return aviso
            ? <p className={`aviso aviso-${aviso.tipo}`}>{aviso.texto}</p>
            : <p className="mensaje-carga">Cargando...</p>;
    }

    return (
        <>
            {creando ? (
                <FormularioNuevaOpcion
                    ordenSugerido={Math.min(99, Math.max(0, ...opciones.map((opcion) => opcion.orden)) + 1)}
                    alCancelar={() => setCreando(false)}
                    alCrear={(nuevas) => {
                        setCreando(false);
                        setOpciones(nuevas);
                        setAviso({
                            tipo: 'exito',
                            texto: 'Opción creada. Nace sin permisos: asígnala a los perfiles en la pestaña Permisos. Mostrará "Página pendiente" hasta que se programe.'
                        });
                    }}
                />
            ) : (
                puedeCrear && (
                    <button type="button" className="boton boton-secundario boton-nuevo-perfil" onClick={() => setCreando(true)}>
                        + Nueva opción
                    </button>
                )
            )}

            <div className="tarjeta">
                <p className="nota">
                    Los módulos con el candado <IconoCandado tamano={14} /> son esenciales y no se pueden desactivar: sin ellos nadie
                    podría entrar a su perfil ni volver a administrar usuarios y accesos. Un módulo desactivado desaparece del menú de todos.
                </p>

                <div className="tabla-contenedor">
                    <table className="tabla">
                        <thead>
                            <tr>
                                <th className="columna-orden">Orden</th>
                                <th>Etiqueta</th>
                                <th>Ruta</th>
                                <th>Estado</th>
                                <th className="columna-acciones">Acciones</th>
                            </tr>
                        </thead>
                        <tbody>
                            {opciones.map((opcion) => (
                                <FilaOpcion
                                    key={`${opcion.id}-${opcion.etiqueta}-${opcion.orden}`}
                                    opcion={opcion}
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

function FormularioNuevaOpcion({ ordenSugerido, alCrear, alCancelar }) {
    const [datos, setDatos] = useState({ nombre: '', etiqueta: '', ruta: '/', orden: String(ordenSugerido) });
    const [errores, setErrores] = useState({});
    const [aviso, setAviso] = useState('');
    const [guardando, setGuardando] = useState(false);

    function cambiar(campo, valor) {
        setDatos((anterior) => ({ ...anterior, [campo]: valor }));
    }

    async function crear(evento) {
        evento.preventDefault();
        setErrores({});
        setAviso('');
        setGuardando(true);

        try {
            const { opciones } = await crearOpcionMenu(datos.nombre, datos.etiqueta, datos.ruta, Number(datos.orden));
            alCrear(opciones);
        } catch (err) {
            if (err.detalles) {
                setErrores(err.detalles);
            } else {
                setAviso(err.message);
            }
        } finally {
            setGuardando(false);
        }
    }

    const campo = (clave) => (errores[clave] ? 'campo campo-con-error' : 'campo');

    return (
        <form className="tarjeta formulario nuevo-perfil" onSubmit={crear} noValidate>
            <h2>Nueva opción del menú</h2>
            <p className="texto-suave">
                La opción nace sin permisos: nadie la ve hasta que se la asignes a un perfil. Mientras su pantalla no
                se programe, muestra "Página pendiente". El nombre interno y la ruta no se podrán cambiar después.
            </p>

            <div className="fila">
                <label className={campo('nombre')}>
                    Nombre interno
                    <input value={datos.nombre} onChange={(e) => cambiar('nombre', e.target.value)} maxLength={50} placeholder="Ej: REPORTES" autoFocus />
                    {errores.nombre && <small className="campo-error">{errores.nombre}</small>}
                </label>

                <label className={campo('etiqueta')}>
                    Etiqueta (lo que se ve)
                    <input value={datos.etiqueta} onChange={(e) => cambiar('etiqueta', e.target.value)} maxLength={50} placeholder="Ej: Reportes" />
                    {errores.etiqueta && <small className="campo-error">{errores.etiqueta}</small>}
                </label>
            </div>

            <div className="fila">
                <label className={campo('ruta')}>
                    Ruta
                    <input value={datos.ruta} onChange={(e) => cambiar('ruta', e.target.value)} maxLength={100} placeholder="/reportes" />
                    {errores.ruta && <small className="campo-error">{errores.ruta}</small>}
                </label>

                <label className={campo('orden')}>
                    Orden
                    <input type="number" min={1} max={99} value={datos.orden} onChange={(e) => cambiar('orden', e.target.value)} />
                    {errores.orden && <small className="campo-error">{errores.orden}</small>}
                </label>
            </div>

            {aviso && <p className="aviso aviso-error">{aviso}</p>}

            <div className="acciones-accesos">
                <button type="button" className="boton boton-secundario" onClick={alCancelar} disabled={guardando}>Cancelar</button>
                <button type="submit" className="boton" disabled={guardando}>{guardando ? 'Creando...' : 'Crear opción'}</button>
            </div>
        </form>
    );
}

function FilaOpcion({ opcion, puedeModificar, puedeDesactivar, alCambiar, alFallar }) {
    const [etiqueta, setEtiqueta] = useState(opcion.etiqueta);
    const [orden, setOrden] = useState(String(opcion.orden));
    const [errores, setErrores] = useState({});
    const [ocupado, setOcupado] = useState(false);

    const hayCambios = etiqueta !== opcion.etiqueta || orden !== String(opcion.orden);

    async function guardar() {
        setErrores({});
        setOcupado(true);

        try {
            await alCambiar(await editarOpcionMenu(opcion.id, etiqueta, Number(orden)), `Se guardó ${etiqueta.trim()}.`);
        } catch (err) {
            if (err.detalles) {
                setErrores(err.detalles);
            } else {
                alFallar(err.message);
            }
        } finally {
            setOcupado(false);
        }
    }

    async function cambiarEstado(activo) {
        setOcupado(true);

        try {
            await alCambiar(await cambiarEstadoOpcionMenu(opcion.id, activo),
                activo ? `${opcion.etiqueta} se activó.` : `${opcion.etiqueta} se desactivó.`);
        } catch (err) {
            alFallar(err.message);
        } finally {
            setOcupado(false);
        }
    }

    return (
        <tr className={opcion.activo ? '' : 'fila-inactiva'}>
            <td className="columna-orden">
                <label className={errores.orden ? 'campo campo-con-error' : 'campo'}>
                    <input
                        type="number"
                        min={1}
                        max={99}
                        value={orden}
                        onChange={(e) => setOrden(e.target.value)}
                        disabled={!puedeModificar || ocupado}
                        aria-label={`Orden de ${opcion.etiqueta}`}
                    />
                    {errores.orden && <small className="campo-error">{errores.orden}</small>}
                </label>
            </td>
            <td>
                <span className="modulo-nombre">
                    <IconoModulo opcion={opcion.nombre} tamano={18} />
                    <label className={errores.etiqueta ? 'campo campo-con-error' : 'campo'}>
                        <input
                            value={etiqueta}
                            onChange={(e) => setEtiqueta(e.target.value)}
                            maxLength={50}
                            disabled={!puedeModificar || ocupado}
                            aria-label={`Etiqueta de ${opcion.etiqueta}`}
                        />
                        {errores.etiqueta && <small className="campo-error">{errores.etiqueta}</small>}
                    </label>
                    {opcion.esencial && (
                        <span className="modulo-protegido" title="Esencial" aria-label="Esencial">
                            <IconoCandado tamano={14} />
                        </span>
                    )}
                </span>
            </td>
            <td className="texto-suave">{opcion.ruta}</td>
            <td>
                <span className={opcion.activo ? 'insignia' : 'insignia insignia-perfil-vetado'}>
                    {opcion.activo ? 'Activo' : 'Desactivado'}
                </span>
            </td>
            <td className="columna-acciones">
                <div className="datos-perfil-botones">
                    {puedeModificar && hayCambios && (
                        <button type="button" className="boton boton-pequeno" onClick={guardar} disabled={ocupado}>
                            Guardar
                        </button>
                    )}
                    {puedeDesactivar && !opcion.esencial && (
                        opcion.activo ? (
                            <button type="button" className="boton boton-peligro boton-pequeno" onClick={() => cambiarEstado(false)} disabled={ocupado || hayCambios}>
                                Desactivar
                            </button>
                        ) : (
                            <button type="button" className="boton boton-pequeno" onClick={() => cambiarEstado(true)} disabled={ocupado || hayCambios}>
                                Activar
                            </button>
                        )
                    )}
                </div>
            </td>
        </tr>
    );
}
