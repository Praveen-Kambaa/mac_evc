import React, { useMemo } from 'react';
import { View, StyleSheet, Platform } from 'react-native';
import { useTheme } from '../../context/ThemeContext';
import { splitShadowStyles, stripShadowKeys } from '../../utils/splitShadowStyles';

export const AppCard = ({ children, style, noPadding = false }) => {
  const { colors, isDark } = useTheme();
  const styles = useMemo(() => createStyles(colors, isDark), [colors, isDark]);
  const { shadowWrap, content } = useMemo(() => splitShadowStyles(style), [style]);
  const outerShadow = Platform.OS === 'ios' ? stripShadowKeys(shadowWrap) : shadowWrap;
  const innerFlex =
    shadowWrap.flex != null || shadowWrap.flexGrow != null ? { flex: 1 } : null;

  return (
    <View style={[styles.cardShadow, outerShadow]}>
      <View style={[styles.card, noPadding && styles.noPadding, innerFlex, content]}>
        {children}
      </View>
    </View>
  );
};

const createStyles = (colors, isDark) =>
  StyleSheet.create({
    cardShadow: {
      borderRadius: 16,
      marginBottom: 16,
      ...Platform.select({
        android: {
          elevation: 3,
          shadowColor: '#000',
          shadowOffset: { width: 0, height: 10 },
          shadowOpacity: isDark ? 0.25 : 0.06,
          shadowRadius: 18,
        },
      }),
    },
    card: {
      backgroundColor: colors.surface,
      borderRadius: 16,
      padding: 20,
      borderWidth: 1,
      borderColor: colors.border,
    },
    noPadding: {
      padding: 0,
      ...Platform.select({
        ios: {},
        android: { overflow: 'hidden' },
      }),
    },
  });
