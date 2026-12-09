'use strict';

// Template for the web frontend's src/app/config.js. The webrtc-nginx
// Dockerfile rewrites it before building: sylk.link becomes the Sylk domain,
// webrtc.sipthor.net and the enrollment URL point to this installation, and
// the web port is added to the https:// and wss:// URLs of the domain.
// Keep the URLs as plain strings so those substitutions apply.

const defaultDomain = 'sylk.link';

const configOptions = {
    defaultDomain: defaultDomain,
    domain: defaultDomain,
    enrollmentDomain: defaultDomain,
    nonSipDomains: [],           // Each domain configured here will be used for alternate authentication methods
    publicUrl: 'https://webrtc.sipthor.net',
    enrollmentUrl: 'https://blink.sipthor.net/enrollment-sylk-mobile.phtml',
    // The server call history service only exists for SIP Thor accounts
    useServerCallHistory: false,
    serverCallHistoryUrl: '',
    defaultConferenceDomain: `conference.${defaultDomain}`,
    defaultGuestDomain: `guest.${defaultDomain}`,
    wsServer: 'wss://sylk.link/ws',
    fileSharingUrl: 'https://sylk.link/filesharing',
    fileTransferUrl: 'https://sylk.link/filetransfer',
    iceServers: [{ urls: 'stun:stun.sipthor.net:3478' }],
    muteGuestAudioOnJoin: false,
    guestUserPermissions: {
        allowMuteAllParticipants: false,
        allowToggleHandsParticipants: false
    },
    conference: {
        pstnBridge: '',
        sipBridge: `conference.${defaultDomain}`
    },
    showGuestCompleteScreen: true,
    downloadUrl: 'https://ag-projects.com/endpoints',
    pstn: {rules: {replacePlus: '00'}},
    testNumbers: [
        {
            uri: 'echo@sylk.link',
            name: 'Test microphone'
        },
        {
            uri: 'playback@sylk.link',
            name: 'Test video'
        }
    ]
};

const config = Object.assign({}, configOptions);

const updateConfig = (serverConfig) => {
    Object.assign(config, serverConfig);
};

module.exports = config;
module.exports.updateConfig = updateConfig;
module.exports.configOptions = configOptions;
