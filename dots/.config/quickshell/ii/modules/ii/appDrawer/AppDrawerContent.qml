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
import Quickshell.Widgets

Item {
    id: root

    signal closeRequested()

    property string searchQuery: ""
    property string selectedCategory: "All"
    property int currentPage: 0
    property int selectedIndex: -1
    property bool appeared: false
    property real wheelAccum: 0
    property bool wheelLocked: false

    // Context menu state
    property bool contextMenuOpen: false
    property var contextMenuEntry: null
    property real contextMenuX: 0
    property real contextMenuY: 0

    readonly property var categoryMetadata: ({
        "All": { label: Translation.tr("All"), icon: "apps" },
        "AudioVideo": { label: Translation.tr("Multimedia"), icon: "movie" },
        "Development": { label: Translation.tr("Development"), icon: "code" },
        "Education": { label: Translation.tr("Education"), icon: "school" },
        "Game": { label: Translation.tr("Games"), icon: "sports_esports" },
        "Graphics": { label: Translation.tr("Graphics"), icon: "palette" },
        "Network": { label: Translation.tr("Internet"), icon: "language" },
        "Office": { label: Translation.tr("Office"), icon: "description" },
        "Science": { label: Translation.tr("Science"), icon: "science" },
        "Settings": { label: Translation.tr("Settings"), icon: "settings" },
        "System": { label: Translation.tr("System"), icon: "terminal" },
        "Utility": { label: Translation.tr("Utilities"), icon: "build" },
        "Other": { label: Translation.tr("Other"), icon: "category" }
    })

    readonly property var sortedApps: {
        return Array.from(AppSearch.list)
            .filter(entry => entry && entry.name && entry.name.length > 0)
            .sort((a, b) => a.name.localeCompare(b.name, undefined, { sensitivity: "base" }));
    }

    readonly property var availableCategories: {
        const cats = ["All"];
        const mainCats = LauncherSearch.mainRegisteredCategories;
        const foundSet = {};
        let hasOther = false;

        for (let i = 0; i < sortedApps.length; i++) {
            const entry = sortedApps[i];
            const entryCats = entry.categories ?? [];
            let matchedMain = false;
            for (let j = 0; j < entryCats.length; j++) {
                const c = entryCats[j];
                if (mainCats.indexOf(c) !== -1) {
                    foundSet[c] = true;
                    matchedMain = true;
                }
            }
            if (!matchedMain) {
                hasOther = true;
            }
        }

        const orderedMain = mainCats.filter(c => foundSet[c]).sort((a, b) => {
            const labelA = categoryMetadata[a]?.label ?? a;
            const labelB = categoryMetadata[b]?.label ?? b;
            return labelA.localeCompare(labelB, undefined, { sensitivity: "base" });
        });

        for (let k = 0; k < orderedMain.length; k++) {
            cats.push(orderedMain[k]);
        }
        if (hasOther) {
            cats.push("Other");
        }
        return cats;
    }

    readonly property var filteredApps: {
        const q = root.searchQuery.trim();
        let apps;
        if (q.length > 0) {
            apps = AppSearch.fuzzyQuery(q);
        } else {
            apps = root.sortedApps;
        }

        if (root.selectedCategory === "All") {
            return apps;
        }

        if (root.selectedCategory === "Other") {
            const mainCats = LauncherSearch.mainRegisteredCategories;
            return apps.filter(entry => {
                const entryCats = entry.categories ?? [];
                return !entryCats.some(c => mainCats.indexOf(c) !== -1);
            });
        }

        return apps.filter(entry => {
            const entryCats = entry.categories ?? [];
            return entryCats.indexOf(root.selectedCategory) !== -1;
        });
    }

    // Dynamic GNOME-style grid dimensions (6x4 on 1080p, responsive on smaller/larger screens)
    readonly property int gridColumns: Math.max(4, Math.min(7, Math.floor(gridViewport.width / 172)))
    readonly property int gridRows: Math.max(3, Math.min(4, Math.floor(gridViewport.height / 156)))
    readonly property int appsPerPage: Math.max(1, gridColumns * gridRows)
    readonly property int totalPages: Math.max(1, Math.ceil(filteredApps.length / appsPerPage))

    readonly property var pagesModel: {
        const result = [];
        for (let p = 0; p < totalPages; p++) {
            const start = p * appsPerPage;
            result.push({
                pageIndex: p,
                startIndex: start,
                items: filteredApps.slice(start, start + appsPerPage)
            });
        }
        return result;
    }

    onSearchQueryChanged: {
        root.currentPage = 0;
        pagesView.currentIndex = 0;
        root.selectedIndex = root.searchQuery.trim().length > 0 && root.filteredApps.length > 0 ? 0 : -1;
        root.contextMenuOpen = false;
    }

    onSelectedCategoryChanged: {
        root.currentPage = 0;
        pagesView.currentIndex = 0;
        root.selectedIndex = -1;
        root.contextMenuOpen = false;
    }

    onTotalPagesChanged: {
        if (root.currentPage >= root.totalPages) {
            root.currentPage = Math.max(0, root.totalPages - 1);
            pagesView.currentIndex = root.currentPage;
        }
    }

    Component.onCompleted: {
        root.appeared = true;
        focusTimer.start();
    }

    Timer {
        id: focusTimer
        interval: 10
        repeat: false
        onTriggered: {
            searchInput.forceActiveFocus();
        }
    }

    Timer {
        id: wheelCooldown
        interval: 280
        repeat: false
        onTriggered: {
            root.wheelLocked = false;
        }
    }

    Timer {
        id: wheelResetTimer
        interval: 150
        repeat: false
        onTriggered: {
            root.wheelAccum = 0;
        }
    }

    function handleWheel(wheelEvent) {
        if (root.totalPages <= 1) return;
        wheelEvent.accepted = true;

        const ax = wheelEvent.angleDelta.x;
        const ay = wheelEvent.angleDelta.y;
        const px = wheelEvent.pixelDelta.x;
        const py = wheelEvent.pixelDelta.y;

        let delta = 0;
        if (Math.abs(ax) > 0 || Math.abs(ay) > 0) {
            delta = Math.abs(ax) >= Math.abs(ay) ? ax : ay;
        } else if (Math.abs(px) > 0 || Math.abs(py) > 0) {
            delta = (Math.abs(px) >= Math.abs(py) ? px : py) * 2;
        }
        if (delta === 0) return;

        wheelResetTimer.restart();
        if (root.wheelLocked) return;

        root.wheelAccum += delta;
        if (root.wheelAccum <= -40) {
            root.wheelAccum = 0;
            root.wheelLocked = true;
            wheelCooldown.restart();
            root.goToPage(root.currentPage + 1);
        } else if (root.wheelAccum >= 40) {
            root.wheelAccum = 0;
            root.wheelLocked = true;
            wheelCooldown.restart();
            root.goToPage(root.currentPage - 1);
        }
    }

    function launchApp(entry) {
        if (!entry) return;
        root.contextMenuOpen = false;
        root.closeRequested();
        if (!entry.runInTerminal) {
            entry.execute();
        } else {
            Quickshell.execDetached([
                "bash", "-c",
                `${Config.options.apps.terminal} -e '${StringUtils.shellSingleQuoteEscape(entry.command.join(' '))}'`
            ]);
        }
    }

    function launchAction(action) {
        if (!action) return;
        root.contextMenuOpen = false;
        root.closeRequested();
        if (!action.runInTerminal) {
            action.execute();
        } else {
            Quickshell.execDetached([
                "bash", "-c",
                `${Config.options.apps.terminal} -e '${StringUtils.shellSingleQuoteEscape(action.command.join(' '))}'`
            ]);
        }
    }

    function goToPage(page) {
        const clamped = Math.max(0, Math.min(root.totalPages - 1, page));
        root.currentPage = clamped;
        pagesView.currentIndex = clamped;
        root.contextMenuOpen = false;
    }

    function moveSelection(delta) {
        const total = root.filteredApps.length;
        if (total === 0) return;

        if (root.selectedIndex < 0) {
            root.selectedIndex = root.currentPage * root.appsPerPage;
        } else {
            root.selectedIndex = Math.max(0, Math.min(total - 1, root.selectedIndex + delta));
        }

        const targetPage = Math.floor(root.selectedIndex / root.appsPerPage);
        if (targetPage !== root.currentPage) {
            root.goToPage(targetPage);
        }
    }

    function openContextMenu(entry, x, y) {
        root.contextMenuEntry = entry;
        root.contextMenuX = x;
        root.contextMenuY = y;
        root.contextMenuOpen = true;
    }

    // Backdrop click to dismiss & wheel to flip pages
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: {
            if (root.contextMenuOpen) {
                root.contextMenuOpen = false;
            } else {
                root.closeRequested();
            }
        }
        onWheel: wheelEvent => root.handleWheel(wheelEvent)
    }

    // Smooth GNOME-like zoom & fade container
    Item {
        id: mainContainer
        anchors.fill: parent
        opacity: root.appeared ? 1 : 0
        scale: root.appeared ? 1.0 : 0.96

        Behavior on opacity {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
        Behavior on scale {
            animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
        }

        ColumnLayout {
            id: mainLayout
            anchors {
                fill: parent
                topMargin: Math.max(36, Math.round(root.height * 0.045))
                bottomMargin: Math.max(28, Math.round(root.height * 0.035))
                leftMargin: Math.max(28, Math.round(root.width * 0.04))
                rightMargin: Math.max(28, Math.round(root.width * 0.04))
            }
            spacing: 18

            // 1. Top MD3 Search Bar (matching base SearchBar style with macaron)
            Item {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: Math.min(root.width - 80, 440)
                implicitHeight: searchPill.implicitHeight

                Rectangle {
                    id: searchPill
                    property real verticalPadding: 4
                    anchors.fill: parent
                    clip: true
                    implicitHeight: searchBarRow.implicitHeight + verticalPadding * 2
                    radius: searchBarRow.height / 2 + verticalPadding
                    color: Appearance.colors.colBackgroundSurfaceContainer

                    RowLayout {
                        id: searchBarRow
                        anchors {
                            fill: parent
                            leftMargin: 10
                            rightMargin: 4
                            topMargin: searchPill.verticalPadding
                            bottomMargin: searchPill.verticalPadding
                        }
                        spacing: 6

                        MaterialShapeWrappedMaterialSymbol {
                            id: searchIcon
                            Layout.alignment: Qt.AlignVCenter
                            iconSize: Appearance.font.pixelSize.huge
                            shape: searchInput.text.length > 0 ? MaterialShape.Shape.Clover4Leaf : MaterialShape.Shape.Cookie7Sided
                            text: searchInput.text.length > 0 ? "apps" : "search"
                        }

                        ToolbarTextField {
                            id: searchInput
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            Layout.bottomMargin: 4
                            implicitHeight: 40
                            colBackground: "transparent"
                            font.pixelSize: Appearance.font.pixelSize.small
                            placeholderText: Translation.tr("Search apps")

                            onTextChanged: {
                                root.searchQuery = text;
                            }

                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Escape) {
                                    if (root.contextMenuOpen) {
                                        root.contextMenuOpen = false;
                                    } else if (searchInput.text.length > 0) {
                                        searchInput.text = "";
                                    } else {
                                        root.closeRequested();
                                    }
                                    event.accepted = true;
                                    return;
                                }

                                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    if (root.filteredApps.length > 0) {
                                        const idx = root.selectedIndex >= 0 && root.selectedIndex < root.filteredApps.length ? root.selectedIndex : 0;
                                        root.launchApp(root.filteredApps[idx]);
                                    }
                                    event.accepted = true;
                                    return;
                                }

                                if (event.key === Qt.Key_PageDown) {
                                    root.goToPage(root.currentPage + 1);
                                    event.accepted = true;
                                    return;
                                }

                                if (event.key === Qt.Key_PageUp) {
                                    root.goToPage(root.currentPage - 1);
                                    event.accepted = true;
                                    return;
                                }

                                if (event.key === Qt.Key_Down) {
                                    root.moveSelection(root.selectedIndex < 0 ? 0 : root.gridColumns);
                                    event.accepted = true;
                                    return;
                                }

                                if (event.key === Qt.Key_Up) {
                                    if (root.selectedIndex >= 0) {
                                        root.moveSelection(-root.gridColumns);
                                    }
                                    event.accepted = true;
                                    return;
                                }

                                if (event.key === Qt.Key_Right && (searchInput.text.length === 0 || (event.modifiers & Qt.ControlModifier))) {
                                    if (event.modifiers & Qt.ControlModifier) {
                                        root.goToPage(root.currentPage + 1);
                                    } else {
                                        root.moveSelection(1);
                                    }
                                    event.accepted = true;
                                    return;
                                }

                                if (event.key === Qt.Key_Left && (searchInput.text.length === 0 || (event.modifiers & Qt.ControlModifier))) {
                                    if (event.modifiers & Qt.ControlModifier) {
                                        root.goToPage(root.currentPage - 1);
                                    } else {
                                        root.moveSelection(-1);
                                    }
                                    event.accepted = true;
                                    return;
                                }
                            }
                        }

                        IconToolbarButton {
                            visible: searchInput.text.length > 0
                            Layout.topMargin: 4
                            Layout.bottomMargin: 4
                            Layout.rightMargin: 4
                            onClicked: {
                                searchInput.text = "";
                                searchInput.forceActiveFocus();
                            }
                            text: "close"
                            StyledToolTip {
                                text: Translation.tr("Clear")
                            }
                        }

                        IconToolbarButton {
                            visible: searchInput.text.length === 0
                            Layout.topMargin: 4
                            Layout.bottomMargin: 4
                            Layout.rightMargin: 4
                            onClicked: root.closeRequested()
                            text: "close"
                            StyledToolTip {
                                text: Translation.tr("Close")
                            }
                        }
                    }
                }
            }

            // 2. Category Filter Pills
            Flickable {
                id: categoryFlickable
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: parent.width
                implicitWidth: Math.min(parent.width, categoryRow.implicitWidth)
                implicitHeight: categoryRow.implicitHeight
                contentWidth: categoryRow.implicitWidth
                contentHeight: categoryRow.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.HorizontalFlick

                Row {
                    id: categoryRow
                    spacing: 8

                    Repeater {
                        model: root.availableCategories
                        delegate: RippleButton {
                            id: categoryChip
                            required property string modelData
                            readonly property var meta: root.categoryMetadata[modelData] ?? { label: modelData, icon: "apps" }

                            toggled: root.selectedCategory === modelData
                            buttonRadius: Appearance.rounding.full
                            implicitHeight: 34
                            implicitWidth: chipRow.implicitWidth + 24

                            colBackground: ColorUtils.transparentize(Appearance.colors.colSurfaceContainer, 0.25)
                            colBackgroundHover: Appearance.colors.colSurfaceContainerHigh
                            colRipple: Appearance.colors.colLayer2Active
                            colBackgroundToggled: Appearance.colors.colPrimaryContainer
                            colBackgroundToggledHover: Appearance.colors.colPrimaryContainerHover
                            colRippleToggled: Appearance.colors.colPrimaryContainerActive

                            onClicked: {
                                root.selectedCategory = modelData;
                                searchInput.forceActiveFocus();
                            }

                            contentItem: RowLayout {
                                id: chipRow
                                anchors.centerIn: parent
                                spacing: 6

                                MaterialSymbol {
                                    text: categoryChip.meta.icon
                                    iconSize: Appearance.font.pixelSize.normal
                                    fill: categoryChip.toggled ? 1 : 0
                                    color: categoryChip.toggled
                                        ? Appearance.colors.colOnPrimaryContainer
                                        : Appearance.colors.colOnSurfaceVariant
                                }

                                StyledText {
                                    text: categoryChip.meta.label
                                    font {
                                        pixelSize: Appearance.font.pixelSize.smallie
                                        weight: categoryChip.toggled ? Font.Medium : Font.Normal
                                    }
                                    color: categoryChip.toggled
                                        ? Appearance.colors.colOnPrimaryContainer
                                        : Appearance.colors.colOnLayer0
                                }
                            }
                        }
                    }
                }
            }

            // 3. Main Paginated GNOME App Grid + Side Navigation Chevrons
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.maximumWidth: 1360
                spacing: 16

                // Previous page button
                Item {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 48
                    implicitHeight: 48

                    RippleButton {
                        anchors.centerIn: parent
                        visible: root.totalPages > 1
                        enabled: root.currentPage > 0
                        implicitWidth: 48
                        implicitHeight: 48
                        buttonRadius: Appearance.rounding.full
                        colBackground: ColorUtils.transparentize(Appearance.colors.colSurfaceContainer, 0.35)
                        colBackgroundHover: Appearance.colors.colSurfaceContainerHigh
                        colRipple: Appearance.colors.colLayer2Active
                        onClicked: {
                            root.goToPage(root.currentPage - 1);
                            searchInput.forceActiveFocus();
                        }

                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: "chevron_left"
                            iconSize: 28
                            color: Appearance.colors.colOnLayer0
                        }
                    }
                }

                // Grid Viewport
                Item {
                    id: gridViewport
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ListView {
                        id: pagesView
                        anchors.fill: parent
                        visible: root.filteredApps.length > 0
                        interactive: false
                        orientation: ListView.Horizontal
                        snapMode: ListView.SnapOneItem
                        highlightRangeMode: ListView.StrictlyEnforceRange
                        preferredHighlightBegin: 0
                        preferredHighlightEnd: width
                        highlightMoveVelocity: -1
                        highlightMoveDuration: 280
                        boundsBehavior: Flickable.StopAtBounds
                        clip: true
                        model: root.pagesModel

                        onCurrentIndexChanged: {
                            if (currentIndex >= 0 && currentIndex !== root.currentPage) {
                                root.currentPage = currentIndex;
                            }
                        }

                        delegate: Item {
                            id: pageItem
                            required property var modelData
                            width: pagesView.width
                            height: pagesView.height

                            readonly property real cellSpacing: 14
                            readonly property real tileWidth: Math.min(164, Math.floor((width - cellSpacing * (root.gridColumns - 1)) / root.gridColumns))
                            readonly property real tileHeight: Math.min(144, Math.floor((height - cellSpacing * (root.gridRows - 1)) / root.gridRows))

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: {
                                    if (root.contextMenuOpen) {
                                        root.contextMenuOpen = false;
                                    } else {
                                        root.closeRequested();
                                    }
                                }
                            }

                            Grid {
                                id: appGrid
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.top
                                anchors.topMargin: Math.max(0, Math.floor((parent.height - (pageItem.tileHeight * root.gridRows + pageItem.cellSpacing * (root.gridRows - 1))) / 2))
                                columns: root.gridColumns
                                columnSpacing: pageItem.cellSpacing
                                rowSpacing: pageItem.cellSpacing

                                Repeater {
                                    model: pageItem.modelData.items
                                    delegate: AppDrawerItem {
                                        required property DesktopEntry modelData
                                        required property int index
                                        readonly property int globalIndex: pageItem.modelData.startIndex + index

                                        width: pageItem.tileWidth
                                        height: pageItem.tileHeight
                                        desktopEntry: modelData
                                        selected: root.selectedIndex === globalIndex
                                        iconSize: Math.min(58, Math.max(44, Math.floor(pageItem.tileHeight * 0.40)))

                                        onLaunchRequested: entry => root.launchApp(entry)
                                        onContextMenuRequested: (entry, gx, gy) => root.openContextMenu(entry, gx, gy)
                                    }
                                }
                            }
                        }
                    }

                    // Empty search state
                    PagePlaceholder {
                        shown: root.filteredApps.length === 0
                        icon: "search_off"
                        title: Translation.tr("No applications found")
                        description: Translation.tr("Try a different search term or category")
                        descriptionHorizontalAlignment: Text.AlignHCenter
                        shape: MaterialShape.Shape.Cookie7Sided
                    }

                    // Intercept mouse wheel & touchpad two-finger scroll cleanly above ListView
                    MouseArea {
                        anchors.fill: parent
                        z: 10
                        acceptedButtons: Qt.NoButton
                        onWheel: wheelEvent => root.handleWheel(wheelEvent)
                    }
                }

                // Next page button
                Item {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 48
                    implicitHeight: 48

                    RippleButton {
                        anchors.centerIn: parent
                        visible: root.totalPages > 1
                        enabled: root.currentPage < root.totalPages - 1
                        implicitWidth: 48
                        implicitHeight: 48
                        buttonRadius: Appearance.rounding.full
                        colBackground: ColorUtils.transparentize(Appearance.colors.colSurfaceContainer, 0.35)
                        colBackgroundHover: Appearance.colors.colSurfaceContainerHigh
                        colRipple: Appearance.colors.colLayer2Active
                        onClicked: {
                            root.goToPage(root.currentPage + 1);
                            searchInput.forceActiveFocus();
                        }

                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: "chevron_right"
                            iconSize: 28
                            color: Appearance.colors.colOnLayer0
                        }
                    }
                }
            }

            // 4. GNOME-style Bottom Pagination Dots
            Item {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: Math.max(dotsRow.implicitWidth, 1)
                implicitHeight: 24

                Row {
                    id: dotsRow
                    anchors.centerIn: parent
                    spacing: 8
                    visible: root.totalPages > 1

                    Repeater {
                        model: root.totalPages
                        delegate: MouseArea {
                            id: dotArea
                            required property int index
                            readonly property bool isCurrent: root.currentPage === index

                            implicitWidth: dotRect.implicitWidth + 6
                            implicitHeight: 20
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.goToPage(index);
                                searchInput.forceActiveFocus();
                            }

                            Rectangle {
                                id: dotRect
                                anchors.centerIn: parent
                                implicitWidth: dotArea.isCurrent ? 26 : 8
                                implicitHeight: 8
                                radius: 4
                                color: dotArea.isCurrent
                                    ? Appearance.colors.colPrimary
                                    : (dotArea.containsMouse
                                        ? Appearance.colors.colOnSurfaceVariant
                                        : ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.65))

                                Behavior on implicitWidth {
                                    animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
                                }
                                Behavior on color {
                                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // In-window right-click Context Menu (avoids Wayland popup positioning quirks)
    Item {
        id: contextMenuOverlay
        anchors.fill: parent
        visible: root.contextMenuOpen && root.contextMenuEntry !== null
        z: 100

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: root.contextMenuOpen = false
        }

        StyledRectangularShadow {
            target: contextMenuBox
        }

        Rectangle {
            id: contextMenuBox
            readonly property real menuPadding: 6
            implicitWidth: Math.max(200, menuColumn.implicitWidth + menuPadding * 2)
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

                // Open action
                RippleButton {
                    Layout.fillWidth: true
                    implicitHeight: 36
                    buttonRadius: Appearance.rounding.small
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: root.launchApp(root.contextMenuEntry)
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

                // Desktop entry actions (if any)
                Repeater {
                    model: root.contextMenuEntry?.actions ?? []
                    delegate: RippleButton {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 36
                        buttonRadius: Appearance.rounding.small
                        colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                        colRipple: Appearance.colors.colSurfaceContainerHighestActive
                        onClicked: root.launchAction(modelData)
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
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    Layout.topMargin: 2
                    Layout.bottomMargin: 2
                    implicitHeight: 1
                    color: Appearance.colors.colOutlineVariant
                }

                // Add / Remove from desktop
                RippleButton {
                    id: pinDesktopButton
                    readonly property bool isOnDesktop: root.contextMenuEntry ? DesktopIcons.isAppPinned(root.contextMenuEntry.id) : false
                    Layout.fillWidth: true
                    implicitHeight: 36
                    buttonRadius: Appearance.rounding.small
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: {
                        if (root.contextMenuEntry) {
                            DesktopIcons.toggleAppPin(root.contextMenuEntry.id);
                        }
                        root.contextMenuOpen = false;
                    }
                    contentItem: RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        MaterialSymbol {
                            text: pinDesktopButton.isOnDesktop ? "desktop_access_disabled" : "desktop_windows"
                            iconSize: Appearance.font.pixelSize.large
                            color: Appearance.m3colors.m3onSurface
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: pinDesktopButton.isOnDesktop ? Translation.tr("Remove from desktop") : Translation.tr("Add to desktop")
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.m3colors.m3onSurface
                            horizontalAlignment: Text.AlignLeft
                        }
                    }
                }

                // Pin / Unpin to dock
                RippleButton {
                    id: pinDockButton
                    readonly property bool isPinned: root.contextMenuEntry ? TaskbarApps.isPinned(root.contextMenuEntry.id) : false
                    Layout.fillWidth: true
                    implicitHeight: 36
                    buttonRadius: Appearance.rounding.small
                    colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
                    colRipple: Appearance.colors.colSurfaceContainerHighestActive
                    onClicked: {
                        if (root.contextMenuEntry) {
                            TaskbarApps.togglePin(root.contextMenuEntry.id);
                        }
                        root.contextMenuOpen = false;
                    }
                    contentItem: RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        MaterialSymbol {
                            text: pinDockButton.isPinned ? "keep_off" : "keep"
                            iconSize: Appearance.font.pixelSize.large
                            color: Appearance.m3colors.m3onSurface
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: pinDockButton.isPinned ? Translation.tr("Unpin from dock") : Translation.tr("Pin to dock")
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
