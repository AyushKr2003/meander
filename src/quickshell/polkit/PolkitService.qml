pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import "../"

Item {
    id: root

    // Meander: a process can register one agent, and this one is Omarchy's
    // until `meander enable` hands polkit over (OmarchyHost).
    LazyLoader {
        id: agentLoader
        active: OmarchyHost.ownsPolkit
        component: PolkitAgent {
            onAuthenticationRequestStarted: {
                root.errorMessage = "";
                root.requestStarted();
            }
        }
    }
    readonly property var agent: agentLoader.item

    readonly property bool isActive: agent ? agent.isActive : false
    readonly property bool isRegistered: agent ? agent.isRegistered : false
    readonly property var flow: agent ? agent.flow : null
    property string errorMessage: ""

    signal requestStarted()
    signal requestCancelled()
    signal authenticationFailed()
    signal authenticationSucceeded()

    function submit(response) {
        if (root.flow && typeof agent.flow.submit === "function") {
            agent.flow.submit(response);
        }
    }

    function cancel() {
        if (root.flow && typeof agent.flow.cancelAuthenticationRequest === "function") {
            agent.flow.cancelAuthenticationRequest();
        }
        root.errorMessage = "";
    }

    Connections {
        target: root.flow

        function onAuthenticationFailed() {
            if (agent.flow && agent.flow.supplementaryMessage) {
                root.errorMessage = agent.flow.supplementaryMessage;
            } else {
                root.errorMessage = I18n.t("polkit.error_failed");
            }
            root.authenticationFailed();
        }

        function onAuthenticationSucceeded() {
            root.errorMessage = "";
            root.authenticationSucceeded();
        }

        function onAuthenticationRequestCancelled() {
            root.errorMessage = "";
            root.requestCancelled();
        }

        function onSupplementaryMessageChanged() {
            if (agent.flow && agent.flow.supplementaryIsError && agent.flow.supplementaryMessage) {
                root.errorMessage = agent.flow.supplementaryMessage;
            }
        }
    }
}
