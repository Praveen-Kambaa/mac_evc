import React, { useEffect, useState } from 'react';
import { View, StyleSheet, InteractionManager } from 'react-native';
import { AuthLogo } from '../components/auth/AuthLogo';
import AppNavigator from './DrawerNavigator';

/**
 * Defers mounting the drawer/main UI until after the auth transition frame.
 * Avoids Fabric/Reanimated init races that crash on immediate post-login mount.
 */
export default function MainAppGate() {
  const [ready, setReady] = useState(false);

  useEffect(() => {
    const task = InteractionManager.runAfterInteractions(() => {
      setReady(true);
    });
    return () => task.cancel();
  }, []);

  if (!ready) {
    return (
      <View style={styles.loadingContainer}>
        <AuthLogo variant="default" style={styles.loadingLogo} />
      </View>
    );
  }

  return <AppNavigator />;
}

const styles = StyleSheet.create({
  loadingContainer: {
    flex: 1,
    backgroundColor: '#000000',
  },
  loadingLogo: {
    flex: 1,
    justifyContent: 'center',
  },
});
