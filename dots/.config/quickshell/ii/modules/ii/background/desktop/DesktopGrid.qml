pragma ComponentBehavior: Bound

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Quickshell

Item {
    id: root

    property bool active: (Config.options?.background?.desktop?.enable ?? true) && !GlobalStates.screenLocked
    property string selectedKey: ""

    // Drag preview state
    property bool dragActive: false
    property int dragPreviewCol: 0
    property int dragPreviewRow: 0

    // Context menu state ("desktop" or "item")
    property bool contextMenuOpen: false
    property string contextMenuMode: "desktop"
    property var contextMenuItem: null
    property real contextMenuX: 0
    property real contextMenuY: 0

    readonly property real effectiveIconSize: Config.options?.background?.desktop?.iconSize ?? 48
    readonly property real cellWidth: Math.max(Config.options?.background?.desktop?.cellWidth ?? 108, effectiveIconSize + 56)
    readonly property real cellHeight: Math.max(Config.options?.background?.desktop?.cellHeight ?? 118, effectiveIconSize + 76)
    readonly property int columns: Math.max(1, Math.floor(gridArea.width / cellWidth))
    readonly property int rows: Math.max(1, Math.floor(gridArea.height / cellHeight))

    readonly property real topInset: (!Config.options.bar.vertical && !Config.options.bar.bottom)
        ? (Appearance.sizes.barHeight + 12) : 16
    readonly property real bottomInset: (!Config.options.bar.vertical && Config.options.bar.bottom)
        ? (Appearance.sizes.barHeight + 12) : 16
    readonly property real leftInset: Config.options.bar.vertical
        ? (Appearance.sizes.verticalBarWidth + 12) : 16
    readonly property real rightInset: 16

    visible: opacity > 0
    opacity: root.active ? 1 : 0
    Behavior on opacity {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    onColumnsChanged: {
        if (columns > 0) DesktopIcons.gridColumns = columns;
    }
    onRowsChanged: {
        if (rows > 0) DesktopIcons.gridRows = rows;
    }

    Connections {
        target: GlobalStates
        function onScreenLockedChanged() {
            if (GlobalStates.screenLocked) {
                root.contextMenuOpen = false;
                root.selectedKey = "";
            }
        }
    }

    function openDesktopMenu(gx, gy) {
        root.contextMenuMode = "desktop";
        root.contextMenuItem = null;
        root.contextMenuX = gx;
        root.contextMenuY = gy;
        root.contextMenuOpen = true;
    }

    function openItemMenu(item, gx, gy) {
        root.contextMenuMode = "item";
        root.contextMenuItem = item;
        root.contextMenuX = gx;
        root.contextMenuY = gy;
        root.contextMenuOpen = true;
    }

    // Empty desktop backdrop (click to deselect, right-click for desktop menu)
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: mouse => {
            root.selectedKey = "";
            if (mouse.button === Qt.RightButton) {
                root.openDesktopMenu(mouse.x, mouse.y);
            } else {
                root.contextMenuOpen = false;
            }
        }
    }

    // Safe grid area respecting top/bottom/vertical bars
    Item {
        id: gridArea
        anchors {
            fill: parent
            topMargin: root.topInset
            bottomMargin: root.bottomInset
            leftMargin: root.leftInset
            rightMargin: root.rightInset
        }

        // Drop target cell highlight while dragging
        Rectangle {
            id: dropIndicator
            visible: root.dragActive
            x: root.dragPreviewCol * root.cellWidth + 4
            y: root.dragPreviewRow * root.cellHeight + 4
            width: root.cellWidth - 8
            height: root.cellHeight - 8
            radius: Appearance.rounding.normal
            color: ColorUtils.transparentize(Appearance.colors.colPrimary, 0.82)
            border.width: 2
            border.color: Appearance.colors.colPrimary
            z: 0

            Behavior on x {
                animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
            }
            Behavior on y {
                animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
            }
        }

        Repeater {
            model: DesktopIcons.items
            delegate: DesktopIconItem {
                required property var modelData
                itemData: modelData
                cellWidth: root.cellWidth
                cellHeight: root.cellHeight
                gridColumns: root.columns
                gridRows: root.rows
                selected: root.selectedKey === modelData.key

                onSelectRequested: key => {
                    root.selectedKey = key;
                    root.contextMenuOpen = false;
                }

                onLaunchRequested: item => {
                    root.contextMenuOpen = false;
                    DesktopIcons.launchItem(item);
                }

                onContextMenuRequested: (item, gx, gy) => {
                    root.openItemMenu(item, gx + gridArea.x, gy + gridArea.y);
                }

                onDragUpdated: (key, col, row) => {
                    root.dragActive = true;
                    root.dragPreviewCol = col;
                    root.dragPreviewRow = row;
                }

                onDragEnded: (key, col, row) => {
                    root.dragActive = false;
                    DesktopIcons.moveItem(key, col, row, root.columns, root.rows);
                }
            }
        }
    }

    // Opaque, borderless MD3 Context Menu (matches design system)
    Item {
        id: contextMenuOverlay
        anchors.fill: parent
        visible: root.contextMenuOpen
        z: 200

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: mouse => {
                root.contextMenuOpen = false;
            }
        }

        StyledRectangularShadow {
            target: contextMenuBox
        }

        Rectangle {
            id: contextMenuBox
            readonly property real menuPadding: 6
            implicitWidth: Math.max(210, menuColumn.implicitWidth + menuPadding * 2)
            implicitHeight: menuColumn.implicitHeight + menuPadding * 2
            x: Math.max(12, Math.min(root.width - width - 12, root.contextMenuX))
            y: Math.max(12, Math.min(root.height - height - 12, root.contextMenuY))
            radius: Appearance.rounding.normal
            color: Appearance.m3colors.m3surfaceContainerHigh

            ColumnLayout {
                id: menuColumn
                anchors {
                    fill: parent
                    margins: contextMenuBox.menuPadding
                }
                spacing: 2

                // ===== ITEM CONTEXT MENU =====
                RippleButton {
                    visible: root.contextMenuMode === "item" && root.contextMenuItem !== null
                    Layout.fillWidth: true
                    implicitHeight: 36
                    buttonRadius: Appearance.rounding.small
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: {
                        const item = root.contextMenuItem;
                        root.contextMenuOpen = false;
                        DesktopIcons.launchItem(item);
                    }
                    contentItem: RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        MaterialSymbol {
                            text: "open_in_new"
                            iconSize: Appearance.font.pixelSize.large
                            color: Appearance.m3colors.m3onSurface
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: Translation.tr("Open")
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.m3colors.m3onSurface
                            horizontalAlignment: Text.AlignLeft
                        }
                    }
                }

                // Desktop entry actions (for pinned apps)
                Repeater {
                    model: (root.contextMenuMode === "item" && root.contextMenuItem?.type === "app")
                        ? (root.contextMenuItem?.desktopEntry?.actions ?? [])
                        : []
                    delegate: RippleButton {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 36
                        buttonRadius: Appearance.rounding.small
                        colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                        colRipple: Appearance.colors.colSurfaceContainerHighestActive
                        onClicked: {
                            root.contextMenuOpen = false;
                            DesktopIcons.launchDesktopAction(modelData);
                        }
                        contentItem: RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10
                            MaterialSymbol {
                                text: "bolt"
                                iconSize: Appearance.font.pixelSize.large
                                color: Appearance.m3colors.m3onSurface
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: modelData.name ?? ""
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.m3colors.m3onSurface
                                horizontalAlignment: Text.AlignLeft
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                Rectangle {
                    visible: root.contextMenuMode === "item" && root.contextMenuItem !== null
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    Layout.topMargin: 2
                    Layout.bottomMargin: 2
                    implicitHeight: 1
                    color: Appearance.colors.colOutlineVariant
                }

                // Pin / Unpin from dock (for pinned apps)
                RippleButton {
                    id: itemPinDockBtn
                    visible: root.contextMenuMode === "item" && root.contextMenuItem?.type === "app"
                    readonly property bool isPinned: root.contextMenuItem?.appId ? TaskbarApps.isPinned(root.contextMenuItem.appId) : false
                    Layout.fillWidth: true
                    implicitHeight: 36
                    buttonRadius: Appearance.rounding.small
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: {
                        if (root.contextMenuItem?.appId) {
                            TaskbarApps.togglePin(root.contextMenuItem.appId);
                        }
                        root.contextMenuOpen = false;
                    }
                    contentItem: RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        MaterialSymbol {
                            text: itemPinDockBtn.isPinned ? "keep_off" : "keep"
                            iconSize: Appearance.font.pixelSize.large
                            color: Appearance.m3colors.m3onSurface
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: itemPinDockBtn.isPinned ? Translation.tr("Unpin from dock") : Translation.tr("Pin to dock")
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.m3colors.m3onSurface
                            horizontalAlignment: Text.AlignLeft
                        }
                    }
                }

                // Remove pinned app from desktop
                RippleButton {
                    visible: root.contextMenuMode === "item" && root.contextMenuItem?.type === "app"
                    Layout.fillWidth: true
                    implicitHeight: 36
                    buttonRadius: Appearance.rounding.small
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: {
                        if (root.contextMenuItem?.appId) {
                            DesktopIcons.unpinApp(root.contextMenuItem.appId);
                        }
                        root.selectedKey = "";
                        root.contextMenuOpen = false;
                    }
                    contentItem: RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        MaterialSymbol {
                            text: "desktop_access_disabled"
                            iconSize: Appearance.font.pixelSize.large
                            color: Appearance.m3colors.m3onSurface
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: Translation.tr("Remove from desktop")
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.m3colors.m3onSurface
                            horizontalAlignment: Text.AlignLeft
                        }
                    }
                }

                // Move Desktop file to trash
                RippleButton {
                    visible: root.contextMenuMode === "item" && root.contextMenuItem?.type === "file"
                    Layout.fillWidth: true
                    implicitHeight: 36
                    buttonRadius: Appearance.rounding.small
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: {
                        if (root.contextMenuItem?.filePath) {
                            DesktopIcons.trashFile(root.contextMenuItem.filePath, root.contextMenuItem.key);
                        }
                        root.selectedKey = "";
                        root.contextMenuOpen = false;
                    }
                    contentItem: RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        MaterialSymbol {
                            text: "delete"
                            iconSize: Appearance.font.pixelSize.large
                            color: Appearance.colors.colError
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: Translation.tr("Move to trash")
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.colors.colError
                            horizontalAlignment: Text.AlignLeft
                        }
                    }
                }

                // ===== EMPTY DESKTOP CONTEXT MENU =====
                RippleButton {
                    visible: root.contextMenuMode === "desktop"
                    Layout.fillWidth: true
                    implicitHeight: 36
                    buttonRadius: Appearance.rounding.small
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: {
                        root.contextMenuOpen = false;
                        GlobalStates.appDrawerOpen = true;
                    }
                    contentItem: RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        MaterialSymbol {
                            text: "apps"
                            iconSize: Appearance.font.pixelSize.large
                            color: Appearance.m3colors.m3onSurface
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: Translation.tr("Add application")
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.m3colors.m3onSurface
                            horizontalAlignment: Text.AlignLeft
                        }
                    }
                }

                RippleButton {
                    visible: root.contextMenuMode === "desktop"
                    Layout.fillWidth: true
                    implicitHeight: 36
                    buttonRadius: Appearance.rounding.small
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: {
                        DesktopIcons.sortByName(root.columns, root.rows);
                        root.contextMenuOpen = false;
                    }
                    contentItem: RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        MaterialSymbol {
                            text: "sort_by_alpha"
                            iconSize: Appearance.font.pixelSize.large
                            color: Appearance.m3colors.m3onSurface
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: Translation.tr("Sort by name")
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.m3colors.m3onSurface
                            horizontalAlignment: Text.AlignLeft
                        }
                    }
                }

                RippleButton {
                    id: toggleDesktopFilesBtn
                    visible: root.contextMenuMode === "desktop"
                    readonly property bool showingFiles: Config.options?.background?.desktop?.showFiles ?? true
                    Layout.fillWidth: true
                    implicitHeight: 36
                    buttonRadius: Appearance.rounding.small
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: {
                        Config.options.background.desktop.showFiles = !toggleDesktopFilesBtn.showingFiles;
                        root.contextMenuOpen = false;
                    }
                    contentItem: RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        MaterialSymbol {
                            text: toggleDesktopFilesBtn.showingFiles ? "folder_off" : "folder"
                            iconSize: Appearance.font.pixelSize.large
                            color: Appearance.m3colors.m3onSurface
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: toggleDesktopFilesBtn.showingFiles ? Translation.tr("Hide Desktop files") : Translation.tr("Show Desktop files")
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.m3colors.m3onSurface
                            horizontalAlignment: Text.AlignLeft
                        }
                    }
                }

                RippleButton {
                    visible: root.contextMenuMode === "desktop"
                    Layout.fillWidth: true
                    implicitHeight: 36
                    buttonRadius: Appearance.rounding.small
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: {
                        root.contextMenuOpen = false;
                        DesktopIcons.openDesktopFolder();
                    }
                    contentItem: RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        MaterialSymbol {
                            text: "folder_open"
                            iconSize: Appearance.font.pixelSize.large
                            color: Appearance.m3colors.m3onSurface
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: Translation.tr("Open Desktop folder")
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.m3colors.m3onSurface
                            horizontalAlignment: Text.AlignLeft
                        }
                    }
                }

                Rectangle {
                    visible: root.contextMenuMode === "desktop"
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    Layout.topMargin: 2
                    Layout.bottomMargin: 2
                    implicitHeight: 1
                    color: Appearance.colors.colOutlineVariant
                }

                RippleButton {
                    visible: root.contextMenuMode === "desktop"
                    Layout.fillWidth: true
                    implicitHeight: 36
                    buttonRadius: Appearance.rounding.small
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: {
                        root.contextMenuOpen = false;
                        GlobalStates.wallpaperSelectorOpen = true;
                    }
                    contentItem: RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        MaterialSymbol {
                            text: "wallpaper"
                            iconSize: Appearance.font.pixelSize.large
                            color: Appearance.m3colors.m3onSurface
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: Translation.tr("Change wallpaper")
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.m3colors.m3onSurface
                            horizontalAlignment: Text.AlignLeft
                        }
                    }
                }

                RippleButton {
                    visible: root.contextMenuMode === "desktop"
                    Layout.fillWidth: true
                    implicitHeight: 36
                    buttonRadius: Appearance.rounding.small
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: {
                        root.contextMenuOpen = false;
                        Quickshell.execDetached(["qs", "-p", Quickshell.shellPath("settings.qml")]);
                    }
                    contentItem: RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        MaterialSymbol {
                            text: "settings"
                            iconSize: Appearance.font.pixelSize.large
                            color: Appearance.m3colors.m3onSurface
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: Translation.tr("Settings")
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.m3colors.m3onSurface
                            horizontalAlignment: Text.AlignLeft
                        }
                    }
                }
            }
        }
    }
}
