# CI notes

`aetherion-test.keystore` is a **public, non-secret test keystore** (store password and key password: `android`, alias `aetherion-test`).
It exists only so every CI build of the test APK has the same signature, which lets Android update the app in place
without uninstalling it (and losing local saves). **Never use it for Google Play.** Create a private release keystore for that.
