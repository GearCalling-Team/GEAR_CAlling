@echo off
setlocal
pushd "%~dp0" || exit /b 1
where npm.cmd >nul 2>&1
if errorlevel 1 (
  echo Install Node.js 24 with npm first.
  goto failed
)
if not exist "node_modules\express\package.json" (
  call npm.cmd ci --ignore-scripts
  if errorlevel 1 goto failed
)
call npm.cmd run local
if errorlevel 1 goto failed
popd
timeout /t 8 >nul
exit /b 0
:failed
echo Local check failed. See details above.
popd
timeout /t 8 >nul
exit /b 1
