#import <React/RCTBridgeModule.h>

/// Exposes KeyboardModule (Swift) to React Native's bridge.
@interface RCT_EXTERN_MODULE(KeyboardModule, NSObject)

RCT_EXTERN_METHOD(openKeyboardSettings)
RCT_EXTERN_METHOD(showKeyboardPicker)
RCT_EXTERN_METHOD(syncKeyboardSettings:(NSString *)userId
                  fromLang:(NSString *)fromLang
                  toLang:(NSString *)toLang
                  geminiApiKey:(NSString *)geminiApiKey
                  activePersona:(NSString *)activePersona
                  voiceBaseUrl:(NSString *)voiceBaseUrl
                  internalTranscribe:(nonnull NSNumber *)internalTranscribe
                  resolver:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)
RCT_EXTERN_METHOD(setSharedText:(NSString *)key
                  value:(NSString *)value
                  resolver:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)
RCT_EXTERN_METHOD(getKeyboardSettings:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)
RCT_EXTERN_METHOD(ensureMicrophonePermissionForKeyboard:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)
RCT_EXTERN_METHOD(primeKeyboardPermissions:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)
RCT_EXTERN_METHOD(getKeyboardPermissionSnapshot:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)
RCT_EXTERN_METHOD(releaseMicrophoneForKeyboard:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)
RCT_EXTERN_METHOD(isKeyboardEnabled:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)
RCT_EXTERN_METHOD(isKeyboardSelected:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)
RCT_EXTERN_METHOD(isOpenAccessGranted:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)

@end
