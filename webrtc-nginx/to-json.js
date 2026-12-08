// to-json.js
const fs = require('fs');
// config.js exports the live config object with updateConfig and
// configOptions attached; serialize a copy of the plain options only
const { configOptions } = require('./src/app/config.js');
const config = Object.assign({}, configOptions);
const { defaultDomain } = config;

// advertise server-side addressbook (XCAP) support to Sylk Mobile clients;
// the client keeps contacts local unless this is true
config.addressBookServer = true;

config.testNumbers = [
    {
      "uri": `echo@${defaultDomain}`,
      "name": "Test microphone"
    },
    {
      "uri": `playback@${defaultDomain}`,
      "name": "Test video"
    }
  ];

fs.writeFileSync('./sylk-config.json', JSON.stringify(config, null, 2));

console.log('sylk-config.json created');
