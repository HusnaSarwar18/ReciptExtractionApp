@echo off
echo ========================================
echo   Gunicorn on Windows - Setup Guide
echo ========================================
echo.
echo Gunicorn requires Unix/Linux environment to run.
echo.
echo You have TWO options:
echo.
echo OPTION 1: Use Docker (Recommended - Easiest)
echo --------------------------------------------
echo 1. Install Docker Desktop from: https://www.docker.com/products/docker-desktop
echo 2. Make sure Docker Desktop is running
echo 3. Run: docker-start.bat
echo.
echo OPTION 2: Use WSL (Windows Subsystem for Linux)
echo ------------------------------------------------
echo 1. Install WSL: wsl --install
echo 2. Install Ubuntu: wsl --install -d Ubuntu
echo 3. Restart your computer
echo 4. Open Ubuntu terminal
echo 5. Navigate to: cd /mnt/d/Husna
echo 6. Follow instructions in WSL_SETUP.md
echo.
echo ========================================
echo.
echo Which option do you want to use?
echo.
echo Press 1 for Docker
echo Press 2 for WSL instructions
echo Press any other key to exit
echo.

choice /C 12 /N /M "Your choice: "

if errorlevel 2 goto wsl
if errorlevel 1 goto docker

:docker
echo.
echo Starting Docker setup...
call docker-start.bat
goto end

:wsl
echo.
echo Opening WSL setup instructions...
if exist WSL_SETUP.md (
    notepad WSL_SETUP.md
) else (
    echo WSL_SETUP.md not found. Please check the documentation.
)
goto end

:end
pause

