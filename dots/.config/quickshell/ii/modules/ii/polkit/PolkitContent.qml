pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

Item {
    id: root
    property bool showPassword: false
    readonly property bool usePasswordChars: (!PolkitService.flow?.responseVisible ?? true) && !showPassword

    Keys.onPressed: event => { // Esc to close
        if (event.key === Qt.Key_Escape) {
            PolkitService.cancel();
        }
    }

    function submit() {
        PolkitService.submit(inputField.text);
    }
    Connections {
        target: PolkitService
        function onInteractionAvailableChanged() {
            if (!PolkitService.interactionAvailable) return;
            inputField.text = "";
            inputField.forceActiveFocus();
        }
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        color: Appearance.colors.colScrim
        opacity: 0
        Component.onCompleted: {
            opacity = 1
        }
        Behavior on opacity {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
    }

    WindowDialog {
        anchors.centerIn: parent
        backgroundWidth: 420
        backgroundRadius: Appearance.rounding.verylarge
        contentMargins: 24
        show: false
        Component.onCompleted: {
            show = true
        }

        // Centered Android 16 header with circular icon badge
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 48
                implicitHeight: 48
                radius: Appearance.rounding.full
                color: Appearance.colors.colSecondaryContainer

                MaterialSymbol {
                    anchors.centerIn: parent
                    iconSize: 24
                    fill: 1
                    text: "security"
                    color: Appearance.colors.colOnSecondaryContainer
                }
            }

            StyledText {
                id: titleText
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: Appearance.font.pixelSize.huge
                font.weight: Font.Normal
                color: Appearance.m3colors.m3onSurface
                text: Translation.tr("Authentication")
            }

            StyledText {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                font.pixelSize: Appearance.font.pixelSize.smallie
                color: Appearance.m3colors.m3onSurfaceVariant
                text: PolkitService.cleanMessage
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
                implicitWidth: 140
                implicitHeight: 4
                radius: Appearance.rounding.full
                color: Appearance.m3colors.m3surfaceContainerHighest
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 4
            implicitHeight: 48
            radius: Appearance.rounding.full
            color: Appearance.m3colors.m3surfaceContainerHighest

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 16
                    rightMargin: 8
                }
                spacing: 10

                MaterialSymbol {
                    Layout.alignment: Qt.AlignVCenter
                    iconSize: 20
                    text: "key"
                    color: inputField.activeFocus
                        ? Appearance.colors.colPrimary
                        : Appearance.m3colors.m3onSurfaceVariant
                }

                ToolbarTextField {
                    id: inputField
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    colBackground: "transparent"
                    padding: 0
                    color: Appearance.m3colors.m3onSurface
                    placeholderTextColor: Appearance.m3colors.m3onSurfaceVariant
                    focus: true
                    enabled: PolkitService.interactionAvailable
                    placeholderText: PolkitService.cleanPrompt
                    echoMode: root.usePasswordChars ? TextInput.Password : TextInput.Normal
                    onAccepted: root.submit()

                    Keys.onPressed: event => { // Esc to close
                        if (event.key === Qt.Key_Escape) {
                            PolkitService.cancel();
                        }
                    }
                }

                RippleButton {
                    visible: !PolkitService.flow?.responseVisible ?? true
                    padding: 0
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 34
                    implicitHeight: 34
                    buttonRadius: Appearance.rounding.full
                    colBackground: ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHigh, 1)
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHigh
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: root.showPassword = !root.showPassword

                    contentItem: MaterialSymbol {
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        iconSize: 18
                        text: root.showPassword ? "visibility_off" : "visibility"
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 8

            Item {
                Layout.fillWidth: true
            }

            DialogButton {
                buttonText: Translation.tr("Cancel")
                colEnabled: Appearance.m3colors.m3onSurfaceVariant
                colBackground: ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHighest, 1)
                colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                colRipple: Appearance.colors.colSurfaceContainerHighestActive
                onClicked: PolkitService.cancel()
            }

            RippleButton {
                id: submitBtn
                enabled: PolkitService.interactionAvailable
                padding: 0
                implicitHeight: 40
                implicitWidth: Math.max(72, submitLabel.implicitWidth + 36)
                buttonRadius: Appearance.rounding.full
                colBackground: Appearance.colors.colPrimary
                colBackgroundHover: Appearance.colors.colPrimaryHover
                colRipple: Appearance.colors.colPrimaryActive
                onClicked: root.submit()

                contentItem: StyledText {
                    id: submitLabel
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
}
