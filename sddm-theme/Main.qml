// The login screen (docs/adr/0001): the lock screen's layout and colours
// (~/.config/hypr/hyprlock.conf) over the last activated wallpaper, blurred by theme-update.
// Colours and the background come from theme.conf.user, a link to the generation that
// wallust-sddm-sync last published (/var/lib/sddm-theme/current/theme.conf); theme.conf holds
// neutral fallbacks for a greeter that runs before the first one.
//
// Sizes mirror hyprlock, whose font sizes are points at 96 dpi and whose <big> is 1.2x:
// hours and minutes 112 pt bold big, the day 18 pt bold big, the date 14 pt bold (accent),
// a 250x50 password field 120 px above the bottom edge. Label positions are hyprlock's
// offsets of each label's centre from the screen centre (positive is up).
import QtQuick 2.15

Rectangle {
    id: root
    width: 1920
    height: 1080

    readonly property real pt: 96 / 72
    readonly property color cBackground: config.background || "#1c1c1c"
    readonly property color cSurface: config.surface || "#262626"
    readonly property color cForeground: config.foreground || "#e0e0e0"
    readonly property color cForegroundMuted: config.foreground_muted || "#8f8f8f"
    readonly property color cAccent: config.accent || "#b0b0b0"
    readonly property color cAccentAlt: config.accent_alt || "#909090"
    readonly property color cBorderActive: config.border_active || "#808080"
    readonly property color cError: config.error || "#e08080"
    readonly property string fontUi: "Noto Sans"

    property string userName: ""
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property bool checking: false
    property bool failed: false
    property int attempts: 0
    property date now: new Date()

    color: cBackground

    // The user to log in: SDDM's last user, else the first one listed.
    Repeater {
        model: userModel
        delegate: Item {
            Component.onCompleted: {
                if (index === userModel.lastIndex || (root.userName === "" && index === 0))
                    root.userName = model.name
            }
        }
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.checking = false
            root.failed = true
            root.attempts += 1
            password.text = ""
            failTimer.restart()
        }
        function onLoginSucceeded() {
            root.checking = false
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Image {
        anchors.fill: parent
        source: config.wallpaper ? "file://" + config.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        horizontalAlignment: Image.AlignHCenter
        verticalAlignment: Image.AlignVCenter
        cache: false
        smooth: true
    }

    // hyprlock's fadeIn: 500 ms, linear.
    Item {
        id: content
        anchors.fill: parent
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: 500 } }

        Text {
            id: hours
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -220
            text: Qt.formatTime(root.now, "HH")
            color: root.cForeground
            font.family: root.fontUi
            font.bold: true
            font.pixelSize: Math.round(112 * 1.2 * root.pt)
        }

        Text {
            id: minutes
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -80
            text: Qt.formatTime(root.now, "mm")
            color: root.cForeground
            font.family: root.fontUi
            font.bold: true
            font.pixelSize: Math.round(112 * 1.2 * root.pt)
        }

        Text {
            id: day
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 15
            text: Qt.locale().toString(root.now, "dddd")
            color: root.cAccent
            font.family: root.fontUi
            font.bold: true
            font.pixelSize: Math.round(18 * 1.2 * root.pt)
        }

        Text {
            id: date
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 40
            text: Qt.locale().toString(root.now, "dd MMM")
            color: root.cAccent
            font.family: root.fontUi
            font.bold: true
            font.pixelSize: Math.round(14 * root.pt)
        }

        // The password field: outline border_active (accent_alt while checking, error after a
        // failure), surface inside, foreground dots. Like hyprlock's fade_on_empty, it fades out
        // while empty and idle, and comes back with the first key.
        Rectangle {
            id: field
            width: 250
            height: 50
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 120
            radius: 22
            border.width: 3
            border.color: root.failed ? root.cError : root.checking ? root.cAccentAlt : root.cBorderActive
            color: root.cSurface
            opacity: password.text.length > 0 || root.checking || root.failed || idle.running ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 500 } }
            Behavior on border.color { ColorAnimation { duration: 150 } }

            Timer {
                id: idle
                interval: 2000
                running: true
            }

            Timer {
                id: failTimer
                interval: 2000
                onTriggered: root.failed = false
            }

            TextInput {
                id: password
                anchors.fill: parent
                opacity: 0
                focus: true
                echoMode: TextInput.Password
                enabled: !root.checking
                onTextChanged: idle.restart()
                Keys.onPressed: function (event) {
                    idle.restart()
                    if (root.failed && event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter)
                        root.failed = false
                }
                onAccepted: {
                    if (root.userName === "" || root.checking)
                        return
                    root.checking = true
                    sddm.login(root.userName, password.text, root.sessionIndex)
                }
            }

            Row {
                id: dots
                readonly property int size: Math.round(0.26 * (field.height - 2 * field.border.width))
                anchors.centerIn: parent
                spacing: Math.round(0.64 * size)
                visible: password.text.length > 0
                Repeater {
                    model: Math.min(password.text.length, Math.floor((field.width - 40) / (dots.size * 1.64)))
                    delegate: Rectangle {
                        width: dots.size
                        height: dots.size
                        radius: dots.size / 2
                        color: root.cForeground
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: password.text.length === 0
                text: root.failed ? "<i>Authentication failed <b>(" + root.attempts + ")</b></i>"
                                  : "<b>Password...</b>"
                textFormat: Text.StyledText
                color: root.failed ? root.cError : root.cForegroundMuted
                font.family: root.fontUi
                font.pixelSize: 16
            }
        }
    }

    Component.onCompleted: password.forceActiveFocus()
}
