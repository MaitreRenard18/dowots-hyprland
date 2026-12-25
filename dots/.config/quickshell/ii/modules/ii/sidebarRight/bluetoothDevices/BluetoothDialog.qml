pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell

WindowDialog {
    id: root
    backgroundWidth: 384
    backgroundHeight: 560
    backgroundRadius: Appearance.rounding.verylarge
    contentMargins: 22

    property bool showAvailableDevices: false
    readonly property bool isDiscovering: Bluetooth.defaultAdapter?.discovering ?? false
    readonly property var savedDevices: [
        ...BluetoothStatus.connectedDevices,
        ...BluetoothStatus.pairedButNotConnectedDevices
    ]
    readonly property bool showingUnpaired: root.showAvailableDevices || root.savedDevices.length === 0

    // Android 16 centered header
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6

        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Appearance.font.pixelSize.huge
            font.weight: Font.Normal
            color: Appearance.m3colors.m3onSurface
            text: Translation.tr("Bluetooth")
        }

        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pixelSize: Appearance.font.pixelSize.smallie
            color: Appearance.m3colors.m3onSurfaceVariant
            text: Translation.tr("Tap to connect or disconnect a device")
        }

        // Centered Android 16 subtle divider / scanning progress pill
        Rectangle {
            id: progressTrack
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            implicitWidth: 140
            implicitHeight: 4
            radius: Appearance.rounding.full
            color: Appearance.m3colors.m3surfaceContainerHighest
            clip: true

            Rectangle {
                id: progressIndicator
                visible: root.isDiscovering && BluetoothStatus.enabled
                height: parent.height
                width: parent.width * 0.42
                radius: Appearance.rounding.full
                color: Appearance.colors.colPrimary
                x: -width

                SequentialAnimation on x {
                    running: progressIndicator.visible
                    loops: Animation.Infinite
                    NumberAnimation {
                        from: -progressIndicator.width
                        to: progressTrack.width
                        duration: 1250
                        easing.type: Easing.InOutCubic
                    }
                }
            }
        }
    }

    // Master Bluetooth toggle row ("Utiliser le Bluetooth")
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 6
        Layout.topMargin: 4
        spacing: 12

        StyledText {
            Layout.fillWidth: true
            font.pixelSize: Appearance.font.pixelSize.normal
            color: Appearance.m3colors.m3onSurface
            text: Translation.tr("Use Bluetooth")
        }

        StyledSwitch {
            id: btSwitch
            scale: 0.9
            checked: BluetoothStatus.enabled
            onToggled: {
                if (!Bluetooth.defaultAdapter) return;
                Bluetooth.defaultAdapter.enabled = btSwitch.checked;
                Bluetooth.defaultAdapter.discovering = btSwitch.checked;
            }
            Binding {
                target: btSwitch
                property: "checked"
                value: BluetoothStatus.enabled
            }
        }
    }

    // Device list + "Associer un nouvel appareil"
    StyledFlickable {
        id: deviceFlickable
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: deviceListColumn.implicitHeight
        clip: true

        ColumnLayout {
            id: deviceListColumn
            width: deviceFlickable.width
            spacing: 4

            // Empty state when Bluetooth is disabled
            ColumnLayout {
                visible: !BluetoothStatus.enabled
                Layout.fillWidth: true
                Layout.topMargin: 48
                spacing: 10

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: "bluetooth_disabled"
                    iconSize: 36
                    color: Appearance.m3colors.m3onSurfaceVariant
                }
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.m3colors.m3onSurfaceVariant
                    text: Translation.tr("Bluetooth is turned off")
                }
            }

            // Connected & saved devices
            Repeater {
                model: ScriptModel {
                    values: BluetoothStatus.enabled ? root.savedDevices : []
                }
                delegate: BluetoothDeviceItem {
                    required property var modelData
                    device: modelData
                    Layout.fillWidth: true
                }
            }

            // Android 16 "+ Associer un nouvel appareil" row
            RippleButton {
                id: pairNewDeviceBtn
                visible: BluetoothStatus.enabled
                Layout.fillWidth: true
                Layout.topMargin: root.savedDevices.length > 0 ? 4 : 0
                implicitHeight: 54
                buttonRadius: Appearance.rounding.large
                colBackground: ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHighest, 1)
                colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                colRipple: Appearance.colors.colSurfaceContainerHighestActive

                onClicked: {
                    root.showAvailableDevices = !root.showAvailableDevices;
                    if (Bluetooth.defaultAdapter && root.showAvailableDevices) {
                        Bluetooth.defaultAdapter.discovering = true;
                    }
                }

                contentItem: RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: 18
                        rightMargin: 14
                    }
                    spacing: 20

                    MaterialSymbol {
                        iconSize: 22
                        text: "add"
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.fillWidth: true
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.m3colors.m3onSurface
                        text: Translation.tr("Pair new device")
                        horizontalAlignment: Text.AlignLeft
                    }

                    MaterialSymbol {
                        visible: root.savedDevices.length > 0
                        iconSize: 20
                        text: "expand_more"
                        color: Appearance.m3colors.m3onSurfaceVariant
                        rotation: root.showAvailableDevices ? 180 : 0
                        Behavior on rotation {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }
                    }
                }
            }

            // Discovered unpaired devices (revealed on "+ Pair new device")
            Repeater {
                model: ScriptModel {
                    values: (BluetoothStatus.enabled && root.showingUnpaired) ? BluetoothStatus.unpairedDevices : []
                }
                delegate: BluetoothDeviceItem {
                    required property var modelData
                    device: modelData
                    Layout.fillWidth: true
                }
            }

            // Subtle searching / empty hint when pairing list is open and empty
            StyledText {
                visible: BluetoothStatus.enabled && root.showingUnpaired && BluetoothStatus.unpairedDevices.length === 0
                Layout.fillWidth: true
                Layout.topMargin: 12
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: Appearance.font.pixelSize.smallie
                color: Appearance.m3colors.m3onSurfaceVariant
                text: root.isDiscovering ? Translation.tr("Searching...") : Translation.tr("No devices found")
            }
        }
    }

    // Footer: Settings on left, Android 16 primary pill OK button on right
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 2
        spacing: 8

        DialogButton {
            buttonText: Translation.tr("Settings")
            colEnabled: Appearance.m3colors.m3onSurfaceVariant
            colBackground: ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHighest, 1)
            colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
            colRipple: Appearance.colors.colSurfaceContainerHighestActive
            onClicked: {
                Quickshell.execDetached(["bash", "-c", `${Config.options.apps.bluetooth}`]);
                GlobalStates.sidebarRightOpen = false;
            }
        }

        Item {
            Layout.fillWidth: true
        }

        RippleButton {
            id: okButton
            padding: 0
            implicitHeight: 40
            implicitWidth: Math.max(72, okLabel.implicitWidth + 36)
            buttonRadius: Appearance.rounding.full
            colBackground: Appearance.colors.colPrimary
            colBackgroundHover: Appearance.colors.colPrimaryHover
            colRipple: Appearance.colors.colPrimaryActive
            onClicked: root.dismiss()

            contentItem: StyledText {
                id: okLabel
                anchors.fill: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Appearance.font.pixelSize.small
                font.weight: Font.Medium
                color: Appearance.colors.colOnPrimary
                text: Translation.tr("OK")
            }
        }
    }
}
