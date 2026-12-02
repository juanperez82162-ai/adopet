import { Router } from 'express';
import { autenticar } from '../../middlewares/autenticacion.middleware.js';
import { autorizar } from '../../middlewares/permisos.middleware.js';
import {
    verMatriz, guardar, nuevoPerfil, renombrar, cambiarEstado,
    verRoles, nuevoRol, renombrarUnRol, cambiarEstadoUnRol,
    verMenu, nuevaOpcion, editarOpcion, cambiarEstadoOpcion
} from './accesos.controller.js';

export const accesosRoutes = Router();

accesosRoutes.use(autenticar);

// Roles (STAFF y ADOPTANTE son de base)
accesosRoutes.get('/roles', autorizar('ACCESOS', 'CONSULTAR'), verRoles);
accesosRoutes.post('/roles', autorizar('ACCESOS', 'CREAR'), nuevoRol);
accesosRoutes.put('/roles/:idRol', autorizar('ACCESOS', 'MODIFICAR'), renombrarUnRol);
accesosRoutes.patch('/roles/:idRol/estado', autorizar('ACCESOS', 'ELIMINAR'), cambiarEstadoUnRol);

// Menú: opciones nuevas (nacen sin permisos), etiqueta, orden y estado
accesosRoutes.get('/menu', autorizar('ACCESOS', 'CONSULTAR'), verMenu);
accesosRoutes.post('/menu', autorizar('ACCESOS', 'CREAR'), nuevaOpcion);
accesosRoutes.put('/menu/:idOpcion', autorizar('ACCESOS', 'MODIFICAR'), editarOpcion);
accesosRoutes.patch('/menu/:idOpcion/estado', autorizar('ACCESOS', 'ELIMINAR'), cambiarEstadoOpcion);

// Matriz de permisos
accesosRoutes.get('/', autorizar('ACCESOS', 'CONSULTAR'), verMatriz);
accesosRoutes.put('/:idPerfil', autorizar('ACCESOS', 'MODIFICAR'), guardar);

// Perfiles
accesosRoutes.post('/perfiles', autorizar('ACCESOS', 'CREAR'), nuevoPerfil);
accesosRoutes.put('/perfiles/:idPerfil', autorizar('ACCESOS', 'MODIFICAR'), renombrar);
accesosRoutes.patch('/perfiles/:idPerfil/estado', autorizar('ACCESOS', 'ELIMINAR'), cambiarEstado);
