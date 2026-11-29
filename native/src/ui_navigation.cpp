#include "ui_navigation.h"

#include <QRegularExpression>
#include <QJSValue>
#include <QTimer>
#include <algorithm>

UiNavigation::UiNavigation(QObject *parent, const QString &settingsFile) : QObject(parent)
{
    settings_ = settingsFile.isEmpty() ? std::make_unique<QSettings>()
                                     : std::make_unique<QSettings>(settingsFile, QSettings::IniFormat);
}

void UiNavigation::notifyRegistryChanged()
{
    if (registryNotificationPending_) return;
    registryNotificationPending_ = true;
    // A model update can register many controls while QML bindings are still
    // evaluating. Refresh search/favorites once after that update, avoiding
    // synchronous re-entry into those same bindings.
    QTimer::singleShot(0, this, [this] {
        registryNotificationPending_ = false;
        emit registryChanged();
    });
}

void UiNavigation::registerTarget(const QString &key, const QString &title, const QString &keywords,
                                 int workspace, const QString &category, QObject *target,
                                 const QString &valueText, bool resettable, bool modified)
{
    if (key.isEmpty() || title.isEmpty() || !target || workspace < 0 || workspace > 3) return;
    const QVariantMap metadata{{"key", key}, {"title", title}, {"keywords", keywords},
        {"workspace", workspace}, {"category", category}, {"valueText", valueText},
        {"resettable", resettable}, {"modified", modified}};
    auto previous = targets_.find(key);
    if (previous != targets_.end() && previous->object == target && previous->metadata == metadata) return;
    const bool newObject = previous == targets_.end() || previous->object != target;
    targets_[key] = {target, metadata};
    if (newObject) connect(target, &QObject::destroyed, this, [this, key] {
        auto found = targets_.find(key);
        if (found != targets_.end() && found->object.isNull()) {
            targets_.erase(found);
            notifyRegistryChanged();
        }
    });
    notifyRegistryChanged();
}

void UiNavigation::unregisterTarget(const QString &key, QObject *target)
{
    auto found = targets_.find(key);
    if (found == targets_.end() || found->object != target) return;
    targets_.erase(found);
    notifyRegistryChanged();
}

QVariantList UiNavigation::entries() const
{
    QVariantList result;
    for (const auto &target : targets_) if (target.object) {
        auto metadata = target.metadata;
        metadata["favorite"] = isFavorite(metadata.value("key").toString());
        result.append(metadata);
    }
    return result;
}

QStringList UiNavigation::favorites() const { return settings_->value("ui/favorites").toStringList(); }
bool UiNavigation::isFavorite(const QString &key) const { return favorites().contains(key); }
void UiNavigation::toggleFavorite(const QString &key)
{
    auto values = favorites();
    if (!values.removeAll(key)) values.append(key);
    settings_->setValue("ui/favorites", values);
    emit preferencesChanged();
    notifyRegistryChanged();
}

QVariantList UiNavigation::search(const QString &query, int workspace) const
{
    const auto terms = query.simplified().toCaseFolded().split(QRegularExpression("\\s+"), Qt::SkipEmptyParts);
    struct Match { int score; QVariantMap metadata; };
    QList<Match> matches;
    for (const auto &value : entries()) {
        auto row = value.toMap();
        const auto text = (row.value("title").toString() + ' ' + row.value("keywords").toString() +
                          ' ' + row.value("category").toString()).toCaseFolded();
        if (!std::all_of(terms.begin(), terms.end(), [&](const QString &term) { return text.contains(term); })) continue;
        int score = row.value("favorite").toBool() ? 10 : 0;
        if (row.value("workspace").toInt() == workspace) score += 5;
        if (!terms.isEmpty() && row.value("title").toString().toCaseFolded().startsWith(terms.first())) score += 20;
        matches.append({score, row});
    }
    std::stable_sort(matches.begin(), matches.end(), [](const Match &a, const Match &b) {
        return a.score == b.score ? a.metadata.value("title").toString() < b.metadata.value("title").toString() : a.score > b.score;
    });
    QVariantList result;
    for (const auto &match : matches) result.append(match.metadata);
    return result;
}

QVariantMap UiNavigation::entry(const QString &key) const
{
    const auto found = targets_.constFind(key);
    return found == targets_.cend() || !found->object ? QVariantMap{} : found->metadata;
}
void UiNavigation::requestNavigation(const QString &key) { if (!entry(key).isEmpty()) emit navigateRequested(key); }
void UiNavigation::requestReset(const QString &key) { if (entry(key).value("resettable").toBool()) emit resetRequested(key); }
bool UiNavigation::sectionExpanded(const QString &key, bool fallback) const { return state("sections/" + key, fallback).toBool(); }
void UiNavigation::setSectionExpanded(const QString &key, bool expanded) { setState("sections/" + key, expanded); }
QVariant UiNavigation::state(const QString &key, const QVariant &fallback) const { return settings_->value("ui/" + key, fallback); }
void UiNavigation::setState(const QString &key, const QVariant &value)
{
    const QVariant stored = value.metaType() == QMetaType::fromType<QJSValue>()
        ? value.value<QJSValue>().toVariant() : value;
    if (key.isEmpty() || state(key) == stored) return;
    settings_->setValue("ui/" + key, stored);
    emit preferencesChanged();
}
