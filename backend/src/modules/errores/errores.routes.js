import { Router } from 'express';
import { autenticar } from '../../middlewares/autenticacion.middleware.js';
import { autorizar } from '../../middlewares/permisos.middleware.js';
import { listar, editar, cambiarEstado } from './errores.controller.js';

// Mensajes de error de la base (tabla ERRORES). No se crean desde la app:
// cada código lo lanza un trigger o un paquete.
export const erroresRoutes = Router();

erroresRoutes.use(autenticar);

erroresRoutes.get('/', autorizar('ERRORES', 'CONSULTAR'), listar);
erroresRoutes.put('/:codigo', autorizar('ERRORES', 'MODIFICAR'), editar);
erroresRoutes.patch('/:codigo/estado', autorizar('ERRORES', 'ELIMINAR'), cambiarEstado);
