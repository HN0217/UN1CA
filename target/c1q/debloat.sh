# Galaxy Note20 (SM-N981N): single physical SIM, no eSIM, no satellite modem.
# Each app goes together with every permission/sysconfig file naming it, so no privapp allowlist is left
# pointing at a missing package and no priv-app is left without its allowlist.
# EsimKeyString/EuiccService and their files are already removed by unica/debloat.sh
# (TARGET_COMMON_SUPPORT_EMBEDDED_SIM=false).

# eSIM (Samsung client, Google eUICC, multi-enabled profile)
SYSTEM_DEBLOAT+="
system/priv-app/EsimClient
system/priv-app/EuiccGoogle
system/etc/autoinstalls/autoinstalls-com.google.android.euicc.xml
system/etc/default-permissions/default-permissions-com.google.android.euicc.xml
system/etc/permissions/privapp-permissions-com.samsung.android.app.telephonyui.esimclient.xml
system/etc/permissions/privapp-permissions-com.samsung.euicc.mep.xml
system/etc/permissions/privapp-permissions-google-euicc.xml
system/etc/sysconfig/preinstalled-packages-com.samsung.android.app.telephonyui.esimclient.xml
"

# Satellite messaging (S26 NTN modem and antenna)
# SatelliteClient.jar and android.telephony.satellite.xml stay: framework library, unused without the apps.
SYSTEM_DEBLOAT+="
system/priv-app/SatellitePointingUI
system/etc/default-permissions/default-permissions-com.samsung.android.satellite.pointing.ui.xml
system/etc/omc-default-permissions/omc-default-permissions-com.samsung.android.satellite.pointing.ui.xml
system/etc/permissions/privapp-permissions-com.samsung.android.satellite.pointing.ui.xml
system/etc/sysconfig/satellitepointingui.xml
"
PRODUCT_DEBLOAT+="
priv-app/SatelliteGateway
"
SYSTEM_EXT_DEBLOAT+="
app/NtnSatApp
"

# User choice: only apps reinstallable from Play Store / Galaxy Store.
# Kept because no store has them: MnoDmClient, AndroidGlassesCore, CrossDeviceServices.
# Samsung Internet preload copy is dropped from unica/mods/miracle/files.list.
SYSTEM_DEBLOAT+="
system/app/SBrowser
system/app/SketchBook
system/app/KidsHome_Installer
system/app/ARCore
"
PRODUCT_DEBLOAT+="
app/Duo
app/Photos
app/SpeechRecognitionAndSynthesisFromGoogle
priv-app/Messages
priv-app/FamilyLinkParentalControls
priv-app/Turbo
priv-app/AndroidAutoStub
"
