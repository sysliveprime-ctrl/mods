@echo off
setlocal
chcp 65001 >nul
set "file=%~dp0plugins\Brakes.asi"
if exist "%file%" if exist "%file%.off" goto conflict
if exist "%file%" goto disable
if not exist "%file%.off" goto missing
ren "%file%.off" Brakes.asi || goto failed
echo Мод «Тормоза» включён.
goto done
:disable
ren "%file%" Brakes.asi.off || goto failed
echo Мод «Тормоза» отключён.
:done
echo Изменение вступит в силу при следующем запуске игры.
if /i not "%~1"=="/quiet" pause
exit /b 0
:conflict
echo В plugins есть две копии мода. Оставьте одну версию Brakes.asi или Brakes.asi.off.
goto error
:missing
echo Файл мода не найден. Поместите Brakes.cmd рядом с папкой plugins.
goto error
:failed
echo Не удалось переключить мод. Закройте игру и проверьте доступ к файлу.
:error
if /i not "%~1"=="/quiet" pause
exit /b 1
