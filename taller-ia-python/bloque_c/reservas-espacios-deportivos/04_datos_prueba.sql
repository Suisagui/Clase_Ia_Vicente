-- Ejecutar una vez, después de 03_creacion.sql.
BEGIN;

INSERT INTO usuario (nombre, correo) VALUES
    ('Ana Reyes', 'ana@example.com'),
    ('Bruno Soto', 'bruno@example.com'),
    ('Camila Díaz', 'camila@example.com'),
    ('Diego León', 'diego@example.com');

INSERT INTO categoria (nombre) VALUES ('Fútbol'), ('Tenis'), ('Multideporte');

INSERT INTO espacio (id_categoria, nombre, capacidad) VALUES
    (1, 'Cancha Norte', 22),
    (2, 'Tenis 1', 4),
    (2, 'Tenis 2', 4),
    (3, 'Gimnasio Central', 30),
    (1, 'Cancha Sur', 14);

-- Ejemplo de modificación de catálogo.
UPDATE espacio SET activo = FALSE WHERE nombre = 'Cancha Sur';

INSERT INTO reserva (id_usuario, inicio, fin) VALUES
    (1, '2026-12-10 09:00', '2026-12-10 10:00'),
    (1, '2026-12-10 10:00', '2026-12-10 11:00'),
    (2, '2026-12-10 10:00', '2026-12-10 11:00'),
    (2, '2026-12-11 12:00', '2026-12-11 13:00');

INSERT INTO detalle_reserva (id_reserva, id_espacio, inicio, fin, estado)
SELECT r.id_reserva, d.id_espacio, r.inicio, r.fin, r.estado
FROM reserva r
JOIN (VALUES (1, 1), (1, 4), (2, 1), (3, 2), (4, 3))
    AS d(id_reserva, id_espacio) ON d.id_reserva = r.id_reserva;

INSERT INTO historial_reserva (id_reserva, estado_nuevo)
SELECT id_reserva, estado FROM reserva;

-- Ejemplo de cancelación: la FK propaga el estado a sus detalles.
UPDATE reserva SET estado = 'CANCELADA' WHERE id_reserva = 3;

INSERT INTO historial_reserva (id_reserva, estado_anterior, estado_nuevo)
VALUES (3, 'CONFIRMADA', 'CANCELADA');

-- Ejemplo de eliminación de un usuario de prueba sin reservas.
DELETE FROM usuario WHERE correo = 'diego@example.com';

COMMIT;
