pragma ComponentBehavior: Bound

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland

Item {
    id: root

    required property Item anchorItem
    property int workspaceId: 1
    property int slotIndex: 0
    property real slotWidth: 26
    property var windows: []
    property bool hovered: false
    property bool popupHovered: false
    property bool keepOpen: false

    readonly property bool shouldShow: (root.hovered || root.popupHovered) && (root.windows?.length ?? 0) > 0 && !GlobalStates.overviewOpen && !GlobalStates.appDrawerOpen

    onShouldShowChanged: {
        if (shouldShow) {
            closeGraceTimer.stop();
            root.keepOpen = true;
        } else {
            closeGraceTimer.restart();
        }
    }

    onWindowsChanged: {
        if ((root.windows?.length ?? 0) === 0) {
            closeGraceTimer.stop();
            root.popupHovered = false;
            root.keepOpen = false;
        }
    }

    Timer {
        id: closeGraceTimer
        interval: 220
        repeat: false
        onTriggered: {
            if (!root.shouldShow) {
                root.keepOpen = false;
            }
        }
    }

    LazyLoader {
        id: popupLoader
        active: root.keepOpen && (root.windows?.length ?? 0) > 0

        component: PanelWindow {
            id: popupWindow
            color: "transparent"

            Component.onDestruction: root.popupHovered = false

            anchors.left: !Config.options.bar.vertical || (Config.options.bar.vertical && !Config.options.bar.bottom)
            anchors.right: Config.options.bar.vertical && Config.options.bar.bottom
            anchors.top: Config.options.bar.vertical || (!Config.options.bar.vertical && !Config.options.bar.bottom)
            anchors.bottom: !Config.options.bar.vertical && Config.options.bar.bottom

            implicitWidth: popupBackground.implicitWidth + Appearance.sizes.elevationMargin * 2
            implicitHeight: popupBackground.implicitHeight + Appearance.sizes.elevationMargin * 2

            // Include the bar-adjacent shadow strip in the input region so moving
            // from the bar into the popup never hits a transparent dead zone.
            mask: Region {
                item: hoverBridge
            }

            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0

            margins {
                left: {
                    if (!Config.options.bar.vertical) {
                        const slotCenterX = (root.slotIndex + 0.5) * root.slotWidth;
                        const mapped = root.QsWindow?.mapFromItem(
                            root.anchorItem,
                            slotCenterX - popupBackground.implicitWidth / 2,
                            0
                        );
                        return Math.max(8, mapped ? mapped.x : 0);
                    }
                    return Appearance.sizes.verticalBarWidth;
                }
                top: {
                    if (!Config.options.bar.vertical)
                        return Appearance.sizes.barHeight;
                    const slotCenterY = (root.slotIndex + 0.5) * root.slotWidth;
                    const mapped = root.QsWindow?.mapFromItem(
                        root.anchorItem,
                        0,
                        slotCenterY - popupBackground.implicitHeight / 2
                    );
                    return Math.max(8, mapped ? mapped.y : 0);
                }
                right: Appearance.sizes.verticalBarWidth
                bottom: Appearance.sizes.barHeight
            }

            WlrLayershell.namespace: "quickshell:popup"
            WlrLayershell.layer: WlrLayer.Overlay

            Item {
                id: hoverBridge
                readonly property bool topBar: !Config.options.bar.vertical && !Config.options.bar.bottom
                readonly property bool bottomBar: !Config.options.bar.vertical && Config.options.bar.bottom
                readonly property bool leftBar: Config.options.bar.vertical && !Config.options.bar.bottom
                readonly property bool rightBar: Config.options.bar.vertical && Config.options.bar.bottom

                anchors {
                    fill: parent
                    topMargin: topBar ? 0 : Appearance.sizes.elevationMargin
                    bottomMargin: bottomBar ? 0 : Appearance.sizes.elevationMargin
                    leftMargin: leftBar ? 0 : Appearance.sizes.elevationMargin
                    rightMargin: rightBar ? 0 : Appearance.sizes.elevationMargin
                }

                HoverHandler {
                    id: popupHoverHandler
                    onHoveredChanged: root.popupHovered = hovered
                }

                StyledRectangularShadow {
                    target: popupBackground
                }

                Rectangle {
                    id: popupBackground
                    readonly property real pad: 8
                    anchors {
                        fill: parent
                        topMargin: hoverBridge.topBar ? Appearance.sizes.elevationMargin : 0
                        bottomMargin: hoverBridge.bottomBar ? Appearance.sizes.elevationMargin : 0
                        leftMargin: hoverBridge.leftBar ? Appearance.sizes.elevationMargin : 0
                        rightMargin: hoverBridge.rightBar ? Appearance.sizes.elevationMargin : 0
                    }
                    implicitWidth: Math.min(340, Math.max(240, contentCol.implicitWidth + pad * 2))
                    implicitHeight: contentCol.implicitHeight + pad * 2
                    radius: Appearance.rounding.normal
                    color: Appearance.m3colors.m3surfaceContainerHigh

                    ColumnLayout {
                        id: contentCol
                        anchors {
                            fill: parent
                            margins: popupBackground.pad
                        }
                        spacing: 4

                        // Header row
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 6
                            Layout.rightMargin: 6
                            Layout.topMargin: 2
                            Layout.bottomMargin: 2
                            spacing: 8

                            MaterialSymbol {
                                text: "workspaces"
                                iconSize: Appearance.font.pixelSize.normal
                                color: Appearance.colors.colPrimary
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: `${Translation.tr("Workspace")} ${root.workspaceId}`
                                font {
                                    pixelSize: Appearance.font.pixelSize.small
                                    weight: Font.Medium
                                }
                                color: Appearance.m3colors.m3onSurface
                                horizontalAlignment: Text.AlignLeft
                            }

                            Rectangle {
                                implicitWidth: countBadgeText.implicitWidth + 12
                                implicitHeight: 20
                                radius: height / 2
                                color: Appearance.colors.colSecondaryContainer

                                StyledText {
                                    id: countBadgeText
                                    anchors.centerIn: parent
                                    text: root.windows.length === 1
                                        ? `1 ${Translation.tr("window")}`
                                        : `${root.windows.length} ${Translation.tr("windows")}`
                                    font.pixelSize: Appearance.font.pixelSize.smallest
                                    color: Appearance.colors.colOnSecondaryContainer
                                }
                            }
                        }

                        // Scrollable virtualized window list (capped height so large workspaces never overflow the screen)
                        ListView {
                            id: windowListView
                            readonly property int rowHeight: 38
                            readonly property int rowSpacing: 4
                            readonly property int maxListHeight: 360
                            readonly property int totalContentHeight: root.windows.length > 0
                                ? root.windows.length * rowHeight + (root.windows.length - 1) * rowSpacing
                                : 0

                            Layout.fillWidth: true
                            implicitWidth: 280
                            implicitHeight: Math.min(maxListHeight, totalContentHeight)
                            clip: true
                            spacing: rowSpacing
                            boundsBehavior: Flickable.StopAtBounds
                            model: root.windows

                            delegate: Rectangle {
                                id: winRow
                                required property var modelData
                                readonly property bool isFocused: (modelData?.focusHistoryID ?? 99) === 0
                                readonly property int fsMode: modelData?.fullscreen ?? 0
                                readonly property bool isFullscreen: fsMode > 0
                                readonly property bool isFloating: modelData?.floating ?? false

                                width: windowListView.width
                                height: windowListView.rowHeight
                                radius: Appearance.rounding.small
                                color: {
                                    if (rowMouse.pressed) {
                                        return isFocused
                                            ? Appearance.colors.colPrimaryContainerActive
                                            : Appearance.colors.colSurfaceContainerHighestActive;
                                    }
                                    if (rowMouse.containsMouse) {
                                        return isFocused
                                            ? Appearance.colors.colPrimaryContainerHover
                                            : Appearance.m3colors.m3surfaceContainerHighest;
                                    }
                                    return isFocused
                                        ? Appearance.colors.colPrimaryContainer
                                        : ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHighest, 1);
                                }

                                Behavior on color {
                                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                                }

                                RowLayout {
                                    anchors {
                                        fill: parent
                                        leftMargin: 8
                                        rightMargin: 8
                                    }
                                    spacing: 8

                                    IconImage {
                                        implicitSize: 20
                                        source: Quickshell.iconPath(AppSearch.guessIcon(winRow.modelData?.class), "application-x-executable")
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        spacing: -2

                                        StyledText {
                                            Layout.fillWidth: true
                                            text: winRow.modelData?.title || winRow.modelData?.class || ""
                                            font {
                                                pixelSize: Appearance.font.pixelSize.smallie
                                                weight: winRow.isFocused ? Font.Medium : Font.Normal
                                            }
                                            color: winRow.isFocused
                                                ? Appearance.colors.colOnPrimaryContainer
                                                : Appearance.m3colors.m3onSurface
                                            elide: Text.ElideRight
                                            horizontalAlignment: Text.AlignLeft
                                        }

                                        StyledText {
                                            readonly property string classLabel: (winRow.modelData?.class ?? "").length > 0 && winRow.modelData?.class !== winRow.modelData?.title
                                                ? (winRow.modelData?.class ?? "")
                                                : ""
                                            readonly property string stateLabel: winRow.isFullscreen
                                                ? (winRow.fsMode === 1 ? Translation.tr("Maximized") : Translation.tr("Fullscreen"))
                                                : ""
                                            readonly property string combinedSubtitle: classLabel && stateLabel
                                                ? `${classLabel} · ${stateLabel}`
                                                : (classLabel || stateLabel)
                                            Layout.fillWidth: true
                                            visible: combinedSubtitle.length > 0
                                            text: combinedSubtitle
                                            font.pixelSize: Appearance.font.pixelSize.smallest
                                            color: winRow.isFocused
                                                ? ColorUtils.transparentize(Appearance.colors.colOnPrimaryContainer, 0.25)
                                                : Appearance.colors.colSubtext
                                            elide: Text.ElideRight
                                            horizontalAlignment: Text.AlignLeft
                                        }
                                    }

                                    // Fullscreen / Maximized badge
                                    MaterialSymbol {
                                        visible: winRow.isFullscreen
                                        text: winRow.fsMode === 1 ? "open_in_full" : "fullscreen"
                                        iconSize: 16
                                        color: winRow.isFocused
                                            ? Appearance.colors.colOnPrimaryContainer
                                            : Appearance.colors.colPrimary
                                    }

                                    // Floating badge
                                    MaterialSymbol {
                                        visible: winRow.isFloating && !winRow.isFullscreen
                                        text: "picture_in_picture_alt"
                                        iconSize: 15
                                        color: winRow.isFocused
                                            ? Appearance.colors.colOnPrimaryContainer
                                            : Appearance.colors.colSubtext
                                    }
                                }

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                    onClicked: mouse => {
                                        if (!winRow.modelData?.address) return;
                                        if (mouse.button === Qt.LeftButton) {
                                            HyprlandData.focusWindowNoWarp(winRow.modelData.address);
                                            root.popupHovered = false;
                                            closeGraceTimer.stop();
                                            root.keepOpen = false;
                                        } else if (mouse.button === Qt.MiddleButton) {
                                            Hyprland.dispatch(`hl.dsp.window.close({window = "address:${winRow.modelData.address}"})`);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
