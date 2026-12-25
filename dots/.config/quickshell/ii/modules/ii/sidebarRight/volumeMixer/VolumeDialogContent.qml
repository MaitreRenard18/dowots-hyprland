pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire

ColumnLayout {
    id: root
    required property bool isSink
    readonly property list<var> appPwNodes: isSink ? Audio.outputAppNodes : Audio.inputAppNodes
    readonly property list<var> devices: isSink ? Audio.outputDevices : Audio.inputDevices
    readonly property bool hasApps: appPwNodes.length > 0
    readonly property PwNode defaultNode: isSink ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
    readonly property bool defaultMuted: defaultNode?.audio?.muted ?? false
    readonly property real defaultVolume: defaultNode?.audio?.volume ?? 0

    spacing: 12

    // Master Volume Hero Pill Card (Android 16 style)
    Rectangle {
        visible: root.defaultNode !== null
        Layout.fillWidth: true
        radius: 26
        color: Appearance.colors.colSecondaryContainer
        implicitHeight: masterVolColumn.implicitHeight + 24

        ColumnLayout {
            id: masterVolColumn
            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                leftMargin: 14
                rightMargin: 14
            }
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                RippleButton {
                    id: masterMuteBtn
                    padding: 0
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 40
                    implicitHeight: 40
                    buttonRadius: Appearance.rounding.full
                    colBackground: root.defaultMuted
                        ? Appearance.m3colors.m3surfaceContainerHigh
                        : Appearance.m3colors.m3primary
                    colBackgroundHover: root.defaultMuted
                        ? Appearance.m3colors.m3surfaceContainerHighest
                        : Appearance.colors.colPrimaryHover
                    colRipple: root.defaultMuted
                        ? Appearance.colors.colSurfaceContainerHighestActive
                        : Appearance.colors.colPrimaryActive
                    onClicked: {
                        if (root.isSink) Audio.toggleMute();
                        else Audio.toggleMicMute();
                    }

                    contentItem: MaterialSymbol {
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        iconSize: 20
                        fill: 1
                        text: root.defaultMuted
                            ? (root.isSink ? "volume_off" : "mic_off")
                            : (root.isSink ? "volume_up" : "mic")
                        color: root.defaultMuted
                            ? Appearance.m3colors.m3onSurfaceVariant
                            : Appearance.m3colors.m3onPrimary
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 1

                    StyledText {
                        Layout.fillWidth: true
                        font.pixelSize: Appearance.font.pixelSize.small
                        font.weight: Font.Medium
                        color: Appearance.colors.colOnSecondaryContainer
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: root.defaultNode ? Audio.friendlyDeviceName(root.defaultNode) : Translation.tr("Unknown")
                    }

                    StyledText {
                        Layout.fillWidth: true
                        font.pixelSize: Appearance.font.pixelSize.smallie
                        color: ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.15)
                        text: root.defaultMuted
                            ? Translation.tr("Muted")
                            : `${Math.round(root.defaultVolume * 100)}%`
                    }
                }
            }

            StyledSlider {
                Layout.fillWidth: true
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                value: root.defaultVolume
                onMoved: {
                    if (root.defaultNode?.audio) {
                        root.defaultNode.audio.volume = value;
                    }
                }
                configuration: StyledSlider.Configuration.S
            }
        }
    }

    // Scrollable Devices + Per-App Mixer
    StyledFlickable {
        id: mixerFlickable
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: mixerColumn.implicitHeight
        clip: true

        ColumnLayout {
            id: mixerColumn
            width: mixerFlickable.width
            spacing: 8

            // Output / Input Devices section (Android 16 selectable rows)
            StyledText {
                visible: root.devices.length > 0
                Layout.fillWidth: true
                Layout.leftMargin: 6
                Layout.topMargin: 2
                font.pixelSize: Appearance.font.pixelSize.smallie
                font.weight: Font.Medium
                color: Appearance.m3colors.m3onSurfaceVariant
                text: root.isSink ? Translation.tr("Output devices") : Translation.tr("Input devices")
            }

            ColumnLayout {
                visible: root.devices.length > 0
                Layout.fillWidth: true
                spacing: 4

                Repeater {
                    model: ScriptModel {
                        values: root.devices
                    }
                    delegate: RippleButton {
                        id: deviceRow
                        required property var modelData
                        readonly property bool isDefault: modelData?.id === root.defaultNode?.id

                        Layout.fillWidth: true
                        padding: 0
                        implicitHeight: 54
                        buttonRadius: isDefault ? 24 : Appearance.rounding.large
                        colBackground: isDefault
                            ? Appearance.m3colors.m3surfaceContainerHighest
                            : ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHighest, 1)
                        colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                        colRipple: Appearance.colors.colSurfaceContainerHighestActive

                        onClicked: {
                            if (root.isSink) Audio.setDefaultSink(deviceRow.modelData);
                            else Audio.setDefaultSource(deviceRow.modelData);
                        }

                        contentItem: RowLayout {
                            anchors {
                                fill: parent
                                leftMargin: 12
                                rightMargin: 14
                            }
                            spacing: 12

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 36
                                implicitHeight: 36
                                radius: Appearance.rounding.full
                                color: deviceRow.isDefault
                                    ? Appearance.m3colors.m3primary
                                    : Appearance.m3colors.m3surfaceContainer

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    iconSize: 18
                                    fill: deviceRow.isDefault ? 1 : 0
                                    text: root.isSink ? "speaker" : "mic"
                                    color: deviceRow.isDefault
                                        ? Appearance.m3colors.m3onPrimary
                                        : Appearance.m3colors.m3onSurfaceVariant
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                font.pixelSize: Appearance.font.pixelSize.small
                                font.weight: deviceRow.isDefault ? Font.Medium : Font.Normal
                                color: Appearance.m3colors.m3onSurface
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: Audio.friendlyDeviceName(deviceRow.modelData)
                            }

                            MaterialSymbol {
                                visible: deviceRow.isDefault
                                Layout.alignment: Qt.AlignVCenter
                                iconSize: 20
                                text: "check"
                                color: Appearance.colors.colPrimary
                            }
                        }
                    }
                }
            }

            // Applications mixer section
            StyledText {
                Layout.fillWidth: true
                Layout.leftMargin: 6
                Layout.topMargin: 8
                font.pixelSize: Appearance.font.pixelSize.smallie
                font.weight: Font.Medium
                color: Appearance.m3colors.m3onSurfaceVariant
                text: Translation.tr("Applications")
            }

            Repeater {
                model: ScriptModel {
                    values: root.appPwNodes
                }
                delegate: VolumeMixerEntry {
                    required property var modelData
                    node: modelData
                    Layout.fillWidth: true
                }
            }

            // Compact empty state when no app streams are active
            RowLayout {
                visible: !root.hasApps
                Layout.fillWidth: true
                Layout.topMargin: 8
                Layout.bottomMargin: 8
                Layout.leftMargin: 6
                spacing: 10

                MaterialSymbol {
                    iconSize: 20
                    text: "graphic_eq"
                    color: Appearance.m3colors.m3onSurfaceVariant
                }
                StyledText {
                    Layout.fillWidth: true
                    font.pixelSize: Appearance.font.pixelSize.smallie
                    color: Appearance.m3colors.m3onSurfaceVariant
                    text: Translation.tr("No applications")
                }
            }
        }
    }
}
