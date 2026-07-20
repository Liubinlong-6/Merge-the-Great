@echo off
setlocal enabledelayedexpansion
cls

echo ========================================
echo  Simple Video Merge Tool - v2.2 (Fixed 30FPS)
echo ========================================
echo.

REM 多实例隔离ID
set "INSTANCE_ID=%TIME:~0,2%%TIME:~3,2%%TIME:~6,2%%TIME:~9,2%"
set "INSTANCE_ID=!INSTANCE_ID: =0!"
set "FFMPEG=%~dp0ffmpeg-8.0.1-essentials_build\bin\ffmpeg.exe"
set "FFPROBE=%~dp0ffmpeg-8.0.1-essentials_build\bin\ffprobe.exe"
set "CONFIG_FILE=%~dp0config.ini"

REM ========================================
REM 环境检查（已修复换行Bug）
REM ========================================
if not exist "!FFMPEG!" (
    echo [ERROR] 未找到 FFmpeg，请确认 ffmpeg-8.0.1-essentials_build 文件夹与脚本在同一目录。
    echo. & pause >nul & exit /b 1
)
if not exist "!CONFIG_FILE!" (
    echo [ERROR] 未找到 config.ini，请先创建配置文件。
    echo. & pause >nul & exit /b 1
)

REM ========================================
REM 检测 GPU 硬件编码支持（NVIDIA NVENC）
REM ========================================
set USE_GPU=0
set "NVENC_BUILDCONF=%TEMP%\smv_buildconf_!INSTANCE_ID!.txt"
set "NVENC_TEST=%TEMP%\smv_nvenc_test_!INSTANCE_ID!.mp4"

"!FFMPEG!" -hide_banner -buildconf 2>nul > "!NVENC_BUILDCONF!"
findstr /i "enable-nvenc" "!NVENC_BUILDCONF!" >nul 2>&1
if !errorlevel! equ 0 (
    "!FFMPEG!" -hide_banner -f lavfi -i color=c=black:s=64x64:r=1 -t 1 -c:v h264_nvenc -y "!NVENC_TEST!" >nul 2>&1
    if exist "!NVENC_TEST!" (
        set USE_GPU=1
        echo [GPU] NVIDIA NVENC 可用，将使用 GPU 加速转码。
    ) else (
        echo [CPU] FFmpeg 支持 NVENC 但驱动不可用，将使用 CPU 转码。
    )
    del "!NVENC_TEST!" 2>nul
) else (
    echo [CPU] 当前 FFmpeg 未编译 NVENC，将使用 CPU 转码。
)
del "!NVENC_BUILDCONF!" 2>nul
echo.

REM ========================================
REM 读取配置
REM ========================================
echo 正在读取配置...
for /f "usebackq tokens=1,* delims==" %%a in ("!CONFIG_FILE!") do (
    set "KEY=%%a"
    set "VAL=%%b"
    for /f "tokens=*" %%x in ("!KEY!") do set "KEY=%%x"
    if not "!KEY:~0,1!"=="#" if not "!KEY!"=="" (
        if "!KEY!"=="FOLDER_COUNT"   set "FOLDER_COUNT=!VAL!"
        if "!KEY!"=="FOLDER_0"       set "FOLDER[0]=!VAL!"
        if "!KEY!"=="FOLDER_1"       set "FOLDER[1]=!VAL!"
        if "!KEY!"=="FOLDER_2"       set "FOLDER[2]=!VAL!"
        if "!KEY!"=="FOLDER_3"       set "FOLDER[3]=!VAL!"
        if "!KEY!"=="FOLDER_4"       set "FOLDER[4]=!VAL!"
        if "!KEY!"=="FOLDER_5"       set "FOLDER[5]=!VAL!"
        if "!KEY!"=="FOLDER_6"       set "FOLDER[6]=!VAL!"
        if "!KEY!"=="FOLDER_7"       set "FOLDER[7]=!VAL!"
        if "!KEY!"=="FOLDER_8"       set "FOLDER[8]=!VAL!"
        if "!KEY!"=="FOLDER_9"       set "FOLDER[9]=!VAL!"
        if "!KEY!"=="OUTPUT"         set "OUTPUT=!VAL!"
        if "!KEY!"=="SUFFIX"         set "SUFFIX=!VAL!"
        if "!KEY!"=="GENERATE_COUNT" set "GENERATE_COUNT=!VAL!"
        if "!KEY!"=="TARGET_WIDTH"   set "CFG_TARGET_WIDTH=!VAL!"
        if "!KEY!"=="TARGET_HEIGHT"  set "CFG_TARGET_HEIGHT=!VAL!"
        if "!KEY!"=="TARGET_FPS"     set "CFG_TARGET_FPS=!VAL!"
    )
)

REM ========================================
REM 校验配置
REM ========================================
if "!FOLDER_COUNT!"=="" (
    echo [ERROR] 未设置 FOLDER_COUNT。
    echo. & pause >nul & exit /b 1
)
set "_CHECK=!FOLDER_COUNT!"
for /f "delims=0123456789" %%x in ("!_CHECK!") do (
    echo [ERROR] FOLDER_COUNT 必须是数字，当前值：!FOLDER_COUNT!
    echo. & pause >nul & exit /b 1
)
if !FOLDER_COUNT! lss 2 (
    echo [ERROR] FOLDER_COUNT 至少为 2，当前值：!FOLDER_COUNT!
    echo. & pause >nul & exit /b 1
)
if !FOLDER_COUNT! gtr 10 (
    echo [ERROR] FOLDER_COUNT 最多为 10，当前值：!FOLDER_COUNT!
    echo. & pause >nul & exit /b 1
)

set /a MAX_INDEX=FOLDER_COUNT-1
set CONFIG_OK=1
echo 正在校验文件夹配置...
for /L %%i in (0,1,!MAX_INDEX!) do (
    if "!FOLDER[%%i]!"=="" (
        echo [ERROR] 缺少 FOLDER_%%i 的配置，请确保 FOLDER_0 到 FOLDER_!MAX_INDEX! 都已填写。
        set CONFIG_OK=0
    ) else if not exist "!FOLDER[%%i]!" (
        echo [ERROR] FOLDER_%%i 路径不存在：!FOLDER[%%i]!
        set CONFIG_OK=0
    ) else (
        echo   [OK] FOLDER_%%i：!FOLDER[%%i]!
    )
)
for /L %%i in (!FOLDER_COUNT!,1,9) do (
    if not "!FOLDER[%%i]!"=="" (
        echo [ERROR] FOLDER_COUNT=!FOLDER_COUNT!，但发现多余配置 FOLDER_%%i：!FOLDER[%%i]!
        echo         请删除多余的 FOLDER_%%i，或将 FOLDER_COUNT 改为对应数量。
        set CONFIG_OK=0
    )
)
if !CONFIG_OK! equ 0 (
    echo. & echo 配置校验失败，请修正后重试。
    echo. & pause >nul & exit /b 1
)

if "!OUTPUT!"==""         set "OUTPUT=output"
if "!SUFFIX!"==""         set "SUFFIX=merged"
if "!GENERATE_COUNT!"=="" set "GENERATE_COUNT=0"

if not exist "!OUTPUT!" mkdir "!OUTPUT!"

echo.
echo 配置摘要：
echo   文件夹数量 : !FOLDER_COUNT!
echo   输出目录   : !OUTPUT!
echo   文件名后缀 : !SUFFIX!
echo   生成数量   : !GENERATE_COUNT! (0=全部)
echo.

REM ========================================
REM 扫描素材 & 分析规格
REM ========================================
echo 正在扫描素材...
echo.

set TOTAL_VIDEOS=0
set NEED_TRANSCODE_COUNT=0
set ALL_SAME=1
set FPS_MISMATCH=0
set FIRST_WIDTH=
set FIRST_HEIGHT=
set FIRST_FPS=
set MIN_WIDTH=99999
set MIN_HEIGHT=99999
set MIN_FPS=99999
set "PROBE_FILE=%TEMP%\smv_probe_!INSTANCE_ID!.txt"

for /L %%i in (0,1,!MAX_INDEX!) do (
    set COUNT[%%i]=0
    set TRANSCODE_COUNT[%%i]=0
    set FILE_IDX=0
    for %%f in ("!FOLDER[%%i]!\*.mp4" "!FOLDER[%%i]!\*.mov" "!FOLDER[%%i]!\*.avi") do (
        if exist "%%f" (
            set /a COUNT[%%i]+=1
            set /a TOTAL_VIDEOS+=1

            REM 修复：每次读取前清空结果变量，防止空文件带来的“变量污染”
            set "PROBE_RESULT="
            "!FFPROBE!" -v error -select_streams v:0 ^
                -show_entries stream=width,height,r_frame_rate ^
                -of csv=s=x:p=0 "%%f" > "!PROBE_FILE!" 2>nul

            set /p PROBE_RESULT=<"!PROBE_FILE!"
            if not "!PROBE_RESULT!"=="" (
                for /f "tokens=1,2,3 delims=x" %%w in ("!PROBE_RESULT!") do (
                    set VID_W=%%w
                    set VID_H=%%x
                    set VID_FPS=%%y

                    if "!FIRST_WIDTH!"=="" (
                        set FIRST_WIDTH=!VID_W!
                        set FIRST_HEIGHT=!VID_H!
                        set FIRST_FPS=!VID_FPS!
                    )
                    if !VID_W! lss !MIN_WIDTH!   set MIN_WIDTH=!VID_W!
                    if !VID_H! lss !MIN_HEIGHT!  set MIN_HEIGHT=!VID_H!
                    
                    REM 修复：增加防除零/空值的安全分母机制
                    for /f "tokens=1,2 delims=/" %%n in ("!VID_FPS!") do (
                        set "DENOM=%%o"
                        if "!DENOM!"=="" set "DENOM=1"
                        if "!DENOM!"=="0" set "DENOM=1"
                        set /a FPS_INT=%%n / !DENOM!
                    )
                    if !FPS_INT! lss !MIN_FPS! set MIN_FPS=!FPS_INT!

                    set FILE_OK=1
                    if not "!CFG_TARGET_WIDTH!"=="" (
                        if not "!VID_W!"=="!CFG_TARGET_WIDTH!"   set FILE_OK=0
                        if not "!VID_H!"=="!CFG_TARGET_HEIGHT!"  set FILE_OK=0
                    )
                    if not "!CFG_TARGET_FPS!"=="" (
                        set "STANDARD_FPS=!CFG_TARGET_FPS!/1"
                        if not "!VID_FPS!"=="!STANDARD_FPS!" (
                            set FILE_OK=0
                            set FPS_MISMATCH=1
                        )
                    )
                    set "FILE_OK[%%i_!FILE_IDX!]=!FILE_OK!"
                    if !FILE_OK! equ 0 (
                        set /a NEED_TRANSCODE_COUNT+=1
                        set /a TRANSCODE_COUNT[%%i]+=1
                    )

                    if not "!VID_W!"=="!FIRST_WIDTH!"   set ALL_SAME=0
                    if not "!VID_H!"=="!FIRST_HEIGHT!"  set ALL_SAME=0
                    if not "!VID_FPS!"=="!FIRST_FPS!"    set ALL_SAME=0
                )
            )
            set /a FILE_IDX+=1
        )
    )
    set /a DISPLAY_NUM=%%i+1
    if !COUNT[%%i]! equ 0 (
        echo   [WARNING] 文件夹 !DISPLAY_NUM! 没有找到视频素材：!FOLDER[%%i]!
    ) else (
        echo   文件夹 !DISPLAY_NUM!：!COUNT[%%i]! 个视频，!TRANSCODE_COUNT[%%i]! 个需要处理
    )
)
del "!PROBE_FILE!" 2>nul

REM 空文件夹检查
for /L %%i in (0,1,!MAX_INDEX!) do (
    if !COUNT[%%i]! equ 0 (
        echo.
        echo [ERROR] 存在空文件夹，请检查素材后重试。
        echo. & pause >nul & exit /b 1
    )
)

REM 计算总组合数
set /a TOTAL=1
for /L %%i in (0,1,!MAX_INDEX!) do set /a TOTAL=TOTAL*COUNT[%%i]

echo.
echo   总素材数 : !TOTAL_VIDEOS!（需转码/预处理 !NEED_TRANSCODE_COUNT! 个）
echo   总组合数 : !TOTAL!
echo.

REM ========================================
REM 选质数
REM ========================================
set PRIME=0
for %%p in (31 37 41 43 47 53 59 61 67 71 73 79 83 89 97 101 103 107 109 113) do (
    if !PRIME! equ 0 (
        set GCD_OK=1
        for /L %%i in (0,1,!MAX_INDEX!) do (
            if !GCD_OK! equ 1 (
                set /a PMOD=%%p %% COUNT[%%i]
                if !PMOD! equ 0 set GCD_OK=0
            )
        )
        if !GCD_OK! equ 1 set PRIME=%%p
    )
)
if !PRIME! equ 0 set PRIME=31
echo   质数步进 : !PRIME!
echo.

REM ========================================
REM 断点续传
REM ========================================
set START_N=0
set START_INDEX=1
set SKIP_EXISTING=0
set "FINGERPRINT_FILE=!OUTPUT!\merge_fingerprint_!SUFFIX!.txt"
set "RECORDS_FILE=!OUTPUT!\merge_records_!SUFFIX!.txt"

if exist "!FINGERPRINT_FILE!" (
    set FP_VALID=1
    for /f "usebackq tokens=1,* delims==" %%a in ("!FINGERPRINT_FILE!") do (
        set "FPK=%%a" & set "FPV=%%b"
        if "!FPK!"=="FOLDER_COUNT" if not "!FPV!"=="!FOLDER_COUNT!" set FP_VALID=0
        if "!FPK!"=="SUFFIX"       if not "!FPV!"=="!SUFFIX!"        set FP_VALID=0
        if "!FPK!"=="TOTAL"        if not "!FPV!"=="!TOTAL!"         set FP_VALID=0
        if "!FPK!"=="PRIME"        if not "!FPV!"=="!PRIME!"         set FP_VALID=0
        for /L %%i in (0,1,!MAX_INDEX!) do (
            if "!FPK!"=="FOLDER_%%i_COUNT" if not "!FPV!"=="!COUNT[%%i]!" set FP_VALID=0
        )
    )

    if !FP_VALID! equ 1 (
        echo 发现上次生成记录：
        set LAST_N=-1 & set LAST_INDEX=0
        if exist "!RECORDS_FILE!" (
            for /f "usebackq tokens=1,2" %%x in ("!RECORDS_FILE!") do (
                if not "%%x"=="#" ( set LAST_N=%%x & set LAST_INDEX=%%y )
            )
            echo   上次已完成 !LAST_INDEX! 个（N=!LAST_N!）
        )
        echo.
        echo   [C] 继续  [R] 重新  [S] 跳过已有文件
        echo.
        set /p MODE_CHOICE="请选择 (C/R/S): "
        if /i "!MODE_CHOICE!"=="C" (
            set /a START_N=!LAST_N!+1
            set /a START_INDEX=!LAST_INDEX!+1
        ) else if /i "!MODE_CHOICE!"=="S" (
            set SKIP_EXISTING=1
        ) else (
            del "!FINGERPRINT_FILE!" 2>nul
            del "!RECORDS_FILE!" 2>nul
            if /i not "!MODE_CHOICE!"=="R" echo 无效选项，从头开始。
        )
        echo.
    ) else (
        echo 配置已变更，历史记录失效，从头开始。
        del "!FINGERPRINT_FILE!" 2>nul
        del "!RECORDS_FILE!" 2>nul
        echo.
    )
)

REM 修正生成数量
set /a REMAINING=TOTAL-START_N
if !REMAINING! leq 0 (
    echo 所有组合已生成完毕，共 !TOTAL! 个。
    echo. & pause >nul & exit /b
)
if !GENERATE_COUNT! equ 0    set GENERATE_COUNT=!REMAINING!
if !GENERATE_COUNT! gtr !REMAINING! (
    echo [WARNING] 剩余 !REMAINING! 个，已自动调整生成数量。
    set GENERATE_COUNT=!REMAINING!
)
if !GENERATE_COUNT! lss 1 (
    echo [ERROR] 生成数量至少为 1。
    echo. & pause >nul & exit /b 1
)

REM ========================================
REM 规格决策（优化：只要配置了目标规格，强制预处理，锁死帧率参数）
REM ========================================
if not "!CFG_TARGET_WIDTH!"=="" if not "!CFG_TARGET_HEIGHT!"=="" (
    set TARGET_WIDTH=!CFG_TARGET_WIDTH!
    set TARGET_HEIGHT=!CFG_TARGET_HEIGHT!
    if not "!CFG_TARGET_FPS!"=="" ( set TARGET_FPS=!CFG_TARGET_FPS! ) else ( set TARGET_FPS=!MIN_FPS! )
    set NEED_CONVERT=1
    echo 目标规格已设定：将统一为 !TARGET_WIDTH!x!TARGET_HEIGHT! @ !TARGET_FPS!fps
) else if !ALL_SAME! equ 1 (
    set TARGET_WIDTH=!FIRST_WIDTH!
    set TARGET_HEIGHT=!FIRST_HEIGHT!
    set TARGET_FPS=!FIRST_FPS!
    set NEED_CONVERT=0
    echo 所有素材规格一致，直接合并。
) else (
    set TARGET_WIDTH=!MIN_WIDTH!
    set TARGET_HEIGHT=!MIN_HEIGHT!
    set TARGET_FPS=!MIN_FPS!
    set NEED_CONVERT=1
    echo 素材规格不一致，将统一为 !TARGET_WIDTH!x!TARGET_HEIGHT! @ !TARGET_FPS!fps
)
echo.

REM ========================================
REM 确认开始
REM ========================================
echo ========================================
echo   即将生成 !GENERATE_COUNT! 个视频
echo   起始序号 : !START_INDEX!
echo   输出目录 : !OUTPUT!
echo ========================================
echo.
set /p CONFIRM="确认开始？(y/n): "
if /i not "!CONFIRM!"=="y" (
    echo 已取消。& echo. & pause >nul & exit /b
)
echo.

REM ========================================
REM 预处理素材（仅转码模式）
REM ========================================
if !NEED_CONVERT! equ 1 (
    set "CONVERT_DIR=!OUTPUT!\.convert_cache_!SUFFIX!"
    set "CACHE_FP=!CONVERT_DIR!\fingerprint.txt"
    set CACHE_VALID=0

    if exist "!CONVERT_DIR!" if exist "!CACHE_FP!" (
        set CACHE_VALID=1
        for /f "usebackq tokens=1,* delims==" %%a in ("!CACHE_FP!") do (
            set "CK=%%a" & set "CV=%%b"
            if "!CK!"=="WIDTH"        if not "!CV!"=="!TARGET_WIDTH!"  set CACHE_VALID=0
            if "!CK!"=="HEIGHT"       if not "!CV!"=="!TARGET_HEIGHT!" set CACHE_VALID=0
            if "!CK!"=="FPS"          if not "!CV!"=="!TARGET_FPS!"    set CACHE_VALID=0
            if "!CK!"=="FOLDER_COUNT" if not "!CV!"=="!FOLDER_COUNT!"  set CACHE_VALID=0
            for /L %%i in (0,1,!MAX_INDEX!) do (
                if "!CK!"=="FOLDER_%%i_COUNT" if not "!CV!"=="!COUNT[%%i]!" set CACHE_VALID=0
            )
        )
    )

    if !CACHE_VALID! equ 1 (
        echo 检测到有效缓存，直接使用。
        echo.
    ) else (
        if exist "!CONVERT_DIR!" rmdir /s /q "!CONVERT_DIR!" 2>nul
        mkdir "!CONVERT_DIR!"

        set CONVERTED_COUNT=0
        set LIGHT_COUNT=0
        set TRANSCODE_FAILED=0
        echo 正在预处理素材（强制 CFR 固定时间戳轴）...
        echo.
        for /L %%i in (0,1,!MAX_INDEX!) do (
            mkdir "!CONVERT_DIR!\%%i"
            set FILE_IDX=0
            for %%f in ("!FOLDER[%%i]!\*.mp4" "!FOLDER[%%i]!\*.mov" "!FOLDER[%%i]!\*.avi") do (
                if exist "%%f" (
                    for /f "delims=" %%q in ("!FILE_IDX!") do (
                        set "CUR_OK=!FILE_OK[%%i_%%q]!"
                    )
                    set "OUT_FILE=!CONVERT_DIR!\%%i\!FILE_IDX!.mp4"
                    set /a TOTAL_PRE=CONVERTED_COUNT+LIGHT_COUNT+1

                    if "!CUR_OK!"=="0" (
                        set /a CONVERTED_COUNT+=1
                        echo   [转码 !CONVERTED_COUNT!/!NEED_TRANSCODE_COUNT!] %%~nxf
                        if !USE_GPU! equ 1 (
                            "!FFMPEG!" -hwaccel cuda -fflags +genpts -i "%%f" ^
                                -vf "fps=!TARGET_FPS!:round=near,scale=!TARGET_WIDTH!:!TARGET_HEIGHT!:force_original_aspect_ratio=decrease,pad=!TARGET_WIDTH!:!TARGET_HEIGHT!:(ow-iw)/2:(oh-ih)/2:black,format=yuv420p,setpts=PTS-STARTPTS" ^
                                -af "asetpts=PTS-STARTPTS" ^
                                -c:v h264_nvenc -preset p4 -rc vbr -cq 20 ^
                                -r !TARGET_FPS! -vsync cfr -video_track_timescale 90000 ^
                                -c:a aac -b:a 128k -y "!OUT_FILE!" 2>nul
                        ) else (
                            "!FFMPEG!" -fflags +genpts -i "%%f" ^
                                -vf "fps=!TARGET_FPS!:round=near,scale=!TARGET_WIDTH!:!TARGET_HEIGHT!:force_original_aspect_ratio=decrease,pad=!TARGET_WIDTH!:!TARGET_HEIGHT!:(ow-iw)/2:(oh-ih)/2:black,format=yuv420p,setpts=PTS-STARTPTS" ^
                                -af "asetpts=PTS-STARTPTS" ^
                                -c:v libx264 -preset fast -crf 20 ^
                                -r !TARGET_FPS! -vsync cfr -video_track_timescale 90000 ^
                                -c:a aac -b:a 128k -y "!OUT_FILE!" 2>nul
                        )
                        if not exist "!OUT_FILE!" (
                            set /a TRANSCODE_FAILED+=1
                            echo   [ERROR] 转码失败：%%~nxf
                        )
                    ) else (
                        set /a LIGHT_COUNT+=1
                        echo   [轻处理 !LIGHT_COUNT!] %%~nxf
                        if !USE_GPU! equ 1 (
                            "!FFMPEG!" -hwaccel cuda -fflags +genpts -i "%%f" ^
                                -vf "fps=!TARGET_FPS!:round=near,format=yuv420p,setpts=PTS-STARTPTS" ^
                                -af "asetpts=PTS-STARTPTS" ^
                                -c:v h264_nvenc -preset p4 -rc vbr -cq 20 ^
                                -r !TARGET_FPS! -vsync cfr -video_track_timescale 90000 ^
                                -c:a aac -b:a 128k -y "!OUT_FILE!" 2>nul
                        ) else (
                            "!FFMPEG!" -fflags +genpts -i "%%f" ^
                                -vf "fps=!TARGET_FPS!:round=near,format=yuv420p,setpts=PTS-STARTPTS" ^
                                -af "asetpts=PTS-STARTPTS" ^
                                -c:v libx264 -preset fast -crf 20 ^
                                -r !TARGET_FPS! -vsync cfr -video_track_timescale 90000 ^
                                -c:a aac -b:a 128k -y "!OUT_FILE!" 2>nul
                        )
                        if not exist "!OUT_FILE!" (
                            echo   [ERROR] 轻处理失败：%%~nxf
                        )
                    )
                    set /a FILE_IDX+=1
                )
            )
        )
        echo.
        if !TRANSCODE_FAILED! gtr 0 (
            echo [WARNING] 预处理完成，但有 !TRANSCODE_FAILED! 个素材处理失败，合并可能报错。
        ) else if !CONVERTED_COUNT! gtr 0 (
            echo 预处理完成：!CONVERTED_COUNT! 个素材已转码，!LIGHT_COUNT! 个已轻处理。
        ) else (
            echo 所有素材均符合规格，已完成轻处理。
        )
        echo.
        (
            echo WIDTH=!TARGET_WIDTH!
            echo HEIGHT=!TARGET_HEIGHT!
            echo FPS=!TARGET_FPS!
            echo FOLDER_COUNT=!FOLDER_COUNT!
            for /L %%i in (0,1,!MAX_INDEX!) do echo FOLDER_%%i_COUNT=!COUNT[%%i]!
        ) > "!CACHE_FP!"
    )
)

REM ========================================
REM 主循环：生成视频
REM ========================================
echo ========================================
echo 开始合并视频（精密二次封装混流轴模式）...
echo ========================================
echo.

set GENERATED=0
set FAILED=0
set /a GCOUNT_M1=GENERATE_COUNT-1
set "TEMP_LIST_GBK=%TEMP%\smv_!INSTANCE_ID!_gbk.txt"
set "TEMP_LIST_UTF8=%TEMP%\smv_!INSTANCE_ID!_utf8.txt"

for /L %%i in (0,1,!GCOUNT_M1!) do (
    set /a N=START_N+%%i
    set /a INDEX=START_INDEX+%%i
    set "OUTNAME=!SUFFIX!-!INDEX!.mp4"
    set SHOULD_PROCESS=1

    if !SKIP_EXISTING! equ 1 (
        if exist "!OUTPUT!\!OUTNAME!" (
            echo [!INDEX!/!GENERATE_COUNT!] 已存在，跳过：!OUTNAME!
            set /a GENERATED+=1
            set SHOULD_PROCESS=0
        )
    )

    if !SHOULD_PROCESS! equ 1 (
        for /L %%j in (0,1,!MAX_INDEX!) do (
            set /a TMP_STEP=N*PRIME+%%j
            set /a IDX[%%j]=TMP_STEP %% COUNT[%%j]
        )

        del "!TEMP_LIST_GBK!" 2>nul
        del "!TEMP_LIST_UTF8!" 2>nul

        if !NEED_CONVERT! equ 0 (
            for /L %%j in (0,1,!MAX_INDEX!) do (
                set CUR_NUM=0
                set FOUND=0
                for %%f in ("!FOLDER[%%j]!\*.mp4" "!FOLDER[%%j]!\*.mov" "!FOLDER[%%j]!\*.avi") do (
                    if exist "%%f" if !FOUND! equ 0 (
                        if !CUR_NUM! equ !IDX[%%j]! (
                            echo file '%%~ff' >> "!TEMP_LIST_GBK!"
                            set FOUND=1
                        )
                        set /a CUR_NUM+=1
                    )
                )
            )
        ) else (
            for /L %%j in (0,1,!MAX_INDEX!) do (
                echo file '!CONVERT_DIR!\%%j\!IDX[%%j]!.mp4' >> "!TEMP_LIST_GBK!"
            )
        )

        powershell -NoProfile -Command "$c = Get-Content -Path '!TEMP_LIST_GBK!' -Encoding Default -Raw; [System.IO.File]::WriteAllText('!TEMP_LIST_UTF8!', $c, (New-Object System.Text.UTF8Encoding($false)))" >nul 2>&1

        REM 优化修复核心：禁止 -c copy 合并，使用高速二次混流转码彻底锁死 CFR 30.00 帧
        if "!TARGET_FPS!"=="" (
            "!FFMPEG!" -f concat -safe 0 -i "!TEMP_LIST_UTF8!" -c copy -y "!OUTPUT!\!OUTNAME!" 2>"%TEMP%\smv_err_!INSTANCE_ID!.log"
        ) else (
            if !USE_GPU! equ 1 (
                "!FFMPEG!" -f concat -safe 0 -fflags +genpts -i "!TEMP_LIST_UTF8!" -c:v h264_nvenc -preset p2 -rc vbr -cq 22 -r !TARGET_FPS! -vsync cfr -video_track_timescale 90000 -c:a aac -b:a 128k -y "!OUTPUT!\!OUTNAME!" 2>"%TEMP%\smv_err_!INSTANCE_ID!.log"
            ) else (
                "!FFMPEG!" -f concat -safe 0 -fflags +genpts -i "!TEMP_LIST_UTF8!" -c:v libx264 -preset superfast -crf 22 -r !TARGET_FPS! -vsync cfr -video_track_timescale 90000 -c:a aac -b:a 128k -y "!OUTPUT!\!OUTNAME!" 2>"%TEMP%\smv_err_!INSTANCE_ID!.log"
            )
        )

        if exist "!OUTPUT!\!OUTNAME!" (
            set /a GENERATED+=1
            set /a DONE_COUNT=%%i+1

            if not exist "!FINGERPRINT_FILE!" (
                (
                    echo FOLDER_COUNT=!FOLDER_COUNT!
                    echo SUFFIX=!SUFFIX!
                    echo PRIME=!PRIME!
                    echo TOTAL=!TOTAL!
                    for /L %%k in (0,1,!MAX_INDEX!) do echo FOLDER_%%k_COUNT=!COUNT[%%k]!
                ) > "!FINGERPRINT_FILE!"
            )
            set "LOG_LINE=!N! !INDEX!"
            for /L %%j in (0,1,!MAX_INDEX!) do set "LOG_LINE=!LOG_LINE! !IDX[%%j]!"
            echo !LOG_LINE! >> "!RECORDS_FILE!"

            set /a PCT=DONE_COUNT*100/GENERATE_COUNT
            echo [!DONE_COUNT!/!GENERATE_COUNT!] [!PCT!%%] 完成：!OUTNAME!
        ) else (
            set /a FAILED+=1
            echo [!INDEX!] 失败：!OUTNAME!
            if !FAILED! equ 1 (
                echo.
                echo [调试] 列表文件内容：
                type "!TEMP_LIST_GBK!" 2>nul
                echo.
                echo [调试] FFmpeg 报错：
                type "%TEMP%\smv_err_!INSTANCE_ID!.log" 2>nul
                echo.
            )
        )
    )
)

REM ========================================
REM 完成汇总 & 清理
REM ========================================
del "!TEMP_LIST_GBK!" 2>nul
del "!TEMP_LIST_UTF8!" 2>nul
del "%TEMP%\smv_probe_!INSTANCE_ID!.txt" 2>nul
del "%TEMP%\smv_err_!INSTANCE_ID!.log" 2>nul

echo.
echo ========================================
echo 全部完成！
echo   成功：!GENERATED! 个
if !FAILED! gtr 0 echo   失败：!FAILED! 个（请检查素材是否损坏）
echo   输出：!OUTPUT!
echo ========================================
echo.

if !NEED_CONVERT! equ 1 if exist "!CONVERT_DIR!" (
    echo 正在清理缓存...
    rmdir /s /q "!CONVERT_DIR!" 2>nul
    echo 缓存已清理。
    echo.
)

echo 按任意键退出...
pause >nul
