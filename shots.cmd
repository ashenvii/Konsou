@echo off
rem Renders screen states to PNG files in renders\ with no window. Adds Flutter to the path for this run if it is not there.
where flutter >nul 2>nul || set "PATH=C:\src\flutter\bin;%PATH%"
dart run tool\shots.dart %*
