# Backup-SQL

Copias de seguridad automáticas de MySQL/MariaDB (recomendadas para servidores de FiveM), para **Windows** y **Linux**, con aviso opcional a Discord.

- Guarda cada copia con fecha y hora en el nombre (`test_20261228_040000.sql`).
- Comprueba si la copia ha salido bien: si falla, lo apunta en `backup.log`, borra el archivo a medias y avisa del **error** en Discord.
- Borra automáticamente las copias con más de 14 días (configurable).

| Archivo | Sistema | Qué hace |
|---|---|---|
| `backup.bat` | Windows | Hace la copia y avisa a Discord |
| `backup.sh` | Linux | Hace la copia, la comprime (`.sql.gz`) y avisa a Discord |

## Instalación en Windows

Funciona en Windows 10, Windows 11 y Windows Server. El aviso a Discord se envía con `curl`, y en sistemas que no lo traen (Windows Server 2016 o anterior) se usa PowerShell automáticamente.

1. Crea una carpeta, por ejemplo `C:\Backup-SQL`, y copia ahí `backup.bat`.
2. Abre `backup.bat` con el Bloc de notas y rellena la parte de **CONFIGURACION**: ruta de MySQL, usuario, contraseña, nombre de la base de datos y, si quieres, el webhook de Discord.
3. Ejecuta `backup.bat` con doble clic una vez para comprobar que funciona: tiene que aparecer el archivo en la carpeta `backups` y una línea `OK` en `backup.log`.
4. Prográmalo en el **Programador de tareas** (Task Scheduler):
   - *Crear tarea básica* → elige la frecuencia (por ejemplo, diaria a las 04:00).
   - Acción: *Iniciar un programa* → selecciona `backup.bat`.
   - En *Iniciar en*, pon la carpeta del script (`C:\Backup-SQL`).

## Instalación en Linux

1. Copia `backup.sh` al servidor, por ejemplo en `/opt/backup-sql/`.
2. Edita la parte de **CONFIGURACIÓN** (`nano /opt/backup-sql/backup.sh`): usuario, contraseña, base de datos y, si quieres, el webhook de Discord.
3. Dale permisos de ejecución (y que solo tu usuario pueda leerlo, porque lleva la contraseña):
   ```bash
   chmod 700 /opt/backup-sql/backup.sh
   ```
4. Pruébalo una vez a mano:
   ```bash
   /opt/backup-sql/backup.sh && tail /opt/backup-sql/backup.log
   ```
5. Prográmalo con **cron** (`crontab -e`) y añade esta línea para que se ejecute todos los días a las 04:00:
   ```
   0 4 * * * /opt/backup-sql/backup.sh
   ```

Necesitas tener instalados `mysqldump` (viene con el cliente de MySQL/MariaDB), `gzip` y `curl` (este último solo para Discord). En Debian/Ubuntu: `sudo apt install mariadb-client curl`.

## Restaurar una copia

Windows:
```bat
C:\xampp\mysql\bin\mysql.exe -u root nombre_db < C:\Backup-SQL\backups\nombre_db_20261228_040000.sql
```

Linux:
```bash
gunzip < /opt/backup-sql/backups/nombre_db_20261228_040000.sql.gz | mysql -u root -p nombre_db
```

## FAQ

#### ¿Es seguro?

La contraseña de la base de datos se guarda en texto plano dentro del script, así que no compartas el archivo ya configurado ni lo subas a GitHub. Se recomienda usarlo en el mismo equipo donde está la base de datos (localhost).

#### ¿Y si mi usuario de SQL tiene contraseña?

Rellena `DB_PASS` en la configuración del script. Si está vacío, se conecta sin contraseña.

#### ¿Dónde se guardan las copias?

Por defecto, en una carpeta `backups` junto al script. Puedes cambiarlo en `BACKUP_DIR`.

#### ¿Cómo sé si ha fallado?

Mira `backup.log`: cada ejecución añade una línea `OK` o `ERROR`. Si configuras Discord, también te llega un aviso en ambos casos.

#### ¿Necesito conocimientos previos?

Unos básicos: saber editar un archivo de texto y programar una tarea (Programador de tareas en Windows, cron en Linux).

## Documentación

[Documentación de mysqldump](https://dev.mysql.com/doc/refman/8.0/en/mysqldump.html)
