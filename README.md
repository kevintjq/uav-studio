<p align="center"><img src="assets/icons/uav-studio-128.png" width="96" height="96" alt="UAV Studio icon"></p>
<h1 align="center">UAV Studio</h1>
<p align="center"><strong>All-in-One Robotics Research Studio</strong></p>
<p align="center">Replay robotics data. Edit flight stories. Create publication figures.</p>
<p align="center">
  <a href="https://github.com/kevintjq/uav-studio/releases/latest"><img src="https://img.shields.io/github/v/release/kevintjq/uav-studio?label=Release&amp;color=007AFF" alt="Latest release"></a>
  <a href="https://github.com/kevintjq/uav-studio/releases"><img src="https://img.shields.io/github/downloads/kevintjq/uav-studio/total?label=Downloads&amp;color=34C759" alt="Total release downloads"></a>
  <a href="https://github.com/kevintjq/uav-studio/actions/workflows/native-windows.yml"><img src="https://img.shields.io/github/actions/workflow/status/kevintjq/uav-studio/native-windows.yml?branch=main&amp;label=Windows%20Build" alt="Windows build status"></a>
  <img src="https://img.shields.io/badge/C%2B%2B-20-00599C" alt="C++20">
  <img src="https://img.shields.io/badge/Qt-6.8%2B-41CD52" alt="Qt 6.8 or newer">
  <img src="https://img.shields.io/badge/Platform-Windows%20x64-0078D4" alt="Windows x64">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue" alt="MIT license"></a>
</p>
<p align="center">English · <a href="README_CN.md">简体中文</a></p>
<p align="center"><strong><a href="https://github.com/kevintjq/uav-studio/releases/latest">Download the Windows release →</a></strong></p>
<p align="center"><a href="#overview">Overview</a> · <a href="#features">Features</a> · <a href="#installation">Installation</a> · <a href="#quick-start">Quick Start</a> · <a href="#workspaces">Workspaces</a> · <a href="#gallery">Gallery</a> · <a href="#architecture">Architecture</a> · <a href="#roadmap">Roadmap</a> · <a href="#contact">Contact</a></p>

**v1.1.1 — UI/UX Navigation.** Contextual controls, bilingual **Ctrl+K** search and pinned parameters across the four workspaces. [Release notes](docs/RELEASE_NOTES_v1.1.1.md). [v1.1.0](https://github.com/kevintjq/uav-studio/releases/tag/v1.1.0) remains available for rollback.

<a id="overview"></a>
## Overview

**UAV Studio** brings ROS replay, synchronized flight footage, a free editing canvas and scientific image export into one C++ / Qt desktop application. Four focused workspaces take you from raw recordings to an edited video or UAV motion composite.

<a id="features"></a>
## Features

- Inspect ROS1 Topics, Displays and TF; import `.rviz` configurations and arrange independent camera views.
- Align footage using source PTS, trim clips, edit layers and add text, images, curves and speed gauges.
- Export videos, high-resolution frames, keyframe batches and publication panels through shared rendering paths.
- Build fixed-camera UAV trails with editable sampling, foreground masks, trajectories and endpoints.
- Work in **Light, Dark or System** appearance. Scene and export colors remain independently controlled.

Windows standalone features run without Python, ROS or WSL. Optional native RViz uses a separate Linux ROS1 host. Supported Display subsets and plugin differences are documented in the [compatibility matrix](docs/WINDOWS_BACKEND_COMPATIBILITY_CN.md).

<a id="download"></a>
<a id="installation"></a>
## Installation

**[Download for Windows x64](https://github.com/kevintjq/uav-studio/releases/latest)** · [Release notes](https://github.com/kevintjq/uav-studio/releases)

The installer includes Qt, OpenCV, FFmpeg/FFprobe and the app-local C++ runtime. The Optional Native RViz package also carries the Linux host; using it requires a compatible external ROS/WSL environment. Same-product installations support safe in-place upgrades after closing the application; see the [upgrade guide](docs/WINDOWS_SAFE_UPGRADE_CN.md).

To build from source, follow the [CMake/dependency guide](native/README.md#from-source-build) and the [Windows build workflow](.github/workflows/native-windows.yml). C++20, Qt 6.8+, OpenCV and FFmpeg development libraries are required.

<a id="quick-start"></a>
## Quick Start

1. **Open your data.** Load a ROS1 `.bag` or `.uavstudio` project. Choose the actual point-cloud, pose/TF and speed Topics, then import `.rviz` if available. An empty scene is also editable.
2. **Arrange the scene.** Configure Displays and TF targets, choose cameras and add independent views. Place video, image, text and gauge layers on the canvas.
3. **Align and edit.** In Synchronization, locate the same event independently in the ROS and video previews, select **Add Anchor**, then **Apply Sync** for linked playback. One anchor sets the offset; two or more estimate linear clock drift and show fitting error. Video Editor inherits the mapping. Trim and split clips, adjust layers and review the timeline.
4. **Export and save.** Use the camera button or **Ctrl+Shift+E** for stills, or export a video. Save `.uavstudio`, or package the project with its referenced media.
5. **Create a motion composite.** In Trajectory Studio, choose a short fixed-camera interval, select the UAV, inspect the mask and correct it with Keep/Erase. Adjust samples, trail and endpoints, then export.

Press **Ctrl+K** or click **Search** to find a feature or parameter in English or Chinese. Choose a result to open its workspace and reveal the actual control; use **★** to pin it at the top of that workspace's Inspector. Property groups remember their expanded state. Select a scene object or canvas layer to show its contextual properties.

See the [operation and CLI guide](native/README.md) for detailed controls and the [documentation index](docs/README.md) for timestamps, camera behavior and export limits.

<a id="workspaces"></a>
## Workspaces

| Workspace | Your work |
| --- | --- |
| **Visualization** | Replay ROS data; edit Display properties, `.rviz`, TF and multiple camera views. |
| **Synchronization** | Inspect sources and fields; align independent ROS/video previews with named anchors and source-PTS frame steps. |
| **Video Editor** | Compose views and media on a free canvas; edit clips and export video or frames. |
| **Trajectory Studio** | Extract and correct UAV foregrounds; compose motion trails and research figures. |

<a id="gallery"></a>
## Gallery

Actual desktop captures are documented in [Gallery notes](assets/screenshots/README.md). The images below show the real empty-scene interface in Light and Dark appearance; they are not research-data demonstrations.

| Light appearance | Dark appearance |
| --- | --- |
| ![UAV Studio empty 3D scene in Light appearance](assets/screenshots/empty-scene-light.jpg) | ![UAV Studio empty 3D scene in Dark appearance](assets/screenshots/empty-scene-dark.jpg) |

<a id="architecture"></a>
## Architecture

```mermaid
flowchart LR
    UI[Qt workspaces] --> Models[C++ project and edit models]
    Models --> ROS[ROS1 bag and TF]
    Models --> Video[FFmpeg PTS decoder]
    ROS --> Canvas[Shared canvas and rendering]
    Video --> Canvas
    Canvas --> Export[Images and videos]
    UI -. optional .-> RViz[Separate native RViz host]
```

Video Editor and Trajectory Studio share canvas, transforms, selection, undo and render infrastructure while preserving separate editing states. The Windows OpenGL renderer implements a defined subset; the optional host exposes actual installed RViz plugins and properties. See the [canvas model](docs/SHARED_CANVAS_MODEL_CN.md), [PTS timing](docs/PRECISE_VIDEO_SYNC_CN.md) and [per-plugin RViz matrix](docs/RVIZ_COMPATIBILITY_MATRIX_CN.md).

<a id="roadmap"></a>
## Roadmap

### Core desktop

- [x] Four workspaces, persistent Light/Dark/System appearance and inline controls.
- [x] ROS1 replay, scoped Display/property support, `.rviz`, TF following and multiple views.
- [x] PTS-based footage synchronization, shared canvas, timeline and project save/package.
- [x] Video/frame export and editable fixed-camera UAV motion composites.
- [x] Windows installer, desktop icon, update checks and safe same-path upgrades.

### Research and visualization

- [x] v1.1.0: dual-preview synchronization, anchor fitting and source-PTS stepping; preview/export and safe-upgrade validation.

#### v1.2.0 — Research analysis (planned, P0)

- [ ] Multiple ROS bags and SLAM/planner results: time/frame alignment, synchronized trajectory comparison and shared experiment intervals.
- [ ] APE/RPE/RMSE with genuine ground truth, explicit SE(3)/Sim(3)/no-alignment choices as appropriate, units, association rules and evaluation intervals; without ground truth, label comparisons as relative consistency rather than absolute accuracy.
- [ ] Advanced curves and multi-experiment statistics: velocity, acceleration, attitude, altitude, error plots and trajectory error coloring.
- [ ] CSV/TUM/KITTI trajectory interchange where applicable, publication-quality plots (PDF/SVG/PNG), scale/color-range controls and experiment tables/reports.

#### v1.3.0 — Advanced research visualization (planned, P1)

- [ ] Advanced flight-corridor visualization and automatic event/attitude sampling.
- [ ] Improved UAV tracking, foreground extraction and editable motion composites.
- [ ] Advanced paper layouts, multi-panel figures and extended experiment report generation.

#### v1.4.0 — Rendering and visual fusion (planned, P2)

- [ ] Real-footage AR fusion using calibrated camera intrinsics/extrinsics, coordinate frames and synchronized timestamps.
- [ ] GPU tiled high-resolution output and further rendering optimization.
- [ ] Additional RViz plugin coverage and advanced data-source comparison, subject to platform/backend compatibility and real-data validation.

### Distribution and maintenance (follow-up)

- [ ] In-app verified installer downloads and automatic upgrade rollback.

Version assignments are provisional, not delivery commitments. These are planning items only, not authorization to start development. Implement through independent PRs, reuse existing C++/Qt modules, keep the four existing workspaces and current features intact, and group changes into validated releases. A dedicated research-analysis workspace may be evaluated later. Retain necessary targeted tests and Windows CI; avoid unrelated refactors, repeated unaffected tests and Gallery image production.

Completed core items describe the scoped workflows, not every possible configuration. ROS2, all-plugin RViz parity and pure-vector 3D/video composites are not claimed. Source occlusions may need manual foreground repair. Detailed evidence and remaining work stay in the [acceptance matrix](docs/REBUILD_ACCEPTANCE_CN.md) and [v1 scope](docs/V1_CORE_RELEASE_SCOPE_CN.md).

<a id="contact"></a>
## Contact & Updates

<!-- BEGIN PRODUCT METADATA -->
Maintained by **kevin** · [jq.tong0610@gmail.com](mailto:jq.tong0610@gmail.com)

Source version: **1.1.1** · [GitHub](https://github.com/kevintjq/uav-studio) · [Report an issue](https://github.com/kevintjq/uav-studio/issues/new/choose) · [Releases](https://github.com/kevintjq/uav-studio/releases) · [Roadmap](#roadmap)
<!-- END PRODUCT METADATA -->

Use **About → Check for Updates** for an optional asynchronous release check. For bugs or feature requests, open a GitHub issue with your version, backend and reproduction steps; keep private recordings and sensitive geometry out of public reports.

<a id="license"></a>
## License

Project source is [MIT licensed](LICENSE). Dependencies retain their own terms; see [third-party notices](native/installer/THIRD_PARTY.md). Thanks to the Qt, ROS/RViz, OGRE, OpenCV and FFmpeg communities.
