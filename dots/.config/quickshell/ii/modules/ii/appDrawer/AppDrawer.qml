import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    Connections {
        target: GlobalStates
        function onScreenLockedChanged() {
            if (GlobalStates.screenLocked) {
                GlobalStates.appDrawerOpen = false;
            }
        }
        function onOverviewOpenChanged() {
            if (GlobalStates.overviewOpen) {
                GlobalStates.appDrawerOpen = false;
            }
        }
        function onAppDrawerOpenChanged() {
            if (GlobalStates.appDrawerOpen) {
                GlobalStates.overviewOpen = false;
            }
        }
    }

    Loader {
        id: appDrawerLoader
        active: GlobalStates.appDrawerOpen

        sourceComponent: PanelWindow {
            id: drawerWindow
            screen: root.focusedScreen
            visible: appDrawerLoader.active

            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:appDrawer"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: Appearance.colors.colLayer0

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            AppDrawerContent {
                id: content
                anchors.fill: parent
                onCloseRequested: {
                    GlobalStates.appDrawerOpen = false;
                }
            }
        }
    }

    IpcHandler {
        target: "appDrawer"

        function toggle(): void {
            GlobalStates.appDrawerOpen = !GlobalStates.appDrawerOpen;
        }

        function open(): void {
            GlobalStates.appDrawerOpen = true;
        }

        function close(): void {
            GlobalStates.appDrawerOpen = false;
        }
    }

    GlobalShortcut {
        name: "appDrawerToggle"
        description: "Toggles the application menu on press"

        onPressed: {
            GlobalStates.appDrawerOpen = !GlobalStates.appDrawerOpen;
        }
    }

    GlobalShortcut {
        name: "appDrawerOpen"
        description: "Opens the application menu on press"

        onPressed: {
            GlobalStates.appDrawerOpen = true;
        }
    }

    GlobalShortcut {
        name: "appDrawerClose"
        description: "Closes the application menu on press"

        onPressed: {
            GlobalStates.appDrawerOpen = false;
        }
    }
}
