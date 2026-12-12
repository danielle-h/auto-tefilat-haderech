# The code is open source, so there is nothing to hide: shrink but don't
# obfuscate. Crash reports stay readable and no mapping file is needed.
-dontobfuscate

# Optional window classes that Flutter refers to but that aren't in the app.
# R8 listed these in missing_rules.txt; without them the release build fails.
-dontwarn androidx.window.extensions.**
-dontwarn androidx.window.sidecar.**
