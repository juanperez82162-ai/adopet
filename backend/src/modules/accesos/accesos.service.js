import { ErrorNegocio } from '../../utils/errores.js';
import {
    PERFIL_ADMIN,
    PERFIL_VETADO,
    PERFILES_BASE,
    OPCIONES_PROTEGIDAS_ADMIN,
    ROLES_BASE,
    OPCIONES_MENU_ESENCIALES
} from '../../utils/perfiles.js';
import {
    listarPerfiles,
    listarRoles,
    listarOpcionesActivas,
    listarPermisos,
    reemplazarPermisosPerfil,
    insertarPerfil,
    actualizarNombrePerfil,
    actualizarEstadoPerfil,
    insertarRol,
    actualizarNombreRol,
    actualizarEstadoRol,
    listarOpcionesMenu,
    insertarOpcionMenu,
    actualizarOpcionMenu,
    actualizarEstadoOpcionMenu
} from './accesos.repository.js';

const LARGO_MAXIMO_NOMBRE_PERFIL = 25;
const PATRON_NOMBRE_PERFIL = /^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+(?: [A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$/;

// ---- Matriz de permisos ----------------------------------------------

// Todo lo que la pantalla necesita: roles, perfiles, módulos y la matriz
// actual, más qué está bloqueado y por qué.
export async function obtenerMatriz() {
    const [perfiles, roles, opciones, permisos] = await Promise.all([
        listarPerfiles(),
        listarRoles(),
        listarOpcionesActivas(),
        listarPermisos()
    ]);

    const idsOpcionesActivas = new Set(opciones.map((opcion) => opcion.ID_OPCION_MENU));

    return {
        roles: roles.map((rol) => ({ id: rol.ID_ROL, nombre: rol.NOMBRE_ROL, activo: rol.ACTIVO === 'S' })),
        perfiles: perfiles.map((perfil) => ({
            id: perfil.ID_PERFIL,
            nombre: perfil.NOMBRE_PERFIL,
            idRol: perfil.ID_ROL,
            rol: perfil.NOMBRE_ROL,
            activo: perfil.ACTIVO === 'S',
            totalUsuarios: perfil.TOTAL_USUARIOS,
            base: PERFILES_BASE.includes(perfil.NOMBRE_PERFIL),
            bloqueado: perfil.NOMBRE_PERFIL === PERFIL_VETADO,
            opcionesProtegidas: perfil.NOMBRE_PERFIL === PERFIL_ADMIN ? OPCIONES_PROTEGIDAS_ADMIN : []
        })),
        opciones: opciones.map((opcion) => ({
            id: opcion.ID_OPCION_MENU,
            nombre: opcion.NOMBRE_OPCION,
            etiqueta: opcion.ETIQUETA
        })),
        permisos: permisos
            .filter((permiso) => idsOpcionesActivas.has(permiso.ID_OPCION_MENU))
            .map((permiso) => ({
                idPerfil: permiso.ID_PERFIL,
                idOpcion: permiso.ID_OPCION_MENU,
                crear: permiso.CREAR === 'S',
                modificar: permiso.MODIFICAR === 'S',
                eliminar: permiso.ELIMINAR === 'S'
            }))
    };
}

// cuerpo.permisos: [{ idOpcion, crear, modificar, eliminar }] con SOLO las
// opciones que el perfil puede ver. Las que no vienen, se le quitan.
export async function guardarPermisos(idPerfilTexto, cuerpo) {
    const perfil = await buscarPerfil(idPerfilTexto);
    const opciones = await listarOpcionesActivas();

    if (!perfil.activo) {
        throw new ErrorNegocio(409, 'PERFIL_INACTIVO', 'Activa el perfil antes de cambiar sus accesos.');
    }

    if (perfil.nombre === PERFIL_VETADO) {
        throw new ErrorNegocio(409, 'PERFIL_BLOQUEADO', 'El perfil Vetado no puede tener accesos: esa es su razón de ser.');
    }

    if (!Array.isArray(cuerpo.permisos)) {
        throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'permisos: debe ser una lista.');
    }

    const opcionesPorId = new Map(opciones.map((opcion) => [opcion.ID_OPCION_MENU, opcion]));
    const vistas = new Set();

    const permisos = cuerpo.permisos.map((permiso) => {
        const idOpcion = Number(permiso?.idOpcion);
        const acciones = [permiso?.crear, permiso?.modificar, permiso?.eliminar];

        if (!opcionesPorId.has(idOpcion) || vistas.has(idOpcion) || acciones.some((valor) => typeof valor !== 'boolean')) {
            throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'La lista de permisos no es válida.');
        }

        vistas.add(idOpcion);

        return {
            idOpcion,
            crear: permiso.crear ? 'S' : 'N',
            modificar: permiso.modificar ? 'S' : 'N',
            eliminar: permiso.eliminar ? 'S' : 'N'
        };
    });

    // Regla: el perfil Admin conserva Usuarios y Accesos con todas sus acciones.
    if (perfil.nombre === PERFIL_ADMIN) {
        for (const nombreOpcion of OPCIONES_PROTEGIDAS_ADMIN) {
            const opcion = opciones.find((fila) => fila.NOMBRE_OPCION === nombreOpcion);
            const permiso = opcion && permisos.find((fila) => fila.idOpcion === opcion.ID_OPCION_MENU);
            const completo = permiso && permiso.crear === 'S' && permiso.modificar === 'S' && permiso.eliminar === 'S';

            if (opcion && !completo) {
                throw new ErrorNegocio(409, 'ACCESO_PROTEGIDO',
                    `El perfil Admin no puede perder el acceso completo a ${opcion.ETIQUETA}.`);
            }
        }
    }

    await reemplazarPermisosPerfil(perfil.id, permisos);

    return obtenerMatriz();
}

// ---- Perfiles ------------------------------------------------------------
// Cada perfil pertenece a un rol y nace SIN permisos; se le dan en la matriz.

export async function crearPerfil(cuerpo) {
    const nombre = limpiarNombrePerfil(cuerpo.nombre);
    const idRol = Number(cuerpo.idRol);
    const errores = {};

    const errorNombre = validarNombrePerfil(nombre);

    if (errorNombre) {
        errores.nombre = errorNombre;
    }

    const roles = await listarRoles();

    if (!roles.some((rol) => rol.ID_ROL === idRol && rol.ACTIVO === 'S')) {
        errores.idRol = 'Selecciona un rol activo.';
    }

    if (Object.keys(errores).length > 0) {
        throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'Revisa los campos marcados.', errores);
    }

    let idPerfil;

    try {
        idPerfil = await insertarPerfil(nombre, idRol);
    } catch (err) {
        traducirNombreDuplicado(err);
        throw err;
    }

    return { idPerfil, matriz: await obtenerMatriz() };
}

export async function renombrarPerfil(idPerfilTexto, cuerpo) {
    const perfil = await buscarPerfil(idPerfilTexto);

    if (perfil.base) {
        throw new ErrorNegocio(409, 'PERFIL_BASE', `El perfil ${perfil.nombre} es de base del sistema y no se renombra.`);
    }

    const nombre = limpiarNombrePerfil(cuerpo.nombre);
    const errorNombre = validarNombrePerfil(nombre);

    if (errorNombre) {
        throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'Revisa los campos marcados.', { nombre: errorNombre });
    }

    try {
        await actualizarNombrePerfil(perfil.id, nombre);
    } catch (err) {
        traducirNombreDuplicado(err);
        throw err;
    }

    return obtenerMatriz();
}

export async function cambiarEstadoPerfil(idPerfilTexto, cuerpo) {
    const perfil = await buscarPerfil(idPerfilTexto);

    if (typeof cuerpo.activo !== 'boolean') {
        throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'activo: debe ser true o false.');
    }

    if (perfil.base) {
        throw new ErrorNegocio(409, 'PERFIL_BASE', `El perfil ${perfil.nombre} es de base del sistema y no se desactiva.`);
    }

    // Regla: no se desactiva un perfil que alguien tiene asignado, para no
    // dejar usuarios con un perfil apagado. Primero se les cambia el perfil.
    if (!cuerpo.activo && perfil.totalUsuarios > 0) {
        const cuantos = perfil.totalUsuarios === 1 ? '1 usuario lo tiene' : `${perfil.totalUsuarios} usuarios lo tienen`;
        throw new ErrorNegocio(409, 'PERFIL_EN_USO',
            `No se puede desactivar: ${cuantos} asignado. Cámbiales el perfil primero en Usuarios.`);
    }

    // Regla (también en la base, V23): un perfil no se activa bajo un rol desactivado.
    if (cuerpo.activo) {
        const rol = (await listarRoles()).find((fila) => fila.ID_ROL === perfil.idRol);

        if (rol && rol.ACTIVO !== 'S') {
            throw new ErrorNegocio(409, 'ROL_INACTIVO',
                `El rol ${rol.NOMBRE_ROL} está desactivado. Actívalo primero en la pestaña Roles.`);
        }
    }

    await actualizarEstadoPerfil(perfil.id, cuerpo.activo ? 'S' : 'N');

    return obtenerMatriz();
}

// ---- Roles -----------------------------------------------------------------
// STAFF y ADOPTANTE son de base: el código depende de su nombre, así que no
// se renombran ni se desactivan. Los roles nuevos agrupan perfiles; lo que
// cada perfil puede hacer se define en la matriz. La base aplica las mismas
// reglas (V23); aquí se revisan antes para dar un mensaje claro.

const LARGO_MINIMO_ROL = 3;
const LARGO_MAXIMO_ROL = 30;
const PATRON_ROL = /^[A-ZÁÉÍÓÚÜÑ]+(_[A-Z0-9ÁÉÍÓÚÜÑ]+)*$/;

export async function obtenerRoles() {
    return (await listarRoles()).map((rol) => ({
        id: rol.ID_ROL,
        nombre: rol.NOMBRE_ROL,
        activo: rol.ACTIVO === 'S',
        base: ROLES_BASE.includes(rol.NOMBRE_ROL),
        totalPerfiles: rol.TOTAL_PERFILES,
        perfilesActivos: rol.PERFILES_ACTIVOS
    }));
}

export async function crearRol(cuerpo) {
    const nombre = limpiarNombreRol(cuerpo.nombre);
    const errorNombre = validarNombreRol(nombre);

    if (errorNombre) {
        throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'Revisa los campos marcados.', { nombre: errorNombre });
    }

    let idRol;

    try {
        idRol = await insertarRol(nombre);
    } catch (err) {
        traducirRolDuplicado(err);
        throw err;
    }

    return { idRol, roles: await obtenerRoles() };
}

export async function renombrarRol(idRolTexto, cuerpo) {
    const rol = await buscarRol(idRolTexto);

    if (rol.base) {
        throw new ErrorNegocio(409, 'ROL_BASE', `El rol ${rol.nombre} es de base del sistema y no se renombra.`);
    }

    const nombre = limpiarNombreRol(cuerpo.nombre);
    const errorNombre = validarNombreRol(nombre);

    if (errorNombre) {
        throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'Revisa los campos marcados.', { nombre: errorNombre });
    }

    try {
        await actualizarNombreRol(rol.id, nombre);
    } catch (err) {
        traducirRolDuplicado(err);
        throw err;
    }

    return obtenerRoles();
}

export async function cambiarEstadoRol(idRolTexto, cuerpo) {
    const rol = await buscarRol(idRolTexto);

    if (typeof cuerpo.activo !== 'boolean') {
        throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'activo: debe ser true o false.');
    }

    if (rol.base) {
        throw new ErrorNegocio(409, 'ROL_BASE', `El rol ${rol.nombre} es de base del sistema y no se desactiva.`);
    }

    if (!cuerpo.activo && rol.perfilesActivos > 0) {
        const cuantos = rol.perfilesActivos === 1 ? '1 perfil activo' : `${rol.perfilesActivos} perfiles activos`;
        throw new ErrorNegocio(409, 'ROL_EN_USO',
            `No se puede desactivar: el rol tiene ${cuantos}. Desactívalos primero en la pestaña Permisos.`);
    }

    await actualizarEstadoRol(rol.id, cuerpo.activo ? 'S' : 'N');

    return obtenerRoles();
}

// ---- Menú ------------------------------------------------------------------
// Una opción nueva apunta a una página que todavía no existe: el frontend
// muestra "Página pendiente" hasta que se programe. Nace sin permisos, así
// que nadie la ve hasta que se le asigne a un perfil en la matriz. Después
// de creada solo cambian la etiqueta, el orden y el estado.

const PATRON_ETIQUETA = /^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ][A-Za-zÁÉÍÓÚÜÑáéíóúüñ .,'-]*$/;
const PATRON_NOMBRE_OPCION = /^[A-ZÁÉÍÓÚÜÑ]+(_[A-Z0-9ÁÉÍÓÚÜÑ]+)*$/;
const PATRON_RUTA = /^\/[a-z0-9]+(-[a-z0-9]+)*$/;

export async function crearOpcionMenu(cuerpo) {
    const nombre = limpiarNombreRol(cuerpo.nombre);
    const ruta = typeof cuerpo.ruta === 'string' ? cuerpo.ruta.trim().toLowerCase() : '';
    const { etiqueta, orden, errores } = validarEtiquetaYOrden(cuerpo);

    if (nombre.length < 3 || nombre.length > 50) {
        errores.nombre = 'Escribe entre 3 y 50 caracteres.';
    } else if (!PATRON_NOMBRE_OPCION.test(nombre)) {
        errores.nombre = 'Solo letras, números y espacios, y debe empezar por una letra.';
    }

    if (!PATRON_RUTA.test(ruta) || ruta.length > 100) {
        errores.ruta = 'Empieza con / y usa solo minúsculas, números y guiones. Ej: /reportes';
    }

    if (Object.keys(errores).length > 0) {
        throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'Revisa los campos marcados.', errores);
    }

    let idOpcion;

    try {
        idOpcion = await insertarOpcionMenu(nombre, etiqueta, ruta, orden);
    } catch (err) {
        traducirOpcionDuplicada(err);
        throw err;
    }

    return { idOpcion, opciones: await obtenerMenu() };
}

export async function obtenerMenu() {
    return (await listarOpcionesMenu()).map((opcion) => ({
        id: opcion.ID_OPCION_MENU,
        nombre: opcion.NOMBRE_OPCION,
        etiqueta: opcion.ETIQUETA,
        ruta: opcion.RUTA,
        orden: opcion.ORDEN,
        activo: opcion.ACTIVO === 'S',
        esencial: OPCIONES_MENU_ESENCIALES.includes(opcion.NOMBRE_OPCION)
    }));
}

export async function editarOpcionMenu(idOpcionTexto, cuerpo) {
    const opcion = await buscarOpcionMenu(idOpcionTexto);
    const { etiqueta, orden, errores } = validarEtiquetaYOrden(cuerpo);

    if (Object.keys(errores).length > 0) {
        throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'Revisa los campos marcados.', errores);
    }

    await actualizarOpcionMenu(opcion.id, etiqueta, orden);

    return obtenerMenu();
}

export async function cambiarEstadoOpcionMenu(idOpcionTexto, cuerpo) {
    const opcion = await buscarOpcionMenu(idOpcionTexto);

    if (typeof cuerpo.activo !== 'boolean') {
        throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'activo: debe ser true o false.');
    }

    if (!cuerpo.activo && opcion.esencial) {
        throw new ErrorNegocio(409, 'OPCION_ESENCIAL',
            `${opcion.etiqueta} es un módulo esencial y no se puede desactivar.`);
    }

    await actualizarEstadoOpcionMenu(opcion.id, cuerpo.activo ? 'S' : 'N');

    return obtenerMenu();
}

// ---- Apoyo -----------------------------------------------------------

async function buscarPerfil(idPerfilTexto) {
    const idPerfil = Number(idPerfilTexto);
    const fila = (await listarPerfiles()).find((perfil) => perfil.ID_PERFIL === idPerfil);

    if (!fila) {
        throw new ErrorNegocio(404, 'PERFIL_NO_EXISTE', 'El perfil no existe.');
    }

    return {
        id: fila.ID_PERFIL,
        nombre: fila.NOMBRE_PERFIL,
        idRol: fila.ID_ROL,
        activo: fila.ACTIVO === 'S',
        totalUsuarios: fila.TOTAL_USUARIOS,
        base: PERFILES_BASE.includes(fila.NOMBRE_PERFIL)
    };
}

// "  voluntario   de  campo " -> "Voluntario de campo"
function limpiarNombrePerfil(valor) {
    const texto = typeof valor === 'string' ? valor.trim().replace(/\s+/g, ' ') : '';
    return texto ? texto.charAt(0).toLocaleUpperCase('es') + texto.slice(1) : '';
}

function validarNombrePerfil(nombre) {
    if (nombre.length < 3) {
        return 'Escribe un nombre de al menos 3 letras.';
    }

    if (nombre.length > LARGO_MAXIMO_NOMBRE_PERFIL) {
        return `Máximo ${LARGO_MAXIMO_NOMBRE_PERFIL} caracteres.`;
    }

    if (!PATRON_NOMBRE_PERFIL.test(nombre)) {
        return 'Solo letras y espacios.';
    }

    return null;
}

function traducirNombreDuplicado(err) {
    if (err.errorNum === 1 && err.message.includes('UX_PERFILES_NOMBRE_LOWER')) {
        throw new ErrorNegocio(409, 'NOMBRE_DUPLICADO', 'Ya existe un perfil con ese nombre.',
            { nombre: 'Ya existe un perfil con ese nombre.' });
    }
}

async function buscarRol(idRolTexto) {
    const idRol = Number(idRolTexto);
    const rol = (await obtenerRoles()).find((fila) => fila.id === idRol);

    if (!rol) {
        throw new ErrorNegocio(404, 'ROL_NO_EXISTE', 'El rol no existe.');
    }

    return rol;
}

async function buscarOpcionMenu(idOpcionTexto) {
    const idOpcion = Number(idOpcionTexto);
    const opcion = (await obtenerMenu()).find((fila) => fila.id === idOpcion);

    if (!opcion) {
        throw new ErrorNegocio(404, 'OPCION_NO_EXISTE', 'La opción del menú no existe.');
    }

    return opcion;
}

// "  voluntario de campo " -> "VOLUNTARIO_DE_CAMPO" (igual que la base)
function limpiarNombreRol(valor) {
    const texto = typeof valor === 'string' ? valor.trim().replace(/\s+/g, ' ') : '';
    return texto.toLocaleUpperCase('es').replace(/ /g, '_');
}

function validarNombreRol(nombre) {
    if (nombre.length < LARGO_MINIMO_ROL) {
        return `Escribe un nombre de al menos ${LARGO_MINIMO_ROL} letras.`;
    }

    if (nombre.length > LARGO_MAXIMO_ROL) {
        return `Máximo ${LARGO_MAXIMO_ROL} caracteres.`;
    }

    if (!PATRON_ROL.test(nombre)) {
        return 'Solo letras, números y espacios, y debe empezar por una letra.';
    }

    return null;
}

function traducirRolDuplicado(err) {
    if (err.errorNum === 1 && err.message.includes('UQ_ROLES')) {
        throw new ErrorNegocio(409, 'NOMBRE_DUPLICADO', 'Ya existe un rol con ese nombre.',
            { nombre: 'Ya existe un rol con ese nombre.' });
    }
}

function validarEtiquetaYOrden(cuerpo) {
    const etiqueta = typeof cuerpo.etiqueta === 'string' ? cuerpo.etiqueta.trim().replace(/\s+/g, ' ') : '';
    const orden = Number(cuerpo.orden);
    const errores = {};

    if (etiqueta.length < 3 || etiqueta.length > 50) {
        errores.etiqueta = 'Escribe entre 3 y 50 caracteres.';
    } else if (!PATRON_ETIQUETA.test(etiqueta)) {
        errores.etiqueta = 'Solo letras, espacios y signos sencillos.';
    }

    if (!Number.isInteger(orden) || orden < 1 || orden > 99) {
        errores.orden = 'Escribe un número entero entre 1 y 99.';
    }

    return { etiqueta, orden, errores };
}

function traducirOpcionDuplicada(err) {
    if (err.errorNum !== 1) return;

    if (err.message.includes('UQ_OPCIONES_MENU_RUTA')) {
        throw new ErrorNegocio(409, 'RUTA_DUPLICADA', 'Ya existe una opción con esa ruta.',
            { ruta: 'Ya existe una opción con esa ruta.' });
    }

    if (err.message.includes('UQ_OPCIONES_MENU')) {
        throw new ErrorNegocio(409, 'NOMBRE_DUPLICADO', 'Ya existe una opción con ese nombre interno.',
            { nombre: 'Ya existe una opción con ese nombre interno.' });
    }
}
