@setlocal ENABLEDELAYEDEXPANSION

@rem This script batch removes driver components listed in assets\components_to_delete.txt
@rem It is much more performant than calling deluadcomponent.cmd for each component individually.

@rem Ensure the temporary list of drivers to delete is cleared.
@if exist assets\drivers_to_delete.txt del assets\drivers_to_delete.txt

@rem Get a list of all installed drivers ONCE and store it in a temporary file.
@pnputil /enum-drivers > assets\all_drivers.txt

@set current_published_name=
@FOR /F "tokens=1,* delims=:" %%a IN (assets\all_drivers.txt) DO (
    @set "line_key=%%a"
    @set "line_val=%%b"

    @rem Trim leading spaces from the value part of the line.
    @FOR /F "tokens=* delims= " %%t IN ("!line_val!") DO @set line_val=%%t

    @rem Keep track of the most recently seen "Published name".
    @IF /I "!line_key!"=="Published name" (
        @set "current_published_name=!line_val!"
    )

    @rem When an "Original name" is found, check if it's in our list of components to delete.
    @IF /I "!line_key!"=="Original name" (
        @set "current_original_name=!line_val!"

        @rem Check if this driver's original name matches any in the list.
        @findstr /I /X /C:"!current_original_name!" "assets\components_to_delete.txt" >nul 2>&1
        @if !errorlevel! equ 0 (
            @echo Found component to remove: !current_original_name! (^<oem^> = !current_published_name!)
            @echo !current_published_name! >> assets\drivers_to_delete.txt
        )
    )
)

@echo.
@echo Removing identified driver components...
@echo.
@if exist assets\drivers_to_delete.txt (
    @FOR /F "tokens=*" %%d IN (assets\drivers_to_delete.txt) DO (
        @set driver_to_delete=%%d
        @echo Removing !driver_to_delete!...
        @pnputil /delete-driver !driver_to_delete! /force /norestart /uninstall
        @echo.
    )
) ELSE (
    @echo No matching components found to remove.
    @echo.
)


@rem Clean up temporary files.
@del assets\all_drivers.txt
@if exist assets\drivers_to_delete.txt del assets\drivers_to_delete.txt

@endlocal
