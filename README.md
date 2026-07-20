# SimpleMerge - 视频批量混剪工具

一个基于 FFmpeg 的 Windows 批处理（.bat）脚本，用于将多个素材文件夹（如封面、片头、主体内容、下单引导等分段）按配置自动批量组合，生成多个不同排列组合的成品竖屏短视频。

## 功能特点

- 支持任意 2~10 个素材文件夹分段拼接
- 自动检测 NVIDIA GPU（NVENC）硬件加速，没有则自动回退 CPU 转码
- 可固定输出分辨率与帧率（默认 1080x1920 @ 30fps，适合竖屏短视频）
- 支持批量生成多个不同素材组合的视频，数量可配置
- 支持中文路径

## 环境要求

- Windows 系统
- [FFmpeg](https://ffmpeg.org/download.html)（本仓库不包含 FFmpeg 本体，请自行下载）

## 使用方法

1. 下载 FFmpeg（essentials 版即可），解压后文件夹改名为
   `ffmpeg-8.0.1-essentials_build`，与 `SimpleMerge-2.2.bat` 放在同一目录下，
   目录结构大致如下：

   ```
   你的项目文件夹/
   ├── SimpleMerge-2.2.bat
   ├── config.ini
   └── ffmpeg-8.0.1-essentials_build/
       └── bin/
           ├── ffmpeg.exe
           ├── ffprobe.exe
           └── ffplay.exe
   ```

2. 复制 `config.ini.example`，重命名为 `config.ini`，按注释填写你自己的素材
   文件夹路径、输出路径和其他参数。

3. 双击运行 `SimpleMerge-2.2.bat`，脚本会自动检测环境、读取配置并开始批量
   生成视频。

## 配置说明

详见 `config.ini.example` 中的注释，主要参数：

| 参数 | 说明 |
|---|---|
| `TARGET_WIDTH` / `TARGET_HEIGHT` / `TARGET_FPS` | 输出视频规格 |
| `FOLDER_COUNT` | 参与拼接的素材文件夹数量（2-10） |
| `FOLDER_0` ~ `FOLDER_9` | 各段素材文件夹路径，按拼接顺序填写 |
| `OUTPUT` | 输出文件夹路径 |
| `SUFFIX` | 输出文件名后缀 |
| `GENERATE_COUNT` | 生成视频数量（0 表示生成所有组合） |

## 注意事项

- `config.ini` 中通常包含你本地的真实文件路径，已在 `.gitignore` 中排除，
  不会被提交到仓库，请放心配置。
- 本仓库不包含 FFmpeg 可执行文件，需自行下载官方版本，避免版权与体积问题。
