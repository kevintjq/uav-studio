# UAV Studio v1.1.1 — UI/UX Navigation

Find existing features faster and adjust common parameters directly in the four workspaces.

## Changes

- **Visualization:** clearer Display, Topic, Fixed Frame and camera entry points; contextual properties keep the full existing advanced controls.
- **Synchronization:** visible dual previews and anchor actions, a fixed current-video/status heading, and offset/fine-tuning controls before the anchor list. Clock drift, residuals and event cues remain in one advanced group.
- **Video Editor:** direct access to views, videos, text, images and speed gauges; selected-layer properties bring transforms and appearance closer to the canvas workflow.
- **Trajectory Studio:** front-loaded sampling, Alpha, UAV foreground size, trajectory and endpoint styles, with frame/range management and export still available. The minimum sampling interval remains **0.1 s**.
- **Global search:** press **Ctrl+K** or click **Search**, then use English, Chinese or common aliases. Results name their workspace and category and navigate to real controls, expanding and highlighting the target.
- **Inspector preferences:** use **★** in search to pin controls at the top of the corresponding Inspector. Property groups and workspace panels remember their state. Applicable numeric controls combine sliders with precise input; defined defaults can be restored individually.

## Scope and limits

This update changes navigation and UI components. It does not change synchronization algorithms, source PTS handling, point-cloud rendering architecture or scientific definitions, and adds no advanced research/video algorithms.

Search indexes existing registered controls. Some entries need an imported source or a selected object; their existing selection/addition entry point remains available when no suitable object exists. Single-property reset is offered only where a defined default and supported setter exist.

Existing ROS/RViz compatibility limits, export limits and foreground-mask requirements continue to apply. No Gallery demonstrations were produced. The research Roadmap is unchanged.

## Installation and verification

Close UAV Studio and install the Windows package to the existing UAV Studio location. Verify the downloaded installer against its accompanying **SHA256SUMS.txt**.

The release is subject to the necessary UI, build, startup, affected-flow, in-place-upgrade and exact-commit CI checks. This document does not itself certify those checks; actual results and remaining unverified items belong to the final release record.

**v1.1.0 remains available unchanged for rollback:** https://github.com/kevintjq/uav-studio/releases/tag/v1.1.0

---

## 中文说明

v1.1.1 优化四工作区现有功能的可发现性、属性分组及操作路径：

- **Visualization：** 更直接地查找 Display、Topic、Fixed Frame、TF 和相机属性，保留全部既有高级配置。
- **Synchronization：** 双预览、添加/应用锚点和联动入口保持直接可见；固定当前视频及同步状态，前置时间偏移和精调；漂移、残差及事件候选归入一级高级分组。
- **Video Editor：** 前置视角、视频、文字、图片和速度表入口，选中图层后更直接地调整变换及外观。
- **Trajectory Studio：** 前置采样间隔、Alpha、无人机前景大小、轨迹和起终点样式，保留采样帧、排除区间和导出操作；最小采样间隔仍为 **0.1 s**。
- **搜索与收藏：** 按 **Ctrl+K** 或点击顶部搜索，用中英文及常用别名搜索；结果注明工作区和分类，定位实际控件、展开对应分组并短暂高亮。通过 **★** 收藏常用参数，在对应 Inspector 顶部快速返回。
- **属性面板：** 记忆分组展开及工作区面板状态；适用数值控件支持滑块和精确输入，已定义默认值的参数可单独恢复。

本版不修改既有时间同步、PTS、底层点云渲染或科研指标定义，不新增高级科研/剪辑算法，不制作 Gallery，不调整后续科研 Roadmap。搜索仅索引已有注册控件；依赖数据或对象的参数仍需导入素材或选择对象，无对象时提供已有选择/添加入口。单项恢复仅适用于有明确默认值及受支持 setter 的属性。

关闭应用后在原路径覆盖安装，并核对随包发布的 SHA-256 文件。必要交互、构建、启动、受影响流程、覆盖升级及最新提交 CI 仍须按实际结果记录；本说明不代表测试已通过或正式发行已完成。既有 ROS/RViz、导出和前景蒙版限制继续有效。**v1.1.0 及已有正式发行版保持不变，供稳定回退。**

作者：**kevin** · jq.tong0610@gmail.com
