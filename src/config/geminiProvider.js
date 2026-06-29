import AsyncStorage from '@react-native-async-storage/async-storage';

/**
 * Gemini API key for the iOS keyboard extension (translation, grammar, inline dictation).
 * Set GEMINI_API_KEY in the root `.env` (gitignored).
 */
export const GEMINI_API_KEY = (process.env.GEMINI_API_KEY ?? '').trim();

/** User-pasted Gemini key for iOS keyboard (translate, grammar, voice). */
export const GEMINI_API_KEY_STORAGE = '@gemini_api_key';

export const KEYBOARD_DEFAULT_PERSONA =
  'Transcribe the spoken audio accurately. Return only the transcribed text without commentary.';

export async function getGeminiApiKeyForKeyboard() {
  try {
    const stored = await AsyncStorage.getItem(GEMINI_API_KEY_STORAGE);
    if (stored?.trim()) {
      return stored.trim();
    }
  } catch {
    // Ignore and fall back to environment variable.
  }

  return GEMINI_API_KEY;
}

export async function setGeminiApiKeyForKeyboard(apiKey) {
  await AsyncStorage.setItem(
    GEMINI_API_KEY_STORAGE,
    (apiKey ?? '').trim()
  );
}