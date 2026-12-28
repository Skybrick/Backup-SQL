@echo off
setlocal

rem ================== CONFIGURACION ==================
rem Carpeta donde esta mysqldump.exe (XAMPP por defecto)
set "MYSQL_PATH=C:\xampp\mysql\bin"
set "DB_USER=root"
rem Dejar vacio si el usuario no tiene contrasena.
rem Si la contrasena lleva el simbolo de porcentaje, escribelo dos veces seguidas
set "DB_PASS="
set "DB_NAME=test"
rem Por defecto las copias y el log se guardan junto a este script
set "BACKUP_DIR=%~dp0backups"
set "LOG_FILE=%~dp0backup.log"
rem Dias que se conservan las copias antiguas (0 = no borrar nunca)
set "RETENTION_DAYS=14"
rem URL del webhook de Discord. Dejar vacio para no enviar avisos
set "DISCORD_WEBHOOK_URL="
rem ===================================================

if not exist "%BACKUP_DIR%" mkdir "%BACKUP_DIR%"

for /f %%i in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "STAMP=%%i"
set "NOW=%STAMP:~0,4%-%STAMP:~4,2%-%STAMP:~6,2% %STAMP:~9,2%:%STAMP:~11,2%:%STAMP:~13,2%"
set "BACKUP_NAME=%DB_NAME%_%STAMP%.sql"
set "BACKUP_FILE=%BACKUP_DIR%\%BACKUP_NAME%"

if defined DB_PASS set "MYSQL_PWD=%DB_PASS%"

"%MYSQL_PATH%\mysqldump.exe" -u "%DB_USER%" --single-transaction --routines --triggers --events --default-character-set=utf8mb4 --result-file="%BACKUP_FILE%" "%DB_NAME%" 2>> "%LOG_FILE%"
if errorlevel 1 goto :error

for /f %%s in ('powershell -NoProfile -Command "[math]::Round((Get-Item -LiteralPath $env:BACKUP_FILE).Length / 1MB, 2)"') do set "SIZE_MB=%%s"
echo [%STAMP%] OK - %BACKUP_NAME% - %SIZE_MB% MB>> "%LOG_FILE%"

if not "%RETENTION_DAYS%"=="0" forfiles /p "%BACKUP_DIR%" /m "%DB_NAME%_*.sql" /d -%RETENTION_DAYS% /c "cmd /c del @path" >nul 2>&1

set "MSG=\u2705 \u00a1Copia de seguridad de **%DB_NAME%** realizada con \u00e9xito!\nArchivo: %BACKUP_NAME% - %SIZE_MB% MB\nFecha y hora: %NOW%"
call :discord
exit /b 0

:error
echo [%STAMP%] ERROR - fallo la copia de %DB_NAME% (ver mensajes de arriba)>> "%LOG_FILE%"
if exist "%BACKUP_FILE%" del "%BACKUP_FILE%"
set "MSG=\u274c **ERROR** en la copia de seguridad de **%DB_NAME%**. Revisa backup.log.\nFecha y hora: %NOW%"
call :discord
exit /b 1

:discord
if not defined DISCORD_WEBHOOK_URL exit /b 0
set "JSON_FILE=%TEMP%\backup_sql_discord.json"
> "%JSON_FILE%" echo {"content": "%MSG%"}
where curl >nul 2>&1 && goto :discord_curl
powershell -NoProfile -Command "[Net.ServicePointManager]::SecurityProtocol = 'Tls12'; Invoke-RestMethod -Uri $env:DISCORD_WEBHOOK_URL -Method Post -ContentType 'application/json' -InFile $env:JSON_FILE | Out-Null" 2>> "%LOG_FILE%" || echo [%STAMP%] AVISO - no se pudo enviar el mensaje a Discord>> "%LOG_FILE%"
goto :discord_end
:discord_curl
curl -fsS -m 15 -o nul -H "Content-Type: application/json" --data-binary "@%JSON_FILE%" "%DISCORD_WEBHOOK_URL%" 2>> "%LOG_FILE%" || echo [%STAMP%] AVISO - no se pudo enviar el mensaje a Discord>> "%LOG_FILE%"
:discord_end
del "%JSON_FILE%" >nul 2>&1
exit /b 0
