import { useEffect, useState } from 'react';
import { useSesion } from '../../../hooks/useSesion.js';
import { IconoModulo, IconoCandado } from '../../../componentes/Iconos.jsx';
import { obtenerMenu, editarOpcionMenu, cambiarEstadoOpcionMenu } from '../accesos.api.js';

// Pestaña Menú: cómo se llama cada módulo, en qué orden sale y si está
// activo. Las opciones no se crean aquí: cada una apunta a una página que
// ya existe en la aplicación.
export function Menu() {
    const { tienePermiso, refrescarMenu } = useSesion();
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
