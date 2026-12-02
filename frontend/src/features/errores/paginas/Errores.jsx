import '../errores.css';
import { useEffect, useMemo, useState } from 'react';
import { useSesion } from '../../../hooks/useSesion.js';
import { obtenerErrores, editarMensajeError, cambiarEstadoError } from '../errores.api.js';

// Mensajes de error de la base (tabla ERRORES, V22). Cada código lo lanza un
// trigger o un paquete con PKG_ERRORES.lanzar; aquí se ajusta el texto que
// ve la persona. Los marcadores {1}..{4} son los datos que se meten al lanzarlo.
export function Errores() {
    const { tienePermiso } = useSesion();
    const puedeModificar = tienePermiso('ERRORES', 'modificar');
    const puedeDesactivar = tienePermiso('ERRORES', 'eliminar');

    const [errores, setErrores] = useState(null);
    const [buscar, setBuscar] = useState('');
    const [grupo, setGrupo] = useState('');
    const [aviso, setAviso] = useState(null);

    useEffect(() => {
        obtenerErrores().then(setErrores).catch((err) => setAviso({ tipo: 'error', texto: err.message }));
    }, []);

    const grupos = useMemo(() => [...new Set((errores || []).map((fila) => fila.grupo))], [errores]);

    const visibles = (errores || []).filter((fila) => {
        const texto = buscar.trim().toLocaleLowerCase('es');
        const coincide = !texto || String(fila.codigo).includes(texto) || fila.mensaje.toLocaleLowerCase('es').includes(texto);
        return coincide && (!grupo || fila.grupo === grupo);
    });

    function actualizar(nuevos, texto) {
        setErrores(nuevos);
        setAviso({ tipo: 'exito', texto });
    }

    return (
        <section>
            <header className="cabecera-pagina">
                <h1>Errores</h1>
                <p className="texto-suave">
                    Mensajes que muestra la base de datos cuando rechaza una operación. Puedes ajustar el texto; los marcadores
                    como {'{1}'} se reemplazan por datos y deben quedarse. Un mensaje desactivado se muestra como un aviso genérico.
                </p>
            </header>

            <div className="tarjeta err-filtros">
                <label className="campo">
                    Buscar por código o texto
                    <input type="search" value={buscar} onChange={(e) => setBuscar(e.target.value)} placeholder="Ej: 20601 o solicitud" />
                </label>
                <label className="campo">
                    Grupo
                    <select value={grupo} onChange={(e) => setGrupo(e.target.value)}>
                        <option value="">Todos</option>
                        {grupos.map((nombre) => <option key={nombre} value={nombre}>{nombre}</option>)}
                    </select>
                </label>
            </div>

            {aviso && <p className={`aviso aviso-${aviso.tipo}`}>{aviso.texto}</p>}

            {!errores && !aviso && <p className="mensaje-carga">Cargando...</p>}

            {errores && (
                <div className="tarjeta">
                    <p className="texto-suave conteo">{visibles.length} de {errores.length} mensajes</p>

                    <div className="tabla-contenedor">
                        <table className="tabla">
                            <thead>
                                <tr>
                                    <th>Código</th>
                                    <th>Grupo</th>
                                    <th>Mensaje</th>
                                    <th>Estado</th>
                                    <th className="columna-acciones">Acciones</th>
                                </tr>
                            </thead>
                            <tbody>
                                {visibles.map((fila) => (
                                    <FilaError
                                        key={`${fila.codigo}-${fila.mensaje}-${fila.activo}`}
                                        fila={fila}
                                        puedeModificar={puedeModificar}
                                        puedeDesactivar={puedeDesactivar}
                                        alCambiar={actualizar}
                                        alFallar={(texto) => setAviso({ tipo: 'error', texto })}
                                    />
                                ))}
                            </tbody>
                        </table>
                    </div>
                </div>
            )}
        </section>
    );
}

function FilaError({ fila, puedeModificar, puedeDesactivar, alCambiar, alFallar }) {
    const [mensaje, setMensaje] = useState(fila.mensaje);
    const [error, setError] = useState('');
    const [ocupado, setOcupado] = useState(false);

    const hayCambios = mensaje !== fila.mensaje;

    async function guardar() {
        setError('');
        setOcupado(true);

        try {
            alCambiar(await editarMensajeError(fila.codigo, mensaje), `Se guardó el mensaje ${fila.codigo}.`);
        } catch (err) {
            if (err.detalles?.mensaje) {
                setError(err.detalles.mensaje);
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
            alCambiar(await cambiarEstadoError(fila.codigo, activo),
                activo ? `El mensaje ${fila.codigo} se activó.` : `El mensaje ${fila.codigo} se desactivó.`);
        } catch (err) {
            alFallar(err.message);
        } finally {
            setOcupado(false);
        }
    }

    return (
        <tr className={fila.activo ? '' : 'fila-inactiva'}>
            <td className="err-codigo">{fila.codigo}</td>
            <td>{fila.grupo}</td>
            <td className="err-mensaje">
                {puedeModificar ? (
                    <label className={error ? 'campo campo-con-error' : 'campo'}>
                        <textarea
                            rows={2}
                            value={mensaje}
                            maxLength={150}
                            onChange={(e) => setMensaje(e.target.value)}
                            disabled={ocupado}
                            aria-label={`Mensaje del error ${fila.codigo}`}
                        />
                        {error && <small className="campo-error">{error}</small>}
                    </label>
                ) : (
                    fila.mensaje
                )}
                {fila.marcadores.length > 0 && (
                    <small className="texto-suave err-marcadores">Datos: {fila.marcadores.join(' ')}</small>
                )}
            </td>
            <td>
                <span className={fila.activo ? 'insignia' : 'insignia insignia-perfil-vetado'}>
                    {fila.activo ? 'Activo' : 'Desactivado'}
                </span>
            </td>
            <td className="columna-acciones">
                <div className="datos-perfil-botones">
                    {puedeModificar && hayCambios && (
                        <>
                            <button type="button" className="boton boton-pequeno" onClick={guardar} disabled={ocupado}>Guardar</button>
                            <button type="button" className="boton boton-secundario boton-pequeno" onClick={() => { setMensaje(fila.mensaje); setError(''); }}>
                                Deshacer
                            </button>
                        </>
                    )}
                    {puedeDesactivar && !hayCambios && (
                        fila.activo ? (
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
            </td>
        </tr>
    );
}
