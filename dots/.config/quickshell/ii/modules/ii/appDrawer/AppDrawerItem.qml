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

RippleButton {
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

    buttonRadius: Appearance.rounding.large
    colBackground: root.selected
        ? ColorUtils.transparentize(Appearance.colors.colPrimaryContainer, 0.25)
        : ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
    colBackgroundHover: root.selected
        ? Appearance.colors.colPrimaryContainerHover
        : ColorUtils.transparentize(Appearance.colors.colLayer2, 0.25)
    colRipple: Appearance.colors.colPrimaryContainerActive

    onClicked: {
        root.launchRequested(root.desktopEntry);
    }

    altAction: (event) => {
        const mapped = root.mapToItem(null, event.x, event.y);
        root.contextMenuRequested(root.desktopEntry, mapped.x, mapped.y);
    }

    // Subtle selection border when keyboard-focused
    Rectangle {
        anchors.fill: parent
        radius: root.buttonRadius
        color: "transparent"
        border.width: root.selected ? 1.5 : 0
        border.color: Appearance.colors.colPrimary
        visible: root.selected
        z: 2
    }

    contentItem: ColumnLayout {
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

            scale: root.down ? 0.90 : (root.hovered || root.selected ? 1.07 : 1.0)
            Behavior on scale {
                animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
            }

            IconImage {
                anchors.centerIn: parent
                implicitSize: root.iconSize
                source: Quickshell.iconPath(root.resolvedIcon, "application-x-executable")
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.fillHeight: true
            text: root.desktopEntry?.name ?? ""
            color: root.selected ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnLayer0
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

    StyledToolTip {
        text: root.tooltipText
    }
}
