-- Ejecutar después de 02 y 03. Los mantenedores se prueban con ROLLBACK.
-- Las consultas con parámetros de la aplicación están en proyecto.py.

-- 1. SELECT con filtro y orden.
SELECT nombre, capacidad FROM espacio WHERE capacidad >= 10 ORDER BY capacidad DESC;

-- 2. JOIN de varias tablas: reservas y detalles, incluidos cancelados.
SELECT r.id_reserva, u.nombre AS usuario, e.nombre AS espacio, d.fecha, d.hora,
       r.estado, d.activo
FROM reserva r JOIN usuario u ON r.id_usuario = u.id_usuario
JOIN detalle_reserva d ON r.id_reserva = d.id_reserva
JOIN espacio e ON d.id_espacio = e.id_espacio
ORDER BY r.id_reserva, d.fecha, d.hora;

-- 3. GROUP BY: espacios por categoría.
SELECT c.nombre, COUNT(e.id_espacio) AS total
FROM categoria c LEFT JOIN espacio e ON e.id_categoria = c.id_categoria
GROUP BY c.id_categoria, c.nombre ORDER BY c.nombre;

-- 4. HAVING: usuarios con al menos dos reservas confirmadas.
SELECT u.nombre, COUNT(*) AS total
FROM usuario u JOIN reserva r ON r.id_usuario = u.id_usuario
WHERE r.estado = 'CONFIRMADA'
GROUP BY u.id_usuario, u.nombre HAVING COUNT(*) >= 2;

-- 5. Subconsulta: bloques habilitados sin detalle activo.
SELECT h.id_hora, e.nombre, h.fecha, h.hora
FROM horas_disponibles h JOIN espacio e ON h.id_espacio = e.id_espacio
WHERE h.estado = 'HABILITADA' AND h.fecha >= CURRENT_DATE
AND NOT EXISTS (SELECT 1 FROM detalle_reserva d
    WHERE d.id_espacio = h.id_espacio AND d.fecha = h.fecha
    AND d.hora = h.hora AND d.activo = TRUE)
ORDER BY h.fecha, h.hora, e.nombre;

-- 6. Vista de historial.
CREATE OR REPLACE VIEW v_historial_reservas AS
SELECT r.id_reserva, r.id_usuario, u.nombre AS usuario, h.fecha_cambio,
       h.estado_anterior, h.estado_nuevo
FROM historial_reserva h
JOIN reserva r ON r.id_reserva = h.id_reserva
JOIN usuario u ON r.id_usuario = u.id_usuario;

-- 7. Consulta de la vista.
SELECT * FROM v_historial_reservas WHERE id_reserva = 3;

-- Mantenedor usuarios: registrar, listar, buscar, modificar y eliminar.
BEGIN;
INSERT INTO usuario (id_usuario, nombre, correo, id_rol, contrasena_hash)
SELECT 900001, 'Usuario prueba', 'prueba@example.com', 1, contrasena_hash
FROM usuario WHERE id_usuario = 1;
SELECT u.id_usuario, u.nombre, u.correo, ro.nombre AS rol
FROM usuario u JOIN roles ro ON u.id_rol = ro.id_rol;
SELECT id_usuario, nombre, correo, id_rol FROM usuario
WHERE id_usuario = 900001 OR correo = 'prueba@example.com';
-- Inicio de sesión: recuperar hash y rol (la clave se valida en Python).
SELECT u.id_usuario, u.contrasena_hash, u.id_rol, ro.nombre
FROM usuario u JOIN roles ro ON u.id_rol = ro.id_rol WHERE u.correo = 'ana@example.com';
UPDATE usuario SET nombre = 'Usuario actualizado' WHERE id_usuario = 900001;
DELETE FROM usuario WHERE id_usuario = 900001
AND NOT EXISTS (SELECT 1 FROM reserva WHERE id_usuario = 900001);
ROLLBACK;

-- Mantenedores de roles, categorías y espacios.
BEGIN;
INSERT INTO roles (id_rol, nombre) VALUES (900001, 'Rol prueba');
SELECT * FROM roles ORDER BY nombre;
SELECT * FROM roles WHERE id_rol = 900001;
UPDATE roles SET nombre = 'Rol actualizado' WHERE id_rol = 900001;
DELETE FROM roles WHERE id_rol = 900001
AND NOT EXISTS (SELECT 1 FROM usuario WHERE id_rol = 900001);

INSERT INTO categoria (id_categoria, nombre) VALUES (900001, 'Categoría prueba');
SELECT * FROM categoria ORDER BY nombre;
SELECT * FROM categoria WHERE id_categoria = 900001;
UPDATE categoria SET nombre = 'Categoría actualizada' WHERE id_categoria = 900001;

INSERT INTO espacio (id_espacio, id_categoria, nombre, capacidad)
VALUES (900001, 900001, 'Espacio prueba', 8);
SELECT * FROM espacio ORDER BY nombre;
SELECT * FROM espacio WHERE id_espacio = 900001;
UPDATE espacio SET nombre = 'Espacio actualizado', id_categoria = 900001, capacidad = 10
WHERE id_espacio = 900001;
DELETE FROM espacio WHERE id_espacio = 900001
AND NOT EXISTS (SELECT 1 FROM horas_disponibles WHERE id_espacio = 900001);
DELETE FROM categoria WHERE id_categoria = 900001
AND NOT EXISTS (SELECT 1 FROM espacio WHERE id_categoria = 900001);
ROLLBACK;

-- Horarios: registrar, listar por espacio/fecha, bloquear, habilitar, consultar ocupados.
BEGIN;
INSERT INTO horas_disponibles (id_hora, id_espacio, fecha, hora)
VALUES (900001, 1, CURRENT_DATE + 2, '09:00');
SELECT * FROM horas_disponibles WHERE id_espacio = 1 AND fecha = CURRENT_DATE + 2;
SELECT id_hora FROM horas_disponibles WHERE id_hora = 900001 FOR UPDATE;
UPDATE horas_disponibles h SET estado = 'BLOQUEADA' WHERE id_hora = 900001
AND NOT EXISTS (SELECT 1 FROM detalle_reserva d
 WHERE d.id_espacio = h.id_espacio AND d.fecha = h.fecha AND d.hora = h.hora AND d.activo);
UPDATE horas_disponibles SET estado = 'HABILITADA' WHERE id_hora = 900001;
SELECT h.id_hora, d.id_reserva, h.fecha, h.hora FROM horas_disponibles h
JOIN detalle_reserva d ON d.id_espacio = h.id_espacio AND d.fecha = h.fecha AND d.hora = h.hora
WHERE d.activo;
ROLLBACK;

-- Gestión de reservas: consultar por usuario, detalle, fecha/espacio e historial.
SELECT * FROM reserva WHERE id_usuario = 1 ORDER BY id_reserva;
SELECT d.*, e.nombre FROM detalle_reserva d JOIN espacio e ON d.id_espacio = e.id_espacio
WHERE d.id_reserva = 3 ORDER BY d.fecha, d.hora;
SELECT r.id_reserva, r.estado, d.fecha, d.hora, e.nombre
FROM reserva r JOIN detalle_reserva d ON r.id_reserva = d.id_reserva
JOIN espacio e ON d.id_espacio = e.id_espacio
WHERE d.fecha = CURRENT_DATE + 1 AND d.id_espacio = 1;
SELECT * FROM v_historial_reservas ORDER BY fecha_cambio;

-- 8A. Transacción: reserva de dos horarios del mismo espacio (bloques 6 y 9).
-- Ejecutar una sola vez, con los datos recién cargados y sin otras sesiones modificándolos.
BEGIN;
SELECT id_hora FROM horas_disponibles WHERE id_hora IN (6, 9) AND estado = 'HABILITADA'
ORDER BY id_hora FOR UPDATE;
INSERT INTO reserva (id_reserva, id_usuario) VALUES (900010, 3);
INSERT INTO detalle_reserva (id_reserva, id_espacio, fecha, hora)
SELECT 900010, id_espacio, fecha, hora FROM horas_disponibles WHERE id_hora IN (6, 9);
COMMIT;
SELECT COUNT(*) AS detalles_guardados FROM detalle_reserva WHERE id_reserva = 900010;

-- 8B. Colisión: el intento del segundo bloque no inserta filas; revertir todo.
BEGIN;
INSERT INTO reserva (id_reserva, id_usuario) VALUES (900011, 2);
INSERT INTO detalle_reserva (id_reserva, id_espacio, fecha, hora)
SELECT 900011, id_espacio, fecha, hora FROM horas_disponibles WHERE id_hora = 8;
INSERT INTO detalle_reserva (id_reserva, id_espacio, fecha, hora)
SELECT 900011, id_espacio, fecha, hora FROM horas_disponibles WHERE id_hora = 6
ON CONFLICT (id_espacio, fecha, hora) WHERE activo = TRUE DO NOTHING
RETURNING id_reserva;
-- El RETURNING anterior debe quedar vacío: mismo bloque ya reservado.
ROLLBACK;
SELECT (SELECT COUNT(*) FROM reserva WHERE id_reserva = 900011) AS reservas_guardadas,
       (SELECT COUNT(*) FROM detalle_reserva WHERE id_reserva = 900011) AS detalles_guardados;

-- 8C. Cancelación de la reserva de prueba y comprobación de conservación de detalles.
BEGIN;
SELECT id_reserva FROM reserva WHERE id_reserva = 900010 AND estado = 'CONFIRMADA' FOR UPDATE;
UPDATE reserva SET estado = 'CANCELADA' WHERE id_reserva = 900010 AND estado = 'CONFIRMADA';
UPDATE detalle_reserva SET activo = FALSE WHERE id_reserva = 900010;
INSERT INTO historial_reserva (id_reserva, estado_anterior, estado_nuevo)
VALUES (900010, 'CONFIRMADA', 'CANCELADA');
COMMIT;
SELECT r.estado, d.id_espacio, d.fecha, d.hora, d.activo
FROM reserva r JOIN detalle_reserva d ON r.id_reserva = d.id_reserva WHERE r.id_reserva = 900010;
SELECT * FROM v_historial_reservas WHERE id_reserva = 900010;
-- La ejecución deja una reserva cancelada adicional de demostración.
