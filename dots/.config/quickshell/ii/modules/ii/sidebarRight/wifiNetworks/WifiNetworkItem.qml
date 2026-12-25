pragma ComponentBehavior: Bound
import qs
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services
import qs.services.network
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    required property WifiAccessPoint wifiNetwork
    property bool showSavedActions: false
    property bool showPassword: false

    readonly property bool isConnecting: Network.wifiConnectTarget === root.wifiNetwork && !(root.wifiNetwork?.active ?? false)
    readonly property bool isSaved: Network.isWifiSaved(root.wifiNetwork?.ssid ?? "")
    readonly property bool isAskingPassword: root.wifiNetwork?.askingPassword ?? false
    readonly property int strength: root.wifiNetwork?.strength ?? 0
    readonly property string signalIcon: strength > 80
        ? "signal_wifi_4_bar"
        : strength > 60
            ? "network_wifi_3_bar"
            : strength > 40
                ? "network_wifi_2_bar"
                : strength > 20
                    ? "network_wifi_1_bar"
                    : "signal_wifi_0_bar"

    radius: Appearance.rounding.large
    color: (root.isAskingPassword || root.showSavedActions)
        ? Appearance.m3colors.m3surfaceContainerHighest
        : ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHighest, 1)
    implicitHeight: mainColumn.implicitHeight

    Behavior on color {
        animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
    }

    ColumnLayout {
        id: mainColumn
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
        }
        spacing: 0

        RippleButton {
            id: networkButton
            Layout.fillWidth: true
            enabled: !root.isConnecting
            implicitHeight: 58
            buttonRadius: Appearance.rounding.large
            colBackground: ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHighest, 1)
            colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
            colRipple: Appearance.colors.colSurfaceContainerHighestActive

            onClicked: {
                root.showSavedActions = false;
                Network.connectToWifiNetwork(root.wifiNetwork);
            }
            altAction: () => {
                if (root.isSaved) {
                    root.showSavedActions = !root.showSavedActions;
                }
            }

            contentItem: RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 14
                    rightMargin: 14
                }
                spacing: 16

                MaterialSymbol {
                    Layout.alignment: Qt.AlignVCenter
                    iconSize: 22
                    text: root.signalIcon
                    color: root.isConnecting
                        ? Appearance.colors.colPrimary
                        : Appearance.m3colors.m3onSurfaceVariant
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.m3colors.m3onSurface
                        elide: Text.ElideRight
                        text: root.wifiNetwork?.ssid ?? Translation.tr("Unknown")
                        textFormat: Text.PlainText
                    }

                    StyledText {
                        visible: root.isConnecting || root.isSaved
                        Layout.fillWidth: true
                        font.pixelSize: Appearance.font.pixelSize.smallie
                        color: root.isConnecting
                            ? Appearance.colors.colPrimary
                            : Appearance.m3colors.m3onSurfaceVariant
                        elide: Text.ElideRight
                        text: root.isConnecting
                            ? Translation.tr("Connecting...")
                            : Translation.tr("Saved")
                        textFormat: Text.PlainText
                    }
                }

                MaterialSymbol {
                    visible: (root.wifiNetwork?.isSecure ?? false) && !root.isConnecting
                    Layout.alignment: Qt.AlignVCenter
                    text: "lock"
                    iconSize: 18
                    color: Appearance.m3colors.m3onSurfaceVariant
                }
            }
        }

        // Inline password prompt
        ColumnLayout {
            id: passwordPrompt
            visible: root.isAskingPassword
            Layout.fillWidth: true
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            Layout.topMargin: 2
            Layout.bottomMargin: 12
            spacing: 10

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 44
                radius: Appearance.rounding.full
                color: Appearance.m3colors.m3surfaceContainer

                RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: 14
                        rightMargin: 6
                    }
                    spacing: 10

                    MaterialSymbol {
                        Layout.alignment: Qt.AlignVCenter
                        iconSize: 18
                        text: "key"
                        color: passwordField.activeFocus
                            ? Appearance.colors.colPrimary
                            : Appearance.m3colors.m3onSurfaceVariant
                    }

                    ToolbarTextField {
                        id: passwordField
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        colBackground: "transparent"
                        padding: 0
                        color: Appearance.m3colors.m3onSurface
                        placeholderTextColor: Appearance.m3colors.m3onSurfaceVariant
                        placeholderText: Translation.tr("Password")
                        echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                        inputMethodHints: Qt.ImhSensitiveData

                        onVisibleChanged: {
                            if (visible) forceActiveFocus();
                        }
                        onAccepted: {
                            Network.changePassword(root.wifiNetwork, passwordField.text);
                        }
                    }

                    RippleButton {
                        padding: 0
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 32
                        implicitHeight: 32
                        buttonRadius: Appearance.rounding.full
                        colBackground: ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHighest, 1)
                        colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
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
                spacing: 8

                Item {
                    Layout.fillWidth: true
                }

                DialogButton {
                    buttonText: Translation.tr("Cancel")
                    colEnabled: Appearance.m3colors.m3onSurfaceVariant
                    colBackground: ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHigh, 1)
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHigh
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: {
                        root.wifiNetwork.askingPassword = false;
                    }
                }

                RippleButton {
                    id: connectPwdBtn
                    padding: 0
                    implicitHeight: 36
                    implicitWidth: connectPwdLabel.implicitWidth + 28
                    buttonRadius: Appearance.rounding.full
                    colBackground: Appearance.colors.colPrimary
                    colBackgroundHover: Appearance.colors.colPrimaryHover
                    colRipple: Appearance.colors.colPrimaryActive
                    onClicked: {
                        Network.changePassword(root.wifiNetwork, passwordField.text);
                    }

                    contentItem: StyledText {
                        id: connectPwdLabel
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.pixelSize: Appearance.font.pixelSize.smallie
                        font.weight: Font.Medium
                        color: Appearance.colors.colOnPrimary
                        text: Translation.tr("Connect")
                    }
                }
            }
        }

        // Right-click action row for saved networks (Forget)
        RowLayout {
            visible: root.showSavedActions && root.isSaved && !root.isAskingPassword
            Layout.fillWidth: true
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            Layout.topMargin: 0
            Layout.bottomMargin: 10
            spacing: 8

            Item {
                Layout.fillWidth: true
            }

            RippleButton {
                id: forgetSavedBtn
                padding: 0
                implicitHeight: 32
                implicitWidth: forgetSavedLabel.implicitWidth + 24
                buttonRadius: Appearance.rounding.full
                colBackground: Appearance.m3colors.m3errorContainer
                colBackgroundHover: ColorUtils.mix(Appearance.m3colors.m3errorContainer, Appearance.m3colors.m3onErrorContainer, 0.9)
                colRipple: ColorUtils.mix(Appearance.m3colors.m3errorContainer, Appearance.m3colors.m3onErrorContainer, 0.8)
                onClicked: {
                    Network.forgetWifiNetwork(root.wifiNetwork?.ssid ?? "");
                    root.showSavedActions = false;
                }

                contentItem: StyledText {
                    id: forgetSavedLabel
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: Appearance.font.pixelSize.smallie
                    font.weight: Font.Medium
                    color: Appearance.m3colors.m3onErrorContainer
                    text: Translation.tr("Forget")
                }
            }
        }
    }
}
