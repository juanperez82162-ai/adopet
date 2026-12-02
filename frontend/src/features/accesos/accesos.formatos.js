// "STAFF" -> "Staff", "VOLUNTARIO_DE_CAMPO" -> "Voluntario de campo"
export function nombreRol(rol) {
    const texto = String(rol ?? '').replace(/_/g, ' ').toLocaleLowerCase('es');
    return texto.charAt(0).toLocaleUpperCase('es') + texto.slice(1);
}
