@echo off
setlocal enabledelayedexpansion

echo ========================================
echo GhostPulse BGMI Mod Loader Build Script
echo ========================================
echo.

:: Check if running as administrator
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo ERROR: This script must be run as Administrator!
    echo Please right-click and select "Run as administrator"
    pause
    exit /b 1
)

:: Set build configuration
set BUILD_TYPE=Release
set BUILD_DIR=build
set INSTALL_DIR=install

:: Parse command line arguments
if "%1"=="debug" set BUILD_TYPE=Debug
if "%1"=="clean" (
    echo Cleaning build directory...
    if exist %BUILD_DIR% rmdir /s /q %BUILD_DIR%
    if exist %INSTALL_DIR% rmdir /s /q %INSTALL_DIR%
    echo Clean completed.
    goto :eof
)

echo Build Configuration: %BUILD_TYPE%
echo.

:: Check for required tools
echo Checking build requirements...

:: Check CMake
cmake --version >nul 2>&1
if %errorLevel% neq 0 (
    echo ERROR: CMake not found! Please install CMake 3.20 or later.
    echo Download from: https://cmake.org/download/
    pause
    exit /b 1
)
echo [OK] CMake found

:: Check Visual Studio
where cl.exe >nul 2>&1
if %errorLevel% neq 0 (
    echo ERROR: Visual Studio compiler not found!
    echo Please install Visual Studio 2022 or Visual Studio Build Tools 2022.
    echo Make sure to run this script from a Visual Studio Developer Command Prompt.
    pause
    exit /b 1
)
echo [OK] Visual Studio compiler found

:: Check Qt
if "%Qt6_DIR%"=="" (
    echo WARNING: Qt6_DIR environment variable not set.
    echo Attempting to find Qt installation...
    
    :: Common Qt installation paths
    set QT_PATHS=C:\Qt\6.5.0\msvc2022_64;C:\Qt\6.6.0\msvc2022_64;C:\Qt\6.7.0\msvc2022_64
    
    for %%p in (!QT_PATHS!) do (
        if exist "%%p\lib\cmake\Qt6" (
            set Qt6_DIR=%%p\lib\cmake\Qt6
            echo [OK] Qt6 found at: %%p
            goto qt_found
        )
    )
    
    echo ERROR: Qt6 not found! Please install Qt 6.5 or later.
    echo Download from: https://www.qt.io/download
    echo Or set Qt6_DIR environment variable to Qt installation path.
    pause
    exit /b 1
    
    :qt_found
) else (
    echo [OK] Qt6 found at: %Qt6_DIR%
)

:: Check OpenSSL (optional, will be handled by vcpkg if available)
echo [INFO] OpenSSL will be resolved during build process

echo.
echo All requirements satisfied!
echo.

:: Create build directory
if not exist %BUILD_DIR% mkdir %BUILD_DIR%
cd %BUILD_DIR%

echo Configuring project...
echo.

:: Configure with CMake
set CMAKE_ARGS=-DCMAKE_BUILD_TYPE=%BUILD_TYPE%
if not "%Qt6_DIR%"=="" set CMAKE_ARGS=%CMAKE_ARGS% -DQt6_DIR="%Qt6_DIR%"

:: Check for vcpkg
if not "%VCPKG_ROOT%"=="" (
    echo [INFO] Using vcpkg toolchain: %VCPKG_ROOT%
    set CMAKE_ARGS=%CMAKE_ARGS% -DCMAKE_TOOLCHAIN_FILE="%VCPKG_ROOT%\scripts\buildsystems\vcpkg.cmake"
)

cmake .. %CMAKE_ARGS%
if %errorLevel% neq 0 (
    echo ERROR: CMake configuration failed!
    cd ..
    pause
    exit /b 1
)

echo.
echo Configuration successful!
echo.

echo Building project...
echo.

:: Build the project
cmake --build . --config %BUILD_TYPE% --parallel
if %errorLevel% neq 0 (
    echo ERROR: Build failed!
    cd ..
    pause
    exit /b 1
)

echo.
echo Build successful!
echo.

:: Install (optional)
echo Installing to %INSTALL_DIR%...
cmake --install . --prefix ..\%INSTALL_DIR% --config %BUILD_TYPE%
if %errorLevel% neq 0 (
    echo WARNING: Installation failed, but build was successful.
    echo You can find the executable in: %BUILD_DIR%\%BUILD_TYPE%
) else (
    echo Installation successful!
    echo You can find the executable in: %INSTALL_DIR%\bin
)

cd ..

echo.
echo ========================================
echo Build Process Completed!
echo ========================================
echo.
echo Executable location:
if exist "%INSTALL_DIR%\bin\GhostPulseBGMILoader.exe" (
    echo   %INSTALL_DIR%\bin\GhostPulseBGMILoader.exe
) else (
    echo   %BUILD_DIR%\%BUILD_TYPE%\GhostPulseBGMILoader.exe
)
echo.
echo To run the application:
echo   1. Make sure BGMI is running
echo   2. Run the executable as Administrator
echo   3. Configure your settings
echo   4. Click 'Inject into BGMI'
echo.
echo For troubleshooting, check the logs in the application.
echo.

if "%1" neq "auto" pause