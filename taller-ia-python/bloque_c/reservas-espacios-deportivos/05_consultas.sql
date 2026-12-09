-- Ejecutar después de 03 y 04. Los ejercicios 1 a 7 se pueden repetir.

-- 1. SELECT con filtros y ordenamiento.
-- ¿Qué espacios activos tienen capacidad para al menos 10 personas?
SELECT nombre, capacidad
FROM espacio
WHERE activo AND capacidad >= 10
ORDER BY capacidad DESC, nombre;

-- 2. JOIN.
-- ¿Quién reservó cada espacio y en qué horario?
SELECT r.id_reserva, u.nombre AS usuario, e.nombre AS espacio,
       r.inicio, r.fin, r.estado
FROM reserva r
JOIN usuario u ON u.id_usuario = r.id_usuario
JOIN detalle_reserva d ON d.id_reserva = r.id_reserva
JOIN espacio e ON e.id_espacio = d.id_espacio
ORDER BY r.inicio, r.id_reserva, e.nombre;

-- 3. GROUP BY y agregación.
-- ¿Cuántos espacios hay por categoría, incluyendo las categorías vacías?
SELECT c.nombre AS categoria, COUNT(e.id_espacio) AS total_espacios
FROM categoria c
LEFT JOIN espacio e ON e.id_categoria = c.id_categoria
GROUP BY c.id_categoria, c.nombre
ORDER BY total_espacios DESC, categoria;

-- 4. HAVING.
-- ¿Qué usuarios tienen al menos dos reservas confirmadas?
SELECT u.nombre, COUNT(*) AS reservas_confirmadas
FROM usuario u
JOIN reserva r ON r.id_usuario = u.id_usuario
WHERE r.estado = 'CONFIRMADA'
GROUP BY u.id_usuario, u.nombre
HAVING COUNT(*) >= 2
ORDER BY reservas_confirmadas DESC, u.nombre;

-- 5. Subconsulta correlacionada.
-- ¿Qué espacios están disponibles el 10/12/2026 de 10:00 a 11:00?
SELECT e.id_espacio, e.nombre
FROM espacio e
WHERE e.activo
  AND NOT EXISTS (
      SELECT 1
      FROM detalle_reserva d
      WHERE d.id_espacio = e.id_espacio
        AND d.estado = 'CONFIRMADA'
        AND d.inicio < TIMESTAMP '2026-12-10 11:00'
        AND d.fin > TIMESTAMP '2026-12-10 10:00'
  )
ORDER BY e.nombre;

-- 6. VIEW.
-- ¿Cómo dejar disponible el historial para futuras consultas?
CREATE OR REPLACE VIEW v_historial_reservas AS
SELECT h.id_historial, h.id_reserva, u.nombre AS usuario,
       h.fecha_cambio, h.estado_anterior, h.estado_nuevo
FROM historial_reserva h
JOIN reserva r ON r.id_reserva = h.id_reserva
JOIN usuario u ON u.id_usuario = r.id_usuario;

-- 7. Consulta sobre la vista.
-- ¿Qué cambios tuvo la reserva 3 desde su creación?
SELECT id_reserva, usuario, fecha_cambio, estado_anterior, estado_nuevo
FROM v_historial_reservas
WHERE id_reserva = 3
ORDER BY fecha_cambio, id_historial;

-- 8. Transacciones.
-- Ejecutar desde aquí hasta COMMIT una vez para registrar los dos espacios.
-- Los datos de prueba dejan disponible el tramo de 11:00 a 12:00.
BEGIN;

INSERT INTO reserva (id_usuario, inicio, fin)
VALUES (3, '2026-12-10 11:00', '2026-12-10 12:00')
RETURNING id_reserva;

-- currval recupera el ID generado para la cabecera en esta misma sesión.
INSERT INTO detalle_reserva (id_reserva, id_espacio, inicio, fin, estado)
SELECT r.id_reserva, e.id_espacio, r.inicio, r.fin, r.estado
FROM reserva r
CROSS JOIN espacio e
WHERE r.id_reserva = currval(pg_get_serial_sequence('reserva', 'id_reserva'))
  AND e.id_espacio IN (1, 4);

INSERT INTO historial_reserva (id_reserva, estado_nuevo)
SELECT id_reserva, estado FROM reserva
WHERE id_reserva = currval(pg_get_serial_sequence('reserva', 'id_reserva'));

COMMIT;

-- Verificación del COMMIT.
SELECT r.id_reserva, r.estado, COUNT(d.id_espacio) AS espacios,
       (SELECT COUNT(*) FROM historial_reserva h
        WHERE h.id_reserva = r.id_reserva) AS registros_historial
FROM reserva r
JOIN detalle_reserva d ON d.id_reserva = r.id_reserva
WHERE r.id_reserva = currval(pg_get_serial_sequence('reserva', 'id_reserva'))
GROUP BY r.id_reserva, r.estado;

-- Prueba de ROLLBACK (error intencional).
-- Ejecutar las sentencias de este bloque de a una en la misma sesión.
-- La segunda inserción de detalle debe fallar (SQLSTATE 23P01).
-- Ejecutar ROLLBACK después de que PostgreSQL informe el error.
BEGIN;

INSERT INTO reserva (id_usuario, inicio, fin)
VALUES (2, '2026-12-10 11:30', '2026-12-10 12:30')
RETURNING id_reserva;

-- Tenis 2 está libre en este horario. La primera inserción funciona.
INSERT INTO detalle_reserva (id_reserva, id_espacio, inicio, fin, estado)
SELECT id_reserva, 3, inicio, fin, estado FROM reserva
WHERE id_reserva = currval(pg_get_serial_sequence('reserva', 'id_reserva'));

INSERT INTO historial_reserva (id_reserva, estado_nuevo)
SELECT id_reserva, estado FROM reserva
WHERE id_reserva = currval(pg_get_serial_sequence('reserva', 'id_reserva'));

-- Cancha Norte se cruza con la reserva confirmada de 11:00 a 12:00.
INSERT INTO detalle_reserva (id_reserva, id_espacio, inicio, fin, estado)
SELECT id_reserva, 1, inicio, fin, estado FROM reserva
WHERE id_reserva = currval(pg_get_serial_sequence('reserva', 'id_reserva'));

ROLLBACK;

-- Verificación del ROLLBACK. Los tres resultados deben dar cero.
SELECT
    (SELECT COUNT(*) FROM reserva WHERE id_reserva = intento.id) AS cabeceras,
    (SELECT COUNT(*) FROM detalle_reserva WHERE id_reserva = intento.id) AS detalles,
    (SELECT COUNT(*) FROM historial_reserva WHERE id_reserva = intento.id) AS historial
FROM (SELECT currval(pg_get_serial_sequence('reserva', 'id_reserva')) AS id) intento;
