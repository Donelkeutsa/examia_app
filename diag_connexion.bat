@echo off
rem Diagnostic de connexion ExamIA : telephone USB -> serveur Django (port 55000)
cd /d "%~dp0"
set "ADB=%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe"
(
echo === Date ===
date /t & time /t
echo.
echo === adb trouve ? ===
if exist "%ADB%" (echo OUI : %ADB%) else (echo NON : %ADB% introuvable)
echo.
echo === Telephones connectes ===
"%ADB%" devices -l
echo.
echo === Activation adb reverse ===
"%ADB%" reverse tcp:55000 tcp:55000
"%ADB%" reverse --list
echo.
echo === Serveur a l'ecoute sur le port 55000 ? ===
netstat -ano | findstr ":55000"
echo.
echo === Test du serveur depuis le PC ===
curl -s -m 8 -o NUL -w "code HTTP : %%{http_code}" http://127.0.0.1:55000/api/
echo.
echo.
echo === Test depuis le telephone ===
"%ADB%" shell "curl -s -m 8 -o /dev/null -w 'code HTTP telephone : %%{http_code}' http://127.0.0.1:55000/api/ || echo curl indisponible ou echec"
echo.
"%ADB%" shell "toybox nc -z -w 3 127.0.0.1 55000 && echo nc : port joignable || echo nc : port NON joignable"
echo.
echo === Adresses IP du PC ===
ipconfig | findstr /i "IPv4"
) > diag_connexion.txt 2>&1
type diag_connexion.txt
echo.
echo Diagnostic termine. Tu peux fermer cette fenetre.
pause
