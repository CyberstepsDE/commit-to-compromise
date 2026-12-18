@echo off
rem =============================================================================
rem  setup.cmd - Phase 1 for Windows (cmd / PowerShell). Same as setup.sh.
rem
rem    scripts\setup.cmd
rem
rem  It runs `terraform apply` (creates your storage account), then seed.sh
rem  (uploads Acme's data, mints the token, writes the leaky git history).
rem  seed.sh runs in the Git Bash that ships with Git for Windows.
rem  Run it once, before the hands-on. Takes a minute or two.
rem =============================================================================
setlocal

set "ROOT=%~dp0.."
set "INFRA=%ROOT%\infra"

where terraform >nul 2>&1 || call :die "'terraform' is not installed." || exit /b 1
where az >nul 2>&1 || call :die "'az' is not installed." || exit /b 1
where git >nul 2>&1 || call :die "'git' is not installed. Install Git for Windows." || exit /b 1
call az account show >nul 2>&1 || call :die "Not logged in. Run: az login --use-device-code" || exit /b 1

if not exist "%INFRA%\terraform.tfvars" call :die "Create infra\terraform.tfvars first (copy terraform.tfvars.example and set your prefix)." & exit /b 1

rem Git Bash, not WSL's bash.exe: seed.sh must share this shell's az login.
set "BASH="
for /f "delims=" %%G in ('where git') do if not defined BASH if exist "%%~dpG..\bin\bash.exe" set "BASH=%%~dpG..\bin\bash.exe"
if not defined BASH call :die "Git Bash not found. Install Git for Windows (it includes bash)." & exit /b 1

rem Terraform needs to know which subscription to use.
if not defined ARM_SUBSCRIPTION_ID for /f "delims=" %%S in ('call az account show --query id -o tsv') do set "ARM_SUBSCRIPTION_ID=%%S"

echo ==^> Phase 1: terraform apply
terraform -chdir="%INFRA%" init -input=false || exit /b 1
terraform -chdir="%INFRA%" apply -input=false -auto-approve || exit /b 1

echo ==^> Planting the incident
"%BASH%" "%ROOT%\scripts\seed.sh" || exit /b 1

echo.
echo Done. Your environment is live and the incident is planted.
echo You are the attacker now. Open docs\GUIDE.md and hunt the four flags.
exit /b 0

:die
echo ERROR: %~1 1>&2
exit /b 1
