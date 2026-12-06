// One peeked page. Extra clicks and key chords are not given their own action.
import QtQuick
import QtWebEngine

Item {
    id: layer

    property WebEngineProfile profile
    property alias view: web

    WebEngineView {
        id: web
        anchors.fill: parent
        profile: layer.profile
        backgroundColor: "#0e0e10"
        settings.javascriptCanOpenWindows: false
        settings.playbackRequiresUserGesture: false
        // Links that ask for a new tab or window (target="_blank", middle
        // click) open right here. A peek has one page, and an ignored
        // request would make the click do nothing.
        onNewWindowRequested: (request) => request.openIn(web)

        // A YouTube watch page shows the video only: the player fills the
        // window, with its own controls, and the rest of the site is behind
        // it. Main.qml turns it off and on (html[pique-video]). Put in place
        // as the document is created, so the full page never flashes up.
        Component.onCompleted: {
            const script = WebEngine.script()
            script.name = "pique-video"
            script.injectionPoint = WebEngineScript.DocumentCreation
            script.worldId = WebEngineScript.ApplicationWorld
            script.runsOnSubFrames = false
            script.sourceCode = layer.videoScript
            web.userScripts.insert(script)
        }
    }

    readonly property string videoScript: "(function () {
        if (location.hostname !== 'www.youtube.com') return;
        var v = 'html[pique-video]';
        var css =
            v + ', ' + v + ' body { overflow: hidden !important; background: #000 !important; }' +
            v + ' #movie_player { position: fixed !important; inset: 0 !important;' +
            '  width: 100vw !important; height: 100vh !important; max-width: none !important;' +
            '  max-height: none !important; z-index: 2147483000 !important; background: #000 !important; }' +
            v + ' #movie_player .html5-video-container, ' + v + ' #movie_player video.html5-main-video {' +
            '  width: 100% !important; height: 100% !important; left: 0 !important; top: 0 !important; }' +
            v + ' #movie_player video.html5-main-video { object-fit: contain !important; }';
        // On or off; false while the document has no root element yet.
        function video(on) {
            var root = document.documentElement;
            if (!root) return false;
            if (!document.getElementById('pique-video-style')) {
                var style = document.createElement('style');
                style.id = 'pique-video-style';
                style.textContent = css;
                root.appendChild(style);
            }
            if (root.hasAttribute('pique-video') !== on) {
                root.toggleAttribute('pique-video', on);
                // YouTube's player measures itself again on a resize.
                window.dispatchEvent(new Event('resize'));
            }
            return true;
        }
        window.piqueVideo = video;   // Main.qml's switch, in this script's world
        var first = location.pathname === '/watch';
        if (!video(first)) {
            var wait = new MutationObserver(function () { if (video(first)) wait.disconnect(); });
            wait.observe(document, { childList: true });
        }
    })()"

    // A gentle settle, like Arc's peek layer arriving.
    function popIn() { enter.start() }

    ParallelAnimation {
        id: enter
        NumberAnimation { target: layer; property: "opacity"; from: 0; to: 1; duration: 130; easing.type: Easing.OutCubic }
        NumberAnimation { target: layer; property: "scale"; from: 0.98; to: 1; duration: 130; easing.type: Easing.OutCubic }
    }
}
