pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.services.network
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell

WindowDialog {
    id: root
    backgroundWidth: 384
    backgroundHeight: 580
    backgroundRadius: Appearance.rounding.verylarge
    contentMargins: 22

    property bool activeWifiExpanded: false
    readonly property var availableNetworks: Network.friendlyWifiNetworks.filter(n => !n.active)
    readonly property int activeStrength: Network.active?.strength ?? Network.networkStrength ?? 0
    readonly property string activeWifiIcon: activeStrength > 80
        ? "signal_wifi_4_bar"
        : activeStrength > 60
            ? "network_wifi_3_bar"
            : activeStrength > 40
                ? "network_wifi_2_bar"
                : activeStrength > 20
                    ? "network_wifi_1_bar"
                    : "signal_wifi_0_bar"

    Timer {
        id: postEnableRescanTimer
        interval: 900
        repeat: false
        onTriggered: {
            if (Network.wifiEnabled) Network.rescanWifi();
        }
    }

    // Android 16 centered header ("Internet")
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6

        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Appearance.font.pixelSize.huge
            font.weight: Font.Normal
            color: Appearance.m3colors.m3onSurface
            text: Translation.tr("Internet")
        }

        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pixelSize: Appearance.font.pixelSize.smallie
            color: Appearance.m3colors.m3onSurfaceVariant
            text: Translation.tr("Tap a network to connect")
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
                visible: (Network.wifiScanning || Network.wifiConnecting) && Network.wifiEnabled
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

    // Android 16 Active Connection Hero Pill Card (Ethernet)
    Rectangle {
        visible: Network.ethernet
        Layout.fillWidth: true
        Layout.topMargin: 2
        radius: 28
        color: Appearance.colors.colSecondaryContainer
        implicitHeight: 66

        RowLayout {
            anchors {
                fill: parent
                leftMargin: 18
                rightMargin: 10
            }
            spacing: 14

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                iconSize: 22
                text: "lan"
                color: Appearance.colors.colOnSecondaryContainer
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                StyledText {
                    Layout.fillWidth: true
                    font.pixelSize: Appearance.font.pixelSize.small
                    font.weight: Font.Medium
                    color: Appearance.colors.colOnSecondaryContainer
                    elide: Text.ElideRight
                    text: (Network.networkName && Network.networkName.length > 0 && !Network.active)
                        ? Network.networkName
                        : Translation.tr("Ethernet")
                    textFormat: Text.PlainText
                }

                StyledText {
                    Layout.fillWidth: true
                    font.pixelSize: Appearance.font.pixelSize.smallie
                    color: ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.15)
                    text: Translation.tr("Connected")
                }
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 1
                implicitHeight: 26
                color: ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.55)
            }

            RippleButton {
                padding: 0
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 38
                implicitHeight: 38
                buttonRadius: Appearance.rounding.full
                colBackground: ColorUtils.transparentize(Appearance.colors.colSecondaryContainerHover, 1)
                colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                colRipple: Appearance.colors.colSecondaryContainerActive
                onClicked: {
                    Quickshell.execDetached(["bash", "-c", `${Config.options.apps.networkEthernet}`]);
                    GlobalStates.sidebarRightOpen = false;
                }

                contentItem: MaterialSymbol {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    iconSize: 20
                    text: "settings"
                    color: Appearance.colors.colOnSecondaryContainer
                }
            }
        }
    }

    // Android 16 Active Connection Hero Pill Card (Connected Wi-Fi)
    Rectangle {
        id: activeWifiCard
        visible: Network.wifiEnabled && Network.active !== null
        Layout.fillWidth: true
        Layout.topMargin: Network.ethernet ? 0 : 2
        radius: 28
        color: Appearance.colors.colSecondaryContainer
        implicitHeight: activeWifiColumn.implicitHeight

        ColumnLayout {
            id: activeWifiColumn
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
            }
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                spacing: 0

                RippleButton {
                    Layout.fillWidth: true
                    implicitHeight: 66
                    buttonRadius: 28
                    colBackground: ColorUtils.transparentize(Appearance.colors.colSecondaryContainerHover, 1)
                    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                    colRipple: Appearance.colors.colSecondaryContainerActive
                    onClicked: root.activeWifiExpanded = !root.activeWifiExpanded

                    contentItem: RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 18
                            rightMargin: 10
                        }
                        spacing: 14

                        MaterialSymbol {
                            Layout.alignment: Qt.AlignVCenter
                            iconSize: 22
                            text: root.activeWifiIcon
                            color: Appearance.colors.colOnSecondaryContainer
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 2

                            StyledText {
                                Layout.fillWidth: true
                                font.pixelSize: Appearance.font.pixelSize.small
                                font.weight: Font.Medium
                                color: Appearance.colors.colOnSecondaryContainer
                                elide: Text.ElideRight
                                text: Network.active?.ssid ?? ""
                                textFormat: Text.PlainText
                            }

                            StyledText {
                                Layout.fillWidth: true
                                font.pixelSize: Appearance.font.pixelSize.smallie
                                color: ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.15)
                                text: Network.wifiStatus === "limited"
                                    ? Translation.tr("Limited connection")
                                    : Translation.tr("Connected")
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 1
                    implicitHeight: 26
                    color: ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.55)
                }

                RippleButton {
                    padding: 0
                    Layout.alignment: Qt.AlignVCenter
                    Layout.leftMargin: 6
                    Layout.rightMargin: 10
                    implicitWidth: 38
                    implicitHeight: 38
                    buttonRadius: Appearance.rounding.full
                    colBackground: ColorUtils.transparentize(Appearance.colors.colSecondaryContainerHover, 1)
                    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                    colRipple: Appearance.colors.colSecondaryContainerActive
                    onClicked: root.activeWifiExpanded = !root.activeWifiExpanded

                    contentItem: MaterialSymbol {
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        iconSize: 20
                        text: "settings"
                        color: Appearance.colors.colOnSecondaryContainer
                        rotation: root.activeWifiExpanded ? 60 : 0
                        Behavior on rotation {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }
                    }
                }
            }

            // Expanded actions for connected Wi-Fi (Captive portal / Forget / Disconnect)
            RowLayout {
                visible: root.activeWifiExpanded || ((Network.active?.security ?? "").trim().length === 0 && Network.active !== null)
                Layout.fillWidth: true
                Layout.leftMargin: 14
                Layout.rightMargin: 14
                Layout.topMargin: 0
                Layout.bottomMargin: 12
                spacing: 8

                RippleButton {
                    id: portalBtn
                    visible: (Network.active !== null && (Network.active?.security ?? "").trim().length === 0)
                    padding: 0
                    implicitHeight: 32
                    implicitWidth: portalLabel.implicitWidth + 24
                    buttonRadius: Appearance.rounding.full
                    colBackground: Appearance.m3colors.m3surfaceContainerHigh
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: {
                        Network.openPublicWifiPortal();
                        GlobalStates.sidebarRightOpen = false;
                    }

                    contentItem: StyledText {
                        id: portalLabel
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.pixelSize: Appearance.font.pixelSize.smallie
                        color: Appearance.m3colors.m3onSurface
                        text: Translation.tr("Open network portal")
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                RippleButton {
                    id: activeForgetBtn
                    visible: root.activeWifiExpanded
                    padding: 0
                    implicitHeight: 32
                    implicitWidth: activeForgetLabel.implicitWidth + 24
                    buttonRadius: Appearance.rounding.full
                    colBackground: Appearance.m3colors.m3errorContainer
                    colBackgroundHover: ColorUtils.mix(Appearance.m3colors.m3errorContainer, Appearance.m3colors.m3onErrorContainer, 0.9)
                    colRipple: ColorUtils.mix(Appearance.m3colors.m3errorContainer, Appearance.m3colors.m3onErrorContainer, 0.8)
                    onClicked: {
                        Network.forgetWifiNetwork(Network.active?.ssid ?? "");
                        root.activeWifiExpanded = false;
                    }

                    contentItem: StyledText {
                        id: activeForgetLabel
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.pixelSize: Appearance.font.pixelSize.smallie
                        font.weight: Font.Medium
                        color: Appearance.m3colors.m3onErrorContainer
                        text: Translation.tr("Forget")
                    }
                }

                RippleButton {
                    id: activeDisconnectBtn
                    visible: root.activeWifiExpanded
                    padding: 0
                    implicitHeight: 32
                    implicitWidth: activeDisconnectLabel.implicitWidth + 24
                    buttonRadius: Appearance.rounding.full
                    colBackground: Appearance.colors.colPrimary
                    colBackgroundHover: Appearance.colors.colPrimaryHover
                    colRipple: Appearance.colors.colPrimaryActive
                    onClicked: {
                        Network.disconnectWifiNetwork();
                        root.activeWifiExpanded = false;
                    }

                    contentItem: StyledText {
                        id: activeDisconnectLabel
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.pixelSize: Appearance.font.pixelSize.smallie
                        font.weight: Font.Medium
                        color: Appearance.colors.colOnPrimary
                        text: Translation.tr("Disconnect")
                    }
                }
            }
        }
    }

    // Master Wi-Fi toggle row ("Wi-Fi [switch]")
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 6
        Layout.topMargin: 2
        spacing: 12

        StyledText {
            Layout.fillWidth: true
            font.pixelSize: Appearance.font.pixelSize.normal
            color: Appearance.m3colors.m3onSurface
            text: Translation.tr("Wi-Fi")
        }

        StyledSwitch {
            id: wifiSwitch
            scale: 0.9
            checked: Network.wifiEnabled
            onToggled: {
                Network.enableWifi(wifiSwitch.checked);
                if (wifiSwitch.checked) {
                    postEnableRescanTimer.restart();
                } else {
                    root.activeWifiExpanded = false;
                }
            }
            Binding {
                target: wifiSwitch
                property: "checked"
                value: Network.wifiEnabled
            }
        }
    }

    // Available Wi-Fi networks + "> Tout voir"
    StyledFlickable {
        id: wifiFlickable
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: wifiListColumn.implicitHeight
        clip: true

        ColumnLayout {
            id: wifiListColumn
            width: wifiFlickable.width
            spacing: 2

            // Empty state when Wi-Fi is disabled
            ColumnLayout {
                visible: !Network.wifiEnabled
                Layout.fillWidth: true
                Layout.topMargin: 42
                spacing: 10

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: "wifi_off"
                    iconSize: 36
                    color: Appearance.m3colors.m3onSurfaceVariant
                }
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.m3colors.m3onSurfaceVariant
                    text: Translation.tr("Wi-Fi is turned off")
                }
            }

            // Available networks list
            Repeater {
                model: ScriptModel {
                    values: Network.wifiEnabled ? root.availableNetworks : []
                }
                delegate: WifiNetworkItem {
                    required property WifiAccessPoint modelData
                    wifiNetwork: modelData
                    Layout.fillWidth: true
                }
            }

            // Empty hint while scanning or no networks
            StyledText {
                visible: Network.wifiEnabled && root.availableNetworks.length === 0 && Network.active === null
                Layout.fillWidth: true
                Layout.topMargin: 24
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: Appearance.font.pixelSize.smallie
                color: Appearance.m3colors.m3onSurfaceVariant
                text: Network.wifiScanning ? Translation.tr("Searching...") : Translation.tr("No networks found")
            }

            // Android 16 "> Tout voir" row
            RippleButton {
                id: seeAllBtn
                Layout.fillWidth: true
                Layout.topMargin: 4
                implicitHeight: 54
                buttonRadius: Appearance.rounding.large
                colBackground: ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHighest, 1)
                colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                colRipple: Appearance.colors.colSurfaceContainerHighestActive
                onClicked: {
                    Quickshell.execDetached(["bash", "-c", `${Network.ethernet ? Config.options.apps.networkEthernet : Config.options.apps.network}`]);
                    GlobalStates.sidebarRightOpen = false;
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
                        text: "chevron_right"
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }

                    StyledText {
                        Layout.fillWidth: true
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.m3colors.m3onSurface
                        text: Translation.tr("See all")
                        horizontalAlignment: Text.AlignLeft
                    }
                }
            }
        }
    }

    // Footer: Rescan button on left, Android 16 primary pill OK button on right
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 2
        spacing: 8

        RippleButton {
            id: rescanBtn
            visible: Network.wifiEnabled
            padding: 0
            implicitWidth: 40
            implicitHeight: 40
            buttonRadius: Appearance.rounding.full
            colBackground: ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHighest, 1)
            colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
            colRipple: Appearance.colors.colSurfaceContainerHighestActive
            onClicked: Network.rescanWifi()

            contentItem: MaterialSymbol {
                anchors.fill: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                iconSize: 20
                text: "refresh"
                color: Appearance.m3colors.m3onSurfaceVariant
            }

            StyledToolTip {
                text: Translation.tr("Rescan")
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
