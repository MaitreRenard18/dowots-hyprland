import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

RippleButton {
    id: root

    property real buttonPadding: 5
    implicitWidth: appsIcon.width + buttonPadding * 2
    implicitHeight: appsIcon.height + buttonPadding * 2
    buttonRadius: Appearance.rounding.full
    colBackgroundHover: Appearance.colors.colLayer1Hover
    colRipple: Appearance.colors.colLayer1Active
    colBackgroundToggled: Appearance.colors.colSecondaryContainer
    colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
    colRippleToggled: Appearance.colors.colSecondaryContainerActive
    toggled: GlobalStates.appDrawerOpen

    onClicked: {
        GlobalStates.appDrawerOpen = !GlobalStates.appDrawerOpen;
    }

    MaterialSymbol {
        id: appsIcon
        anchors.centerIn: parent
        text: "apps"
        iconSize: 20
        color: root.toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer0

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
    }

    StyledToolTip {
        text: Translation.tr("All apps")
    }
}
