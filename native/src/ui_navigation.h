#pragma once

#include <QObject>
#include <QMap>
#include <QPointer>
#include <QSettings>
#include <QVariantList>
#include <memory>

// Only live UI controls register here. Navigation never mutates scientific data.
class UiNavigation final : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList entries READ entries NOTIFY registryChanged)
    Q_PROPERTY(QStringList favorites READ favorites NOTIFY preferencesChanged)
public:
    explicit UiNavigation(QObject *parent = nullptr, const QString &settingsFile = {});
    QVariantList entries() const;
    QStringList favorites() const;
    Q_INVOKABLE void registerTarget(const QString &key, const QString &title, const QString &keywords,
                                   int workspace, const QString &category, QObject *target,
                                   const QString &valueText = {}, bool resettable = false, bool modified = false);
    Q_INVOKABLE void unregisterTarget(const QString &key, QObject *target);
    Q_INVOKABLE QVariantList search(const QString &query, int workspace = -1) const;
    Q_INVOKABLE QVariantMap entry(const QString &key) const;
    Q_INVOKABLE void requestNavigation(const QString &key);
    Q_INVOKABLE void requestReset(const QString &key);
    Q_INVOKABLE bool isFavorite(const QString &key) const;
    Q_INVOKABLE void toggleFavorite(const QString &key);
    Q_INVOKABLE bool sectionExpanded(const QString &key, bool fallback = true) const;
    Q_INVOKABLE void setSectionExpanded(const QString &key, bool expanded);
    Q_INVOKABLE QVariant state(const QString &key, const QVariant &fallback = {}) const;
    Q_INVOKABLE void setState(const QString &key, const QVariant &value);
signals:
    void registryChanged();
    void preferencesChanged();
    void navigateRequested(const QString &key);
    void resetRequested(const QString &key);
private:
    void notifyRegistryChanged();
    bool registryNotificationPending_ = false;
    struct Target { QPointer<QObject> object; QVariantMap metadata; };
    QMap<QString, Target> targets_;
    std::unique_ptr<QSettings> settings_;
};
