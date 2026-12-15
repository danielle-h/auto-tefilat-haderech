# The code is open source, so there is nothing to hide: shrink but don't
# obfuscate. Crash reports stay readable and no mapping file is needed.
-dontobfuscate

# Optional window classes that Flutter refers to but that aren't in the app.
# R8 listed these in missing_rules.txt; without them the release build fails.
-dontwarn androidx.window.extensions.**
-dontwarn androidx.window.sidecar.**

# Sentry's session replay supports Jetpack Compose apps. This app isn't one and
# never turns replay on, so the Compose classes it refers to aren't needed.
-dontwarn androidx.compose.**
