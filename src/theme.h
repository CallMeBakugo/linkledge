#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QProcess>
#include <QTimer>
#include <QVariantMap>

class Theme : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString mode READ mode WRITE setMode NOTIFY modeChanged)
    Q_PROPERTY(QVariantMap colors READ colors NOTIFY modeChanged)
    Q_PROPERTY(QString controlAccent READ controlAccent NOTIFY changed)
    Q_PROPERTY(QString accent READ accent NOTIFY changed)
    Q_PROPERTY(QString accentForeground READ accentForeground NOTIFY changed)
    Q_PROPERTY(int radius READ radius NOTIFY changed)

  public:
    explicit Theme(const QString &currentDirectory = {}, QObject *parent = nullptr,
                   const QString &hyprctl = {});
    ~Theme() override;

    QString mode() const { return m_mode; }
    void setMode(const QString &mode);
    QVariantMap colors() const { return paletteFor(m_mode); }
    Q_INVOKABLE QVariantMap paletteFor(const QString &mode) const { return m_palettes.value(mode).toMap(); }
    QString controlAccent() const;
    QString accent() const { return m_accent; }
    QString accentForeground() const;
    int radius() const { return m_radius; }

    static QString readAccent(const QString &path);

  signals:
    void changed();
    void modeChanged();

  private:
    void reload();
    void refreshRounding();

    QString m_directory;
    QString m_mode = "olive";
    QVariantMap m_palettes;
    QString m_accent = "#FFD60A";
    QFileSystemWatcher m_watcher;
    QTimer m_debounce;
    QString m_hyprctl;
    int m_radius = 0;
    QProcess m_roundingProcess;
    QTimer m_roundingPoll, m_roundingTimeout;
};
