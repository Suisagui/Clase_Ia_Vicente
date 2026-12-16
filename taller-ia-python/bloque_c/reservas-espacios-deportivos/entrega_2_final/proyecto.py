import hashlib
import hmac
import os
from datetime import date, time, datetime
from getpass import getpass

import psycopg
import configuracion


def texto(mensaje):
    valor = input(mensaje).strip()
    if not valor:
        raise ValueError("El campo no puede estar vacío.")
    return valor


def entero(mensaje):
    valor = int(input(mensaje))
    if valor <= 0:
        raise ValueError("Ingrese un número mayor que cero.")
    return valor


def fecha(mensaje):
    return date.fromisoformat(input(mensaje).strip())


def correo():
    valor = texto("Correo: ").lower()
    if "@" not in valor or valor.startswith("@") or valor.endswith("@"):
        raise ValueError("Correo inválido.")
    return valor


def crear_hash(clave):
    if len(clave) < 8:
        raise ValueError("La contraseña debe tener al menos 8 caracteres.")
    salt = os.urandom(16)
    derivada = hashlib.pbkdf2_hmac("sha256", clave.encode(), salt, 200000)
    return salt.hex() + ":" + derivada.hex()


def verificar_clave(clave, almacenada):
    salt, hash_guardado = almacenada.split(":")
    calculado = hashlib.pbkdf2_hmac("sha256", clave.encode(), bytes.fromhex(salt), 200000)
    return hmac.compare_digest(calculado.hex(), hash_guardado)


def mostrar(cursor):
    if cursor.description:
        print(" | ".join(columna.name for columna in cursor.description))
        filas = cursor.fetchall()
        for fila in filas:
            print(" | ".join(str(valor) for valor in fila))
        if not filas:
            print("Sin resultados.")
    else:
        print("Filas afectadas:", cursor.rowcount)


def consulta(conexion, sql, parametros=()):
    with conexion.cursor() as cursor:
        cursor.execute(sql, parametros)
        mostrar(cursor)


def login(conexion):
    email = correo()
    clave = getpass("Contraseña de la aplicación: ")
    with conexion.cursor() as cursor:
        cursor.execute("""
            SELECT u.id_usuario, u.nombre, u.id_rol, u.contrasena_hash, r.nombre
            FROM usuario u JOIN roles r ON u.id_rol = r.id_rol
            WHERE u.correo = %s
        """, (email,))
        usuario = cursor.fetchone()
    if usuario and verificar_clave(clave, usuario[3]):
        print("Bienvenido,", usuario[1], "| Rol:", usuario[4])
        return usuario[0], usuario[2]
    print("Correo o contraseña incorrectos.")
    return None


def mantenedor_usuarios(conexion, usuario_actual):
    print("1. Registrar  2. Listar  3. Buscar  4. Modificar  5. Eliminar")
    opcion = input("Opción: ")
    if opcion == "1":
        nombre = texto("Nombre: ")
        email = correo()
        consulta(conexion, "SELECT * FROM roles ORDER BY id_rol")
        rol = entero("ID del rol: ")
        clave = crear_hash(getpass("Contraseña nueva: "))
        consulta(conexion, """
            INSERT INTO usuario (nombre, correo, id_rol, contrasena_hash)
            VALUES (%s, %s, %s, %s) RETURNING id_usuario
        """, (nombre, email, rol, clave))
    elif opcion == "2":
        consulta(conexion, """
            SELECT u.id_usuario, u.nombre, u.correo, r.nombre AS rol
            FROM usuario u JOIN roles r ON u.id_rol = r.id_rol ORDER BY u.id_usuario
        """)
    elif opcion == "3":
        dato = texto("ID o correo: ")
        if dato.isdecimal():
            consulta(conexion, """
                SELECT id_usuario, nombre, correo, id_rol FROM usuario WHERE id_usuario = %s
            """, (int(dato),))
        else:
            consulta(conexion, """
                SELECT id_usuario, nombre, correo, id_rol FROM usuario WHERE correo = %s
            """, (dato.lower(),))
    elif opcion == "4":
        id_usuario = entero("ID del usuario: ")
        nombre = texto("Nuevo nombre: ")
        email = correo()
        consulta(conexion, "SELECT * FROM roles ORDER BY id_rol")
        rol = entero("ID del rol: ")
        if id_usuario == usuario_actual and rol != 2:
            raise ValueError("No puedes quitar tu propio rol de administrador.")
        clave = getpass("Contraseña nueva (Enter para conservar): ")
        if clave:
            consulta(conexion, """
                UPDATE usuario SET nombre = %s, correo = %s, id_rol = %s, contrasena_hash = %s
                WHERE id_usuario = %s
            """, (nombre, email, rol, crear_hash(clave), id_usuario))
        else:
            consulta(conexion, """
                UPDATE usuario SET nombre = %s, correo = %s, id_rol = %s WHERE id_usuario = %s
            """, (nombre, email, rol, id_usuario))
    elif opcion == "5":
        id_usuario = entero("ID del usuario: ")
        if id_usuario == usuario_actual:
            raise ValueError("No puedes eliminar tu propio usuario.")
        consulta(conexion, "DELETE FROM usuario WHERE id_usuario = %s", (id_usuario,))
    else:
        print("Opción inválida.")


def mantenedor_roles(conexion):
    print("1. Registrar  2. Listar  3. Buscar  4. Modificar  5. Eliminar")
    opcion = input("Opción: ")
    if opcion == "1":
        consulta(conexion, "INSERT INTO roles (nombre) VALUES (%s) RETURNING id_rol",
                 (texto("Nombre del rol: "),))
    elif opcion == "2":
        consulta(conexion, "SELECT * FROM roles ORDER BY id_rol")
    elif opcion == "3":
        consulta(conexion, "SELECT * FROM roles WHERE id_rol = %s", (entero("ID: "),))
    elif opcion == "4":
        id_rol = entero("ID: ")
        consulta(conexion, "UPDATE roles SET nombre = %s WHERE id_rol = %s",
                 (texto("Nuevo nombre: "), id_rol))
    elif opcion == "5":
        id_rol = entero("ID: ")
        if id_rol in (1, 2):
            raise ValueError("Los dos roles base no se eliminan.")
        consulta(conexion, "DELETE FROM roles WHERE id_rol = %s", (id_rol,))
    else:
        print("Opción inválida.")


def mantenedor_categorias(conexion):
    print("1. Registrar  2. Listar  3. Buscar  4. Modificar  5. Eliminar")
    opcion = input("Opción: ")
    if opcion == "1":
        consulta(conexion, "INSERT INTO categoria (nombre) VALUES (%s) RETURNING id_categoria",
                 (texto("Nombre: "),))
    elif opcion == "2":
        consulta(conexion, "SELECT * FROM categoria ORDER BY nombre")
    elif opcion == "3":
        consulta(conexion, "SELECT * FROM categoria WHERE id_categoria = %s", (entero("ID: "),))
    elif opcion == "4":
        id_categoria = entero("ID: ")
        consulta(conexion, "UPDATE categoria SET nombre = %s WHERE id_categoria = %s",
                 (texto("Nuevo nombre: "), id_categoria))
    elif opcion == "5":
        consulta(conexion, "DELETE FROM categoria WHERE id_categoria = %s", (entero("ID: "),))
    else:
        print("Opción inválida.")


def mantenedor_espacios(conexion):
    print("1. Registrar  2. Listar  3. Buscar  4. Modificar  5. Eliminar")
    opcion = input("Opción: ")
    if opcion in ("1", "4"):
        id_espacio = entero("ID del espacio: ") if opcion == "4" else None
        nombre = texto("Nombre: ")
        consulta(conexion, "SELECT * FROM categoria ORDER BY id_categoria")
        categoria = entero("ID de categoría: ")
        capacidad = entero("Capacidad: ")
        if opcion == "1":
            consulta(conexion, """
                INSERT INTO espacio (nombre, id_categoria, capacidad)
                VALUES (%s, %s, %s) RETURNING id_espacio
            """, (nombre, categoria, capacidad))
        else:
            consulta(conexion, """
                UPDATE espacio SET nombre = %s, id_categoria = %s, capacidad = %s
                WHERE id_espacio = %s
            """, (nombre, categoria, capacidad, id_espacio))
    elif opcion == "2":
        consulta(conexion, """
            SELECT e.id_espacio, e.nombre, c.nombre AS categoria, e.capacidad
            FROM espacio e JOIN categoria c ON e.id_categoria = c.id_categoria ORDER BY e.nombre
        """)
    elif opcion == "3":
        consulta(conexion, "SELECT * FROM espacio WHERE id_espacio = %s", (entero("ID: "),))
    elif opcion == "5":
        consulta(conexion, "DELETE FROM espacio WHERE id_espacio = %s", (entero("ID: "),))
    else:
        print("Opción inválida.")


def disponibles(conexion, dia):
    consulta(conexion, """
        SELECT h.id_hora, e.nombre AS espacio, h.fecha, h.hora
        FROM horas_disponibles h JOIN espacio e ON h.id_espacio = e.id_espacio
        WHERE h.fecha = %s AND h.fecha + h.hora > CURRENT_TIMESTAMP
        AND h.estado = 'HABILITADA'
        AND NOT EXISTS (
            SELECT 1 FROM detalle_reserva d WHERE d.id_espacio = h.id_espacio
            AND d.fecha = h.fecha AND d.hora = h.hora AND d.activo
        )
        ORDER BY h.hora, e.nombre
    """, (dia,))


def cambiar_horario(conexion, id_hora, estado):
    with conexion.transaction():
        with conexion.cursor() as cursor:
            cursor.execute("SELECT id_espacio, fecha, hora FROM horas_disponibles WHERE id_hora = %s FOR UPDATE",
                           (id_hora,))
            bloque = cursor.fetchone()
            if not bloque:
                raise ValueError("Horario inexistente.")
            cursor.execute("""
                SELECT 1 FROM detalle_reserva WHERE id_espacio = %s AND fecha = %s AND hora = %s AND activo
            """, bloque)
            if estado == "BLOQUEADA" and cursor.fetchone():
                raise ValueError("No se puede bloquear un horario ocupado.")
            cursor.execute("UPDATE horas_disponibles SET estado = %s WHERE id_hora = %s", (estado, id_hora))


def mantenedor_horarios(conexion):
    print("1. Registrar  2. Listar por espacio y fecha  3. Bloquear/habilitar  4. Ocupados")
    opcion = input("Opción: ")
    if opcion == "1":
        id_espacio = entero("ID del espacio: ")
        dia = fecha("Fecha AAAA-MM-DD: ")
        inicio = time.fromisoformat(texto("Hora HH:00: "))
        if datetime.combine(dia, inicio) <= datetime.now() or inicio.minute or inicio.second or inicio.microsecond:
            raise ValueError("Use una fecha futura y horas en punto.")
        consulta(conexion, """
            INSERT INTO horas_disponibles (id_espacio, fecha, hora)
            VALUES (%s, %s, %s) RETURNING id_hora
        """, (id_espacio, dia, inicio))
    elif opcion == "2":
        consulta(conexion, """
            SELECT h.id_hora, h.fecha, h.hora, h.estado,
            CASE WHEN EXISTS (SELECT 1 FROM detalle_reserva d WHERE d.id_espacio = h.id_espacio
                 AND d.fecha = h.fecha AND d.hora = h.hora AND d.activo)
                 THEN 'OCUPADO' ELSE 'SIN RESERVA' END AS ocupacion
            FROM horas_disponibles h WHERE h.id_espacio = %s AND h.fecha = %s ORDER BY h.hora
        """, (entero("ID del espacio: "), fecha("Fecha AAAA-MM-DD: ")))
    elif opcion == "3":
        id_hora = entero("ID del horario: ")
        estado = texto("BLOQUEADA o HABILITADA: ").upper()
        if estado not in ("BLOQUEADA", "HABILITADA"):
            raise ValueError("Estado inválido.")
        cambiar_horario(conexion, id_hora, estado)
        print("Estado actualizado.")
    elif opcion == "4":
        consulta(conexion, """
            SELECT h.id_hora, e.nombre, h.fecha, h.hora, d.id_reserva
            FROM horas_disponibles h JOIN espacio e ON h.id_espacio = e.id_espacio
            JOIN detalle_reserva d ON d.id_espacio = h.id_espacio
            AND d.fecha = h.fecha AND d.hora = h.hora
            WHERE d.activo ORDER BY h.fecha, h.hora
        """)
    else:
        print("Opción inválida.")


def crear_reserva(conexion, id_usuario, ids):
    if not ids or any(i <= 0 for i in ids) or len(ids) != len(set(ids)):
        raise ValueError("Ingrese uno o más IDs positivos sin repetir.")
    with conexion.transaction():
        with conexion.cursor() as cursor:
            cursor.execute("INSERT INTO reserva (id_usuario) VALUES (%s) RETURNING id_reserva", (id_usuario,))
            id_reserva = cursor.fetchone()[0]
            # Ordenar los IDs evita tomar bloqueos en órdenes opuestos.
            for id_hora in sorted(ids):
                cursor.execute("""
                    SELECT id_espacio, fecha, hora, estado,
                           fecha + hora > CURRENT_TIMESTAMP AS futuro
                    FROM horas_disponibles WHERE id_hora = %s FOR UPDATE
                """, (id_hora,))
                bloque = cursor.fetchone()
                if not bloque or bloque[3] != "HABILITADA" or not bloque[4]:
                    raise ValueError(f"Horario {id_hora} no habilitado, inexistente o vencido.")
                cursor.execute("""
                    SELECT 1 FROM detalle_reserva
                    WHERE id_espacio = %s AND fecha = %s AND hora = %s AND activo
                """, bloque[:3])
                if cursor.fetchone():
                    raise ValueError(f"Horario {id_hora} ya ocupado. No se guardó la reserva.")
                cursor.execute("""
                    INSERT INTO detalle_reserva (id_reserva, id_espacio, fecha, hora)
                    VALUES (%s, %s, %s, %s)
                """, (id_reserva, *bloque[:3]))
    return id_reserva


def cancelar_reserva(conexion, id_reserva, id_usuario, admin):
    with conexion.transaction():
        with conexion.cursor() as cursor:
            cursor.execute("""
                SELECT estado, id_usuario FROM reserva WHERE id_reserva = %s FOR UPDATE
            """, (id_reserva,))
            reserva = cursor.fetchone()
            if not reserva or (not admin and reserva[1] != id_usuario):
                raise ValueError("Reserva no encontrada o sin permiso.")
            if reserva[0] != "CONFIRMADA":
                raise ValueError("La reserva ya está cancelada.")
            cursor.execute("UPDATE reserva SET estado = 'CANCELADA' WHERE id_reserva = %s", (id_reserva,))
            cursor.execute("UPDATE detalle_reserva SET activo = FALSE WHERE id_reserva = %s", (id_reserva,))
            cursor.execute("""
                INSERT INTO historial_reserva (id_reserva, estado_anterior, estado_nuevo)
                VALUES (%s, 'CONFIRMADA', 'CANCELADA')
            """, (id_reserva,))


def gestionar_reservas(conexion, usuario, admin):
    print("1. Crear  2. Listar por usuario  3. Detalle  4. Cancelar  5. Historial  6. Buscar por fecha y espacio")
    opcion = input("Opción: ")
    if opcion == "1":
        id_usuario = entero("ID de usuario: ") if admin else usuario
        disponibles(conexion, fecha("Fecha AAAA-MM-DD: "))
        ids = [int(i) for i in texto("IDs de horarios separados por coma: ").split(",")]
        id_reserva = crear_reserva(conexion, id_usuario, ids)
        print("Reserva confirmada:", id_reserva)
    elif opcion == "2":
        id_usuario = entero("ID del usuario: ") if admin else usuario
        consulta(conexion, "SELECT * FROM reserva WHERE id_usuario = %s ORDER BY id_reserva", (id_usuario,))
    elif opcion == "3":
        consulta(conexion, """
            SELECT r.id_reserva, r.estado, e.nombre, d.fecha, d.hora, d.activo
            FROM reserva r JOIN detalle_reserva d ON r.id_reserva = d.id_reserva
            JOIN espacio e ON d.id_espacio = e.id_espacio
            WHERE r.id_reserva = %s AND (%s OR r.id_usuario = %s)
            ORDER BY d.fecha, d.hora, e.nombre
        """, (entero("ID reserva: "), admin, usuario))
    elif opcion == "4":
        cancelar_reserva(conexion, entero("ID reserva: "), usuario, admin)
        print("Reserva cancelada. Los detalles se conservan y los horarios se liberan.")
    elif opcion == "5":
        consulta(conexion, """
            SELECT id_reserva, usuario, fecha_cambio, estado_anterior, estado_nuevo
            FROM v_historial_reservas WHERE id_reserva = %s AND (%s OR id_usuario = %s)
            ORDER BY fecha_cambio
        """, (entero("ID reserva: "), admin, usuario))
    elif opcion == "6":
        consulta(conexion, """
            SELECT r.id_reserva, r.estado, e.nombre, d.fecha, d.hora
            FROM reserva r JOIN detalle_reserva d ON r.id_reserva = d.id_reserva
            JOIN espacio e ON d.id_espacio = e.id_espacio
            WHERE d.fecha = %s AND d.id_espacio = %s AND (%s OR r.id_usuario = %s)
            ORDER BY d.hora
        """, (fecha("Fecha AAAA-MM-DD: "), entero("ID espacio: "), admin, usuario))
    else:
        print("Opción inválida.")


def reportes(conexion):
    print("1. Espacios por categoría  2. Usuarios con 2 o más reservas confirmadas  3. Reservas por estado")
    opcion = input("Opción: ")
    if opcion == "1":
        consulta(conexion, """
            SELECT c.nombre, COUNT(e.id_espacio) AS total FROM categoria c
            LEFT JOIN espacio e ON e.id_categoria = c.id_categoria GROUP BY c.id_categoria, c.nombre
            ORDER BY c.nombre
        """)
    elif opcion == "2":
        consulta(conexion, """
            SELECT u.nombre, COUNT(*) AS total FROM usuario u JOIN reserva r ON r.id_usuario = u.id_usuario
            WHERE r.estado = 'CONFIRMADA' GROUP BY u.id_usuario, u.nombre HAVING COUNT(*) >= 2
        """)
    elif opcion == "3":
        consulta(conexion, "SELECT estado, COUNT(*) AS total FROM reserva GROUP BY estado")
    else:
        print("Opción inválida.")


def menu(conexion, usuario, rol):
    admin = rol == 2
    while True:
        print("\nRESERVAS DE ESPACIOS DEPORTIVOS")
        print("1. Horarios disponibles  2. Reservas  0. Cerrar sesión")
        if admin:
            print("3. Usuarios  4. Roles  5. Categorías  6. Espacios  7. Horarios  8. Reportes")
        opcion = input("Opción: ")
        try:
            if opcion == "0":
                return
            elif opcion == "1":
                disponibles(conexion, fecha("Fecha AAAA-MM-DD: "))
            elif opcion == "2":
                gestionar_reservas(conexion, usuario, admin)
            elif admin and opcion == "3":
                mantenedor_usuarios(conexion, usuario)
            elif admin and opcion == "4":
                mantenedor_roles(conexion)
            elif admin and opcion == "5":
                mantenedor_categorias(conexion)
            elif admin and opcion == "6":
                mantenedor_espacios(conexion)
            elif admin and opcion == "7":
                mantenedor_horarios(conexion)
            elif admin and opcion == "8":
                reportes(conexion)
            else:
                print("Opción inválida o sin permiso.")
        except ValueError as error:
            print("Dato incorrecto:", error)
        except psycopg.errors.ForeignKeyViolation:
            print("No se puede completar: hay registros relacionados o un ID no existe.")
        except psycopg.errors.UniqueViolation:
            print("No se puede completar: el dato o bloque ya existe.")
        except psycopg.Error as error:
            print("Error de PostgreSQL:", error)


def main():
    try:
        conexion = psycopg.connect(
            host=configuracion.HOST, port=configuracion.PUERTO,
            dbname=configuracion.BASE, user=configuracion.USUARIO,
            password=getpass("Contraseña de PostgreSQL: "), autocommit=True,
            connect_timeout=5
        )
    except psycopg.Error as error:
        print("No fue posible conectar a PostgreSQL:", error)
        return
    with conexion:
        while True:
            opcion = input("\n1. Iniciar sesión  0. Salir: ")
            if opcion == "0":
                break
            if opcion != "1":
                print("Opción inválida.")
                continue
            try:
                usuario = login(conexion)
                if usuario:
                    menu(conexion, *usuario)
            except (ValueError, psycopg.Error) as error:
                print("Error:", error)


if __name__ == "__main__":
    main()
