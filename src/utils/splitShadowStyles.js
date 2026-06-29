import { StyleSheet } from 'react-native';

const SHADOW_KEYS = [
  'shadowColor',
  'shadowOffset',
  'shadowOpacity',
  'shadowRadius',
  'elevation',
];

const OUTER_LAYOUT_KEYS = [
  'flex',
  'flexGrow',
  'flexShrink',
  'alignSelf',
  'margin',
  'marginTop',
  'marginBottom',
  'marginLeft',
  'marginRight',
  'marginHorizontal',
  'marginVertical',
  'width',
  'height',
  'minHeight',
  'maxHeight',
];

export function stripShadowKeys(style) {
  const flat = StyleSheet.flatten(style) || {};
  const next = { ...flat };
  for (const key of SHADOW_KEYS) {
    delete next[key];
  }
  return next;
}

/** @param {import('react-native').StyleProp<import('react-native').ViewStyle>} style */
export function splitShadowStyles(style) {
  const flat = StyleSheet.flatten(style) || {};

  const shadowWrap = {};
  const content = {};

  for (const key of Object.keys(flat)) {
    if (SHADOW_KEYS.includes(key)) {
      shadowWrap[key] = flat[key];
    } else if (OUTER_LAYOUT_KEYS.includes(key)) {
      shadowWrap[key] = flat[key];
    } else {
      content[key] = flat[key];
    }
  }

  return { shadowWrap, content };
}
