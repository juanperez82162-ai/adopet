// Reglas de roles y menú en Accesos, con el repositorio simulado.

import { describe, it, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { simular, reiniciar } from './apoyo.js';

const repositorio = simular('modules/accesos/accesos.repository.js', [
    'listarPerfiles', 'listarRoles', 'listarOpcionesActivas', 'listarPermisos', 'reemplazarPermisosPerfil',
    'insertarPerfil', 'actualizarNombrePerfil', 'actualizarEstadoPerfil', 'insertarRol', 'actualizarNombreRol',
    'actualizarEstadoRol', 'listarOpcionesMenu', 'actualizarOpcionMenu', 'actualizarEstadoOpcionMenu'
]);

const {
    crearRol, renombrarRol, cambiarEstadoRol, editarOpcionMenu, cambiarEstadoOpcionMenu, cambiarEstadoPerfil
} = await import('../src/modules/accesos/accesos.service.js');

const ROLES = [
    { ID_ROL: 1, NOMBRE_ROL: 'STAFF', ACTIVO: 'S', TOTAL_PERFILES: 2, PERFILES_ACTIVOS: 2 },
    { ID_ROL: 2, NOMBRE_ROL: 'ADOPTANTE', ACTIVO: 'S', TOTAL_PERFILES: 2, PERFILES_ACTIVOS: 2 },
    { ID_ROL: 3, NOMBRE_ROL: 'VOLUNTARIO', ACTIVO: 'S', TOTAL_PERFILES: 1, PERFILES_ACTIVOS: 1 },
    { ID_ROL: 4, NOMBRE_ROL: 'ALIADO', ACTIVO: 'N', TOTAL_PERFILES: 1, PERFILES_ACTIVOS: 0 }
];

const MENU = [
    { ID_OPCION_MENU: 1, NOMBRE_OPCION: 'INICIO', ETIQUETA: 'Inicio', RUTA: '/inicio', ORDEN: 1, ACTIVO: 'S' },
    { ID_OPCION_MENU: 2, NOMBRE_OPCION: 'MASCOTAS', ETIQUETA: 'Mascotas', RUTA: '/mascotas', ORDEN: 2, ACTIVO: 'S' },
    { ID_OPCION_MENU: 7, NOMBRE_OPCION: 'USUARIOS', ETIQUETA: 'Usuarios', RUTA: '/usuarios', ORDEN: 7, ACTIVO: 'S' }
];

describe('Roles', () => {
    beforeEach(() => {
        reiniciar(repositorio);
        repositorio.listarRoles.mock.mockImplementation(async () => ROLES);
    });

    it('el nombre se guarda en mayúsculas y con guion bajo, como en la base', async () => {
        repositorio.insertarRol.mock.mockImplementation(async () => 5);

        await crearRol({ nombre: '  voluntario   de campo ' });

        assert.equal(repositorio.insertarRol.mock.calls[0].arguments[0], 'VOLUNTARIO_DE_CAMPO');
    });

    it('rechaza un nombre que no empieza por letra', async () => {
        await assert.rejects(crearRol({ nombre: '1ROL' }), { codigoHttp: 400, codigo: 'DATOS_INVALIDOS' });
        assert.equal(repositorio.insertarRol.mock.callCount(), 0);
    });

    it('los roles de base no se renombran', async () => {
        await assert.rejects(renombrarRol(1, { nombre: 'EQUIPO' }), { codigoHttp: 409, codigo: 'ROL_BASE' });
    });

    it('los roles de base no se desactivan', async () => {
        await assert.rejects(cambiarEstadoRol(2, { activo: false }), { codigoHttp: 409, codigo: 'ROL_BASE' });
    });

    it('un rol con perfiles activos no se desactiva', async () => {
        await assert.rejects(cambiarEstadoRol(3, { activo: false }), { codigoHttp: 409, codigo: 'ROL_EN_USO' });
        assert.equal(repositorio.actualizarEstadoRol.mock.callCount(), 0);
    });

    it('un perfil no se activa si su rol está desactivado', async () => {
        repositorio.listarPerfiles.mock.mockImplementation(async () => [
            { ID_PERFIL: 9, NOMBRE_PERFIL: 'Aliado empresa', ACTIVO: 'N', ID_ROL: 4, NOMBRE_ROL: 'ALIADO', TOTAL_USUARIOS: 0 }
        ]);

        await assert.rejects(cambiarEstadoPerfil(9, { activo: true }), { codigoHttp: 409, codigo: 'ROL_INACTIVO' });
        assert.equal(repositorio.actualizarEstadoPerfil.mock.callCount(), 0);
    });
});

describe('Menú', () => {
    beforeEach(() => {
        reiniciar(repositorio);
        repositorio.listarOpcionesMenu.mock.mockImplementation(async () => MENU);
    });

    it('las opciones esenciales no se desactivan', async () => {
        await assert.rejects(cambiarEstadoOpcionMenu(7, { activo: false }), { codigoHttp: 409, codigo: 'OPCION_ESENCIAL' });
        await assert.rejects(cambiarEstadoOpcionMenu(1, { activo: false }), { codigoHttp: 409, codigo: 'OPCION_ESENCIAL' });
    });

    it('una opción normal sí se desactiva', async () => {
        repositorio.actualizarEstadoOpcionMenu.mock.mockImplementation(async () => {});

        await cambiarEstadoOpcionMenu(2, { activo: false });

        assert.deepEqual(repositorio.actualizarEstadoOpcionMenu.mock.calls[0].arguments, [2, 'N']);
    });

    it('valida la etiqueta y el orden', async () => {
        await assert.rejects(editarOpcionMenu(2, { etiqueta: 'Ma', orden: 0 }), (err) => {
            assert.equal(err.codigo, 'DATOS_INVALIDOS');
            assert.ok(err.detalles.etiqueta);
            assert.ok(err.detalles.orden);
            return true;
        });
    });

    it('guarda la etiqueta limpia', async () => {
        repositorio.actualizarOpcionMenu.mock.mockImplementation(async () => {});

        await editarOpcionMenu(2, { etiqueta: '  Nuestras   mascotas ', orden: 3 });

        assert.deepEqual(repositorio.actualizarOpcionMenu.mock.calls[0].arguments, [2, 'Nuestras mascotas', 3]);
    });
});
