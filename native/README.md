# UAV Studio 使用与构建指南

[English product page](../README.md) · [中文产品介绍](../README_CN.md)

UAV Studio 是 C++20 / Qt6 桌面应用。Windows 安装包包含 Qt、OpenCV、FFmpeg/FFprobe 和应用本地 C++ 运行库；独立功能不要求 Python、ROS 或 WSL。可选 Linux 原生 RViz 宿主需要外部 ROS1 环境，能力边界见[Windows/后端说明](../docs/WINDOWS_BACKEND_COMPATIBILITY_CN.md)和[逐插件矩阵](../docs/RVIZ_COMPATIBILITY_MATRIX_CN.md)。

## 安装、更新与项目

从 GitHub Releases 下载 Windows x64 安装器，通过桌面快捷方式启动。程序位于安装目录的 `app/uav-studio.exe`，命令行入口为同目录的 `uav-studio-cli.exe`。

同一产品、可信路径的安装支持原位升级。先关闭应用，再运行新安装器；完整旧程序目录保留在独立备份，新载荷按清单验证后整体替换。任意占用目录不会被自动信任。文件保全、旧版识别和恢复边界见[安全升级指南](../docs/WINDOWS_SAFE_UPGRADE_CN.md)。**About → Check for Updates** 异步检查发行版，不阻塞编辑；安装器下载由用户在发行页面完成。

项目统一使用 **`.uavstudio`**。打开、保存、另存和打包使用相同格式；已有 UAV Studio version 1 项目继续读取。旧 `.slamfpv` 格式不再作为导入入口。个人项目应保存在工作目录，避免放进程序的 `app` 载荷目录。

「另存为」重新计算素材相对路径。「打包项目」把引用的录包、视频、图片和外参复制到新目录，入口为 `project.uavstudio`；搬迁后从该入口打开。打包前确认目标磁盘容量，原素材保持只读。项目恢复和元素生命周期见[验收记录](../docs/ELEMENT_LIFECYCLE_ACCEPTANCE_CN.md)。

## 四个工作区

| 工作区 | 操作重点 |
| --- | --- |
| Visualization | ROS1 录包、Displays/Groups、属性、`.rviz`、TF 与独立机位 |
| Synchronization | 素材、Topic/字段、速度与曲线、裁剪及时间锚点 |
| Video Editor | 自由画布、图层、变换、时间轴、视频与单帧导出 |
| Trajectory Studio | 固定机位无人机前景、采样、修边、拖影与科研配图 |

顶部 **Appearance** 提供 Light、Dark、System，并保存用户偏好。切换外观保留已加载数据、场景和编辑状态。三维背景、速度表输出方案和图片/视频配色独立设置。常规设置在 Inspector 内联编辑；浮动时间轴由用户主动打开。

### 录包、Display 与视角

1. 通过 **Data** 打开 ROS1 `.bag`，或先在无数据 Grid/Axes 场景配置显示。支持无压缩、BZ2 和 LZ4；每块最多 256 MiB，选定点云话题最多 1600 万有效点，不自动降采样。
2. 选择实际 PointCloud2、Odometry/TF、速度和当前扫描话题。Topic/TF 下拉框支持搜索；TF Frame 来自实际数据，缺少变换时显示诊断。更改主要数据话题或 Fixed Frame 可能重新加载录包。
3. 导入 `.rviz`，检查显示树、属性和状态。未支持的 Class/属性保留以供往返，但不因此获得渲染支持。独立后端实现明确的 C++ 显示子集；原生后端使用安装环境中的实际 RViz 插件。
4. 选择地图总览、跟随或 FPV，配置 Target Frame 和位置/航向/完整姿态跟随。可添加多个同预设机位，分别编辑大小、位置、显隐和叠加内容。独立后端还提供滞后、平滑和光学轴设置；原生相机遵循其插件属性。

独立主视口左键旋转，中键或 Shift 拖动平移，右键拖动或滚轮缩放；附加视角右键/中键用于平移。原生 RViz 遵循当前原生相机工具。机位和布局随项目保存。参见[共享画布模型](../docs/SHARED_CANVAS_MODEL_CN.md)和[原生 RViz 指南](../docs/NATIVE_RVIZ_BACKEND_CN.md)。

### 视频同步与时间轴

导入实拍后设置视频入点、出点和偏移。在回放和实拍的同一事件设置锚点 1，第二个共同事件可校正线性时钟漂移。不同实验的素材不应当作已同步数据。精确时间定义见[PTS 同步说明](../docs/PRECISE_VIDEO_SYNC_CN.md)。

预览和导出共用 FFmpeg 解码路径，依据整数 PTS 和有理数时基选择源帧，支持非零源起点、变帧率和 B 帧。连续预览可能暂时显示已完成的稍早帧；导出重新解码准确时间和完整质量数据。

时间轴提供完整、紧凑、迷你和浮动模式。视频轨道支持裁剪、分割、保留区间、片段移动、静音及撤销/重做；图片、文字、速度表和视角可编辑显示区间与关键帧。Video Editor 与 Trajectory Studio 复用共享画布，分别保存工作区编辑状态。

### 图片与视频导出

预览右上角相机入口或 **Ctrl+Shift+E** 打开单帧导出。按当前播放头导出完整画布、选中视角/图层、全部独立视角或关键帧批次；设置分辨率、宽高比、DPI、背景和叠加项。编辑边框、控制点和时间轴界面不进入输出。

支持 PNG、JPG、TIFF、PDF、SVG。当前单边上限 8192、总计 4000 万像素，尚无 GPU 分块；透明背景受场景后端能力限制。适用轨迹、文字、端点和科研图形保留矢量；视频、点云和原生场景嵌入位图，完整三维合成不能称为纯矢量。

批量可使用手动时间、区间、事件和采样序号，并生成多联图、子图字母和实验时间。采样序号/FPS 网格不等同原始 PTS。清单记录设置、时间、视角和完成/失败/取消状态；当前最多 1000 张。Trajectory Studio 的拆分视角/图层和完整科研事件支持仍有边界，见[核心范围](../docs/V1_CORE_RELEASE_SCOPE_CN.md)。

视频默认 1080p/60fps，支持最高 3840×2160、速度和音轨设置，复用完整质量点云/视频/图层合成。导出配色独立于应用主题。导出期间可取消；结束后恢复播放头与播放状态。FFmpeg/FFprobe 随 Windows 包提供。

### 无人机拖影

在 Trajectory Studio 打开固定机位视频，先选择短的开始/结束区间，框选无人机并生成。检查源画面、mask 和前景，用 **Keep/Erase** 修正边缘；遮挡部分不会自动重建。

可按间隔、数量或手动采样，多选缩略图，调整单帧透明度并排除重叠/遮挡帧。轨迹线、前景帧和起终点分别编辑；修改样式复用提取缓存。自动间距是图像距离，不代表物理距离。保存项目后恢复编辑，重新准备已保存的短范围素材。

<a id="from-source-build"></a>
## 从源码构建

需要 CMake 3.22+、C++20 编译器、Qt 6.8+（Multimedia、SVG、TIFF/qtimageformats）、OpenCV 4.8+（tracking、videoio）、BZip2、LZ4、yaml-cpp 和共享 FFmpeg 开发包。Windows 用 `FFmpeg_ROOT` 指向含 `include/lib/bin` 的目录，构建与部署必须使用同一 ABI；生成安装器还需要 NSIS。依赖版本和完整命令以[Windows CI 配方](../.github/workflows/native-windows.yml)为准。

```sh
cmake -S native -B build-native -DCMAKE_BUILD_TYPE=Release
cmake --build build-native --config Release --parallel
ctest --test-dir build-native -C Release --output-on-failure
```

Windows 打包先用 `cmake --install` 放入新的 staging，再调用 `native/installer/package.ps1`。入口拒绝旧部署目录、测试程序、素材和残余 codec；部署中断后使用新的 staging。可选 RViz host 按独立 profile 打包，不把 ROS/Qt5/OGRE 链入 Qt6 主程序。五个 `tools/rviz-validation/` Python 脚本仅供开发验证，不参与正式构建、打包或应用运行。

## 命令行

```sh
uav-studio-cli inspect recording.bag
uav-studio-cli export project.uavstudio --start 1.5 --output still.png
uav-studio-cli export project.uavstudio --start 1.5 --seconds 4 --output flight.mp4
uav-studio-cli bag recording.bag --start 0 --seconds 3 --output preview.mp4
uav-studio-cli rviz-roundtrip original.rviz --output restored.rviz
```

`inspect` 输出 Topic 类型、消息数量、录制区间和 TF 关系。导出复用桌面渲染，可能打开渲染窗口；时间单位为回放秒，速度和音轨读取项目设置。`rviz-roundtrip` 经项目保存重开核对配置，不等同渲染兼容性验收，且拒绝覆盖输入文件。

## 文档与边界

- [完整验收矩阵](../docs/REBUILD_ACCEPTANCE_CN.md)：真实 GUI、数据和回归夹具分别记录，未测不记为通过。
- [v1 核心范围](../docs/V1_CORE_RELEASE_SCOPE_CN.md)与[RViz 生态范围](../docs/V1_RVIZ_ECOSYSTEM_SCOPE_CN.md)：当前发行及后续科研工作。
- [更新与升级要求](../docs/RELEASE_UPDATE_REQUIREMENTS_CN.md)、[安全升级指南](../docs/WINDOWS_SAFE_UPGRADE_CN.md)。
- [第三方许可](installer/THIRD_PARTY.md)和[MIT 许可证](../LICENSE)。

ROS2、任意 RViz 插件全兼容、GPU 分块及高级 AR/科研分析不属于当前完整能力。逐插件、数据和输出边界以详细矩阵为准。
