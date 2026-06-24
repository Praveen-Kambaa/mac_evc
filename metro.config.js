const path = require('path');
const { getDefaultConfig, mergeConfig } = require('@react-native/metro-config');

require('dotenv').config({ path: path.resolve(__dirname, '.env') });

/**
 * Metro configuration
 * https://reactnative.dev/docs/metro
 *
 * @type {import('@react-native/metro-config').MetroConfig}
 */
const config = {};

module.exports = mergeConfig(getDefaultConfig(__dirname), config);
