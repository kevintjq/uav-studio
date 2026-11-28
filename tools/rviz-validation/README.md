# RViz developer validation / RViz 开发验证

These five existing Python scripts are optional development utilities for a
compatible Linux / WSL ROS 1 Noetic environment. They are excluded from native
CMake targets, application runtime, CI and installers. UAV Studio remains a
C++ / Qt application and does not require Python for its Windows standalone use.
No new validator executable or test project is introduced.

这五份原有脚本仅用于开发者在 Linux / WSL + ROS 1 Noetic 环境验证，
不参与正式构建、CI、安装包或应用运行。移入本目录保留原有效逻辑与断言；
移动本身不代表重新执行或通过验收。脚本路径参数原本均由调用方显式提供，
不存在依赖原文件所在目录的默认路径，因而移动不修改验证逻辑。

Run from the repository root in Linux / WSL after sourcing ROS. Keep existing
recordings and configurations read-only and choose a new output directory for
each invocation. `verify_displays.py` creates explicitly generated control data;
it does not establish actual recording or main-application GUI compatibility.
Dependencies are the ROS system Python modules (`rosbag`, `rospy`, standard
messages), PyYAML and Pillow as used by each original script. Do not add them to
the application installer.

在仓库根目录运行下列命令。`build-native/rviz-host/uav-studio-rviz-host`
为现有宿主默认构建路径；如使用其他有效构建，通过显式参数或开发者 wrapper
指定该 ELF。不要为了运行脚本覆盖当前发行产物。`run_host.sh` 管理其自身隔离
ROS master 和进程，勿将模拟时钟会话连接正在运行的机器人 ROS master。

```sh
source /opt/ros/noetic/setup.bash
python3 tools/rviz-validation/verify_host.py \
  --host "$PWD/build-native/rviz-host/uav-studio-rviz-host" \
  --config /absolute/path/input.rviz --bag /absolute/path/recording.bag \
  --output "$PWD/captures/rviz-host-new"

python3 tools/rviz-validation/verify_plugins.py \
  --launcher "$PWD/native/rviz_host/run_host.sh" \
  --output "$PWD/captures/rviz-plugins-new"

python3 tools/rviz-validation/verify_displays.py \
  --launcher "$PWD/native/rviz_host/run_host.sh" \
  --output "$PWD/captures/rviz-displays-new"

python3 tools/rviz-validation/verify_seek.py \
  --launcher "$PWD/native/rviz_host/run_host.sh" \
  --config /absolute/path/input.rviz --bag /absolute/path/recording.bag \
  --output "$PWD/captures/rviz-seek-new"

python3 tools/rviz-validation/verify_vanilla.py \
  --launcher "$PWD/native/rviz_host/run_host.sh" \
  --config /absolute/path/input.rviz --bag /absolute/path/recording.bag \
  --output "$PWD/captures/rviz-vanilla-new" --duration-seconds 300
```

`verify_plugins.py --view-config-only` selects the existing focused empty-view
configuration checks. `verify_vanilla.py` starts unmodified RViz for observation;
a successful launch does not certify visual equivalence. Actual GUI observation,
rendering, real recording coverage and plugin compatibility retain their
separate evidence and unverified fields. Never infer full compatibility from
property construction, generated controls or successful YAML loading.

`verify_plugins.py --view-config-only` 保留原有空视角配置检查。
`verify_vanilla.py` 只启动原装 RViz 对照会话；启动成功不能替代真实 GUI 观察。
结构/属性、生成夹具、真实录包、逐插件渲染和主界面验收分别记录，不得混同。
