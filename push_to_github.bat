@echo off
setlocal
title TapIn - upload to GitHub
cd /d "%~dp0"
echo.
echo === TapIn: upload to https://github.com/07402759-albert/TapIn ===
echo Folder: %CD%
echo.

git --version >nul 2>&1
if errorlevel 1 (
  echo Git is not installed. Install it from https://git-scm.com then run this again.
  pause
  exit /b 1
)

if not exist ".git" (
  git init -b main
)

rem Keep this helper script out of the repository.
findstr /x /c:"push_to_github.bat" ".git\info\exclude" >nul 2>&1 || echo push_to_github.bat>> ".git\info\exclude"

rem Make sure Git knows who is committing.
set "GNAME="
for /f "delims=" %%i in ('git config user.name') do set "GNAME=%%i"
if not defined GNAME (
  git config user.name "Mark Albert Mestiola"
)
set "GEMAIL="
for /f "delims=" %%i in ('git config user.email') do set "GEMAIL=%%i"
if not defined GEMAIL (
  echo Git does not know your email yet.
  set /p "GEMAIL=Type the email of your GitHub account, then press Enter: "
)
for /f "delims=" %%i in ('git config user.email') do set "HAVEMAIL=%%i"
if not defined HAVEMAIL git config user.email "%GEMAIL%"

echo.
echo Committing as:
git config user.name
git config user.email
echo.

git add .
git commit -m "Initial commit: TapIn QR attendance app (Flutter + Firebase)"
git branch -M main

git remote remove origin >nul 2>&1
git remote add origin https://github.com/07402759-albert/TapIn.git

echo.
echo Pushing to GitHub. If a browser window opens, sign in to GitHub and click Authorize.
echo.
git push -u origin main
if errorlevel 1 (
  echo.
  echo The GitHub repo already has files. Merging them in, then pushing again...
  git pull origin main --allow-unrelated-histories --no-edit
  git push -u origin main
)

echo.
if errorlevel 1 (
  echo *** Upload FAILED. Read the message above. ***
) else (
  echo *** DONE. Your project is on https://github.com/07402759-albert/TapIn ***
)
echo.
git log --oneline -3
echo.
pause
