"""Scrive la chiave fissa nel progetto Android: ogni versione si installa sopra la vecchia."""
import re

p = 'android/app/build.gradle.kts'
s = open(p).read()
if 'create("devoo")' not in s:
    s = s.replace('    buildTypes {', '''    signingConfigs {
        create("devoo") {
            storeFile = rootProject.file("../.github/test-signing.keystore")
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
        }
    }

    buildTypes {''', 1)
s = re.sub(r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
           'signingConfig = signingConfigs.getByName("devoo")', s)
assert 'create("devoo")' in s and 'getByName("devoo")' in s, s
open(p, 'w').write(s)
