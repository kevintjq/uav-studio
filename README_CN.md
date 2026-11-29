<p align="center"><img src="assets/icons/uav-studio-128.png" width="96" height="96" alt="UAV Studio 专属图标"></p>
<h1 align="center">UAV Studio</h1>
<p align="center"><strong>All-in-One Robotics Research Studio</strong></p>
<p align="center">从机器人数据回放，到飞行视频剪辑与论文配图。</p>
<p align="center">
  <a href="https://github.com/kevintjq/uav-studio/releases/latest"><img src="https://img.shields.io/github/v/release/kevintjq/uav-studio?label=Release&amp;color=007AFF" alt="最新发行版"></a>
  <a href="https://github.com/kevintjq/uav-studio/releases"><img src="https://img.shields.io/github/downloads/kevintjq/uav-studio/total?label=Downloads&amp;color=34C759" alt="发行版总下载量"></a>
  <a href="https://github.com/kevintjq/uav-studio/actions/workflows/native-windows.yml"><img src="https://img.shields.io/github/actions/workflow/status/kevintjq/uav-studio/native-windows.yml?branch=main&amp;label=Windows%20Build" alt="Windows 构建状态"></a>
  <img src="https://img.shields.io/badge/C%2B%2B-20-00599C" alt="C++20">
  <img src="https://img.shields.io/badge/Qt-6.8%2B-41CD52" alt="Qt 6.8 or newer">
  <img src="https://img.shields.io/badge/Platform-Windows%20x64-0078D4" alt="Windows x64">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue" alt="MIT 许可证"></a>
</p>
<p align="center"><a href="README.md">English</a> · 简体中文</p>
<p align="center"><strong><a href="https://github.com/kevintjq/uav-studio/releases/latest">下载 Windows 正式版 →</a></strong></p>
<p align="center"><a href="#overview">简介</a> · <a href="#features">功能</a> · <a href="#installation">下载安装</a> · <a href="#quick-start">快速开始</a> · <a href="#workspaces">四大工作区</a> · <a href="#gallery">运行截图</a> · <a href="#architecture">架构</a> · <a href="#roadmap">后续计划</a> · <a href="#contact">联系与更新</a></p>

**v1.1.1 — 全局交互体验优化。** 四工作区常用参数前置、上下文属性、中英文 **Ctrl+K** 搜索与参数收藏。见[发行说明](docs/RELEASE_NOTES_v1.1.1.md)。[v1.1.0](https://github.com/kevintjq/uav-studio/releases/tag/v1.1.0) 继续保留用于回退。

<a id="overview"></a>
## 简介

**UAV Studio** 将 ROS 数据回放、实飞视频同步、自由画布和科研图片导出整合到一个 C++ / Qt 桌面应用中。四个工作区覆盖从原始录包到成片、无人机拖影及论文配图的核心流程。

<a id="features"></a>
## 功能

- 检查 ROS1 Topic、Display 和 TF，导入 `.rviz` 配置并安排多个独立机位。
- 按源 PTS 对齐实拍，剪辑片段，编辑图层并添加文字、图片、曲线和速度表。
- 复用共享渲染通路，导出视频、高分辨率单帧、关键帧批次和科研多联图。
- 生成固定机位无人机拖影，独立编辑采样、前景 mask、轨迹与起终点。
- 提供 **Light、Dark、System** 外观；三维场景和导出配色独立设置。

Windows 独立功能不要求 Python、ROS 或 WSL。可选原生 RViz 使用独立 Linux ROS1 宿主；支持的 Display 子集与插件差异见[兼容矩阵](docs/WINDOWS_BACKEND_COMPATIBILITY_CN.md)。

<a id="download"></a>
<a id="installation"></a>
## 下载安装

**[下载 Windows x64 安装包](https://github.com/kevintjq/uav-studio/releases/latest)** · [发行说明](https://github.com/kevintjq/uav-studio/releases)

安装包包含 Qt、OpenCV、FFmpeg/FFprobe 和应用本地 C++ 运行库。Optional Native RViz 包额外携带 Linux 宿主，使用时仍需兼容的外部 ROS/WSL 环境。同产品安装支持关闭应用后安全原位升级，详见[升级指南](docs/WINDOWS_SAFE_UPGRADE_CN.md)。

从源码构建请参考 [CMake 与依赖指南](native/README.md#from-source-build)及 [Windows 构建流程](.github/workflows/native-windows.yml)。需要 C++20、Qt 6.8+、OpenCV 和 FFmpeg 开发库。

<a id="quick-start"></a>
## 快速开始

1. **打开数据。** 载入 ROS1 `.bag` 或 `.uavstudio` 项目，选择实际点云、位姿/TF 与速度 Topic；有 `.rviz` 时直接导入。无数据场景也可编辑。
2. **安排场景。** 设置 Display 属性和 TF 目标，选择相机并添加独立视角；在画布上放置视频、图片、文字与速度表。
3. **对齐并剪辑。** 在 Synchronization 中，分别在 ROS 和视频预览定位同一事件，点击 **Add Anchor**，再用 **Apply Sync** 进入联动播放。一个锚点设置偏移，两个及以上估计线性时钟漂移并显示拟合误差；Video Editor 自动继承映射。裁剪、分割片段，调整图层并检查时间轴。
4. **导出与保存。** 点击相机按钮或按 **Ctrl+Shift+E** 导出图片，也可导出视频。保存 `.uavstudio`，或将项目与引用素材一起打包。
5. **制作拖影。** 在 Trajectory Studio 选择固定机位的短时间区间，框选无人机，检查 mask 并用 Keep/Erase 修边。调整采样、轨迹和端点后导出。

按 **Ctrl+K** 或点击顶部 **Search · 搜索**，用中英文查找功能和参数。选择结果会切换工作区并定位实际控件；点击 **★** 可将其收藏到该工作区 Inspector 顶部。属性分组会记忆展开状态。选择场景对象或画布图层后，右侧自动显示对应属性。

详细控件和 CLI 用法见[操作指南](native/README.md)；时间戳、相机行为与导出限制见[文档索引](docs/README.md)。

<a id="workspaces"></a>
## 四大工作区

| 工作区 | 主要用途 |
| --- | --- |
| **Visualization · 数据可视化** | ROS 回放、Display 属性、`.rviz`、TF 与多机位。 |
| **Synchronization · 编辑与同步** | 素材与字段检查、ROS/视频独立预览、命名锚点对齐与源 PTS 逐帧定位。 |
| **Video Editor · 视频剪辑** | 自由画布、多视角与媒体合成、片段编辑、视频和单帧导出。 |
| **Trajectory Studio · 轨迹图生成** | 无人机前景提取和修边、运动拖影及科研配图。 |

<a id="gallery"></a>
## 运行截图

下方为真实软件空场景界面截图，来源和采集信息见[截图说明](assets/screenshots/README.md)。截图展示亮色与深色主题，不包含科研数据演示素材。

| 亮色主题 | 深色主题 |
| --- | --- |
| ![UAV Studio 亮色空白三维场景](assets/screenshots/empty-scene-light.jpg) | ![UAV Studio 深色空白三维场景](assets/screenshots/empty-scene-dark.jpg) |

<a id="architecture"></a>
## 架构

```mermaid
flowchart LR
    UI[Qt 四工作区] --> Models[C++ 项目与编辑模型]
    Models --> ROS[ROS1 Bag 与 TF]
    Models --> Video[FFmpeg PTS 解码]
    ROS --> Canvas[共享画布与渲染]
    Video --> Canvas
    Canvas --> Export[图片与视频输出]
    UI -. 可选 .-> RViz[独立原生 RViz 宿主]
```

Video Editor 与 Trajectory Studio 共用画布、变换、选择、撤销和渲染基础设施，分别保存编辑状态。Windows OpenGL 渲染器实现明确的显示子集；可选宿主暴露实际安装的 RViz 插件及属性。参见[画布模型](docs/SHARED_CANVAS_MODEL_CN.md)、[PTS 时间定义](docs/PRECISE_VIDEO_SYNC_CN.md)和[逐插件矩阵](docs/RVIZ_COMPATIBILITY_MATRIX_CN.md)。

<a id="roadmap"></a>
## 后续计划

### 核心桌面功能

- [x] 四工作区、持久化 Light/Dark/System 外观和内联设置。
- [x] ROS1 回放、范围明确的 Display/属性、`.rviz`、TF 跟随与多视角。
- [x] 基于 PTS 的视频同步、共享画布、时间轴与项目保存/打包。
- [x] 视频/图片导出和可编辑的固定机位无人机拖影。
- [x] Windows 安装器、桌面图标、更新检查和安全同路径升级。

### 科研与可视化

- [x] v1.1.0：双预览时间同步、锚点拟合及源 PTS 逐帧定位；预览/导出与安全覆盖升级验证。

#### v1.2.0 — 科研数据分析（计划，P0）

- [ ] 多 ROS Bag、多 SLAM/规划结果对比：时间与坐标系对齐、同步轨迹对比及统一实验区间。
- [ ] 基于真实 Ground Truth 的 APE/RPE/RMSE，按适用场景明确 SE(3)/Sim(3)/不对齐选项、单位、时间关联规则及评估区间；无真值时仅标注相对一致性，不宣称绝对精度。
- [ ] 高级曲线与多实验统计：速度、加速度、姿态、高度、误差曲线和轨迹误差着色。
- [ ] 按适用场景支持 CSV/TUM/KITTI 轨迹交换；论文级图表（PDF/SVG/PNG）、比例尺与色带范围控制、实验统计表及报告。

#### v1.3.0 — 高级科研可视化（计划，P1）

- [ ] 高级飞行走廊可视化、自动事件检测与姿态采样。
- [ ] 改进无人机跟踪、前景提取及可编辑拖影合成。
- [ ] 高级论文排版、多联图及扩展实验报告生成。

#### v1.4.0 — 高级渲染与视觉融合（计划，P2）

- [ ] 基于相机内外参、坐标系标定及时间同步的实拍视频 AR 融合。
- [ ] GPU 分块高分辨率输出及进一步渲染优化。
- [ ] 更多 RViz 插件与高级数据源对比，按平台/后端兼容范围和真实数据验证逐步扩展。

### 发行与维护（后续）

- [ ] 应用内可信安装包下载与自动升级回滚。

上述版本划分为暂定路线图，不承诺交付时间。本次仅记录计划，不启动开发。后续采用独立 PR，复用现有 C++/Qt 模块，保留现有四工作区及功能，按批次统一验收发布；独立科研分析工作区可在后续评估。保留必要定向测试及 Windows CI，避免无关重构、重复未受影响的测试及 Gallery 演示图片制作。

已完成核心项对应限定范围的工作流，不代表任意配置均通过。当前不声称支持 ROS2、任意 RViz 插件或纯矢量三维/视频合成；前景遮挡可能需要手动修正。详细证据和未完成项保留在[验收矩阵](docs/REBUILD_ACCEPTANCE_CN.md)与 [v1 范围](docs/V1_CORE_RELEASE_SCOPE_CN.md)。

<a id="contact"></a>
## 联系与更新

<!-- BEGIN PRODUCT METADATA -->
开发者：**kevin** · [jq.tong0610@gmail.com](mailto:jq.tong0610@gmail.com)

源码版本：**1.1.1** · [GitHub](https://github.com/kevintjq/uav-studio) · [问题反馈](https://github.com/kevintjq/uav-studio/issues/new/choose) · [发行与更新](https://github.com/kevintjq/uav-studio/releases) · [更新路线图](#roadmap)
<!-- END PRODUCT METADATA -->

通过 **About → Check for Updates** 可选择异步检查发行版。问题或建议请提交 GitHub Issue，注明版本、后端和复现步骤；不要公开私人录包或敏感实验几何。

<a id="license"></a>
## 许可证

项目源码采用 [MIT 许可证](LICENSE)。依赖保留各自许可，详见[第三方说明](native/installer/THIRD_PARTY.md)。感谢 Qt、ROS/RViz、OGRE、OpenCV、FFmpeg 社区。
