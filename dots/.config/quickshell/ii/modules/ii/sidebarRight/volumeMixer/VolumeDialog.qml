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

WindowDialog {
    id: root
    property bool isSink: true
    backgroundWidth: 384
    backgroundHeight: 600
    backgroundRadius: Appearance.rounding.verylarge
    contentMargins: 22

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
            text: root.isSink ? Translation.tr("Audio output") : Translation.tr("Audio input")
        }

        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pixelSize: Appearance.font.pixelSize.smallie
            color: Appearance.m3colors.m3onSurfaceVariant
            text: root.isSink
                ? Translation.tr("Adjust volume and output device")
                : Translation.tr("Adjust microphone and input device")
        }

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            implicitWidth: 140
            implicitHeight: 4
            radius: Appearance.rounding.full
            color: Appearance.m3colors.m3surfaceContainerHighest
        }
    }

    VolumeDialogContent {
        Layout.fillWidth: true
        Layout.fillHeight: true
        isSink: root.isSink
    }

    // Footer: Settings on left, primary pill OK on right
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
                Quickshell.execDetached(["bash", "-c", `${Config.options.apps.volumeMixer}`]);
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
