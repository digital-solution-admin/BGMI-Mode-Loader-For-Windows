@echo off
setlocal enabledelayedexpansion

echo ==========================================
echo GhostPulse BGMI Mod Loader Setup Script
echo ==========================================
echo.
echo This script will help you set up the development environment
echo for building GhostPulse BGMI Mod Loader.
echo.

:: Check if running as administrator
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo ERROR: This script must be run as Administrator!
    echo Please right-click and select "Run as administrator"
    pause
    exit /b 1
)

echo [INFO] Running as Administrator - OK
echo.

:: Set variables
set VCPKG_ROOT=C:\vcpkg
set QT_VERSION=6.5.0
set QT_INSTALL_PATH=C:\Qt\%QT_VERSION%\msvc2022_64

echo Step 1: Checking system requirements...
echo ========================================

:: Check Windows version
for /f "tokens=4-5 delims=. " %%i in ('ver') do set VERSION=%%i.%%j
echo Windows Version: %VERSION%
if %VERSION% LSS 10.0 (
    echo WARNING: Windows 10 or later is recommended
)
echo.

:: Check available disk space (simplified check)
echo Checking available disk space...
for /f "tokens=3" %%a in ('dir C:\ ^| find "bytes free"') do set FREESPACE=%%a
echo Available space on C: drive: %FREESPACE% bytes
echo.

echo Step 2: Installing Chocolatey (Package Manager)...
echo ================================================

:: Check if Chocolatey is installed
choco --version >nul 2>&1
if %errorLevel% equ 0 (
    echo [OK] Chocolatey is already installed
) else (
    echo [INFO] Installing Chocolatey...
    powershell -Command "Set-ExecutionPolicy Bypass -Scope Process -Force; [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))"
    if !errorLevel! neq 0 (
        echo [ERROR] Failed to install Chocolatey
        echo Please install manually from: https://chocolatey.org/install
        pause
        exit /b 1
    )
    echo [OK] Chocolatey installed successfully
)
echo.

echo Step 3: Installing Git...
echo =========================

:: Check if Git is installed
git --version >nul 2>&1
if %errorLevel% equ 0 (
    echo [OK] Git is already installed
) else (
    echo [INFO] Installing Git...
    choco install git -y
    if !errorLevel! neq 0 (
        echo [ERROR] Failed to install Git
        pause
        exit /b 1
    )
    echo [OK] Git installed successfully
)
echo.

echo Step 4: Installing CMake...
echo ============================

:: Check if CMake is installed
cmake --version >nul 2>&1
if %errorLevel% equ 0 (
    echo [OK] CMake is already installed
) else (
    echo [INFO] Installing CMake...
    choco install cmake -y
    if !errorLevel! neq 0 (
        echo [ERROR] Failed to install CMake
        pause
        exit /b 1
    )
    echo [OK] CMake installed successfully
)
echo.

echo Step 5: Installing Visual Studio Build Tools...
echo ===============================================

:: Check if Visual Studio is installed
where cl.exe >nul 2>&1
if %errorLevel% equ 0 (
    echo [OK] Visual Studio compiler is already available
) else (
    echo [INFO] Visual Studio Build Tools not found
    echo.
    echo Please install one of the following:
    echo 1. Visual Studio 2022 Community (Recommended)
    echo    Download: https://visualstudio.microsoft.com/downloads/
    echo 2. Visual Studio Build Tools 2022
    echo    Download: https://visualstudio.microsoft.com/downloads/#build-tools-for-visual-studio-2022
    echo.
    echo Make sure to install:
    echo - MSVC v143 - VS 2022 C++ x64/x86 build tools
    echo - Windows 11 SDK (latest version)
    echo - CMake tools for Visual Studio
    echo.
    set /p CONTINUE="Press Enter to continue after installing Visual Studio..."
)
echo.

echo Step 6: Installing vcpkg (Package Manager)...
echo =============================================

:: Check if vcpkg is installed
if exist "%VCPKG_ROOT%\vcpkg.exe" (
    echo [OK] vcpkg is already installed at %VCPKG_ROOT%
) else (
    echo [INFO] Installing vcpkg...
    
    if exist "%VCPKG_ROOT%" (
        echo [INFO] Removing existing vcpkg directory...
        rmdir /s /q "%VCPKG_ROOT%"
    )
    
    git clone https://github.com/Microsoft/vcpkg.git "%VCPKG_ROOT%"
    if !errorLevel! neq 0 (
        echo [ERROR] Failed to clone vcpkg repository
        pause
        exit /b 1
    )
    
    cd "%VCPKG_ROOT%"
    call bootstrap-vcpkg.bat
    if !errorLevel! neq 0 (
        echo [ERROR] Failed to bootstrap vcpkg
        pause
        exit /b 1
    )
    
    :: Integrate vcpkg with Visual Studio
    vcpkg integrate install
    
    cd /d "%~dp0"
    echo [OK] vcpkg installed successfully
)
echo.

echo Step 7: Installing Qt6...
echo ==========================

:: Check if Qt is installed
if exist "%QT_INSTALL_PATH%\bin\qmake.exe" (
    echo [OK] Qt6 is already installed at %QT_INSTALL_PATH%
) else (
    echo [INFO] Qt6 not found at expected location
    echo.
    echo Please install Qt6 manually:
    echo 1. Download Qt Online Installer from: https://www.qt.io/download
    echo 2. Install Qt %QT_VERSION% with MSVC 2022 64-bit compiler
    echo 3. Make sure to install the following components:
    echo    - Qt 6.5.0 (or later)
    echo    - MSVC 2022 64-bit
    echo    - Qt 5 Compatibility Module
    echo    - Qt Network Authorization
    echo    - Qt WebEngine
    echo.
    set /p QT_PATH="Enter Qt installation path (or press Enter for default): "
    if not "!QT_PATH!"=="" set QT_INSTALL_PATH=!QT_PATH!
)
echo.

echo Step 8: Installing dependencies via vcpkg...
echo =============================================

echo [INFO] Installing OpenSSL...
"%VCPKG_ROOT%\vcpkg.exe" install openssl:x64-windows
if %errorLevel% neq 0 (
    echo [WARNING] Failed to install OpenSSL via vcpkg
    echo This may cause build issues, but you can continue
)

echo [INFO] Installing other dependencies...
"%VCPKG_ROOT%\vcpkg.exe" install zlib:x64-windows
"%VCPKG_ROOT%\vcpkg.exe" install curl:x64-windows

echo.
echo Step 9: Setting up environment variables...
echo ==========================================

:: Set environment variables
echo [INFO] Setting up environment variables...

:: Set VCPKG_ROOT
setx VCPKG_ROOT "%VCPKG_ROOT%" /M >nul 2>&1
if %errorLevel% equ 0 (
    echo [OK] VCPKG_ROOT set to %VCPKG_ROOT%
) else (
    echo [WARNING] Failed to set VCPKG_ROOT environment variable
)

:: Set Qt6_DIR
set QT6_CMAKE_PATH=%QT_INSTALL_PATH%\lib\cmake\Qt6
if exist "%QT6_CMAKE_PATH%" (
    setx Qt6_DIR "%QT6_CMAKE_PATH%" /M >nul 2>&1
    if !errorLevel! equ 0 (
        echo [OK] Qt6_DIR set to %QT6_CMAKE_PATH%
    ) else (
        echo [WARNING] Failed to set Qt6_DIR environment variable
    )
) else (
    echo [WARNING] Qt6 CMake files not found at expected location
)

:: Add Qt to PATH
echo %PATH% | find "%QT_INSTALL_PATH%\bin" >nul
if %errorLevel% neq 0 (
    echo [INFO] Adding Qt to system PATH...
    for /f "tokens=2*" %%a in ('reg query "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment" /v PATH 2^>nul') do set SYSTEM_PATH=%%b
    setx PATH "%SYSTEM_PATH%;%QT_INSTALL_PATH%\bin" /M >nul 2>&1
    if !errorLevel! equ 0 (
        echo [OK] Qt added to system PATH
    ) else (
        echo [WARNING] Failed to add Qt to system PATH
    )
else (
    echo [OK] Qt is already in system PATH
)

echo.
echo Step 10: Verifying installation...
echo ==================================

echo [INFO] Verifying all components...
echo.

:: Refresh environment variables
set PATH=%PATH%;%VCPKG_ROOT%;%QT_INSTALL_PATH%\bin
set Qt6_DIR=%QT6_CMAKE_PATH%

:: Check Git
git --version >nul 2>&1
if %errorLevel% equ 0 (
    echo [OK] Git is working
) else (
    echo [ERROR] Git is not working properly
)

:: Check CMake
cmake --version >nul 2>&1
if %errorLevel% equ 0 (
    echo [OK] CMake is working
) else (
    echo [ERROR] CMake is not working properly
)

:: Check vcpkg
if exist "%VCPKG_ROOT%\vcpkg.exe" (
    echo [OK] vcpkg is available
) else (
    echo [ERROR] vcpkg is not available
)

:: Check Qt
if exist "%QT_INSTALL_PATH%\bin\qmake.exe" (
    echo [OK] Qt6 is available
) else (
    echo [ERROR] Qt6 is not available
)

:: Check Visual Studio
where cl.exe >nul 2>&1
if %errorLevel% equ 0 (
    echo [OK] Visual Studio compiler is available
) else (
    echo [ERROR] Visual Studio compiler is not available
    echo Please make sure to run this from a Visual Studio Developer Command Prompt
)

echo.
echo ==========================================
echo Setup Complete!
echo ==========================================
echo.
echo Next steps:
echo 1. Close this command prompt and open a new one (to refresh environment variables)
echo 2. Navigate to the project directory
echo 3. Run 'build.bat' to build the project
echo 4. Or run 'build.bat debug' for a debug build
echo.
echo If you encounter any issues:
echo 1. Make sure all components are properly installed
echo 2. Check that environment variables are set correctly
echo 3. Run from a Visual Studio Developer Command Prompt
echo 4. Check the project documentation for troubleshooting
echo.
echo Happy coding!
echo.

pause