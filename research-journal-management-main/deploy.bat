@echo off
REM Research Journal Management - Windows Deployment Script
REM This script helps deploy the application using Docker Compose and Kubernetes

setlocal enabledelayedexpansion

REM Colors (Windows 10+ supports ANSI escape codes)
for /F %%A in ('copy /Z "%~f0" nul') do set "BS=%%A"
echo [32m= Research Journal Management - Windows Deployment =[0m

REM Get current directory
cd /d "%~dp0"

REM Main menu
if "%1"=="" (
    call :showMenu
) else (
    call :runCommand "%1" "%2"
)

exit /b

:showMenu
echo.
echo [36m=== Deployment Options ===[0m
echo.
echo 1. Start Docker Compose (Development)
echo 2. Stop Docker Compose
echo 3. View Docker Compose Status
echo 4. View Docker Compose Logs
echo 5. Start Kubernetes (Minikube)
echo 6. Stop Kubernetes
echo 7. View Kubernetes Status
echo 8. Clean up Everything
echo 9. View Help
echo 0. Exit
echo.
set /p choice="Select option (0-9): "
call :runCommand "!choice!"
exit /b

:runCommand
setlocal
set command=%~1
set param=%~2

if "!command!"=="" goto :showMenu
if "!command!"=="0" exit /b
if "!command!"=="1" call :startDocker & goto :eof
if "!command!"=="2" call :stopDocker & goto :eof
if "!command!"=="3" call :statusDocker & goto :eof
if "!command!"=="4" call :logsDocker "!param!" & goto :eof
if "!command!"=="5" call :startKubernetes & goto :eof
if "!command!"=="6" call :stopKubernetes & goto :eof
if "!command!"=="7" call :statusKubernetes & goto :eof
if "!command!"=="8" call :cleanup & goto :eof
if "!command!"=="9" call :showHelp & goto :eof
echo [31mInvalid option![0m
pause
goto :showMenu
endlocal

:startDocker
echo.
echo [33m[*] Starting Docker Compose services...[0m
docker-compose build || (
    echo [31m[ERROR] Failed to build images. Make sure Docker is running.[0m
    pause
    exit /b 1
)
docker-compose up -d || (
    echo [31m[ERROR] Failed to start services[0m
    pause
    exit /b 1
)
timeout /t 5 /nobreak
echo.
echo [32m[SUCCESS] Services started![0m
echo.
echo [36mService URLs:[0m
echo   Frontend: http://localhost:3000
echo   Backend API: http://localhost:9999
echo   MySQL: localhost:3307
echo.
pause
goto :eof

:stopDocker
echo.
echo [33m[*] Stopping Docker Compose services...[0m
docker-compose down
echo [32m[SUCCESS] Services stopped![0m
pause
goto :eof

:statusDocker
echo.
echo [33m[*] Docker Compose Status:[0m
docker-compose ps
echo.
pause
goto :eof

:logsDocker
setlocal
set service=%~1
echo.
echo [33m[*] Viewing Docker Compose logs...[0m
if "!service!"=="" (
    echo [36m[INFO] Showing logs for all services[0m
    docker-compose logs -f
) else (
    echo [36m[INFO] Showing logs for: !service![0m
    docker-compose logs -f "!service!"
)
endlocal
goto :eof

:startKubernetes
echo.
echo [33m[*] Starting Kubernetes deployment...[0m
echo.
echo Checking prerequisites...
where kubectl >nul 2>&1 || (
    echo [31m[ERROR] kubectl not found. Please install kubectl first.[0m
    echo Visit: https://kubernetes.io/docs/tasks/tools/
    pause
    exit /b 1
)
where minikube >nul 2>&1 || (
    echo [31m[ERROR] Minikube not found. Please install Minikube first.[0m
    echo Visit: https://minikube.sigs.k8s.io/
    pause
    exit /b 1
)
echo [32m[OK] kubectl and Minikube found[0m
echo.
echo [33m[*] Starting Minikube...[0m
minikube start --driver=docker --memory=4096 --cpus=2
if !errorlevel! equ 0 (
    echo [32m[OK] Minikube started[0m
) else (
    echo [31m[ERROR] Failed to start Minikube[0m
    pause
    exit /b 1
)
echo.
echo [33m[*] Loading Docker images...[0m
docker images | find "researchjournalmanagement-backend" >nul
if !errorlevel! equ 0 (
    echo [36m[INFO] Loading backend image...[0m
    minikube image load researchjournalmanagement-backend:latest
) else (
    echo [31m[WARNING] Backend image not found. Build it first![0m
)
docker images | find "researchjournalmanagement-frontend" >nul
if !errorlevel! equ 0 (
    echo [36m[INFO] Loading frontend image...[0m
    minikube image load researchjournalmanagement-frontend:latest
) else (
    echo [31m[WARNING] Frontend image not found. Build it first![0m
)
echo.
echo [33m[*] Creating Kubernetes namespace...[0m
kubectl create namespace research-journal --dry-run=client -o yaml | kubectl apply -f -
echo [32m[OK] Namespace created[0m
echo.
echo [33m[*] Creating secrets...[0m
kubectl create secret generic mysql-secret ^
    --from-literal=MYSQL_ROOT_PASSWORD=root123 ^
    --from-literal=MYSQL_USER=journal_user ^
    --from-literal=MYSQL_PASSWORD=journal_password ^
    -n research-journal ^
    --dry-run=client -o yaml | kubectl apply -f -
echo [32m[OK] Secrets created[0m
echo.
echo [33m[*] Applying Kubernetes manifests...[0m
if exist "k8s\mysql-deployment-enhanced.yml" (
    echo [36m[INFO] Applying enhanced MySQL manifest[0m
    kubectl apply -f k8s\mysql-deployment-enhanced.yml
) else (
    echo [36m[INFO] Applying MySQL manifest[0m
    kubectl apply -f k8s\mysql-deployment.yml
)
if exist "k8s\backend-deployment-enhanced.yml" (
    echo [36m[INFO] Applying enhanced Backend manifest[0m
    kubectl apply -f k8s\backend-deployment-enhanced.yml
) else (
    echo [36m[INFO] Applying Backend manifest[0m
    kubectl apply -f k8s\backend-deployment.yml
)
if exist "k8s\frontend-deployment-enhanced.yml" (
    echo [36m[INFO] Applying enhanced Frontend manifest[0m
    kubectl apply -f k8s\frontend-deployment-enhanced.yml
) else (
    echo [36m[INFO] Applying Frontend manifest[0m
    kubectl apply -f k8s\frontend-deployment.yml
)
echo [32m[OK] Manifests applied[0m
echo.
echo [33m[*] Waiting for deployments to be ready (this may take 2-3 minutes)...[0m
kubectl wait --for=condition=ready pod -l app=mysql --timeout=300s -n research-journal 2>nul
kubectl wait --for=condition=ready pod -l app=backend --timeout=300s -n research-journal 2>nul
kubectl wait --for=condition=ready pod -l app=frontend --timeout=300s -n research-journal 2>nul
echo [32m[OK] Deployments ready![0m
echo.
echo [36mAccess your application:[0m
echo   Frontend: kubectl port-forward -n research-journal svc/frontend 3000:80
echo   Backend: kubectl port-forward -n research-journal svc/backend 8080:8080
echo.
echo Then visit: http://localhost:3000
echo.
pause
goto :eof

:statusKubernetes
echo.
echo [33m[*] Kubernetes Status:[0m
echo.
echo [36mPods:[0m
kubectl get pods -n research-journal -o wide 2>nul || (
    echo [31m[WARNING] Could not get pods. Make sure Kubernetes is running.[0m
)
echo.
echo [36mServices:[0m
kubectl get services -n research-journal -o wide 2>nul || echo [31m[WARNING] Could not get services.[0m
echo.
echo [36mDeployments:[0m
kubectl get deployments -n research-journal 2>nul || echo [31m[WARNING] Could not get deployments.[0m
echo.
pause
goto :eof

:cleanup
echo.
echo [33m[*] Cleanup Options:[0m
echo.
echo 1. Stop Docker Compose (keep volumes)
echo 2. Clean Docker Compose (remove volumes)
echo 3. Delete Kubernetes namespace
echo 4. Delete Minikube
echo 5. Full cleanup (all of the above)
echo 0. Cancel
echo.
set /p clean_choice="Select option (0-5): "
if "!clean_choice!"=="0" goto :eof
if "!clean_choice!"=="1" (
    echo [33m[*] Stopping Docker Compose...[0m
    docker-compose down
    echo [32m[OK] Docker Compose stopped[0m
)
if "!clean_choice!"=="2" (
    echo [33m[*] Cleaning Docker Compose (removing volumes)...[0m
    docker-compose down -v
    echo [32m[OK] Docker Compose cleaned[0m
)
if "!clean_choice!"=="3" (
    echo [33m[*] Deleting Kubernetes namespace...[0m
    kubectl delete namespace research-journal --ignore-not-found=true
    echo [32m[OK] Kubernetes namespace deleted[0m
)
if "!clean_choice!"=="4" (
    echo [33m[*] Deleting Minikube...[0m
    minikube delete
    echo [32m[OK] Minikube deleted[0m
)
if "!clean_choice!"=="5" (
    echo [33m[*] Performing full cleanup...[0m
    docker-compose down -v
    kubectl delete namespace research-journal --ignore-not-found=true 2>nul
    minikube delete
    echo [32m[OK] Full cleanup complete[0m
)
echo.
pause
goto :eof

:showHelp
echo.
echo [36m=== Help and Usage ===[0m
echo.
echo [32mQuick Start (Development):[0m
echo   1. Install Docker Desktop (includes Docker Compose)
echo   2. Run: deploy.bat 1 (Start Docker Compose)
echo   3. Visit: http://localhost:3000
echo.
echo [32mQuick Start (Kubernetes):[0m
echo   1. Install Docker Desktop, kubectl, and Minikube
echo   2. Run: deploy.bat 5 (Start Kubernetes)
echo   3. Run: kubectl port-forward -n research-journal svc/frontend 3000:80
echo   4. Visit: http://localhost:3000
echo.
echo [32mService Details:[0m
echo   Frontend: React + Vite (port 3000)
echo   Backend: Spring Boot (port 9999 in Compose, 8080 in K8s)
echo   Database: MySQL 8.0 (port 3307 in Compose, internal in K8s)
echo.
echo [32mUseful Commands:[0m
echo   docker-compose ps         - Show container status
echo   docker-compose logs       - View container logs
echo   kubectl get pods          - Show pod status
echo   kubectl logs [pod]        - View pod logs
echo   kubectl exec [pod] -- sh  - Access pod shell
echo.
echo [32mRequired Downloads:[0m
echo   - Docker Desktop: https://www.docker.com/products/docker-desktop
echo   - kubectl: https://kubernetes.io/docs/tasks/tools/
echo   - Minikube: https://minikube.sigs.k8s.io/
echo.
echo [32mDocumentation:[0m
echo   - DEPLOYMENT_GUIDE.md (Quick start)
echo   - PRODUCTION_DEPLOYMENT.md (Comprehensive guide)
echo   - DEPLOYMENT_FILES_SUMMARY.md (Files overview)
echo.
pause
goto :eof
