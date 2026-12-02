import '../auditoria.css';
import { Fragment, useEffect, useState } from 'react';
import { EstadoVacio } from '../../../componentes/EstadoVacio.jsx';
import { IconoLupa } from '../../../componentes/Iconos.jsx';
import { obtenerFiltrosAuditoria, consultarAuditoria } from '../auditoria.api.js';

const SIN_FILTROS = { tabla: '', operacion: '', documento: '', desde: '', hasta: '' };

const NOMBRE_OPERACION = { INSERT: 'Creó', UPDATE: 'Modificó', DELETE: 'Eliminó' };

// Auditoría por tablas (V20): quién cambió qué fila, cuándo y cómo estaba
// antes y después. Solo se consulta: la base no deja modificarla.
export function Auditoria() {
    const [catalogos, setCatalogos] = useState(null);
    const [borrador, setBorrador] = useState(SIN_FILTROS);
    const [filtros, setFiltros] = useState({ ...SIN_FILTROS, pagina: 1 });
    const [resultado, setResultado] = useState(null);
    const [abierto, setAbierto] = useState(null);
    const [errores, setErrores] = useState({});
    const [aviso, setAviso] = useState('');
    const [cargando, setCargando] = useState(true);

    useEffect(() => {
        obtenerFiltrosAuditoria().then(setCatalogos).catch((err) => setAviso(err.message));
    }, []);

    useEffect(() => {
        let vigente = true;

        consultarAuditoria(filtros)
            .then((datos) => {
                if (vigente) {
                    setResultado(datos);
                    setAviso('');
                }
            })
            .catch((err) => {
                if (vigente) {
                    setErrores(err.detalles || {});
                    setAviso(err.detalles ? '' : err.message);
                }
            })
            .finally(() => vigente && setCargando(false));

        return () => { vigente = false; };
    }, [filtros]);

    function cambiar(campo, valor) {
        setBorrador((anterior) => ({ ...anterior, [campo]: valor }));
    }

    // Cada búsqueda nueva: se marca cargando aquí y el efecto trae los datos.
    function pedir(nuevos) {
        setCargando(true);
        setErrores({});
        setAbierto(null);
        setFiltros(nuevos);
    }

    function buscar(evento) {
        evento.preventDefault();
        pedir({ ...borrador, pagina: 1 });
    }

    function limpiar() {
        setBorrador(SIN_FILTROS);
        pedir({ ...SIN_FILTROS, pagina: 1 });
    }

    function irA(pagina) {
        pedir({ ...filtros, pagina });
    }

    const campo = (clave) => (errores[clave] ? 'campo campo-con-error' : 'campo');

    return (
        <section>
            <header className="cabecera-pagina">
                <h1>Auditoría</h1>
                <p className="texto-suave">
                    Cada cambio en usuarios, permisos, mascotas, solicitudes, seguimientos y mensajes de error queda registrado
                    con quién lo hizo y cuándo. Toca una fila para ver cómo estaba antes y cómo quedó.
                </p>
            </header>

            <form className="tarjeta aud-filtros" onSubmit={buscar} noValidate>
                <label className={campo('tabla')}>
                    Tabla
                    <select value={borrador.tabla} onChange={(e) => cambiar('tabla', e.target.value)}>
                        <option value="">Todas</option>
                        {catalogos?.tablas.map((tabla) => (
                            <option key={tabla.id} value={tabla.id}>{tabla.nombre}</option>
                        ))}
                    </select>
                </label>

                <label className={campo('operacion')}>
                    Operación
                    <select value={borrador.operacion} onChange={(e) => cambiar('operacion', e.target.value)}>
                        <option value="">Todas</option>
                        {catalogos?.operaciones.map((operacion) => (
                            <option key={operacion.id} value={operacion.id}>{NOMBRE_OPERACION[operacion.nombre] || operacion.nombre}</option>
                        ))}
                    </select>
                </label>

                <label className={campo('documento')}>
                    Documento de quien cambió
                    <input value={borrador.documento} onChange={(e) => cambiar('documento', e.target.value)} maxLength={20} />
                    {errores.documento && <small className="campo-error">{errores.documento}</small>}
                </label>

                <label className={campo('desde')}>
                    Desde
                    <input type="date" value={borrador.desde} onChange={(e) => cambiar('desde', e.target.value)} />
                    {errores.desde && <small className="campo-error">{errores.desde}</small>}
                </label>

                <label className={campo('hasta')}>
                    Hasta
                    <input type="date" value={borrador.hasta} onChange={(e) => cambiar('hasta', e.target.value)} />
                    {errores.hasta && <small className="campo-error">{errores.hasta}</small>}
                </label>

                <div className="aud-filtros-botones">
                    <button type="submit" className="boton">Buscar</button>
                    <button type="button" className="boton boton-secundario" onClick={limpiar}>Limpiar</button>
                </div>
            </form>

            {aviso && <p className="aviso aviso-error">{aviso}</p>}

            {cargando && !resultado && <p className="mensaje-carga">Cargando...</p>}

            {resultado && resultado.registros.length === 0 && (
                <EstadoVacio
                    icono={IconoLupa}
                    titulo="No hay cambios registrados"
                    texto="Prueba con otros filtros o con un rango de fechas más amplio."
                />
            )}

            {resultado && resultado.registros.length > 0 && (
                <div className="tarjeta">
                    <p className="texto-suave conteo">
                        {resultado.total === 1 ? '1 cambio' : `${resultado.total} cambios`}
                    </p>

                    <div className="tabla-contenedor">
                        <table className="tabla">
                            <thead>
                                <tr>
                                    <th>Fecha</th>
                                    <th>Tabla</th>
                                    <th>Operación</th>
                                    <th>Registro</th>
                                    <th>Quién</th>
                                </tr>
                            </thead>
                            <tbody>
                                {resultado.registros.map((registro) => (
                                    <Fragment key={registro.id}>
                                        <tr
                                            className="aud-fila"
                                            onClick={() => setAbierto(abierto === registro.id ? null : registro.id)}
                                            aria-expanded={abierto === registro.id}
                                        >
                                            <td>{registro.fecha}</td>
                                            <td>{registro.tabla}</td>
                                            <td>
                                                <span className={`insignia aud-operacion-${registro.operacion}`}>
                                                    {NOMBRE_OPERACION[registro.operacion] || registro.operacion}
                                                </span>
                                            </td>
                                            <td>{registro.llave}</td>
                                            <td>
                                                {registro.usuario
                                                    ? `${registro.usuario} (${registro.documento})`
                                                    : <span className="texto-suave">Sistema (sin sesión)</span>}
                                            </td>
                                        </tr>
                                        {abierto === registro.id && (
                                            <tr className="aud-detalle">
                                                <td colSpan={5}>
                                                    <DetalleCambio anteriores={registro.anteriores} nuevos={registro.nuevos} />
                                                </td>
                                            </tr>
                                        )}
                                    </Fragment>
                                ))}
                            </tbody>
                        </table>
                    </div>

                    <div className="aud-paginacion">
                        <button
                            type="button"
                            className="boton boton-secundario boton-pequeno"
                            onClick={() => irA(resultado.pagina - 1)}
                            disabled={resultado.pagina <= 1 || cargando}
                        >
                            Anterior
                        </button>
                        <span className="texto-suave">Página {resultado.pagina} de {resultado.totalPaginas}</span>
                        <button
                            type="button"
                            className="boton boton-secundario boton-pequeno"
                            onClick={() => irA(resultado.pagina + 1)}
                            disabled={resultado.pagina >= resultado.totalPaginas || cargando}
                        >
                            Siguiente
                        </button>
                    </div>
                </div>
            )}
        </section>
    );
}

// Tabla campo por campo; los que cambiaron van resaltados.
function DetalleCambio({ anteriores, nuevos }) {
    const campos = [...new Set([...Object.keys(anteriores || {}), ...Object.keys(nuevos || {})])].sort();
    const mostrar = (valor) => (valor === null || valor === undefined || valor === '' ? '—' : String(valor));

    return (
        <table className="aud-cambios">
            <thead>
                <tr>
                    <th>Campo</th>
                    <th>Antes</th>
                    <th>Después</th>
                </tr>
            </thead>
            <tbody>
                {campos.map((nombre) => {
                    const antes = anteriores?.[nombre];
                    const despues = nuevos?.[nombre];
                    const cambio = Boolean(anteriores && nuevos) && JSON.stringify(antes) !== JSON.stringify(despues);

                    return (
                        <tr key={nombre} className={cambio ? 'aud-cambiado' : ''}>
                            <td>{nombre}</td>
                            <td>{anteriores ? mostrar(antes) : '—'}</td>
                            <td>{nuevos ? mostrar(despues) : '—'}</td>
                        </tr>
                    );
                })}
            </tbody>
        </table>
    );
}
