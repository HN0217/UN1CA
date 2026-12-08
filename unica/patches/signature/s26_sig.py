#!/usr/bin/env python3
# Port of 0002-Allow-custom-platform-signature-oneui85.patch to the S26 (One UI 9.5) services.jar.
# Anchors by code instead of line context; every anchor must match the expected count or nothing is written.
import sys, re, os

root = sys.argv[1]  # decoded services.jar dir
P = 'com/android/server/pm/'
IPH = 'Lcom/android/server/pm/InstallPackageHelper;'
PP = 'Lcom/android/internal/pm/parsing/pkg/ParsedPackage;'
SIG = '[Landroid/content/pm/Signature;'

def path(cls):
    for d in sorted(os.listdir(root)):
        p = os.path.join(root, d, P + cls + '.smali')
        if d.startswith('smali') and os.path.isfile(p):
            return p
    sys.exit(f'{cls}.smali not found')

def insert(text, pattern, block, count, before=True):
    hits = list(re.finditer(pattern, text, re.M))
    if len(hits) != count:
        sys.exit(f'anchor {pattern!r}: {len(hits)} hits, expected {count}')
    for m in reversed(hits):
        pos = m.start() if before else m.end()
        text = text[:pos] + block + text[pos:]
    return text

f = path('InstallPackageHelper'); t = open(f).read()
if 'mCustomPlatformSignatures' in t:
    sys.exit(0)
t = insert(t, r'^\.field public final mContext:Landroid/content/Context;\n', f'.field public final mCustomPlatformSignatures:{SIG}\n\n', 1, False)
t = insert(t, rf'^    iput-object p1, p0, {re.escape(IPH)}->mUpdateOwnershipHelper:.*\n', f'''
    const-string/jumbo p1, "CONFIG_CUSTOM_PLATFORM_SIGNATURE"

    filled-new-array {{p1}}, [Ljava/lang/String;

    move-result-object p1

    invoke-static {{p1}}, {IPH}->createSignatures([Ljava/lang/String;){SIG}

    move-result-object p1

    iput-object p1, p0, {IPH}->mCustomPlatformSignatures:{SIG}
''', 1, False)
# install path: v1 = this, v9 = ParsedPackage (set just above, see preparePackage :goto_19)
t = insert(t, r'^    const-string/jumbo v14, "verifying app can be installed or not"\n',
           f'    invoke-virtual {{v1, v9}}, {IPH}->applyCustomSignatures({PP})V\n\n', 1)
# scan paths: v15 = this, v1 = ParsedPackage
t = insert(t, rf'^    invoke-static {{v1, v10, v2, v[0-9]+}}, Lcom/android/server/pm/ScanPackageUtils;->applyPolicy\(',
           f'    invoke-virtual {{v15, v1}}, {IPH}->applyCustomSignatures({PP})V\n\n', 2)
t += f'''
.method public static createSignatures([Ljava/lang/String;){SIG}
    .locals 5

    array-length v0, p0

    new-array v1, v0, {SIG}

    const/4 v2, 0x0

    :goto_0
    if-ge v2, v0, :cond_0

    new-instance v3, Landroid/content/pm/Signature;

    aget-object v4, p0, v2

    invoke-direct {{v3, v4}}, Landroid/content/pm/Signature;-><init>(Ljava/lang/String;)V

    aput-object v3, v1, v2

    add-int/lit8 v2, v2, 0x1

    goto :goto_0

    :cond_0
    return-object v1
.end method

.method public applyCustomSignatures({PP})V
    .locals 2

    iget-object v0, p0, {IPH}->mCustomPlatformSignatures:{SIG}

    if-eqz v0, :cond_0

    invoke-interface {{p1}}, {PP}->getSigningDetails()Landroid/content/pm/SigningDetails;

    move-result-object v1

    if-eqz v1, :cond_0

    invoke-virtual {{v1}}, Landroid/content/pm/SigningDetails;->getSignatures(){SIG}

    move-result-object v1

    invoke-static {{v0, v1}}, Lcom/android/server/pm/PackageManagerServiceUtils;->compareSignatureArrays({SIG}{SIG})I

    move-result v0

    if-nez v0, :cond_0

    iget-object v0, p0, {IPH}->mPm:Lcom/android/server/pm/PackageManagerService;

    iget-object v0, v0, Lcom/android/server/pm/PackageManagerService;->mPlatformPackage:Lcom/android/server/pm/pkg/AndroidPackage;

    if-eqz v0, :cond_0

    invoke-interface {{v0}}, Lcom/android/server/pm/pkg/AndroidPackage;->getSigningDetails()Landroid/content/pm/SigningDetails;

    move-result-object v0

    invoke-interface {{p1, v0}}, {PP}->setSigningDetails(Landroid/content/pm/SigningDetails;){PP}

    :cond_0
    return-void
.end method
'''
open(f, 'w').write(t)
print('ok')
