from pathlib import Path

app_dir = Path('app/android/app')
kts = app_dir / 'build.gradle.kts'
groovy = app_dir / 'build.gradle'

if kts.exists():
    text = kts.read_text()
    if 'create("release")' not in text:
        block = '''\n    signingConfigs {\n        create("release") {\n            val props = java.util.Properties()\n            val propsFile = rootProject.file("key.properties")\n            if (propsFile.exists()) {\n                props.load(java.io.FileInputStream(propsFile))\n                storeFile = file(props["storeFile"] as String)\n                storePassword = props["storePassword"] as String\n                keyAlias = props["keyAlias"] as String\n                keyPassword = props["keyPassword"] as String\n            }\n        }\n    }\n'''
        text = text.replace('android {', 'android {' + block, 1)
        text = text.replace('signingConfig = signingConfigs.getByName("debug")', 'signingConfig = signingConfigs.getByName("release")')
        kts.write_text(text)
elif groovy.exists():
    text = groovy.read_text()
    if "signingConfigs {" not in text:
        block = '''\n    signingConfigs {\n        release {\n            def props = new Properties()\n            def propsFile = rootProject.file('key.properties')\n            if (propsFile.exists()) {\n                props.load(new FileInputStream(propsFile))\n                storeFile file(props['storeFile'])\n                storePassword props['storePassword']\n                keyAlias props['keyAlias']\n                keyPassword props['keyPassword']\n            }\n        }\n    }\n'''
        text = text.replace('android {', 'android {' + block, 1)
        text = text.replace('signingConfig signingConfigs.debug', 'signingConfig signingConfigs.release')
        groovy.write_text(text)

