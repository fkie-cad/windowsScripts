@echo off
setlocal EnableExtensions EnableDelayedExpansion
:: ===========================================================================
::  install-bt-vs-wdk.cmd - Visual Studio / Build Tools + WDK: online / layout / offline
::
::  install-bt-vs-wdk.cmd online -vs <vs_xxx.exe> [-product <p>] [-config <file.vsconfig>]
::                     [-wdk <wdksetup.exe>] [-vsix <WDK.vsix>]
::  install-bt-vs-wdk.cmd layout -vs <vs_xxx.exe> -out <dir> [-product <p>] [-config <file.vsconfig>]
::                     [-lang en-US] [-wdk <wdksetup.exe>] [-vsix <WDK.vsix>]
::  install-bt-vs-wdk.cmd offline [-layout <dir>] [-product <p>]
::
::  <p> = buildtools | community | professional | enterprise
::  Without -product it is taken from the bootstrapper name (vs_<p>.exe).
::  Without -config the selection of the installed instance of that product is exported.
::
::  Layout structure (several products can share one folder):
::    <out>\<p>\            VS layout of product <p>
::    <out>\<p>.vsconfig    config that layout was built from
::    <out>\lang.txt        layout language
::    <out>\wdk\            WDK layout (optional)
::    <out>\WDK.vsix        WDK VSIX (optional)
::    <out>\vs-wdk.cmd      this script
::  "offline" without -product installs every product found in the layout.
::
::  -vsix is only for older WDK/VS combinations (e.g. VS 2022 + WDK VSIX).
::  With VS 2026 use the WDK component in the config instead.
:: ===========================================================================

set my_name=%~n0
set my_dir="%~dp0"
set "my_dir=%my_dir:~1,-2%"

set "VSINST=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer"
set "VSWHERE=%VSINST%\vswhere.exe"
set "VSLANG=en-US"
set "REBOOT="
set "VS_EXTRA="
set "LANGSET="
set "PRODUCT="

set "MODE=%~1"
if "%MODE%"=="" goto usage
shift

:parse
    if "%~1"=="" goto parsed
    set "KEY=%~1"
    call :checkArg "!KEY!"
    if !errorlevel! NEQ 0 goto badarg
    
    set "KEY=!KEY:~1!"
    set "OK="
    for %%k in (vs wdk vsix out config layout lang product) do if /i "!KEY!"=="%%k" set "OK=1"
    if not defined OK goto badarg
    if "%~2"=="" (echo [e] missing value for %~1 & exit /b 1)
    if /i "!KEY!"=="lang" (
        set "VSLANG=%~2"
        set "LANGSET=1"
    ) else if /i "!KEY!"=="product" (
        set "PRODUCT=%~2"
    ) else (
        set "!KEY!=%~f2"
    )
    shift
    shift
    goto parse
    
:checkArg
setlocal
    set /a s=1
    set "k=%~1"
    if "!k:~0,1!"=="-" set /a s=0
    if "!k:~0,1!"=="/" set /a s=0
    endlocal && exit /b %s%

:parsed
    if /i "%MODE%"=="layout"  goto layout
    net session >nul 2>&1 || (echo [e] run this from an elevated prompt. & exit /b 1)
    if /i "%MODE%"=="online"  goto online
    if /i "%MODE%"=="offline" goto offline
    goto usage

:: ---------------------------------------------------------------- online
:online
    call :require VS || exit /b 1
    call :set_product || exit /b 1
    if defined WDK  call :require WDK  || exit /b 1
    if defined VSIX call :require VSIX || exit /b 1
    call :resolve_config || exit /b 1
    call :install_vs "%VS%" || exit /b 1
    if defined WDK  call :install_wdk  || exit /b 1
    if defined VSIX call :install_vsix || exit /b 1
    goto done

:: ---------------------------------------------------------------- layout
:layout
    net session >nul 2>&1 && echo [w] running elevated - the WDK layout may only be readable by administrators.
    call :require VS OUT || exit /b 1
    call :set_product || exit /b 1
    if defined WDK  call :require WDK  || exit /b 1
    if defined VSIX call :require VSIX || exit /b 1
    call :resolve_config || exit /b 1
    if not exist "%OUT%" mkdir "%OUT%"
    copy /y "%CONFIG%" "%OUT%\%PRODUCT%.vsconfig" >nul || exit /b 1
    >"%OUT%\lang.txt" echo %VSLANG%
    set "VSL=%OUT%\%PRODUCT%"
    if not "!VSL:~79!"=="" echo [w] layout path exceeds 80 characters: "!VSL!"
    echo [*] Creating %PRODUCT% layout in "%VSL%" ...
    "%VS%" --layout "%VSL%" --config "%OUT%\%PRODUCT%.vsconfig" --lang %VSLANG% --wait
    call :check_rc %errorlevel% "%PRODUCT% layout" || exit /b 1
    if not exist "%VSL%\vs_%PRODUCT%.exe" copy /y "%VS%" "%VSL%\vs_%PRODUCT%.exe" >nul
    if defined WDK  call :layout_wdk || exit /b 1
    if defined VSIX copy /y "%VSIX%" "%OUT%\WDK.vsix" >nul
    copy /y "%~f0" "%OUT%\" >nul
    echo [*] Layout ready. Copy "%OUT%" to the target and run "%~nx0 offline" from there.
    goto done

:: ---------------------------------------------------------------- offline
:offline
    if not defined LAYOUT set "LAYOUT=%~dp0."
    for %%d in ("%LAYOUT%") do set "LAYOUT=%%~fd"
    if not defined LANGSET if exist "%LAYOUT%\lang.txt" set /p VSLANG=<"%LAYOUT%\lang.txt"
    if not defined WDK  if exist "%LAYOUT%\wdk\wdksetup.exe" set "WDK=%LAYOUT%\wdk\wdksetup.exe"
    if not defined VSIX if exist "%LAYOUT%\WDK.vsix"         set "VSIX=%LAYOUT%\WDK.vsix"
    set "LIST="
    if defined PRODUCT (
        call :set_product || exit /b 1
        set "LIST=!PRODUCT!"
    ) else (
        for %%p in (BuildTools Community Professional Enterprise) do if exist "%LAYOUT%\%%p.vsconfig" set "LIST=!LIST! %%p"
    )
    if not defined LIST (echo [e] no product layout found in "%LAYOUT%". & exit /b 1)
    for %%p in (!LIST!) do call :offline_product %%p || exit /b 1
    if defined WDK call :install_wdk || exit /b 1
    goto done

:usage
    echo Usage:
    echo   %my_name% online -vs vs_xxx.exe [-product p] [-config file.vsconfig] [-wdk wdksetup.exe] [-vsix WDK.vsix]
    echo   %my_name% layout -vs vs_xxx.exe -out dir [-product p] [-config file.vsconfig] [-lang en-US] [-wdk wdksetup.exe] [-vsix WDK.vsix]
    echo   %my_name% offline [-layout dir] [-product p]
    echo   p = buildtools, community, professional or enterprise
    exit /b 1

:badarg
    echo [e] unknown argument "%~1"
    goto usage

:done
    if defined REBOOT (echo [*] Done - a reboot is required.) else echo [*] Done.
    exit /b 0

:: ================================================================ helpers

:require
    for %%v in (%*) do (
      if not defined %%v (echo [e] missing -%%v & exit /b 1)
      if /i not "%%v"=="OUT" if not exist "!%%v!" (echo [e] not found: "!%%v!" & exit /b 1)
    )
    exit /b 0

:: set_product: PRODUCT from -product or the bootstrapper name, PRODID = vswhere product ID
:set_product
    if not defined PRODUCT (
        if not defined VS (echo [e] -product or -vs required. & exit /b 1)
        for %%f in ("%VS%") do set "PRODUCT=%%~nf"
        set "PRODUCT=!PRODUCT:vs_=!"
        for /f "tokens=1 delims=-" %%p in ("!PRODUCT!") do set "PRODUCT=%%p"
    )
    set "PRODID="
    for %%p in (BuildTools Community Professional Enterprise) do if /i "!PRODUCT!"=="%%p" (
        set "PRODUCT=%%p"
        set "PRODID=Microsoft.VisualStudio.Product.%%p"
    )
    if not defined PRODID (echo [e] unknown product "!PRODUCT!" - pass -product with buildtools, community, professional or enterprise. & exit /b 1)
    exit /b 0

:: offline_product: %1 = product; installs it from <layout>\<product>
:offline_product
    set "PRODUCT=%~1"
    call :set_product || exit /b 1
    set "VSL=%LAYOUT%\%PRODUCT%"
    set "VS=%VSL%\vs_%PRODUCT%.exe"
    set "CONFIG=%LAYOUT%\%PRODUCT%.vsconfig"
    call :require VS CONFIG || exit /b 1
    echo [*] ===== %PRODUCT% =====
    if exist "%VSL%\certificates\*.cer" (
      echo [*] Importing layout certificates ...
      for %%c in ("%VSL%\certificates\*.cer") do certutil -addstore -f Root "%%c" >nul
    )
    set "VS_EXTRA=--noWeb --channelUri "%VSL%\ChannelManifest.json" --installChannelUri "%VSL%\ChannelManifest.json" --installCatalogUri "%VSL%\Catalog.json" --addProductLang %VSLANG%"
    call :install_vs "%VS%" || exit /b 1
    if defined VSIX call :install_vsix || exit /b 1
    exit /b 0

:: find_vs: VSPATH       = latest instance of PRODID, incomplete ones included
::          VSINCOMPLETE = 1 if that instance never finished installing
::          VSREBOOT     = 1 if that instance waits for a reboot
:find_vs
    set "VSPATH="
    set "VSINCOMPLETE="
    set "VSREBOOT="
    set "VSC="
    set "VSR="
    if not exist "%VSWHERE%" exit /b 0
    set "VWQ=-all -latest -products %PRODID%"
    set "VWT=%TEMP%\vswhere_%RANDOM%.txt"
    "%VSWHERE%" %VWQ% -property installationPath > "%VWT%"
    set /p VSPATH=<"%VWT%"
    if not defined VSPATH (del "%VWT%" 2>nul & exit /b 0)
    "%VSWHERE%" %VWQ% -property isComplete > "%VWT%"
    set /p VSC=<"%VWT%"
    "%VSWHERE%" %VWQ% -property isRebootRequired > "%VWT%"
    set /p VSR=<"%VWT%"
    del "%VWT%" 2>nul
    if "!VSC!"=="0"        set "VSINCOMPLETE=1"
    if /i "!VSC!"=="false" set "VSINCOMPLETE=1"
    if "!VSR!"=="1"        set "VSREBOOT=1"
    if /i "!VSR!"=="true"  set "VSREBOOT=1"
    exit /b 0

:resolve_config
    if defined CONFIG (
      if not exist "%CONFIG%" (echo [e] config not found: "%CONFIG%" & exit /b 1)
      exit /b 0
    )
    call :find_vs
    if defined VSINCOMPLETE (echo [e] installed %PRODUCT% is incomplete - pass -config. & exit /b 1)
    if not defined VSPATH (echo [e] no installed %PRODUCT% to export from - pass -config. & exit /b 1)
    set "CONFIG=%TEMP%\%PRODUCT%_export.vsconfig"
    if exist "%CONFIG%" del "%CONFIG%"
    echo [*] Exporting configuration from "%VSPATH%" ...
    start "" /wait "%VSINST%\setup.exe" export --installPath "%VSPATH%" --config "%CONFIG%" --quiet
    if not exist "%CONFIG%" (echo [e] export failed. & exit /b 1)
    exit /b 0

:: install_vs: %1 = bootstrapper, extra options in %VS_EXTRA%
:install_vs
    call :find_vs
    if defined VSINCOMPLETE (
        if defined VSREBOOT (
            echo [e] %PRODUCT% at "!VSPATH!" is waiting for a reboot - reboot and run again.
            exit /b 1
        )
        echo [*] Removing incomplete %PRODUCT% instance at "!VSPATH!" ...
        start "" /wait "%VSINST%\setup.exe" uninstall --installPath "!VSPATH!" --passive --norestart
        call :find_vs
        if defined VSINCOMPLETE (echo [e] could not remove the incomplete instance. & exit /b 1)
    )
    if defined VSPATH (
        echo [*] %PRODUCT% found at "!VSPATH!" - modifying ...
        "%~1" modify --installPath "!VSPATH!" --config "%CONFIG%" --passive --wait --norestart %VS_EXTRA%
    ) else (
        echo [*] Installing %PRODUCT% ...
        "%~1" --config "%CONFIG%" --passive --wait --norestart %VS_EXTRA%
    )
    call :check_rc %errorlevel% "%PRODUCT% setup"
    exit /b

:: install_wdk: run the WDK installer (from a layout it uses the local payloads)
:install_wdk
    echo [*] Installing WDK ...
    "%WDK%" /quiet /norestart
    call :check_rc %errorlevel% "WDK setup"
    exit /b

:: layout_wdk: download the full WDK installer payload into <out>\wdk
:layout_wdk
    echo [*] Creating WDK layout in "%OUT%\wdk" ...
    "%WDK%" /layout "%OUT%\wdk" /quiet
    call :check_rc %errorlevel% "WDK layout" || exit /b 1
    if not exist "%OUT%\wdk\wdksetup.exe" copy /y "%WDK%" "%OUT%\wdk\wdksetup.exe" >nul
    exit /b 0

:: install_vsix: copy the WDK's MSBuild integration from the VSIX into the instance
:install_vsix
    call :find_vs
    if not defined VSPATH (echo [e] %PRODUCT% installation not found. & exit /b 1)
    echo [*] Installing WDK MSBuild integration from VSIX into %PRODUCT% ...
    set "X=%TEMP%\wdkvsix_%RANDOM%"
    mkdir "%X%"
    tar -xf "%VSIX%" -C "%X%" || (echo [e] could not extract VSIX. & rmdir /s /q "%X%" & exit /b 1)
    set "SRC="
    if exist "%X%\$MSBuild"    set "SRC=%X%\$MSBuild"
    if exist "%X%\%%24MSBuild" set "SRC=%X%\%%24MSBuild"
    if not defined SRC (echo [e] no $MSBuild folder in VSIX. & rmdir /s /q "%X%" & exit /b 1)
    robocopy "%SRC%" "%VSPATH%\MSBuild" /E /NFL /NDL /NJH /NJS /NP >nul
    if errorlevel 8 (echo [e] copying MSBuild files failed. & rmdir /s /q "%X%" & exit /b 1)
    rmdir /s /q "%X%"
    exit /b 0

:: check_rc: %1 = exit code, %2 = what
:check_rc
    if "%~1"=="0" exit /b 0
    if "%~1"=="3010" (set "REBOOT=1" & exit /b 0)
    echo [e] %~2 failed with exit code %~1
    exit /b 1
