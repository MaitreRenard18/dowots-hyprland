pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    required property var device
    property bool expanded: false
    readonly property bool isConnected: root.device?.connected ?? false
    readonly property bool isPaired: root.device?.paired ?? false

    radius: root.isConnected ? 28 : Appearance.rounding.large
    color: root.isConnected
        ? Appearance.colors.colSecondaryContainer
        : (root.expanded
            ? Appearance.m3colors.m3surfaceContainerHighest
            : ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHighest, 1))
    implicitHeight: mainColumn.implicitHeight

    Behavior on color {
        animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
    }
    Behavior on radius {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    ColumnLayout {
        id: mainColumn
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
        }
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            spacing: 0

            // Primary tap area: connect / disconnect directly
            RippleButton {
                id: mainActionArea
                Layout.fillWidth: true
                implicitHeight: 62
                buttonRadius: root.isConnected ? 28 : Appearance.rounding.large
                colBackground: ColorUtils.transparentize(
                    root.isConnected
                        ? Appearance.colors.colSecondaryContainerHover
                        : Appearance.m3colors.m3surfaceContainerHighest,
                    1
                )
                colBackgroundHover: root.isConnected
                    ? Appearance.colors.colSecondaryContainerHover
                    : Appearance.m3colors.m3surfaceContainerHighest
                colRipple: root.isConnected
                    ? Appearance.colors.colSecondaryContainerActive
                    : Appearance.colors.colSurfaceContainerHighestActive

                onClicked: {
                    if (!root.device) return;
                    if (root.isConnected) {
                        root.device.disconnect();
                    } else if (root.isPaired) {
                        root.device.connect();
                    } else {
                        root.device.pair();
                        root.device.connect();
                    }
                }
                altAction: () => {
                    root.expanded = !root.expanded;
                }

                contentItem: RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: 12
                        rightMargin: 10
                    }
                    spacing: 14

                    // Android 16 circular device icon badge
                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 40
                        implicitHeight: 40
                        radius: Appearance.rounding.full
                        color: root.isConnected
                            ? Appearance.m3colors.m3primary
                            : (root.isPaired
                                ? Appearance.m3colors.m3primary
                                : Appearance.m3colors.m3surfaceContainerHighest)

                        MaterialSymbol {
                            anchors.centerIn: parent
                            iconSize: 20
                            fill: 1
                            text: Icons.getBluetoothDeviceMaterialSymbol(root.device?.icon || "")
                            color: (root.isConnected || root.isPaired)
                                ? Appearance.m3colors.m3onPrimary
                                : Appearance.m3colors.m3onSurfaceVariant
                        }
                    }

                    // Device name & status
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        StyledText {
                            Layout.fillWidth: true
                            font.pixelSize: Appearance.font.pixelSize.small
                            font.weight: root.isConnected ? Font.Medium : Font.Normal
                            color: root.isConnected
                                ? Appearance.colors.colOnSecondaryContainer
                                : Appearance.m3colors.m3onSurface
                            elide: Text.ElideRight
                            text: root.device?.name || Translation.tr("Unknown device")
                            textFormat: Text.PlainText
                        }

                        StyledText {
                            Layout.fillWidth: true
                            font.pixelSize: Appearance.font.pixelSize.smallie
                            color: root.isConnected
                                ? ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.15)
                                : Appearance.m3colors.m3onSurfaceVariant
                            elide: Text.ElideRight
                            text: {
                                if (root.isConnected) {
                                    let status = Translation.tr("Connected");
                                    if (root.device?.batteryAvailable) {
                                        status += ` · ${Math.round(root.device.battery * 100)}%`;
                                    }
                                    return status;
                                }
                                if (root.isPaired) return Translation.tr("Saved");
                                return Translation.tr("Available");
                            }
                            textFormat: Text.PlainText
                        }
                    }
                }
            }

            // Android 16 vertical divider + settings gear (for paired/connected devices)
            Rectangle {
                visible: root.isPaired || root.isConnected
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 1
                implicitHeight: 26
                color: root.isConnected
                    ? ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.55)
                    : Appearance.m3colors.m3outlineVariant
            }

            RippleButton {
                id: settingsBtn
                visible: root.isPaired || root.isConnected
                padding: 0
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: 6
                Layout.rightMargin: 8
                implicitWidth: 38
                implicitHeight: 38
                buttonRadius: Appearance.rounding.full
                colBackground: ColorUtils.transparentize(
                    root.isConnected
                        ? Appearance.colors.colSecondaryContainerHover
                        : Appearance.m3colors.m3surfaceContainerHighest,
                    1
                )
                colBackgroundHover: root.isConnected
                    ? Appearance.colors.colSecondaryContainerHover
                    : Appearance.m3colors.m3surfaceContainerHighest
                colRipple: root.isConnected
                    ? Appearance.colors.colSecondaryContainerActive
                    : Appearance.colors.colSurfaceContainerHighestActive

                onClicked: root.expanded = !root.expanded

                contentItem: MaterialSymbol {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    iconSize: 20
                    text: "settings"
                    color: root.isConnected
                        ? Appearance.colors.colOnSecondaryContainer
                        : Appearance.m3colors.m3onSurfaceVariant
                    rotation: root.expanded ? 60 : 0
                    Behavior on rotation {
                        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                    }
                }
            }
        }

        // Inline expanded actions (Forget / Connect / Disconnect)
        RowLayout {
            visible: root.expanded
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.topMargin: 2
            Layout.bottomMargin: 12
            spacing: 8

            Item {
                Layout.fillWidth: true
            }

            RippleButton {
                id: forgetBtn
                readonly property bool paired: root.isPaired
                padding: 0
                implicitHeight: 34
                implicitWidth: forgetLabel.implicitWidth + 28
                buttonRadius: Appearance.rounding.full
                colBackground: paired
                    ? Appearance.m3colors.m3errorContainer
                    : Appearance.m3colors.m3surfaceContainer
                colBackgroundHover: paired
                    ? ColorUtils.mix(Appearance.m3colors.m3errorContainer, Appearance.m3colors.m3onErrorContainer, 0.9)
                    : Appearance.colors.colSurfaceContainerHighestHover
                colRipple: paired
                    ? ColorUtils.mix(Appearance.m3colors.m3errorContainer, Appearance.m3colors.m3onErrorContainer, 0.8)
                    : Appearance.colors.colSurfaceContainerHighestActive

                onClicked: {
                    if (!root.device) return;
                    if (root.isPaired) {
                        root.device.forget();
                    } else {
                        root.device.pair();
                    }
                    root.expanded = false;
                }

                contentItem: StyledText {
                    id: forgetLabel
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: Appearance.font.pixelSize.smallie
                    font.weight: Font.Medium
                    color: forgetBtn.paired
                        ? Appearance.m3colors.m3onErrorContainer
                        : Appearance.m3colors.m3onSurface
                    text: forgetBtn.paired ? Translation.tr("Forget") : Translation.tr("Pair")
                }
            }

            RippleButton {
                id: connectBtn
                padding: 0
                implicitHeight: 34
                implicitWidth: connectLabel.implicitWidth + 28
                buttonRadius: Appearance.rounding.full
                colBackground: Appearance.colors.colPrimary
                colBackgroundHover: Appearance.colors.colPrimaryHover
                colRipple: Appearance.colors.colPrimaryActive

                onClicked: {
                    if (!root.device) return;
                    if (root.isConnected) {
                        root.device.disconnect();
                    } else {
                        root.device.connect();
                    }
                    root.expanded = false;
                }

                contentItem: StyledText {
                    id: connectLabel
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: Appearance.font.pixelSize.smallie
                    font.weight: Font.Medium
                    color: Appearance.colors.colOnPrimary
                    text: root.isConnected ? Translation.tr("Disconnect") : Translation.tr("Connect")
                }
            }
        }
    }
}
