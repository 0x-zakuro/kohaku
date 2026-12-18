import QtQuick

Item {
    id: polkitPage
    required property var theme
    required property var agent
    required property bool shown

    anchors.fill: parent
    opacity: shown ? 1 : 0
    visible: opacity > 0
    Behavior on opacity {
        NumberAnimation { duration: polkitPage.theme.tFade(); easing.type: Easing.OutCubic }
    }

    // Wait briefly after expansion so the PanelWindow has acquired Exclusive keyboard focus
    Timer {
        id: focusTimer
        interval: 60
        onTriggered: passwordInput.forceActiveFocus()
    }

    Component.onCompleted: if (shown) {
        passwordInput.text = ""
        passwordInput.forceActiveFocus()
        focusTimer.restart()
    }

    onShownChanged: {
        if (shown) {
            passwordInput.text = ""
            passwordInput.forceActiveFocus()
            focusTimer.restart()
        } else {
            focusTimer.stop()
        }
    }

    Column {
        id: contentColumn
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: 20
            rightMargin: 20
        }
        spacing: 12

        Text {
            text: "Authentication Required"
            color: polkitPage.theme.pal.fg
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            text: (polkitPage.agent && polkitPage.agent.flow) ? polkitPage.agent.flow.message : ""
            color: polkitPage.theme.fgA(0.70)
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            visible: text !== ""
        }

        // Password input box
        Rectangle {
            width: parent.width
            height: 38
            radius: 10
            color: polkitPage.theme.fgA(0.06)
            border.width: 1
            border.color: passwordInput.activeFocus
                ? polkitPage.theme.pal.accent
                : polkitPage.theme.fgA(0.14)

            TextInput {
                id: passwordInput
                anchors {
                    fill: parent
                    leftMargin: 12
                    rightMargin: 12
                }
                verticalAlignment: TextInput.AlignVCenter
                color: polkitPage.theme.pal.fg
                font.pixelSize: 13
                echoMode: (polkitPage.agent && polkitPage.agent.flow && polkitPage.agent.flow.responseVisible)
                    ? TextInput.Normal
                    : TextInput.Password
                clip: true

                onAccepted: {
                    if (polkitPage.agent && polkitPage.agent.flow && text !== "") {
                        polkitPage.agent.flow.submit(text)
                        text = ""
                    }
                }

                Keys.onEscapePressed: {
                    if (polkitPage.agent && polkitPage.agent.flow) {
                        polkitPage.agent.flow.cancelAuthenticationRequest()
                    }
                }

                Text {
                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    text: (polkitPage.agent && polkitPage.agent.flow && polkitPage.agent.flow.inputPrompt !== "")
                        ? polkitPage.agent.flow.inputPrompt
                        : "Password…"
                    color: polkitPage.theme.fgA(0.45)
                    font.pixelSize: 13
                    visible: passwordInput.text === ""
                }
            }
        }

        // Error feedback
        Text {
            width: parent.width
            text: "Authentication failed. Please try again."
            color: polkitPage.theme.danger
            font.pixelSize: 11
            visible: (polkitPage.agent && polkitPage.agent.flow) ? polkitPage.agent.flow.failed : false
        }

        // Action buttons
        Row {
            anchors.right: parent.right
            spacing: 8

            Rectangle {
                width: 82
                height: 32
                radius: 8
                color: cancelMouseArea.containsMouse
                    ? polkitPage.theme.pal.hover
                    : "transparent"
                border.width: 1
                border.color: polkitPage.theme.fgA(0.14)

                Text {
                    anchors.centerIn: parent
                    text: "Cancel"
                    color: polkitPage.theme.fgA(0.75)
                    font.pixelSize: 12
                }

                MouseArea {
                    id: cancelMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (polkitPage.agent && polkitPage.agent.flow) {
                            polkitPage.agent.flow.cancelAuthenticationRequest()
                        }
                    }
                }
            }

            Rectangle {
                width: 106
                height: 32
                radius: 8
                color: polkitPage.theme.pal.accent
                opacity: authenticateMouseArea.containsMouse ? 0.88 : 1.0

                Text {
                    anchors.centerIn: parent
                    text: "Authenticate"
                    color: polkitPage.theme.pal.bg
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: authenticateMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (polkitPage.agent && polkitPage.agent.flow && passwordInput.text !== "") {
                            polkitPage.agent.flow.submit(passwordInput.text)
                            passwordInput.text = ""
                        }
                    }
                }
            }
        }
    }
}
