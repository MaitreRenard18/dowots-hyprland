pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Qt5Compat.GraphicalEffects

Rectangle {
    id: root
    required property PwNode node
    readonly property bool isMuted: root.node?.audio?.muted ?? false
    readonly property real currentVolume: root.node?.audio?.volume ?? 0

    PwObjectTracker {
        objects: [root.node]
    }

    radius: Appearance.rounding.large
    color: Appearance.m3colors.m3surfaceContainer
    implicitHeight: rowLayout.implicitHeight + 20

    RowLayout {
        id: rowLayout
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: 12
            rightMargin: 14
        }
        spacing: 12

        // App icon / mute toggle button
        RippleButton {
            id: muteBtn
            padding: 0
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 40
            implicitHeight: 40
            buttonRadius: Appearance.rounding.full
            colBackground: root.isMuted
                ? Appearance.m3colors.m3surfaceContainerHighest
                : ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHighest, 1)
            colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
            colRipple: Appearance.colors.colSurfaceContainerHighestActive
            onClicked: {
                if (root.node?.audio) {
                    root.node.audio.muted = !root.node.audio.muted;
                }
            }

            StyledToolTip {
                text: root.isMuted ? Translation.tr("Click to unmute") : Translation.tr("Click to mute")
            }

            contentItem: Item {
                anchors.fill: parent

                StyledImage {
                    id: iconImg
                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    visible: false
                    source: {
                        let icon = AppSearch.guessIcon(root.node?.properties["application.icon-name"] ?? "");
                        if (AppSearch.iconExists(icon))
                            return Quickshell.iconPath(icon, "image-missing");
                        icon = AppSearch.guessIcon(root.node?.properties["node.name"] ?? "");
                        return Quickshell.iconPath(icon, "image-missing");
                    }
                }

                Desaturate {
                    anchors.fill: iconImg
                    source: iconImg
                    desaturation: root.isMuted ? 1.0 : 0.0
                    visible: iconImg.source !== ""
                    opacity: root.isMuted ? 0.35 : 1.0

                    Behavior on opacity {
                        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                    }
                    Behavior on desaturation {
                        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                    }
                }

                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: root.isMuted || iconImg.source === ""
                    text: root.isMuted
                        ? (root.node?.isSink ? "volume_off" : "mic_off")
                        : (root.node?.isSink ? "volume_up" : "mic")
                    iconSize: 20
                    color: root.isMuted ? Appearance.m3colors.m3error : Appearance.m3colors.m3onSurfaceVariant
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                StyledText {
                    Layout.fillWidth: true
                    font.pixelSize: Appearance.font.pixelSize.smallie
                    font.weight: Font.Medium
                    color: Appearance.m3colors.m3onSurface
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: {
                        const app = Audio.appNodeDisplayName(root.node);
                        const media = root.node?.properties["media.name"];
                        return media !== undefined && media !== "" ? `${app} · ${media}` : app;
                    }
                }

                StyledText {
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: root.isMuted ? Appearance.m3colors.m3error : Appearance.m3colors.m3onSurfaceVariant
                    text: root.isMuted
                        ? Translation.tr("Muted")
                        : `${Math.round(root.currentVolume * 100)}%`
                }
            }

            StyledSlider {
                id: slider
                Layout.fillWidth: true
                value: root.currentVolume
                onMoved: {
                    if (root.node?.audio) {
                        root.node.audio.volume = value;
                    }
                }
                configuration: StyledSlider.Configuration.S
            }
        }
    }
}
