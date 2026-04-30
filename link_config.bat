@echo off
setlocal enabledelayedexpansion

:: 检查管理员权限
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [错误] 创建 Symlink 需要管理员权限，请右键点击此脚本选择“以管理员身份运行”。
    pause
    exit /b
)

echo ============================================
echo      Unity Config 链接管理工具
echo ============================================
echo 当前配置路径: %~dp0
echo.

:menu
echo [1] 创建/更新链接 (Link)
echo [2] 取消现有链接 (Unlink)
echo [3] 退出
set /p opt="请选择操作 [1-3]: "

if "%opt%"=="1" goto link_op
if "%opt%"=="2" goto unlink_op
if "%opt%"=="3" exit /b
goto menu

:link_op
set /p target="请输入目标 Unity/Project 目录路径: "
if not exist "%target%" (
    echo [错误] 找不到目录: %target%
    pause
    goto menu
)

:: 遍历当前目录
for /f "delims=" %%i in ('dir /b /a') do (
    set "filename=%%i"
    
    :: 排除 .git、脚本自身和 AGENTS.md 以外的排除项
    if /i "!filename!" neq ".git" if /i "!filename!" neq "%~nx0" (
        set "src_path=%~dp0%%i"
        set "dest_path=%target%\%%i"
        
        if exist "!dest_path!" (
            echo [跳过] 目标已存在: %%i
        ) else (
            :: 判断是文件还是文件夹
            if exist "!src_path!\" (
                mklink /D "!dest_path!" "!src_path!"
            ) else (
                mklink "!dest_path!" "!src_path!"
            )
        )
    )
)
echo.
echo 链接创建完成！
pause
goto menu

:unlink_op
set /p target="请输入要取消链接的目标目录: "
if not exist "%target%" (
    echo [错误] 找不到目录: %target%
    pause
    goto menu
)

echo 正在清理目标目录中的链接...
for /f "delims=" %%i in ('dir /b /a') do (
    set "filename=%%i"
    if /i "!filename!" neq ".git" if /i "!filename!" neq "%~nx0" (
        set "dest_path=%target%\%%i"
        
        :: 检查目标路径是否存在
        if exist "!dest_path!" (
            :: 核心逻辑：如果是目录链接用 rmdir，文件链接用 del
            fsutil reparsepoint query "!dest_path!" >nul 2>&1
            if %errorLevel% == 0 (
                if exist "!dest_path!\" (
                    rmdir "!dest_path!"
                    echo [已删除目录链] %%i
                ) else (
                    del "!dest_path!"
                    echo [已删除文件链] %%i
                )
            ) else (
                echo [跳过] 并非符号链接: %%i
            )
        )
    )
)
echo.
echo 取消链接完成！
pause
goto menu