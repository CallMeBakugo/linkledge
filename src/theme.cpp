// Theme watching follows Omacut (MIT, David Heinemeier Hansson).
#include "theme.h"

#include <QColor>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QSettings>
#include <algorithm>
#include <cmath>

Theme::Theme(const QString &directory, QObject *parent, const QString &hyprctl)
    : QObject(parent),
      m_directory(directory.isEmpty() ? QDir::homePath() + "/.local/state/omarchy/current" : directory) {
    QFile palettes(":/palettes.json");
    if (!palettes.open(QIODevice::ReadOnly))
        qFatal("Missing embedded appearance palettes");
    m_palettes = QJsonDocument::fromJson(palettes.readAll()).object().toVariantMap();
    const auto saved = QSettings().value("appearance/theme", "olive").toString();
    if (m_palettes.contains(saved))
        m_mode = saved;
    m_debounce.setSingleShot(true);
    m_debounce.setInterval(80);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, [this] { m_debounce.start(); });
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, [this] { m_debounce.start(); });
    connect(&m_debounce, &QTimer::timeout, this, &Theme::reload);

    // Corners follow Hyprland's effective rounding, which themes and personal
    // overrides can both set, so ask hyprctl rather than reading its config.
    // Without Hyprland the corners stay sharp, like Omarchy's default.
    m_hyprctl = !hyprctl.isEmpty() ? hyprctl
                : directory.isEmpty() && !qEnvironmentVariableIsEmpty("HYPRLAND_INSTANCE_SIGNATURE")
                    ? QStandardPaths::findExecutable("hyprctl")
                    : QString();
    m_roundingTimeout.setSingleShot(true);
    m_roundingTimeout.setInterval(500);
    connect(&m_roundingTimeout, &QTimer::timeout, &m_roundingProcess, &QProcess::kill);
    connect(&m_roundingProcess, &QProcess::errorOccurred, this, [this] { m_roundingTimeout.stop(); });
    connect(
        &m_roundingProcess, &QProcess::finished, this, [this](int code, QProcess::ExitStatus status) {
            m_roundingTimeout.stop();
            const auto value =
                QJsonDocument::fromJson(m_roundingProcess.readAllStandardOutput()).object().value("int");
            if (code != 0 || status != QProcess::NormalExit || !value.isDouble() || value.toInt(-1) < 0)
                return;
            if (value.toInt() != m_radius) {
                m_radius = value.toInt();
                emit changed();
            }
        });
    m_roundingPoll.setInterval(1000);
    connect(&m_roundingPoll, &QTimer::timeout, this, &Theme::refreshRounding);
    if (!m_hyprctl.isEmpty())
        m_roundingPoll.start();
    reload();
}

Theme::~Theme() {
    if (m_roundingProcess.state() != QProcess::NotRunning) {
        m_roundingProcess.kill();
        m_roundingProcess.waitForFinished(1000);
    }
}

void Theme::refreshRounding() {
    if (m_hyprctl.isEmpty() || m_roundingProcess.state() != QProcess::NotRunning)
        return;
    m_roundingProcess.start(m_hyprctl, {"-j", "getoption", "decoration:rounding"});
    m_roundingTimeout.start();
}

QString Theme::readAccent(const QString &path) {
    QFile file(path);
    if (file.open(QIODevice::ReadOnly)) {
        const QRegularExpression expression(R"re(^\s*accent\s*=\s*["'](#[0-9a-fA-F]{6})["'])re",
                                            QRegularExpression::MultilineOption);
        const auto match = expression.match(QString::fromUtf8(file.readAll()));
        if (match.hasMatch())
            return match.captured(1);
    }
    return "#FFD60A";
}

void Theme::setMode(const QString &mode) {
    if (mode == m_mode || !m_palettes.contains(mode))
        return;
    QSettings().setValue("appearance/theme", mode);
    m_mode = mode;
    emit modeChanged();
    emit changed();
}

static double luminance(const QColor &color) {
    auto linear = [](double v) { return v <= .04045 ? v / 12.92 : std::pow((v + .055) / 1.055, 2.4); };
    return .2126 * linear(color.redF()) + .7152 * linear(color.greenF()) + .0722 * linear(color.blueF());
}

QString Theme::accentForeground() const {
    return luminance(QColor(m_accent)) > .179 ? "black" : "white";
}

QString Theme::controlAccent() const {
    // The desktop accent can be pale yellow on white or deep blue on black.
    // Use a contrasting shade for small controls and focus indicators.
    const QColor original(m_accent);
    const double surface = luminance(QColor(colors().value("selected").toString()));
    QColor shade = original;
    const double target = surface > .179 ? 0.0 : 1.0;
    for (int step = 1; step <= 20; ++step) {
        const double ink = luminance(shade);
        if ((std::max(ink, surface) + .05) / (std::min(ink, surface) + .05) >= 4.5)
            break;
        const double t = step / 20.0;
        auto mix = [=](double c) { return c * (1 - t) + target * t; };
        shade = QColor::fromRgbF(mix(original.redF()), mix(original.greenF()), mix(original.blueF()));
    }
    return shade.name();
}

void Theme::reload() {
    refreshRounding();
    const auto paths = m_watcher.files() + m_watcher.directories();
    if (!paths.isEmpty())
        m_watcher.removePaths(paths);

    // A theme switch replaces symlinks and files, so watch the parents too and
    // re-arm after every change. Watching the nearest existing ancestor means
    // installing Omarchy later works without restarting the app.
    QString ancestor = m_directory;
    while (!QFileInfo::exists(ancestor) && ancestor != "/")
        ancestor = QFileInfo(ancestor).absolutePath();
    QStringList candidates{ancestor, QFileInfo(ancestor).absolutePath(), m_directory,
                           m_directory + "/theme", m_directory + "/theme/colors.toml"};
    candidates.removeDuplicates();
    for (const auto &path : candidates)
        if (QFileInfo::exists(path))
            m_watcher.addPath(path);

    const auto accent = readAccent(m_directory + "/theme/colors.toml");
    if (accent != m_accent) {
        m_accent = accent;
        emit changed();
    }
}
