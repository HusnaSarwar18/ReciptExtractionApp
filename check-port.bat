@echo off
echo Checking if port 8000 is in use...
echo.

netstat -ano | findstr :8000 >nul
if errorlevel 1 (
    echo [OK] Port 8000 is available
    goto end
)

echo [WARNING] Port 8000 is already in use!
echo.
echo Processes using port 8000:
netstat -ano | findstr :8000
echo.

set /p kill="Do you want to kill the process(es) using port 8000? (Y/N): "
if /i "%kill%"=="Y" (
    echo.
    echo Killing processes on port 8000...
    for /f "tokens=5" %%a in ('netstat -ano ^| findstr :8000') do (
        echo Killing process %%a
        taskkill /PID %%a /F >nul 2>&1
    )
    echo.
    echo [OK] Processes killed. Port 8000 should now be available.
) else (
    echo.
    echo [INFO] Port 8000 is still in use. Please stop the process manually or use a different port.
)

:end
pause

