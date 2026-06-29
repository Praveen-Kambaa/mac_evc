import React, { useCallback, useEffect, useRef, useState } from 'react';
import {
  ActivityIndicator,
  Modal,
  NativeModules,
  Platform,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from 'react-native';
import {
  startTranslatorRecording,
  stopTranslatorRecordingAndTranscribe,
} from '../services/speechService';
import NativeAudioService from '../services/NativeAudioService';
import { releaseKeyboardMicrophone } from '../services/floatingMicConfig';
import { useTheme } from '../context/ThemeContext';

const { KeyboardModule } = NativeModules;

/**
 * Shown when the keyboard extension opens typeeasy://dictate.
 * Records in the host app, transcribes, then writes dictatedText to the app group.
 */
export function KeyboardDictationModal({ visible, onClose }) {
  const { colors } = useTheme();
  const [status, setStatus] = useState('Tap the mic to dictate');
  const [isRecording, setIsRecording] = useState(false);
  const [isProcessing, setIsProcessing] = useState(false);
  const [transcript, setTranscript] = useState('');
  const startedRef = useRef(false);

  const writeToKeyboard = useCallback(async text => {
    if (!text?.trim() || typeof KeyboardModule?.setSharedText !== 'function') {
      return;
    }
    const trimmed = text.trim();
    await KeyboardModule.setSharedText('dictatedText', trimmed);
  }, []);

  const stopAndTranscribe = useCallback(async () => {
    if (isProcessing) return;
    setIsProcessing(true);
    setStatus('Transcribing…');
    try {
      const result = await stopTranslatorRecordingAndTranscribe({ language: 'en-US' });
      if (!result.success) {
        setStatus(result.error || 'Transcription failed');
        return;
      }
      const text = result.transcript || '';
      setTranscript(text);
      await writeToKeyboard(text);
      setStatus('Done — switch back to your keyboard to insert text');
    } catch (e) {
      setStatus(e?.message || 'Transcription failed');
    } finally {
      setIsRecording(false);
      setIsProcessing(false);
    }
  }, [isProcessing, writeToKeyboard]);

  const startDictation = useCallback(async () => {
    if (isRecording || isProcessing) return;
    setTranscript('');
    setStatus('Listening…');
    const result = await startTranslatorRecording();
    if (!result.success) {
      setStatus(result.error || 'Could not start recording');
      return;
    }
    setIsRecording(true);
    setStatus('Recording — tap Stop when finished');
  }, [isRecording, isProcessing]);

  useEffect(() => {
    if (!visible) {
      startedRef.current = false;
      setIsRecording(false);
      setIsProcessing(false);
      setTranscript('');
      setStatus('Tap the mic to dictate');
      NativeAudioService.forceCleanup().catch(() => {});
      releaseKeyboardMicrophone();
      return;
    }
    if (Platform.OS === 'ios' && !startedRef.current) {
      startedRef.current = true;
      startDictation();
    }
  }, [visible, startDictation]);

  if (Platform.OS !== 'ios') {
    return null;
  }

  return (
    <Modal visible={visible} animationType="slide" presentationStyle="pageSheet" onRequestClose={onClose}>
      <View style={[styles.container, { backgroundColor: colors.background }]}>
        <Text style={[styles.title, { color: colors.text.primary }]}>Keyboard Dictation</Text>
        <Text style={[styles.status, { color: colors.text.secondary }]}>{status}</Text>

        {!!transcript && (
          <View style={[styles.resultBox, { borderColor: colors.border, backgroundColor: colors.surface }]}>
            <Text style={[styles.resultText, { color: colors.text.primary }]}>{transcript}</Text>
          </View>
        )}

        {(isProcessing || isRecording) && <ActivityIndicator size="large" color={colors.primary} style={styles.spinner} />}

        <View style={styles.actions}>
          {isRecording ? (
            <TouchableOpacity
              style={[styles.button, { backgroundColor: colors.danger || '#ef4444' }]}
              onPress={stopAndTranscribe}
              disabled={isProcessing}>
              <Text style={styles.buttonText}>Stop & insert</Text>
            </TouchableOpacity>
          ) : (
            <TouchableOpacity
              style={[styles.button, { backgroundColor: colors.primary }]}
              onPress={startDictation}
              disabled={isProcessing}>
              <Text style={styles.buttonText}>{transcript ? 'Dictate again' : 'Start dictation'}</Text>
            </TouchableOpacity>
          )}
          <TouchableOpacity style={[styles.secondaryButton, { borderColor: colors.border }]} onPress={onClose}>
            <Text style={[styles.secondaryText, { color: colors.text.secondary }]}>Close</Text>
          </TouchableOpacity>
        </View>

        <Text style={[styles.hint, { color: colors.text.light }]}>
          Enable Full Access for Type Easy keyboard in Settings → General → Keyboard.
        </Text>
      </View>
    </Modal>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    padding: 24,
    paddingTop: 48,
  },
  title: {
    fontSize: 22,
    fontWeight: '700',
    marginBottom: 8,
  },
  status: {
    fontSize: 16,
    marginBottom: 20,
  },
  resultBox: {
    borderWidth: 1,
    borderRadius: 12,
    padding: 16,
    marginBottom: 20,
  },
  resultText: {
    fontSize: 16,
    lineHeight: 24,
  },
  spinner: {
    marginVertical: 16,
  },
  actions: {
    gap: 12,
  },
  button: {
    borderRadius: 12,
    paddingVertical: 14,
    alignItems: 'center',
  },
  buttonText: {
    color: '#fff',
    fontSize: 16,
    fontWeight: '600',
  },
  secondaryButton: {
    borderRadius: 12,
    borderWidth: 1,
    paddingVertical: 14,
    alignItems: 'center',
  },
  secondaryText: {
    fontSize: 16,
  },
  hint: {
    marginTop: 24,
    fontSize: 13,
    lineHeight: 18,
  },
});
