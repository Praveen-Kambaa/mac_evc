module.exports = {
  presets: ['module:@react-native/babel-preset'],
  plugins: [
    // chrono-node (and other deps) use `export * as ns from "..."` in ESM builds
    '@babel/plugin-transform-export-namespace-from',
    [
      'module:react-native-dotenv',
      {
        moduleName: '@env',
        path: '.env',
        allowUndefined: true,
      },
    ],
    'react-native-reanimated/plugin',
  ],
};
