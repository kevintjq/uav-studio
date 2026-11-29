# UAV Studio 文档索引 / Documentation

更新：2026-11-28。当前应用采用 C++ / Qt，项目统一为`.uavstudio`。本索引区分使用说明、
完整需求和真实验收证据；历史测试保留其日期、二进制版本、素材与限制，不自动继承为当前包通过。

## 使用与当前范围 / Usage and scope

- [项目介绍、下载与真实公开截图](../README.md) · [简体中文](../README_CN.md)。
- [应用、项目、导出及原生CLI指南](../native/README.md)。
- [v1.0.0核心范围与后续工作](V1_CORE_RELEASE_SCOPE_CN.md)。
- [v1.1.0时间同步专项需求](V1_1_TIME_SYNC_REQUIREMENTS_CN.md) · [专项验收状态](V1_1_TIME_SYNC_ACCEPTANCE_CN.md)。
- [v1.1.1交互优化与定向验收](V1_1_1_UX_ACCEPTANCE_CN.md)。
- [Windows独立后端与可选原生RViz差异](WINDOWS_BACKEND_COMPATIBILITY_CN.md)。
- [安全同路径覆盖升级](WINDOWS_SAFE_UPGRADE_CN.md) · [更新检测](UPDATE_CHECK_CN.md)。
- [FAST-LIO / EGO-Planner / SUPER核心生态范围](V1_RVIZ_ECOSYSTEM_SCOPE_CN.md)。

## 完整需求 / Requirements

较早原文继续保留。发生范围或实施顺序冲突时，以最新核心范围、专项用户反馈和维护要求为准；
高级科研需求继续追踪。当前仅支持UAV Studio自身项目，不保留旧品牌项目格式兼容入口。

| 范围 | 文档 |
| --- | --- |
| 完整重构与科研增量 | [完整需求](REBUILD_REQUIREMENTS_CN.md)、[科研与品牌增量](INCREMENTAL_RESEARCH_REQUIREMENTS_CN.md) |
| UI、工作区与空场景 | [实测交互反馈](UI_INTERACTION_FEEDBACK_CN.md)、[四工作区与无数据启动](WORKSPACE_AND_EMPTY_SCENE_REQUIREMENTS_CN.md) |
| 画布与生命周期 | [统一画布](UNIFIED_CANVAS_REQUIREMENTS_CN.md)、[自由画布修正](FREE_CANVAS_CORRECTION_CN.md)、[元素生命周期](ELEMENT_LIFECYCLE_REQUIREMENTS_CN.md) |
| RViz、速度与前景 | [动态Display](DYNAMIC_DISPLAY_REQUIREMENTS_CN.md)、[速度仪表](SPEED_METER_REQUIREMENTS_CN.md)、[无人机拖影修正](UAV_FOREGROUND_CORRECTION_CN.md) |
| 输出与发行维护 | [独立画面导出](FRAME_EXPORT_REQUIREMENTS_CN.md)、[About、更新与覆盖升级](RELEASE_UPDATE_REQUIREMENTS_CN.md) |
| v1.1.0独立同步迭代 | [ROS Bag/实飞视频可视化对齐](V1_1_TIME_SYNC_REQUIREMENTS_CN.md)；v1.0.0保持稳定回退 |
| 用户提供的原始布局 | [亮色SVG参考](design/appearance-light-reference.svg)、[深色SVG参考](design/appearance-dark-reference.svg) |

## 开发与验收 / Development and evidence

| 范围 | 实现说明与实测记录 |
| --- | --- |
| 总体 | [完整验收矩阵](REBUILD_ACCEPTANCE_CN.md)、[真实GUI及历史验证记录](VALIDATION.md)、[变更记录](NATIVE_CHANGELOG.md) |
| RViz与相机 | [原生后端](NATIVE_RVIZ_BACKEND_CN.md)、[兼容性矩阵](RVIZ_COMPATIBILITY_MATRIX_CN.md)、[TF与多视角](CAMERA_FOLLOW_CN.md)、[原生相机属性同步](NATIVE_CAMERA_PROPERTY_SYNC_CN.md) |
| 同步与仪表 | [精确视频PTS](PRECISE_VIDEO_SYNC_CN.md)、[速度数据后端](SPEED_METER_BACKEND_CN.md)、[共享仪表绘制](SPEED_GAUGE_RENDERER_CN.md) |
| v1.1.0同步验收 | [双预览、锚点、PTS、相关回归及安装升级矩阵](V1_1_TIME_SYNC_ACCEPTANCE_CN.md)；未测项保持待验，最终 CI/资产状态见对应 Release |
| 共享画布 | [模型及素材生命周期](SHARED_CANVAS_MODEL_CN.md)、[生命周期验收](ELEMENT_LIFECYCLE_ACCEPTANCE_CN.md)、[跨工作区验收](UNIFIED_CANVAS_ACCEPTANCE_CN.md) |
| 无人机与制图 | [前景提取](FOREGROUND_EXTRACTION_CN.md)、[前景修正证据与限制](FOREGROUND_ACCEPTANCE_PROGRESS_CN.md)、[轨迹图独立及批量导出](TRAJECTORY_FRAME_EXPORT_CN.md) |
| 独立开发工具 | [原有RViz验证脚本用法](../tools/rviz-validation/README.md)；不进入产品运行或安装包 |

## 2026-11-28 维护记录

- 删除43份旧Python主程序、测试及入口，移除`pyproject.toml`、旧Python打包/CI和无原生引用的
  `cloud_kernels.cpp`、`ghost_mask.cpp`扩展源；相应缓存、egg-info及旧扩展二进制已清理。
- 原五份RViz开发脚本原字节及断言保持不变，统一移至`tools/rviz-validation/`。它们使用开发者
  自己的ROS环境，不参与正式CMake、CI、安装器或应用运行；没有新增C++ verifier或测试项目。
- 移除旧版使用指南、失效预览图、重复计划/清理/品牌迁移说明和旧原生迁移对齐表；有效需求、
  验收矩阵、真实历史结果及两份用户提供SVG保持。当前入口和跨文档引用已同步。
- 保存/打开、工作区清单、CLI、MIME和文件关联统一`.uavstudio`，拒绝旧品牌项目；`.rviz`、
  ROS Bag、UAV Studio本产品项目与安全覆盖升级继续保留。C++ ROS桥统一为`uav_studio_bridge`。
- 现有`project_document`、`rviz_roundtrip`定向CTest为2/2通过（0.82秒），日志
  `captures/uavstudio-project-only-20261128/ctest-targeted.log`。它验证项目格式及已有`.rviz`
  往返回归，不代替完整GUI或全部插件兼容。
- 隔离文件关联fixture为48/48、`success=true`，结果
  `captures/uavstudio-association-only-20261128/installer-check.json`。使用隔离注册表/快捷方式，
  历史EXE仅作为不执行的安装输入，检查当前关联和安全清理；不认证完整当前包运行或升级。
- 源码发行策略静态检查15/15，记录`captures/native-only-release-gates-20261128/report.json`。
  MSVC 2022 Release GUI/CLI构建成功，版本1.0.0，日志`captures/cleanup-product-build-elevated.log`。
  这些是源码/组件及构建结果；最终包、本机运行和安全升级另按当前产物记录，不能沿用旧包结论。

上述`captures/`为忽略的本地证据路径，不提供会在公开仓库失效的链接，也不提交用户实验素材。

### 清理后发行包与同版本覆盖检查

- 新安装器 `UAVStudio-1.0.0-Windows-x64-OptionalNativeRviz-Setup.exe`：88,826,396字节，
  SHA-256 `A4A52756F33AD737D58580B47FA0E8A6E972145BC210F54CC6169BC4957441B2`。
  新GUI为`BEE5ED971E96A1DEAC524127C0DE7D92943B5D60B34EF77BD4CF3F2C38F941F9`，
  CLI为`65E447EA25AF8431F02571F5790A54D591238CDE8C906601ADB1CCB4DB3DE65D`。
- 正式打包入口从新的CMake staging部署Qt/OpenCV/FFmpeg/C++运行库、许可及离线文档，
  当前完整载荷1484文件；运行时审计未发现Python文件/运行库，五个开发脚本不在安装包中。
  `captures/pkg-v1-cleanup/package.log`及载荷清单记录本轮产物，离线文档60处本地链接有效。
- 使用原已发布1.0.0完整载荷（1481文件、567A GUI）到本轮1.0.0完整载荷（1484文件、BEE5 GUI），
  在隔离InstallId/注册/快捷方式及仓库内路径执行同路径覆盖，36/36通过、`success=true`：
  `captures/ufab5c/full-payload-upgrade.json`。两套测试安装器采用当前NSIS源码，仅隔离身份，
  使用真实不同应用二进制和完整依赖；不是执行公开原安装器，也不是仅改版本标签。
- 新旧活动载荷逐文件SHA一致；完整旧app/卸载器保留备份，旧附加文件不混入新app；
  项目、配置和编辑历史哨兵在升级及卸载后完整保留。生产注册、文件关联和应用设置摘要未变。
- 升级后以安装目录及Windows系统的最小PATH、清理外部Qt/ROS/Python环境，实际Normal窗口运行
  `--smoke-layout`成功，输出可解码980×640 PNG。此检查验证本轮安装后启动，不另认证OpenGL、
  任意历史版本或异常断电恢复；未重复既有完整GUI与RViz验证脚本。
- 原有公开PCL静态扫描经C++工具封装后，当前CLI读取460400个有限XYZ点成功；实际
  `rviz-roundtrip`配置字节一致且项目往返成功。示例生成器、来源和限制见`examples/demo-data/`。

### v1.0.0公开下载验证与后续版本

- 源码 `ee0929965be18ca3282e4f62ef3ce553a1bd8cde` 的清理后 v1.0.0 已公开，仍为
  Release ID `461562142`。只读核验确认正式发布、最新稳定版及标签指向；三份公开资产
  （安装器、Release Notes、SHA256SUMS）均匿名重新下载并逐字节摘要一致，历史 Tags 保留。
- 公开安装器摘要为上文 `A4A52756…57441B2`，与完成安装、启动和安全同版本覆盖的本地
  产物完全相同，复用对应有效证据，没有重跑完整 GUI 或声明干净 Windows 已验。
  本地只读核验记录为
  `captures/release-v1.0.0-replacement/ee09299-canonical/public-verification-20261128T163739Z/verification.json`。
- ROS Bag 与实飞视频时间戳对齐在独立 v1.1.0 开发，全部同步测试、相关回归及安装升级通过后
  才能正式发布；不再覆盖 v1.0.0，继续保留其 Release、安装器和 Tags 作为稳定回退。
- Gallery 演示图片制作已取消；现有素材、测试数据、正常界面截图及文档保持不变。
