pragma ComponentBehavior: Bound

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
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(root.QsWindow.window?.screen)
    readonly property Toplevel activeWindow: ToplevelManager.activeToplevel

    property string activeWindowAddress: activeWindow?.HyprlandToplevel?.address ? `0x${activeWindow.HyprlandToplevel.address}` : ""
    property bool focusingThisMonitor: HyprlandData.activeWorkspace?.monitor == monitor?.name
    readonly property int currentWorkspaceId: monitor?.activeWorkspace?.id ?? 1
    property var biggestWindow: HyprlandData.biggestWindowForWorkspace(currentWorkspaceId)

    // Stable-ordered list of all windows in the current workspace
    readonly property var workspaceWindows: {
        const list = HyprlandData.windowList ?? [];
        const wsId = root.currentWorkspaceId;
        return list
            .filter(w => w?.workspace?.id == wsId)
            .sort((a, b) => String(a?.address ?? "").localeCompare(String(b?.address ?? "")));
    }

    readonly property int maxVisibleIcons: Math.max(2, Math.min(5, Math.floor(Math.max(0, root.width - 140) / 26)))
    readonly property bool hasOverflow: workspaceWindows.length > maxVisibleIcons
    readonly property var visibleWindows: {
        const all = root.workspaceWindows;
        if (!root.hasOverflow) return all;
        const limit = Math.max(1, root.maxVisibleIcons - 1);
        const slice = all.slice(0, limit);
        // Ensure the currently focused window is always visible in the pill
        const focusedIdx = all.findIndex(w =>
            (root.focusingThisMonitor && root.activeWindowAddress.length > 0 && w?.address === root.activeWindowAddress)
            || (w?.focusHistoryID ?? 99) === 0
        );
        if (focusedIdx >= limit) {
            slice[limit - 1] = all[focusedIdx];
        }
        return slice;
    }
    readonly property int overflowCount: Math.max(0, workspaceWindows.length - visibleWindows.length)

    clip: true
    implicitWidth: mainRow.implicitWidth

    RowLayout {
        id: mainRow
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 8

        // Compact clickable window switcher pill when 2+ apps share the current workspace
        Rectangle {
            id: windowSwitcherPill
            visible: root.workspaceWindows.length > 1
            Layout.alignment: Qt.AlignVCenter
            Layout.maximumWidth: Math.max(60, root.width - 90)
            implicitWidth: switcherRow.implicitWidth + 6
            implicitHeight: 28
            radius: height / 2
            color: Appearance.colors.colLayer1
            clip: true

            RowLayout {
                id: switcherRow
                anchors.centerIn: parent
                spacing: 2

                Repeater {
                    model: root.visibleWindows
                    delegate: Rectangle {
                        id: winChip
                        required property var modelData
                        readonly property bool isFocused: (root.focusingThisMonitor && root.activeWindowAddress.length > 0 && modelData?.address === root.activeWindowAddress)
                            || (modelData?.focusHistoryID ?? 99) === 0
                        readonly property int fsMode: modelData?.fullscreen ?? 0
                        readonly property string tipText: {
                            const title = modelData?.title || modelData?.class || "";
                            const suffix = fsMode === 1
                                ? ` (${Translation.tr("Maximized")})`
                                : (fsMode > 1 ? ` (${Translation.tr("Fullscreen")})` : "");
                            return `${title}${suffix}`;
                        }

                        implicitWidth: 24
                        implicitHeight: 24
                        radius: height / 2
                        color: {
                            if (chipMouse.pressed) {
                                return isFocused ? Appearance.colors.colPrimaryContainerActive : Appearance.colors.colLayer2Active;
                            }
                            if (chipMouse.containsMouse) {
                                return isFocused ? Appearance.colors.colPrimaryContainerHover : Appearance.colors.colLayer2Hover;
                            }
                            return isFocused ? Appearance.colors.colPrimaryContainer : ColorUtils.transparentize(Appearance.colors.colLayer2Hover, 1);
                        }

                        Behavior on color {
                            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                        }

                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: 16
                            opacity: winChip.isFocused ? 1.0 : 0.72
                            source: Quickshell.iconPath(AppSearch.guessIcon(winChip.modelData?.class), "application-x-executable")
                        }

                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            onClicked: mouse => {
                                if (!winChip.modelData?.address) return;
                                if (mouse.button === Qt.LeftButton) {
                                    HyprlandData.focusWindowNoWarp(winChip.modelData.address);
                                } else if (mouse.button === Qt.MiddleButton) {
                                    Hyprland.dispatch(`hl.dsp.window.close({window = "address:${winChip.modelData.address}"})`);
                                }
                            }
                        }

                        StyledToolTip {
                            extraVisibleCondition: false
                            alternativeVisibleCondition: chipMouse.containsMouse
                            text: winChip.tipText
                        }
                    }
                }

                // Overflow badge (+N) when more windows are open than fit in the pill
                Rectangle {
                    id: overflowChip
                    visible: root.hasOverflow
                    implicitWidth: Math.max(22, overflowText.implicitWidth + 8)
                    implicitHeight: 20
                    radius: height / 2
                    color: overflowMouse.containsMouse
                        ? Appearance.colors.colSecondaryContainerHover
                        : Appearance.colors.colSecondaryContainer

                    Behavior on color {
                        animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                    }

                    StyledText {
                        id: overflowText
                        anchors.centerIn: parent
                        text: `+${root.overflowCount}`
                        font {
                            pixelSize: Appearance.font.pixelSize.smallest
                            weight: Font.Medium
                        }
                        color: Appearance.colors.colOnSecondaryContainer
                    }

                    MouseArea {
                        id: overflowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: GlobalStates.overviewOpen = !GlobalStates.overviewOpen
                    }

                    StyledToolTip {
                        extraVisibleCondition: false
                        alternativeVisibleCondition: overflowMouse.containsMouse
                        text: `${root.workspaceWindows.length} ${Translation.tr("windows")}`
                    }
                }
            }
        }

        ColumnLayout {
            id: colLayout
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            spacing: -4

            StyledText {
                Layout.fillWidth: true
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colSubtext
                elide: Text.ElideRight
                text: root.focusingThisMonitor && root.activeWindow?.activated && root.biggestWindow ?
                    root.activeWindow?.appId :
                    (root.biggestWindow?.class) ?? Translation.tr("Desktop")
            }

            StyledText {
                Layout.fillWidth: true
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colOnLayer0
                elide: Text.ElideRight
                text: root.focusingThisMonitor && root.activeWindow?.activated && root.biggestWindow ?
                    root.activeWindow?.title :
                    (root.biggestWindow?.title) ?? `${Translation.tr("Workspace")} ${monitor?.activeWorkspace?.id ?? 1}`
            }
        }
    }
}
