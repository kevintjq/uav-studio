// MIT-licensed, deterministic synthetic data. No recorded experiment or location.
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QRegularExpression>
#include <QtEndian>
#include <bit>
#include <cmath>
#include <iostream>
#include <stdexcept>

namespace {
QByteArray u32(quint32 n) { char b[4]; qToLittleEndian(n, b); return {b, 4}; }
QByteArray f32(float n) { return u32(std::bit_cast<quint32>(n)); }
QByteArray f64(double n) { char b[8]; qToLittleEndian(std::bit_cast<quint64>(n), b); return {b, 8}; }
QByteArray blob(const QByteArray &s) { return u32(quint32(s.size())) + s; }
QByteArray field(const QByteArray &k, const QByteArray &v) { return blob(k + '=' + v); }
QByteArray time(double t) {
    const auto n = quint64(std::llround(t * 1e9));
    return u32(quint32(n / 1000000000)) + u32(quint32(n % 1000000000));
}
QByteArray header(double t, const QByteArray &frame = "map") { return u32(0) + time(t) + blob(frame); }
QByteArray record(char op, const QByteArray &h, const QByteArray &data) {
    return blob(field("op", QByteArray(1, op)) + h) + blob(data);
}
QByteArray position(double t) {
    return f64(9 * std::cos(t * .27)) + f64(6 * std::sin(t * .27)) + f64(2.7 + .8 * std::sin(t * .6));
}
QByteArray orientation(double t) {
    const double yaw = t * .27 + 1.5707963267948966;
    return f64(0) + f64(0) + f64(std::sin(yaw / 2)) + f64(std::cos(yaw / 2));
}
void save(const QString &path, const QByteArray &data) {
    QFile f(path);
    if (!f.open(QIODevice::WriteOnly | QIODevice::NewOnly) || f.write(data) != data.size())
        throw std::runtime_error("Output must be a fresh, writable filename.");
}
QByteArray readPclExample(const QString &path) {
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly) || file.size() > 100000000)
        throw std::runtime_error("Cannot read the PCL tutorial point cloud.");
    const QByteArray input = file.readAll();
    const QByteArray marker("DATA binary_compressed\n");
    const int start = int(input.indexOf(marker));
    const auto metadata = input.left(start);
    const auto countMatch = QRegularExpression("POINTS ([0-9]+)").match(QString::fromLatin1(metadata));
    if (start < 0 || !countMatch.hasMatch() || !metadata.contains("FIELDS x y z intensity distance sid"))
        throw std::runtime_error("Expected the original binary-compressed PCL table_scene_lms400.pcd.");
    const int count = countMatch.captured(1).toInt();
    const auto compressed = input.mid(start + marker.size());
    if (compressed.size() < 8 || count <= 0 || count > 2000000)
        throw std::runtime_error("Invalid PCD size.");
    const int sourceBytes = int(qFromLittleEndian<quint32>(compressed.constData()));
    const int targetBytes = int(qFromLittleEndian<quint32>(compressed.constData() + 4));
    if (sourceBytes <= 0 || sourceBytes > compressed.size() - 8 || targetBytes != count * 24)
        throw std::runtime_error("Unexpected PCD field layout.");
    QByteArray decoded(targetBytes, 0);
    const auto *source = reinterpret_cast<const unsigned char *>(compressed.constData() + 8);
    int in = 0, out = 0;
    while (in < sourceBytes) {
        const unsigned int control = source[in++];
        if (control < 32) {
            const int length = int(control + 1);
            if (in + length > sourceBytes || out + length > targetBytes) throw std::runtime_error("Invalid LZF literal.");
            std::copy_n(source + in, length, decoded.data() + out);
            in += length; out += length;
        } else {
            int length = int(control >> 5);
            int reference = out - int((control & 31) << 8) - 1;
            if (length == 7) {
                if (in == sourceBytes) throw std::runtime_error("Truncated LZF length.");
                length += source[in++];
            }
            if (in == sourceBytes) throw std::runtime_error("Truncated LZF reference.");
            reference -= source[in++]; length += 2;
            if (reference < 0 || out + length > targetBytes) throw std::runtime_error("Invalid LZF reference.");
            while (length-- > 0) decoded[out++] = decoded[reference++];
        }
    }
    if (out != targetBytes) throw std::runtime_error("Truncated PCD output.");
    QByteArray xyz;
    for (int i = 0; i < count; ++i) {
        float values[3];
        for (int axis = 0; axis < 3; ++axis)
            values[axis] = std::bit_cast<float>(qFromLittleEndian<quint32>(decoded.constData() + (axis * count + i) * 4));
        if (std::isfinite(values[0]) && std::isfinite(values[1]) && std::isfinite(values[2]))
            for (const float value : values) xyz += f32(value);
    }
    return xyz;
}
}
int main(int argc, char **argv) {
    QCoreApplication app(argc, argv);
    const bool pcl = argc == 4 && QByteArray(argv[1]) == "--pcl";
    if (argc != 2 && !pcl) { std::cerr << "Usage: uav-studio-demo-data OUTPUT_DIRECTORY\n       uav-studio-demo-data --pcl table_scene_lms400.pcd OUTPUT_DIRECTORY\n"; return 2; }
    try {
        QDir output(QString::fromLocal8Bit(argv[pcl ? 3 : 1]));
        if (!QDir().mkpath(output.absolutePath())) throw std::runtime_error("Cannot create output directory.");
        const QByteArray headerDef = "uint32 seq\ntime stamp\nstring frame_id\n";
        const QByteArray headerSuffix = "\n================================================================================\nMSG: std_msgs/Header\n" + headerDef;
        const QByteArray pointDef = "uint8 INT8=1\nuint8 UINT8=2\nuint8 INT16=3\nuint8 UINT16=4\nuint8 INT32=5\nuint8 UINT32=6\nuint8 FLOAT32=7\nuint8 FLOAT64=8\nstring name\nuint32 offset\nuint8 datatype\nuint32 count\n";
        const QByteArray poseDef = "geometry_msgs/Point position\ngeometry_msgs/Quaternion orientation\n";
        const QByteArray poseSuffix = "\n================================================================================\nMSG: geometry_msgs/Pose\n" + poseDef
            + "\n================================================================================\nMSG: geometry_msgs/Point\nfloat64 x\nfloat64 y\nfloat64 z\n"
              "\n================================================================================\nMSG: geometry_msgs/Quaternion\nfloat64 x\nfloat64 y\nfloat64 z\nfloat64 w\n";
        struct Topic { QByteArray topic, type, md5, definition; };
        const Topic topics[] = {
            {"/demo/cloud", "sensor_msgs/PointCloud2", "1158d486dd51d683ce2f1be655c3c181",
             "std_msgs/Header header\nuint32 height\nuint32 width\nsensor_msgs/PointField[] fields\nbool is_bigendian\nuint32 point_step\nuint32 row_step\nuint8[] data\nbool is_dense\n" + headerSuffix
             + "\n================================================================================\nMSG: sensor_msgs/PointField\n" + pointDef},
            {"/demo/odometry", "nav_msgs/Odometry", "cd5e73d190d741a2f92e81eda573aca7",
             "std_msgs/Header header\nstring child_frame_id\ngeometry_msgs/PoseWithCovariance pose\ngeometry_msgs/TwistWithCovariance twist\n" + headerSuffix
             + "\n================================================================================\nMSG: geometry_msgs/PoseWithCovariance\ngeometry_msgs/Pose pose\nfloat64[36] covariance\n" + poseSuffix
             + "\n================================================================================\nMSG: geometry_msgs/TwistWithCovariance\ngeometry_msgs/Twist twist\nfloat64[36] covariance\n"
               "\n================================================================================\nMSG: geometry_msgs/Twist\ngeometry_msgs/Vector3 linear\ngeometry_msgs/Vector3 angular\n"
               "\n================================================================================\nMSG: geometry_msgs/Vector3\nfloat64 x\nfloat64 y\nfloat64 z\n"},
            {"/demo/path", "nav_msgs/Path", "6227e2b7e9cce15051f669a5e197bbf7",
             "std_msgs/Header header\ngeometry_msgs/PoseStamped[] poses\n" + headerSuffix
             + "\n================================================================================\nMSG: geometry_msgs/PoseStamped\nstd_msgs/Header header\ngeometry_msgs/Pose pose\n" + poseSuffix},
            {"/tf", "tf2_msgs/TFMessage", "94810edda583a504dfda3829e70d7eec",
             "geometry_msgs/TransformStamped[] transforms\n\n================================================================================\nMSG: geometry_msgs/TransformStamped\nstd_msgs/Header header\nstring child_frame_id\ngeometry_msgs/Transform transform\n" + headerSuffix
             + "\n================================================================================\nMSG: geometry_msgs/Transform\ngeometry_msgs/Vector3 translation\ngeometry_msgs/Quaternion rotation\n"
               "\n================================================================================\nMSG: geometry_msgs/Vector3\nfloat64 x\nfloat64 y\nfloat64 z\n"
               "\n================================================================================\nMSG: geometry_msgs/Quaternion\nfloat64 x\nfloat64 y\nfloat64 z\nfloat64 w\n"}
        };
        QByteArray connections;
        for (quint32 i = 0; i < 4; ++i) {
            if (pcl && i != 0) break;
            const auto &s = topics[i];
            connections += record(7, field("conn", u32(i)) + field("topic", s.topic),
                field("type", s.type) + field("md5sum", s.md5) + field("message_definition", s.definition)
                + field("callerid", "/uav_studio_synthetic_example") + field("latching", "0"));
        }
        QByteArray points;
        if (pcl) {
            points = readPclExample(QString::fromLocal8Bit(argv[2]));
            const quint32 count = quint32(points.size() / 12);
            QByteArray fields = u32(3);
            for (int i = 0; i < 3; ++i) fields += blob(QByteArray(1, char('x' + i))) + u32(4*i) + QByteArray(1, 7) + u32(1);
            QByteArray messages;
            for (const double t : {1000., 1001.}) {
                const auto cloud = header(t) + u32(1) + u32(count) + fields + QByteArray(1, 0)
                    + u32(12) + u32(12 * count) + blob(points) + QByteArray(1, 1);
                messages += record(2, field("conn", u32(0)) + field("time", time(t)), cloud);
            }
            save(output.filePath("pcl-table.bag"), QByteArray("#ROSBAG V2.0\n") + connections
                + record(5, field("compression", "none") + field("size", u32(quint32(messages.size()))), messages));
            std::cout << "PCL public scan converted: " << count << " finite points, unchanged XYZ, no simulated motion.\n";
            return 0;
        }
        // An invented courtyard: ground, two facades and circular columns.
        for (int x = -100; x <= 100; ++x) for (int y = -90; y <= 90; ++y)
            points += f32(x * .13f) + f32(y * .13f) + f32(-.05f + .02f * std::sin(float(x + y)));
        for (int a = -90; a <= 90; ++a) for (int z = 0; z <= 55; ++z) {
            points += f32(-13) + f32(a * .13f) + f32(z * .12f);
            points += f32(a * .13f) + f32(12) + f32(z * .12f);
        }
        for (int c = 0; c < 5; ++c) for (int a = 0; a < 50; ++a) for (int z = 0; z < 38; ++z)
            points += f32(float(-7 + c * 3.5 + .5 * std::cos(a * .1256637)))
                + f32(float(7 + .5 * std::sin(a * .1256637))) + f32(z * .12f);
        const quint32 count = quint32(points.size() / 12);
        QByteArray fields = u32(3);
        for (int i = 0; i < 3; ++i) fields += blob(QByteArray(1, char('x' + i))) + u32(4*i) + QByteArray(1, 7) + u32(1);
        QByteArray messages;
        const auto add = [&](quint32 c, double t, const QByteArray &payload) {
            messages += record(2, field("conn", u32(c)) + field("time", time(t)), payload);
        };
        for (int i = 0; i <= 2400; ++i) {
            const double t = i * .01, epoch = 1000 + t;
            const auto pose = position(t) + orientation(t);
            add(1, epoch, header(epoch) + blob("drone") + pose + QByteArray(36*8, 0)
                + f64(-2.43 * std::sin(t * .27)) + f64(1.62 * std::cos(t * .27)) + f64(.48 * std::cos(t * .6))
                + f64(0) + f64(0) + f64(.27) + QByteArray(36*8, 0));
            if (i % 10 == 0) add(3, epoch, u32(1) + header(epoch) + blob("drone") + pose);
            if (i % 100 == 0) {
                add(0, epoch, header(epoch) + u32(1) + u32(count) + fields + QByteArray(1, 0)
                    + u32(12) + u32(12 * count) + blob(points) + QByteArray(1, 1));
                QByteArray path = header(epoch) + u32(i / 10 + 1);
                for (int p = 0; p <= i; p += 10) path += header(1000 + p * .01) + position(p * .01) + orientation(p * .01);
                add(2, epoch, path);
            }
        }
        // UAV Studio reads streaming ROS1 V2 chunks; no private data or external libraries.
        save(output.filePath("synthetic-courtyard.bag"), QByteArray("#ROSBAG V2.0\n") + connections
            + record(5, field("compression", "none") + field("size", u32(quint32(messages.size()))), messages));
        std::cout << "Synthetic example generated: 24 s, 100 Hz odometry, " << count << " invented points.\n";
        return 0;
    } catch (const std::exception &e) { std::cerr << e.what() << '\n'; return 1; }
}
