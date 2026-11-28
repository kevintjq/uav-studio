# Public demonstration data

This MIT-licensed C++ generator creates a deterministic, invented courtyard,
flight path, 100 Hz odometry and TF. It contains no recorded experiment, real
location or private material. Screenshots using it must be labelled **synthetic
demonstration data**. Its timing has no relationship to any example flight video.

Build with Qt 6 Core and a C++20 compiler:

```sh
cmake -S examples/demo-data -B build/demo-data -DCMAKE_PREFIX_PATH=/path/to/Qt
cmake --build build/demo-data --config Release
build/demo-data/uav-studio-demo-data /path/to/output
```

On multi-configuration Windows builds, the executable is in `Release/`.
The output folder must not already contain `synthetic-courtyard.bag`.
Open that bag in UAV Studio and import [courtyard.rviz](courtyard.rviz).
The small streaming ROS1 V2 fixture is intended for UAV Studio; it is not a
benchmark dataset or a claim of native RViz validation.

The same tool can wrap the public PCL tutorial scan in a static ROS topic:

```sh
uav-studio-demo-data --pcl table_scene_lms400.pcd /path/to/output
```

Download the original scan from the [PCL data repository](https://github.com/PointCloudLibrary/data/blob/master/tutorials/table_scene_lms400.pcd).
It is licensed under PCL's [BSD license](PCL-LICENSE.txt). The converter retains
the original finite XYZ coordinates, drops the unused ancillary fields, and
repeats the same scan at two timestamps for static viewing. It does not invent
a trajectory or associate the scan with flight footage. Import
[pcl-table.rviz](pcl-table.rviz) with the resulting `pcl-table.bag`.
