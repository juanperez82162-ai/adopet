import { Router } from 'express';
import { autenticar } from '../../middlewares/autenticacion.middleware.js';
import { autorizar } from '../../middlewares/permisos.middleware.js';
import { verFiltros, listar } from './auditoria.controller.js';

// Solo consulta: la auditoría no se modifica ni se borra (lo impide la base).
export const auditoriaRoutes = Router();

auditoriaRoutes.use(autenticar);

auditoriaRoutes.get('/filtros', autorizar('AUDITORIA', 'CONSULTAR'), verFiltros);
auditoriaRoutes.get('/', autorizar('AUDITORIA', 'CONSULTAR'), listar);
