pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var desktopFileEntries: []
    property int gridColumns: 16
    property int gridRows: 9

    readonly property string desktopDirPath: FileUtils.trimFileProtocol(Directories.desktop)

    FolderListModel {
        id: desktopFolderModel
        folder: Directories.desktop
        showDirs: true
        showFiles: true
        showDotAndDotDot: false
        showHidden: false
        sortField: FolderListModel.Name
        onCountChanged: scanDebounceTimer.restart()
        onStatusChanged: {
            if (status === FolderListModel.Ready) {
                scanDebounceTimer.restart();
            }
        }
    }

    Timer {
        id: scanDebounceTimer
        interval: 80
        repeat: false
        onTriggered: root.refreshDesktopFiles()
    }

    Component.onCompleted: {
        refreshDesktopFiles();
    }

    function refreshDesktopFiles() {
        if (!desktopDirPath || desktopDirPath.length === 0) return;
        scanProc.running = false;
        scanProc.running = true;
    }

    Process {
        id: scanProc
        command: [
            "python3", "-c",
            `
import os, sys, json, configparser, shlex

desktop_dir = sys.argv[1]
if not os.path.isdir(desktop_dir):
    print("[]")
    sys.exit(0)

ext_icons = {
    ".png": "image-x-generic", ".jpg": "image-x-generic", ".jpeg": "image-x-generic",
    ".webp": "image-x-generic", ".svg": "image-x-generic", ".gif": "image-x-generic",
    ".pdf": "application-pdf",
    ".mp3": "audio-x-generic", ".wav": "audio-x-generic", ".flac": "audio-x-generic", ".ogg": "audio-x-generic",
    ".mp4": "video-x-generic", ".mkv": "video-x-generic", ".webm": "video-x-generic", ".avi": "video-x-generic",
    ".zip": "package-x-generic", ".tar": "package-x-generic", ".gz": "package-x-generic",
    ".7z": "package-x-generic", ".rar": "package-x-generic", ".xz": "package-x-generic",
    ".txt": "text-x-generic", ".md": "text-x-generic", ".json": "text-x-generic",
    ".py": "text-x-script", ".sh": "text-x-script", ".js": "text-x-script", ".ts": "text-x-script",
    ".html": "text-html", ".css": "text-css",
    ".doc": "x-office-document", ".docx": "x-office-document", ".odt": "x-office-document",
    ".xls": "x-office-spreadsheet", ".xlsx": "x-office-spreadsheet", ".ods": "x-office-spreadsheet",
    ".ppt": "x-office-presentation", ".pptx": "x-office-presentation", ".odp": "x-office-presentation",
}

def clean_exec(cmd):
    if not cmd:
        return ""
    try:
        parts = shlex.split(cmd)
        cleaned = [p for p in parts if p not in ("%f", "%F", "%u", "%U", "%i", "%c", "%k", "%d", "%D", "%n", "%N", "%v", "%m")]
        return " ".join(shlex.quote(p) for p in cleaned)
    except Exception:
        return cmd

entries = []
for fname in sorted(os.listdir(desktop_dir), key=lambda s: s.lower()):
    if fname.startswith("."):
        continue
    full = os.path.join(desktop_dir, fname)
    is_dir = os.path.isdir(full)
    item = {
        "key": "file:" + fname,
        "type": "file",
        "fileName": fname,
        "filePath": full,
        "name": fname,
        "comment": full,
        "icon": "folder" if is_dir else ext_icons.get(os.path.splitext(fname)[1].lower(), "text-x-generic"),
        "iconIsPath": False,
        "isDir": is_dir,
        "isDesktopFile": False,
        "execCmd": "",
        "runInTerminal": False,
    }
    if not is_dir and fname.endswith(".desktop"):
        cp = configparser.ConfigParser(interpolation=None, strict=False)
        try:
            cp.read(full, encoding="utf-8")
            if cp.has_section("Desktop Entry"):
                sec = cp["Desktop Entry"]
                if sec.get("NoDisplay", "").lower() == "true" or sec.get("Hidden", "").lower() == "true":
                    continue
                name = sec.get("Name", "") or fname[:-8]
                icon = sec.get("Icon", "") or "application-x-executable"
                comment = sec.get("Comment", "") or ""
                exec_raw = sec.get("Exec", "")
                term = sec.get("Terminal", "").lower() == "true"
                item["name"] = name
                item["comment"] = comment
                item["icon"] = icon
                item["iconIsPath"] = icon.startswith("/") and os.path.exists(icon)
                item["isDesktopFile"] = True
                item["execCmd"] = clean_exec(exec_raw)
                item["runInTerminal"] = term
        except Exception:
            pass
    entries.append(item)

print(json.dumps(entries))
`,
            root.desktopDirPath
        ]
        stdout: StdioCollector {
            id: scanCollector
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(scanCollector.text.trim() || "[]");
                    root.desktopFileEntries = parsed;
                } catch (e) {
                    console.warn("[DesktopIcons] Failed to parse desktop entries:", e);
                    root.desktopFileEntries = [];
                }
            }
        }
    }

    function isAppPinned(appId) {
        const pinned = Config.options?.background?.desktop?.pinnedApps ?? [];
        return pinned.indexOf(appId) !== -1;
    }

    function getPositionMap() {
        const positions = Config.options?.background?.desktop?.positions ?? [];
        const map = {};
        for (let i = 0; i < positions.length; i++) {
            const p = positions[i];
            if (p && p.key !== undefined) {
                map[p.key] = { col: Math.max(0, Math.floor(p.col ?? 0)), row: Math.max(0, Math.floor(p.row ?? 0)) };
            }
        }
        return map;
    }

    function setPositionMap(map) {
        const arr = [];
        const keys = Object.keys(map);
        for (let i = 0; i < keys.length; i++) {
            const k = keys[i];
            arr.push({ key: k, col: map[k].col, row: map[k].row });
        }
        Config.options.background.desktop.positions = arr;
    }

    function findFirstFreeCell(occupiedSet, maxCols, maxRows) {
        const cols = Math.max(1, maxCols);
        const rows = Math.max(1, maxRows);
        // Classic desktop order: top-to-bottom, column-by-column
        for (let c = 0; c < cols; c++) {
            for (let r = 0; r < rows; r++) {
                const cellKey = `${c},${r}`;
                if (!occupiedSet[cellKey]) {
                    return { col: c, row: r };
                }
            }
        }
        // Overflow beyond visible columns if full
        for (let c = cols; c < cols + 20; c++) {
            for (let r = 0; r < rows; r++) {
                const cellKey = `${c},${r}`;
                if (!occupiedSet[cellKey]) {
                    return { col: c, row: r };
                }
            }
        }
        return { col: 0, row: 0 };
    }

    function toggleAppPin(appId) {
        if (!appId) return;
        if (root.isAppPinned(appId)) {
            root.unpinApp(appId);
        } else {
            root.pinApp(appId);
        }
    }

    function pinApp(appId) {
        if (!appId || root.isAppPinned(appId)) return;
        const key = `app:${appId}`;
        const occupied = {};
        const current = root.items;
        for (let i = 0; i < current.length; i++) {
            occupied[`${current[i].col},${current[i].row}`] = true;
        }
        const free = root.findFirstFreeCell(occupied, root.gridColumns, root.gridRows);
        const posMap = root.getPositionMap();
        posMap[key] = free;
        root.setPositionMap(posMap);
        Config.options.background.desktop.pinnedApps = Config.options.background.desktop.pinnedApps.concat([appId]);
    }

    function unpinApp(appId) {
        if (!appId) return;
        const key = `app:${appId}`;
        Config.options.background.desktop.pinnedApps = Config.options.background.desktop.pinnedApps.filter(id => id !== appId);
        const posMap = root.getPositionMap();
        if (posMap[key] !== undefined) {
            delete posMap[key];
            root.setPositionMap(posMap);
        }
    }

    function moveItem(key, targetCol, targetRow, maxCols, maxRows) {
        const cols = Math.max(1, maxCols || root.gridColumns);
        const rows = Math.max(1, maxRows || root.gridRows);
        const col = Math.max(0, Math.min(cols - 1, Math.round(targetCol)));
        const row = Math.max(0, Math.min(rows - 1, Math.round(targetRow)));

        const currentItems = root.items;
        const posMap = root.getPositionMap();

        // Snapshot all visible items into posMap so auto-placed items keep stable coordinates
        let sourceItem = null;
        let occupantKey = null;
        for (let i = 0; i < currentItems.length; i++) {
            const it = currentItems[i];
            posMap[it.key] = { col: it.col, row: it.row };
            if (it.key === key) {
                sourceItem = it;
            } else if (it.col === col && it.row === row) {
                occupantKey = it.key;
            }
        }

        if (!sourceItem) return;
        if (sourceItem.col === col && sourceItem.row === row) return;

        if (occupantKey) {
            // Swap cells when dropping onto an occupied slot
            posMap[occupantKey] = { col: sourceItem.col, row: sourceItem.row };
        }
        posMap[key] = { col: col, row: row };
        root.setPositionMap(posMap);
    }

    function sortByName(maxCols, maxRows) {
        const cols = Math.max(1, maxCols || root.gridColumns);
        const rows = Math.max(1, maxRows || root.gridRows);
        const sorted = root.items.slice().sort((a, b) => a.name.localeCompare(b.name, undefined, { sensitivity: "base" }));
        const posMap = {};
        for (let i = 0; i < sorted.length; i++) {
            const col = Math.floor(i / rows);
            const row = i % rows;
            posMap[sorted[i].key] = { col: Math.min(cols - 1, col), row: row };
        }
        root.setPositionMap(posMap);
    }

    function launchItem(item) {
        if (!item) return;
        if (item.type === "app") {
            const entry = item.desktopEntry ?? DesktopEntries.byId(item.appId);
            if (!entry) return;
            if (!entry.runInTerminal) {
                entry.execute();
            } else {
                Quickshell.execDetached([
                    "bash", "-c",
                    `${Config.options.apps.terminal} -e '${StringUtils.shellSingleQuoteEscape(entry.command.join(' '))}'`
                ]);
            }
            return;
        }

        if (item.isDesktopFile && item.execCmd && item.execCmd.length > 0) {
            if (!item.runInTerminal) {
                Quickshell.execDetached(["bash", "-c", item.execCmd]);
            } else {
                Quickshell.execDetached([
                    "bash", "-c",
                    `${Config.options.apps.terminal} -e '${StringUtils.shellSingleQuoteEscape(item.execCmd)}'`
                ]);
            }
            return;
        }

        if (item.filePath && item.filePath.length > 0) {
            Quickshell.execDetached(["xdg-open", item.filePath]);
        }
    }

    function launchDesktopAction(action) {
        if (!action) return;
        if (!action.runInTerminal) {
            action.execute();
        } else {
            Quickshell.execDetached([
                "bash", "-c",
                `${Config.options.apps.terminal} -e '${StringUtils.shellSingleQuoteEscape(action.command.join(' '))}'`
            ]);
        }
    }

    function trashFile(filePath, key) {
        if (!filePath || filePath.length === 0) return;
        Quickshell.execDetached(["gio", "trash", filePath]);
        if (key) {
            const posMap = root.getPositionMap();
            if (posMap[key] !== undefined) {
                delete posMap[key];
                root.setPositionMap(posMap);
            }
        }
        scanDebounceTimer.restart();
    }

    function openDesktopFolder() {
        if (root.desktopDirPath && root.desktopDirPath.length > 0) {
            Quickshell.execDetached(["xdg-open", root.desktopDirPath]);
        }
    }

    // Unified reactive list of desktop items with resolved (col, row) coordinates
    readonly property var items: {
        const pinnedIds = Config.options?.background?.desktop?.pinnedApps ?? [];
        const showFiles = Config.options?.background?.desktop?.showFiles ?? true;
        const posMap = root.getPositionMap();
        const cols = Math.max(1, root.gridColumns);
        const rows = Math.max(1, root.gridRows);

        const rawList = [];

        // 1. Pinned applications
        for (let i = 0; i < pinnedIds.length; i++) {
            const appId = pinnedIds[i];
            const entry = DesktopEntries.byId(appId) ?? AppSearch.list.find(e => e.id === appId);
            if (!entry) continue;
            const iconName = (entry.icon && entry.icon.length > 0) ? entry.icon : AppSearch.guessIcon(entry.id);
            rawList.push({
                key: `app:${appId}`,
                type: "app",
                appId: appId,
                desktopEntry: entry,
                name: entry.name,
                comment: entry.comment ?? "",
                icon: iconName,
                iconIsPath: iconName.startsWith("/"),
                isDir: false,
                isDesktopFile: false,
                filePath: "",
                execCmd: "",
                runInTerminal: entry.runInTerminal ?? false
            });
        }

        // 2. Files / folders from ~/Desktop (if enabled)
        if (showFiles) {
            const files = root.desktopFileEntries ?? [];
            for (let j = 0; j < files.length; j++) {
                rawList.push(files[j]);
            }
        }

        // Assign saved positions first (clamped to current grid), then auto-place the rest
        const occupied = {};
        const placed = [];
        const unplaced = [];

        for (let k = 0; k < rawList.length; k++) {
            const item = rawList[k];
            const saved = posMap[item.key];
            if (saved !== undefined) {
                const c = Math.max(0, Math.min(cols - 1, saved.col));
                const r = Math.max(0, Math.min(rows - 1, saved.row));
                const cellKey = `${c},${r}`;
                if (!occupied[cellKey]) {
                    occupied[cellKey] = true;
                    placed.push(Object.assign({}, item, { col: c, row: r }));
                    continue;
                }
            }
            unplaced.push(item);
        }

        for (let u = 0; u < unplaced.length; u++) {
            const item = unplaced[u];
            const free = root.findFirstFreeCell(occupied, cols, rows);
            occupied[`${free.col},${free.row}`] = true;
            placed.push(Object.assign({}, item, { col: free.col, row: free.row }));
        }

        return placed;
    }
}
