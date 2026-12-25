pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

WindowDialog {
    id: root
    property var screen: root.QsWindow.window?.screen
    property var brightnessMonitor: Brightness.getMonitorForScreen(screen)
    backgroundWidth: 384
    backgroundHeight: 620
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
            text: Translation.tr("Eye protection")
        }

        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pixelSize: Appearance.font.pixelSize.smallie
            color: Appearance.m3colors.m3onSurfaceVariant
            text: Translation.tr("Adjust warmth, brightness and gamma")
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

    // Scrollable M3 grouped cards
    StyledFlickable {
        id: nightLightFlickable
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: cardsColumn.implicitHeight
        clip: true

        ColumnLayout {
            id: cardsColumn
            width: nightLightFlickable.width
            spacing: 12

            // Night Light Hero Card
            Rectangle {
                id: nightLightCard
                Layout.fillWidth: true
                radius: 26
                color: Hyprsunset.temperatureActive
                    ? Appearance.colors.colSecondaryContainer
                    : Appearance.m3colors.m3surfaceContainer
                implicitHeight: nightLightCardCol.implicitHeight + 28

                Behavior on color {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }

                ColumnLayout {
                    id: nightLightCardCol
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                        leftMargin: 16
                        rightMargin: 14
                    }
                    spacing: 10

                    // Main Night Light toggle row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 40
                            implicitHeight: 40
                            radius: Appearance.rounding.full
                            color: Hyprsunset.temperatureActive
                                ? Appearance.m3colors.m3primary
                                : Appearance.m3colors.m3surfaceContainerHighest

                            MaterialSymbol {
                                anchors.centerIn: parent
                                iconSize: 20
                                fill: Hyprsunset.temperatureActive ? 1 : 0
                                text: "bedtime"
                                color: Hyprsunset.temperatureActive
                                    ? Appearance.m3colors.m3onPrimary
                                    : Appearance.m3colors.m3onSurfaceVariant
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
                                color: Hyprsunset.temperatureActive
                                    ? Appearance.colors.colOnSecondaryContainer
                                    : Appearance.m3colors.m3onSurface
                                text: Translation.tr("Night Light")
                            }

                            StyledText {
                                Layout.fillWidth: true
                                font.pixelSize: Appearance.font.pixelSize.smallie
                                color: Hyprsunset.temperatureActive
                                    ? ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.15)
                                    : Appearance.m3colors.m3onSurfaceVariant
                                text: `${Math.round(Config.options.light.night.colorTemperature)}K`
                            }
                        }

                        StyledSwitch {
                            id: nightLightSwitch
                            scale: 0.9
                            checked: Hyprsunset.temperatureActive
                            onToggled: Hyprsunset.toggleTemperature(nightLightSwitch.checked)
                            Binding {
                                target: nightLightSwitch
                                property: "checked"
                                value: Hyprsunset.temperatureActive
                            }
                        }
                    }

                    // Intensity slider
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        RowLayout {
                            Layout.fillWidth: true
                            StyledText {
                                Layout.fillWidth: true
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: Hyprsunset.temperatureActive
                                    ? ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.15)
                                    : Appearance.m3colors.m3onSurfaceVariant
                                text: Translation.tr("Intensity")
                            }
                            StyledText {
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: Hyprsunset.temperatureActive
                                    ? Appearance.colors.colOnSecondaryContainer
                                    : Appearance.m3colors.m3onSurfaceVariant
                                text: `${Math.round(Config.options.light.night.colorTemperature)}K`
                            }
                        }

                        StyledSlider {
                            Layout.fillWidth: true
                            from: 6500
                            to: 1200
                            stopIndicatorValues: [5000, 1200]
                            value: Config.options.light.night.colorTemperature
                            onMoved: Config.options.light.night.colorTemperature = value
                            tooltipContent: `${Math.round(value)}K`
                            configuration: StyledSlider.Configuration.S
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Hyprsunset.temperatureActive
                            ? ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.78)
                            : Appearance.colors.colOutlineVariant
                    }

                    // Automatic schedule row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        MaterialSymbol {
                            Layout.alignment: Qt.AlignVCenter
                            iconSize: 20
                            text: "night_sight_auto"
                            color: Hyprsunset.temperatureActive
                                ? Appearance.colors.colOnSecondaryContainer
                                : Appearance.m3colors.m3onSurfaceVariant
                        }

                        StyledText {
                            Layout.fillWidth: true
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Hyprsunset.temperatureActive
                                ? Appearance.colors.colOnSecondaryContainer
                                : Appearance.m3colors.m3onSurface
                            text: Translation.tr("Automatic")
                        }

                        StyledSwitch {
                            id: autoNightSwitch
                            scale: 0.85
                            checked: Config.options.light.night.automatic
                            onToggled: Config.options.light.night.automatic = autoNightSwitch.checked
                            Binding {
                                target: autoNightSwitch
                                property: "checked"
                                value: Config.options.light.night.automatic
                            }
                        }
                    }
                }
            }

            // Brightness & Gamma Card
            Rectangle {
                Layout.fillWidth: true
                radius: 24
                color: Appearance.m3colors.m3surfaceContainer
                implicitHeight: displayCardCol.implicitHeight + 28

                ColumnLayout {
                    id: displayCardCol
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                        leftMargin: 16
                        rightMargin: 16
                    }
                    spacing: 10

                    // Brightness
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            MaterialSymbol {
                                iconSize: 20
                                text: "light_mode"
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }

                            StyledText {
                                Layout.fillWidth: true
                                font.pixelSize: Appearance.font.pixelSize.small
                                font.weight: Font.Medium
                                color: Appearance.m3colors.m3onSurface
                                text: Translation.tr("Brightness")
                            }

                            StyledText {
                                font.pixelSize: Appearance.font.pixelSize.smallie
                                color: Appearance.m3colors.m3onSurfaceVariant
                                text: `${Math.round((root.brightnessMonitor?.brightness ?? 1) * 100)}%`
                            }
                        }

                        StyledSlider {
                            Layout.fillWidth: true
                            value: root.brightnessMonitor?.brightness ?? 1
                            onMoved: {
                                if (root.brightnessMonitor) {
                                    root.brightnessMonitor.setBrightness(value);
                                }
                            }
                            tooltipContent: `${Math.round(value * 100)}%`
                            configuration: StyledSlider.Configuration.S
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Appearance.colors.colOutlineVariant
                    }

                    // Gamma
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            MaterialSymbol {
                                iconSize: 20
                                text: "contrast"
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }

                            StyledText {
                                Layout.fillWidth: true
                                font.pixelSize: Appearance.font.pixelSize.small
                                font.weight: Font.Medium
                                color: Appearance.m3colors.m3onSurface
                                text: Translation.tr("Gamma")
                            }

                            StyledText {
                                font.pixelSize: Appearance.font.pixelSize.smallie
                                color: Appearance.m3colors.m3onSurfaceVariant
                                text: `${Math.round(Hyprsunset.gamma)}%`
                            }
                        }

                        StyledSlider {
                            Layout.fillWidth: true
                            from: Hyprsunset.gammaLowerLimit / 100
                            value: Hyprsunset.gamma / 100
                            onMoved: Hyprsunset.setGamma(value * 100)
                            tooltipContent: `${Math.round(value * 100)}%`
                            configuration: StyledSlider.Configuration.S
                        }
                    }
                }
            }

            // Anti-flashbang Card
            Rectangle {
                Layout.fillWidth: true
                radius: 24
                color: Appearance.m3colors.m3surfaceContainer
                implicitHeight: flashbangCardCol.implicitHeight + 28

                ColumnLayout {
                    id: flashbangCardCol
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                        leftMargin: 16
                        rightMargin: 14
                    }
                    spacing: 10

                    StyledText {
                        Layout.fillWidth: true
                        font.pixelSize: Appearance.font.pixelSize.smallie
                        font.weight: Font.Medium
                        color: Appearance.m3colors.m3onSurfaceVariant
                        text: Translation.tr("Anti-flashbang (experimental)")
                    }

                    // Content adjustment
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 36

                        RowLayout {
                            anchors.fill: parent
                            spacing: 12

                            MaterialSymbol {
                                iconSize: 20
                                text: "filter"
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }

                            StyledText {
                                Layout.fillWidth: true
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.m3colors.m3onSurface
                                elide: Text.ElideRight
                                text: Translation.tr("Content adjustment")
                            }

                            StyledSwitch {
                                id: shaderSwitch
                                scale: 0.85
                                checked: HyprlandAntiFlashbangShader.enabled
                                onToggled: {
                                    if (shaderSwitch.checked) HyprlandAntiFlashbangShader.enable();
                                    else HyprlandAntiFlashbangShader.disable();
                                }
                                Binding {
                                    target: shaderSwitch
                                    property: "checked"
                                    value: HyprlandAntiFlashbangShader.enabled
                                }
                                StyledToolTip {
                                    text: Translation.tr("<b>Dims screen content</b> as needed.<br><br>Pros: Immediately responsive<br>Cons: Expensive and can hurt color accuracy<br><br><i>Uses a Hyprland screen shader</i>")
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Appearance.colors.colOutlineVariant
                    }

                    // Brightness adjustment
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 36

                        RowLayout {
                            anchors.fill: parent
                            spacing: 12

                            MaterialSymbol {
                                iconSize: 20
                                text: "brightness_auto"
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }

                            StyledText {
                                Layout.fillWidth: true
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.m3colors.m3onSurface
                                elide: Text.ElideRight
                                text: Translation.tr("Brightness adjustment")
                            }

                            StyledSwitch {
                                id: brightnessAdjSwitch
                                scale: 0.85
                                checked: Config.options.light.antiFlashbang.enable
                                onToggled: Config.options.light.antiFlashbang.enable = brightnessAdjSwitch.checked
                                Binding {
                                    target: brightnessAdjSwitch
                                    property: "checked"
                                    value: Config.options.light.antiFlashbang.enable
                                }
                                StyledToolTip {
                                    text: Translation.tr("Adapts the <b>display (physical screen) brightness</b><br><br>Pros: Less expensive, retains colors<br>Cons: Not immediately responsive<br><br><i>Adjusts display brightness after each Hyprland IPC event</i>")
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Footer: primary pill OK button
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 2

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
