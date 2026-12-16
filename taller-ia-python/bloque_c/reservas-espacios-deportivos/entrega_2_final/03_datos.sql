-- Ejecutar una vez después de 02_creacion.sql en una base vacía.
-- Datos ficticios. Clave de demostración de los cuatro usuarios: Demo1234.
BEGIN;
INSERT INTO roles (nombre) VALUES ('Usuario'), ('Administrador');

INSERT INTO usuario (nombre, correo, id_rol, contrasena_hash) VALUES
    ('Ana Reyes', 'ana@example.com', 1, '00000000000000000000000000000001:906d61a9668a8f0c14886ed699aae7064a49b1ca4094e8161ca892de55f718e2'),
    ('Bruno Soto', 'bruno@example.com', 1, '00000000000000000000000000000002:b98442b390062c66a1c72d2d6e9c341da4fa08611909cb69c8b77f972d07b2be'),
    ('Camila Díaz', 'camila@example.com', 1, '00000000000000000000000000000003:0f827b10799073b67129c8d9f047bd7372a4892d04880708947a9849f5600523'),
    ('Administrador', 'admin@example.com', 2, '00000000000000000000000000000004:ed60dd3fb596d73b6e1c83bf5dcb1a6f548605f890ba9865b9837f76435a87fb');

INSERT INTO categoria (nombre) VALUES ('Fútbol'), ('Tenis'), ('Multideporte');
INSERT INTO espacio (id_categoria, nombre, capacidad) VALUES
    (1, 'Cancha Norte', 20),
    (2, 'Tenis 1', 4),
    (3, 'Gimnasio Central', 30),
    (2, 'Tenis 2', 4);

-- Los ejemplos quedan disponibles para el día siguiente a la instalación.
INSERT INTO horas_disponibles (id_espacio, fecha, hora, estado) VALUES
    (1, CURRENT_DATE + 1, '10:00', 'HABILITADA'),
    (2, CURRENT_DATE + 1, '10:00', 'HABILITADA'),
    (3, CURRENT_DATE + 1, '10:00', 'HABILITADA'),
    (4, CURRENT_DATE + 1, '10:00', 'BLOQUEADA'),
    (1, CURRENT_DATE + 1, '11:00', 'HABILITADA'),
    (1, CURRENT_DATE + 1, '12:00', 'HABILITADA'),
    (3, CURRENT_DATE + 1, '12:00', 'HABILITADA'),
    (2, CURRENT_DATE + 1, '12:00', 'HABILITADA'),
    (1, CURRENT_DATE + 1, '13:00', 'HABILITADA');

INSERT INTO reserva (id_usuario) VALUES (1), (1), (2);
INSERT INTO detalle_reserva (id_reserva, id_espacio, fecha, hora) VALUES
    (1, 1, CURRENT_DATE + 1, '10:00'),
    (1, 3, CURRENT_DATE + 1, '10:00'),
    (2, 1, CURRENT_DATE + 1, '11:00'),
    (3, 2, CURRENT_DATE + 1, '10:00');

-- Cancelación: conservar el detalle y liberar el bloque.
UPDATE reserva SET estado = 'CANCELADA' WHERE id_reserva = 3;
UPDATE detalle_reserva SET activo = FALSE WHERE id_reserva = 3;
INSERT INTO historial_reserva (id_reserva, estado_anterior, estado_nuevo)
VALUES (3, 'CONFIRMADA', 'CANCELADA');
COMMIT;
