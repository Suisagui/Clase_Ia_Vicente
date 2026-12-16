# Gestión de reservas de espacios deportivos

Proyecto Unidad 3 · Bases de Datos · Vicente Aguilera

## Instalación

1. Instalar PostgreSQL y Python 3. Crear una base vacía llamada `reservas_deportivas` en pgAdmin: Databases > Create > Database. No usar la base del primer avance, porque cambió la estructura.
2. Abrir Query Tool de esa base, abrir y ejecutar el contenido de `02_creacion.sql` y después `03_datos.sql` (ambos una sola vez).
3. Opcional: abrir y ejecutar `04_consultas.sql` completo, una vez sobre la carga inicial, para demostrar los ocho tipos de consultas y los mantenedores. Las pruebas CRUD se revierten; la última transacción deja la reserva de demostración 900010 cancelada. La aplicación no necesita que se ejecute este archivo, pues la vista ya se instala con 02.
4. En una terminal de VS Code abierta en esta carpeta, instalar la dependencia:

   ```bash
   python -m pip install -r requirements.txt
   ```

   Si Windows reconoce `py` en lugar de `python`, usar `py -m pip install -r requirements.txt`.
5. Revisar `configuracion.py`: host, puerto, nombre de base y usuario de PostgreSQL. Ejecutar:

   ```bash
   python proyecto.py
   ```

   O `py proyecto.py`. La contraseña de PostgreSQL se escribe en la terminal al iniciar (no aparecerán caracteres mientras se escribe).
6. Iniciar sesión en la aplicación con un usuario de demostración.

| Usuario | Correo | Contraseña ficticia |
| --- | --- | --- |
| Administrador | admin@example.com | Demo1234 |
| Usuario | ana@example.com | Demo1234 |
| Usuario | bruno@example.com | Demo1234 |
| Usuario | camila@example.com | Demo1234 |

La contraseña de PostgreSQL es distinta a la contraseña de demostración de la aplicación. Los datos son ficticios: no usar las claves de ejemplo en producción. Las claves de usuarios se guardan como hash PBKDF2 con sal, no como texto plano.

## Funcionamiento

- Administrador (rol ID 2): CRUD de usuarios, roles, categorías y espacios; administración de horarios; reservas para cualquier usuario; informes. Los roles base 1 y 2 no se eliminan desde la aplicación.
- Otros roles: consulta de horarios y gestión de sus propias reservas.
- Cada bloque es de una hora y comienza a la hora en punto. Hay disponibilidad si el bloque está habilitado, aún no empieza y no hay detalle activo. Los datos de ejemplo son para el día siguiente a la carga.
- Una reserva admite uno o varios bloques, incluso del mismo espacio en horas distintas. La creación utiliza una transacción: si falla un bloque, se revierte la reserva completa.
- Cancelar cambia el estado a CANCELADA, deja los detalles inactivos y registra el cambio en historial. Una reserva cancelada no se reactiva. Se conserva el historial y los bloques vuelven a estar disponibles si no están bloqueados o vencidos.
- PostgreSQL impide borrar filas que tienen referencias. No se borran los datos históricos para permitir eliminaciones.
- La clave primaria compuesta evita repetir el mismo bloque dentro de una reserva. El índice único parcial evita que dos detalles activos ocupen el mismo bloque. `FOR UPDATE` bloquea la fila del horario durante la creación o cambio de estado.
- La existencia de al menos un detalle y la sincronización entre reserva y detalles se mantienen mediante las transacciones de la aplicación. Si se escribe SQL manualmente, se deben respetar esas mismas reglas; no se implementaron triggers.

## Demostración para la defensa

1. Entra como Ana. Consulta disponibles para el día siguiente a la instalación.
2. Crea una reserva con los bloques 6 y 9 (misma cancha, horas 12 y 13). Anota el ID que devuelve.
3. Revisa su detalle; se muestran dos filas.
4. Intenta crear otra reserva con los bloques 8 y 9: el 8 está libre y el 9 ocupado, por lo que el mensaje de error implica que se revierte TODO. Vuelve a revisar disponibles: el 8 sigue libre.
5. Cancela la primera reserva y revisa su detalle e historial: ambos detalles aparecen con activo=False y el historial indica CONFIRMADA -> CANCELADA.
6. Consulta horarios disponibles; el 6 y 9 vuelven a estar libres y pueden reservarse nuevamente.
7. Cierra sesión e ingresa con administrador. Crea una categoría y un espacio, búscalos y modifícalos. Intenta eliminar la categoría con el espacio aún relacionado: PostgreSQL lo rechaza. Elimina primero el espacio y después la categoría. Prueba los informes.

Si ya se alteraron los datos, elige otros IDs de bloques libres para las pruebas. Para repetir desde cero, crea otra base vacía.

## Archivos

- `01_modelo_corregido.pdf`: modelo entidad-relación, modelo relacional y diccionario actualizados.
- `02_creacion.sql`: tablas, restricciones, índices y vista.
- `03_datos.sql`: datos ficticios.
- `04_consultas.sql`: consultas obligatorias, CRUD y demostraciones SQL.
- `proyecto.py`: aplicación por consola con Psycopg 3 y consultas parametrizadas.
- `configuracion.py`, `requirements.txt`: conexión y dependencia.
- `evidencia_pruebas.txt`: resultados de la ejecución en PostgreSQL 16.2 de los scripts y funciones, con entradas de prueba automatizadas.

## Declaración de apoyo de IA

Se utilizó ChatGPT como apoyo para revisar la retroalimentación, proponer ajustes al modelo, desarrollar y comprobar los scripts SQL y el código Python, y preparar la documentación. El estudiante debe revisar, comprender, validar y ser capaz de explicar el código antes de entregarlo. Los resultados de prueba adjuntos se obtuvieron ejecutando la solución en un entorno de prueba; la presentación y defensa deben realizarse personalmente.
