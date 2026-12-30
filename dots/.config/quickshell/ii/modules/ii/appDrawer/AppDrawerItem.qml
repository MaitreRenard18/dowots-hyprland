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

Rectangle {
    id: root

    required property DesktopEntry desktopEntry
    property bool selected: false
    property real iconSize: 56

    signal launchRequested(DesktopEntry entry)
    signal contextMenuRequested(DesktopEntry entry, real globalX, real globalY)

    readonly property string resolvedIcon: {
        if (desktopEntry?.icon && desktopEntry.icon.length > 0)
            return desktopEntry.icon;
        return AppSearch.guessIcon(desktopEntry?.id ?? "");
    }

    readonly property string tooltipText: {
        const name = desktopEntry?.name ?? "";
        const comment = desktopEntry?.comment ?? "";
        if (comment.length > 0 && comment !== name)
            return `${name}\n${comment}`;
        return name;
    }

    radius: Appearance.rounding.large
    color: {
        if (itemMouse.pressed) {
            return Appearance.colors.colPrimaryContainerActive;
        }
        if (root.selected) {
            return itemMouse.containsMouse
                ? Appearance.colors.colPrimaryContainerHover
                : ColorUtils.transparentize(Appearance.colors.colPrimaryContainer, 0.25);
        }
        return itemMouse.containsMouse
            ? Appearance.colors.colSurfaceContainerHigh
            : ColorUtils.transparentize(Appearance.colors.colSurfaceContainerHigh, 1);
    }
    border.width: root.selected ? 1.5 : 0
    border.color: Appearance.colors.colPrimary

    Behavior on color {
        animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 12
        anchors.bottomMargin: 8
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 8

        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: root.iconSize
            implicitHeight: root.iconSize

            scale: itemMouse.pressed ? 0.90 : (itemMouse.containsMouse || root.selected ? 1.07 : 1.0)
            Behavior on scale {
                animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
            }

            IconImage {
                anchors.centerIn: parent
                implicitSize: root.iconSize
                asynchronous: true
                source: Quickshell.iconPath(root.resolvedIcon, "application-x-executable")
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.fillHeight: true
            text: root.desktopEntry?.name ?? ""
            color: root.selected ? Appearance.colors.colOnPrimaryContainer : Appearance.m3colors.m3onSurface
            font {
                pixelSize: Appearance.font.pixelSize.smallie
                weight: root.selected ? Font.Medium : Font.Normal
            }
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignTop
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: 2
        }
    }

    MouseArea {
        id: itemMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton) {
                const mapped = root.mapToItem(null, event.x, event.y);
                root.contextMenuRequested(root.desktopEntry, mapped.x, mapped.y);
            } else if (event.button === Qt.LeftButton) {
                root.launchRequested(root.desktopEntry);
            }
        }
    }

    StyledToolTip {
        extraVisibleCondition: false
        alternativeVisibleCondition: itemMouse.containsMouse
        text: root.tooltipText
    }
}
