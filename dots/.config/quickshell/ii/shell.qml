//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

// Remove two slashes below and adjust the value to change the UI scale
////@ pragma Env QT_SCALE_FACTOR=1

import "modules/common"
import "services"
import "panelFamilies"

import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
    id: root

    // Stuff for every panel family
    ReloadPopup {}

    Component.onCompleted: {
        MaterialThemeLoader.reapplyTheme()
        Hyprsunset.load()
        FirstRunExperience.load()
        ConflictKiller.load()
        Cliphist.refresh()
        Wallpapers.load()
        Updates.load()
        ignoreAlphaSyncTimer.restart()
    }

    // Keep Hyprland's blur ignore_alpha tightly synced just below panel interior alpha
    // so xray blur stays enabled without bright wallpaper speckles bleeding along
    // anti-aliased rounded corners.
    readonly property real syncedIgnoreAlpha: {
        if (!Config.ready) return -1;
        const bgTrans = Appearance.backgroundTransparency;
        if (isNaN(bgTrans)) return -1;
        if (bgTrans <= 0.001) return 1.0;
        return Math.max(0.0, Math.min(0.995, (1.0 - bgTrans) - 0.012));
    }

    function syncHyprlandIgnoreAlpha() {
        if (root.syncedIgnoreAlpha < 0) return;
        const alpha = root.syncedIgnoreAlpha.toFixed(3);
        const nsRegex = "^quickshell:(bar|verticalBar|dock|overview|sidebarLeft|sidebarRight|cheatsheet|wallpaperSelector|notificationPopup|onScreenDisplay|osk|appDrawer|actionCenter|reloadPopup|polkit|wNotificationCenter|wOnScreenDisplay|wStartMenu)$";
        Hyprland.dispatch(
            `function() if _G._ii_ignore_alpha_rule then _G._ii_ignore_alpha_rule:set_enabled(false) end; _G._ii_ignore_alpha_rule = hl.layer_rule({ match = { namespace = "${nsRegex}" }, ignore_alpha = ${alpha} }) end`
        );
    }

    onSyncedIgnoreAlphaChanged: ignoreAlphaSyncTimer.restart()

    Timer {
        id: ignoreAlphaSyncTimer
        interval: 80
        repeat: false
        onTriggered: root.syncHyprlandIgnoreAlpha()
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded") {
                ignoreAlphaSyncTimer.restart();
            }
        }
    }


    // Panel families
    property list<string> families: ["ii", "waffle"]
    function cyclePanelFamily() {
        const currentIndex = families.indexOf(Config.options.panelFamily)
        const nextIndex = (currentIndex + 1) % families.length
        Config.options.panelFamily = families[nextIndex]
    }

    component PanelFamilyLoader: LazyLoader {
        required property string identifier
        property bool extraCondition: true
        active: Config.ready && Config.options.panelFamily === identifier && extraCondition
    }
    
    PanelFamilyLoader {
        identifier: "ii"
        component: IllogicalImpulseFamily {}
    }

    PanelFamilyLoader {
        identifier: "waffle"
        component: WaffleFamily {}
    }


    // Shortcuts
    IpcHandler {
        target: "panelFamily"

        function cycle(): void {
            root.cyclePanelFamily()
        }
    }

    GlobalShortcut {
        name: "panelFamilyCycle"
        description: "Cycles panel family"

        onPressed: root.cyclePanelFamily()
    }
}

