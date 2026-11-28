#include "video_timing.h"

#include <QJsonArray>
#include <algorithm>
#include <cmath>
#include <stdexcept>

namespace replay {
namespace {
[[noreturn]] void invalid()
{
    throw std::runtime_error("Invalid video timing, crop, or synchronization settings");
}

double number(const QJsonValue &value)
{
    if (!value.isDouble() || !std::isfinite(value.toDouble()))
        invalid();
    return value.toDouble();
}

std::optional<double> endTime(const QJsonValue &value)
{
    return value.isUndefined() || value.isNull() ? std::nullopt : std::optional<double>(number(value));
}

struct Affine {
    long double replayOrigin = 0., sourceOrigin = 0.;
    long double replayMean = 0., sourceMean = 0., scale = 1.;
    long double source(long double time) const
    {
        return sourceOrigin + sourceMean + ((time - replayOrigin) - replayMean) * scale;
    }
    long double replay(long double time) const
    {
        return replayOrigin + replayMean + ((time - sourceOrigin) - sourceMean) / scale;
    }
};

Affine affine(const VideoTiming &timing)
{
    Affine fit;
    if (timing.anchors.empty()) {
        // The pre-1.1 project offset has the opposite sign to affine intercept b.
        fit.sourceOrigin = -static_cast<long double>(timing.offset);
        return fit;
    }
    fit.replayOrigin = timing.anchors.front().first;
    fit.sourceOrigin = timing.anchors.front().second;
    if (timing.anchors.size() == 1)
        return fit;

    // Subtract an observed origin before centering, including on platforms where
    // long double has double precision. This avoids squaring large absolute
    // clocks, and evaluates each mapping directly instead of accumulating steps.
    for (const auto &[replay, source] : timing.anchors) {
        fit.replayMean += static_cast<long double>(replay) - fit.replayOrigin;
        fit.sourceMean += static_cast<long double>(source) - fit.sourceOrigin;
    }
    fit.replayMean /= timing.anchors.size();
    fit.sourceMean /= timing.anchors.size();
    long double variance = 0., covariance = 0.;
    for (const auto &[replay, source] : timing.anchors) {
        const auto x = (static_cast<long double>(replay) - fit.replayOrigin) - fit.replayMean;
        const auto y = (static_cast<long double>(source) - fit.sourceOrigin) - fit.sourceMean;
        variance += x * x;
        covariance += x * y;
    }
    if (variance <= 0.)
        throw std::runtime_error("Synchronization anchors must have distinct ROS times");
    fit.scale = covariance / variance;
    if (!std::isfinite(fit.scale) || fit.scale <= 0. ||
        !std::isfinite(static_cast<double>(fit.scale)) || static_cast<double>(fit.scale) <= 0.)
        throw std::runtime_error("Synchronization anchors must define a finite positive clock scale");
    return fit;
}
}

VideoTiming VideoTiming::fromJson(const QJsonObject &edit)
{
    VideoTiming result;
    if (edit.contains("offset"))
        result.offset = number(edit.value("offset"));
    if (edit.contains("trim_in"))
        result.trimIn = number(edit.value("trim_in"));
    result.trimOut = endTime(edit.value("trim_out"));
    if (result.trimIn < 0 || (result.trimOut && *result.trimOut <= result.trimIn))
        invalid();

    if (edit.contains("crop")) {
        const auto crop = edit.value("crop").toArray();
        if (crop.size() != 4)
            invalid();
        for (int i = 0; i < 4; ++i)
            result.crop[size_t(i)] = number(crop[i]);
        const auto &[x0, y0, x1, y1] = result.crop;
        if (x0 < 0 || y0 < 0 || x1 > 1 || y1 > 1 || x1 <= x0 || y1 <= y0)
            invalid();
    }

    if (edit.contains("anchors")) {
        const auto value = edit.value("anchors");
        const auto anchors = value.toArray();
        if (!value.isArray())
            invalid();
        for (const auto &entry : anchors) {
            const auto pair = entry.toArray();
            if (pair.size() != 2)
                invalid();
            const auto replay = number(pair[0]), media = number(pair[1]);
            if (replay < 0 || media < 0)
                invalid();
            result.anchors.emplace_back(replay, media);
        }
        if (anchors.size() >= 2) {
            auto ordered = result.anchors;
            std::sort(ordered.begin(), ordered.end());
            for (size_t i = 1; i < ordered.size(); ++i) {
                if (ordered[i - 1].first >= ordered[i].first)
                    throw std::runtime_error("Synchronization anchors contain duplicate ROS times");
                if (ordered[i - 1].second >= ordered[i].second)
                    throw std::runtime_error("Synchronization anchors have duplicate or reversed video times");
            }
            const auto fit = result.syncFit();
            if (!std::isfinite(fit.intercept) || !std::isfinite(fit.rmse) || !std::isfinite(fit.maxResidual))
                invalid();
        }
    }

    const auto segments = edit.value("segments");
    if (!segments.isUndefined() && !segments.isNull()) {
        if (!segments.isArray())
            invalid();
        result.segments.emplace();
        std::optional<double> previousEnd = 0.;
        for (const auto &entry : segments.toArray()) {
            const auto pair = entry.toArray();
            if (pair.size() != 2)
                invalid();
            const auto start = number(pair[0]);
            const auto end = endTime(pair[1]);
            if (!previousEnd || start < *previousEnd || (end && *end <= start))
                invalid();
            result.segments->emplace_back(start, end);
            previousEnd = end;
        }
    }
    return result;
}

double VideoTiming::rate() const
{
    return static_cast<double>(affine(*this).scale);
}

VideoTiming::SyncFit VideoTiming::syncFit() const
{
    const auto fit = affine(*this);
    SyncFit result;
    result.scale = static_cast<double>(fit.scale);
    result.intercept = static_cast<double>(fit.source(0.));
    long double squareErrors = 0.;
    for (const auto &[replay, source] : anchors) {
        const auto error = static_cast<long double>(source) - fit.source(replay);
        result.residuals.push_back(static_cast<double>(error));
        squareErrors += error * error;
        result.maxResidual = std::max(result.maxResidual, std::abs(static_cast<double>(error)));
    }
    if (!anchors.empty())
        result.rmse = static_cast<double>(std::sqrt(squareErrors / anchors.size()));
    return result;
}

double VideoTiming::sourceSeconds(double replaySeconds) const
{
    return static_cast<double>(affine(*this).source(replaySeconds));
}

double VideoTiming::replaySeconds(double seconds) const
{
    return static_cast<double>(affine(*this).replay(seconds));
}

std::vector<VideoTiming::Range> VideoTiming::spans() const
{
    if (!segments)
        return {{trimIn, trimOut}};

    std::vector<Range> result;
    for (const auto &[first, last] : *segments) {
        const double start = std::max(first, trimIn);
        auto end = last;
        if (trimOut && (!end || *trimOut < *end))
            end = trimOut;
        if (!end || start < *end)
            result.emplace_back(start, end);
    }
    return result;
}

QJsonArray VideoTiming::encodeSpans(const std::vector<Range> &ranges)
{
    QJsonArray output;
    for (const auto &[first, last] : ranges)
        output.append(QJsonArray{first, last ? QJsonValue(*last) : QJsonValue(QJsonValue::Null)});
    return output;
}

bool VideoTiming::includes(double seconds) const
{
    constexpr double epsilon = 1e-9;
    if (!std::isfinite(seconds) || seconds < trimIn - epsilon || (trimOut && seconds >= *trimOut - epsilon))
        return false;
    if (!segments)
        return true;
    return std::any_of(segments->begin(), segments->end(), [this, seconds](const auto &range) {
        const double start = std::max(range.first, trimIn);
        auto end = range.second;
        if (trimOut && (!end || *trimOut < *end))
            end = trimOut;
        return seconds >= start - epsilon && (!end || (start < *end && seconds < *end - epsilon));
    });
}
}
