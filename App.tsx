/**
 * Easy Voice - Voice Assistant Control
 * @format
 */

import React, { useEffect, useState } from 'react';
import { AppState, Linking, StatusBar } from 'react-native';
import { subscribeCallRecordingServiceOnAppActive } from './src/services/callRecordingServiceRunner';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import { NavigationContainer } from '@react-navigation/native';
import AuthNavigator from './src/navigation/AuthNavigator';
import { AlertProvider } from './src/context/AlertContext';
import { AuthProvider } from './src/context/AuthContext';
import { ThemeProvider, useTheme } from './src/context/ThemeContext';
import { FloatingSpeechHistorySync } from './src/components/FloatingSpeechHistorySync';
import { AiQaHistorySync } from './src/components/AiQaHistorySync';
import { syncFloatingMicSettingsToNative, primeKeyboardPermissions, releaseKeyboardMicrophone, syncKeyboardSettingsToNative } from './src/services/floatingMicConfig';
import NativeAudioService from './src/services/NativeAudioService';
import { initVoiceReminderNotifications } from './src/services/voiceReminderService';
import RequiredPermissionsGate from './src/components/RequiredPermissionsGate';
import { KeyboardDictationModal } from './src/components/KeyboardDictationModal';

function KeyboardDictationHost() {
  const [visible, setVisible] = useState(false);

  useEffect(() => {
    const handleUrl = (url: string | null) => {
      if (url?.includes('typeeasy://dictate')) {
        setVisible(true);
      }
    };

    Linking.getInitialURL().then(handleUrl);
    const subscription = Linking.addEventListener('url', ({ url }) => handleUrl(url));
    return () => subscription.remove();
  }, []);

  return <KeyboardDictationModal visible={visible} onClose={() => setVisible(false)} />;
}

function FloatingMicNativeSync() {
  useEffect(() => {
    (async () => {
      await syncFloatingMicSettingsToNative();
      await syncKeyboardSettingsToNative();
      await primeKeyboardPermissions();
    })();
  }, []);

  useEffect(() => {
    const subscription = AppState.addEventListener('change', (nextState) => {
      if (nextState === 'active') {
        syncFloatingMicSettingsToNative();
        syncKeyboardSettingsToNative();
        primeKeyboardPermissions();
      } else if (nextState === 'background' || nextState === 'inactive') {
        NativeAudioService.forceCleanup().catch(() => {});
        releaseKeyboardMicrophone();
      }
    });
    return () => subscription.remove();
  }, []);

  return null;
}

function AppNavigation() {
  const { isDark, navigationTheme, colors } = useTheme();

  return (
    <NavigationContainer theme={navigationTheme}>
      <StatusBar barStyle={isDark ? 'light-content' : 'dark-content'} backgroundColor={colors.surface} />
      <FloatingMicNativeSync />
      <KeyboardDictationHost />
      <FloatingSpeechHistorySync />
      <AiQaHistorySync />
      <AuthNavigator />
    </NavigationContainer>
  );
}

function App() {
  useEffect(() => {
    return subscribeCallRecordingServiceOnAppActive();
  }, []);

  useEffect(() => {
    initVoiceReminderNotifications();
  }, []);

  return (
    <SafeAreaProvider>
      <ThemeProvider>
        <RequiredPermissionsGate>
          <AuthProvider>
            <AlertProvider>
              <AppNavigation />
            </AlertProvider>
          </AuthProvider>
        </RequiredPermissionsGate>
      </ThemeProvider>
    </SafeAreaProvider>
  );
}

export default App;
