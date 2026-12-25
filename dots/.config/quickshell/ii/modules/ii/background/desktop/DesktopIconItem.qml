pragma ComponentBehavior: Bound

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

Item {
    id: root

    required property var itemData
    required property real cellWidth
    required property real cellHeight
    required property int gridColumns
    required property int gridRows
    property real iconSize: Config.options.background.desktop.iconSize
    property bool selected: false

    property bool dragging: false
    property real dragOffsetX: 0
    property real dragOffsetY: 0

    signal selectRequested(string key)
    signal launchRequested(var itemData)
    signal contextMenuRequested(var itemData, real gridX, real gridY)
    signal dragUpdated(string key, int col, int row)
    signal dragEnded(string key, int col, int row)

    readonly property real targetX: (itemData?.col ?? 0) * cellWidth
    readonly property real targetY: (itemData?.row ?? 0) * cellHeight
    readonly property real maxX: Math.max(0, (gridColumns - 1) * cellWidth)
    readonly property real maxY: Math.max(0, (gridRows - 1) * cellHeight)

    readonly property string itemComment: itemData?.comment ?? ""
    readonly property bool hasDescription: itemComment.length > 0 && itemComment !== (itemData?.name ?? "")
    readonly property string tooltipText: {
        const name = itemData?.name ?? "";
        if (hasDescription)
            return `${name}\n${itemComment}`;
        return name;
    }

    width: cellWidth
    height: cellHeight
    z: root.dragging ? 50 : (root.selected ? 2 : 1)

    x: root.dragging ? Math.max(0, Math.min(root.maxX, root.targetX + root.dragOffsetX)) : root.targetX
    y: root.dragging ? Math.max(0, Math.min(root.maxY, root.targetY + root.dragOffsetY)) : root.targetY

    Behavior on x {
        enabled: !root.dragging
        animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
    }
    Behavior on y {
        enabled: !root.dragging
        animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
    }

    scale: root.dragging ? 1.06 : (tileMouseArea.containsPress ? 0.96 : 1.0)
    opacity: root.dragging ? 0.9 : 1.0

    Behavior on scale {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }
    Behavior on opacity {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    Rectangle {
        id: tileBackground
        anchors.fill: parent
        anchors.margins: 4
        radius: Appearance.rounding.normal
        color: {
            if (root.selected || root.dragging)
                return ColorUtils.transparentize(Appearance.colors.colPrimaryContainer, 0.18);
            if (tileMouseArea.containsMouse)
                return ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHigh, 0.25);
            return "transparent";
        }
        border.width: (root.selected || root.dragging) ? 1.5 : 0
        border.color: Appearance.colors.colPrimary

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.topMargin: 8
            anchors.bottomMargin: 4
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            spacing: 5

            Item {
                id: iconContainer
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: root.iconSize
                implicitHeight: root.iconSize

                layer.enabled: true
                layer.effect: MultiEffect {
                    autoPaddingEnabled: true
                    shadowEnabled: true
                    shadowColor: Qt.rgba(0, 0, 0, 0.45)
                    shadowBlur: 0.45
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 2
                }

                Image {
                    anchors.centerIn: parent
                    width: root.iconSize
                    height: root.iconSize
                    visible: root.itemData?.iconIsPath === true
                    source: visible ? ("file://" + root.itemData.icon) : ""
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    mipmap: true
                }

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: root.iconSize
                    visible: root.itemData?.iconIsPath !== true
                    source: visible ? Quickshell.iconPath(root.itemData?.icon ?? "application-x-executable", "application-x-executable") : ""
                }
            }

            // White text with subtle outline + MultiEffect drop shadow at rest for legibility on any wallpaper,
            // clean theme text when the tile card itself is highlighted on hover/selection
            StyledText {
                id: labelText
                readonly property bool highlighted: root.selected || root.dragging || tileMouseArea.containsMouse
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                text: root.itemData?.name ?? ""
                color: {
                    if (root.selected || root.dragging)
                        return Appearance.colors.colOnPrimaryContainer;
                    if (tileMouseArea.containsMouse)
                        return Appearance.m3colors.m3onSurface;
                    return "#ffffff";
                }
                style: highlighted ? Text.Normal : Text.Outline
                styleColor: Qt.rgba(0, 0, 0, 0.2)
                font {
                    pixelSize: Appearance.font.pixelSize.small
                    weight: (root.selected || root.dragging) ? Font.Medium : Font.DemiBold
                }
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignTop
                wrapMode: Text.Wrap
                elide: Text.ElideRight
                maximumLineCount: 2

                layer.enabled: !highlighted
                layer.effect: MultiEffect {
                    autoPaddingEnabled: true
                    shadowEnabled: true
                    shadowColor: "#000000"
                    shadowOpacity: 1.0
                    shadowBlur: 0.35
                    shadowScale: 1.02
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 1
                }
            }
        }
    }

    MouseArea {
        id: tileMouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor

        property real pressParentX: 0
        property real pressParentY: 0
        property bool leftHeld: false

        onPressed: mouse => {
            root.selectRequested(root.itemData.key);
            if (mouse.button === Qt.RightButton) {
                const mapped = root.mapToItem(root.parent, mouse.x, mouse.y);
                root.contextMenuRequested(root.itemData, mapped.x, mapped.y);
                return;
            }
            if (mouse.button === Qt.LeftButton) {
                const mapped = root.mapToItem(root.parent, mouse.x, mouse.y);
                pressParentX = mapped.x;
                pressParentY = mapped.y;
                leftHeld = true;
            }
        }

        onPositionChanged: mouse => {
            if (!leftHeld) return;
            const mapped = root.mapToItem(root.parent, mouse.x, mouse.y);
            const dx = mapped.x - pressParentX;
            const dy = mapped.y - pressParentY;

            if (!root.dragging && (Math.abs(dx) > 6 || Math.abs(dy) > 6)) {
                root.dragging = true;
            }

            if (root.dragging) {
                root.dragOffsetX = dx;
                root.dragOffsetY = dy;
                const hoverCol = Math.max(0, Math.min(root.gridColumns - 1, Math.round(root.x / root.cellWidth)));
                const hoverRow = Math.max(0, Math.min(root.gridRows - 1, Math.round(root.y / root.cellHeight)));
                root.dragUpdated(root.itemData.key, hoverCol, hoverRow);
            }
        }

        onReleased: mouse => {
            if (mouse.button !== Qt.LeftButton) return;
            leftHeld = false;
            if (root.dragging) {
                const dropCol = Math.max(0, Math.min(root.gridColumns - 1, Math.round(root.x / root.cellWidth)));
                const dropRow = Math.max(0, Math.min(root.gridRows - 1, Math.round(root.y / root.cellHeight)));
                root.dragging = false;
                root.dragOffsetX = 0;
                root.dragOffsetY = 0;
                root.dragEnded(root.itemData.key, dropCol, dropRow);
            }
        }

        onCanceled: {
            leftHeld = false;
            if (root.dragging) {
                root.dragging = false;
                root.dragOffsetX = 0;
                root.dragOffsetY = 0;
                root.dragEnded(root.itemData.key, root.itemData.col, root.itemData.row);
            }
        }

        onDoubleClicked: mouse => {
            if (mouse.button === Qt.LeftButton && !root.dragging) {
                root.launchRequested(root.itemData);
            }
        }

        StyledToolTip {
            extraVisibleCondition: tileMouseArea.containsMouse && !root.dragging && (root.hasDescription || labelText.truncated)
            y: (root.itemData?.row ?? 0) === 0 ? root.height + 4 : -implicitHeight - 4
            text: root.tooltipText
        }
    }
}
