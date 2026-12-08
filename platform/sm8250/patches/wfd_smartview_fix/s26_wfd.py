#!/usr/bin/env python3
# S26 port of 0001-Recover-from-RemoteDisplay-listen-failure.patch (anchor based, idempotent).
import os, re, sys

D = sys.argv[1] + '/smali/com/android/server/display/'
C = 'Lcom/android/server/display/WifiDisplayController;'
LISTEN = 'Landroid/media/RemoteDisplay;->listen('

NEW_METHOD = f'''
.method public final handleRemoteDisplayStartFailure(Ljava/lang/Throwable;)V
    .locals 3

    const-string v0, "WifiDisplayController"

    const-string v1, "Could not start remote display listener"

    invoke-static {{v0, v1, p1}}, Landroid/util/Slog;->e(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I

    iget-object v0, p0, {C}->mHandler:Landroid/os/Handler;

    iget-object v1, p0, {C}->mRtspTimeout:Lcom/android/server/display/WifiDisplayController$6;

    invoke-virtual {{v0, v1}}, Landroid/os/Handler;->removeCallbacks(Ljava/lang/Runnable;)V

    const/4 v1, 0x0

    iput-object v1, p0, {C}->mRemoteDisplayInterface:Ljava/lang/String;

    iput-boolean v1, p0, {C}->mRemoteDisplayConnected:Z

    iget-object v0, p0, {C}->mWifiP2pManager:Landroid/net/wifi/p2p/WifiP2pManager;

    if-eqz v0, :wfd_clear_advertisement

    invoke-virtual {{v0, v1}}, Landroid/net/wifi/p2p/WifiP2pManager;->setMiracastMode(I)V

    :wfd_clear_advertisement
    invoke-virtual {{p0}}, {C}->unadvertiseDisplay()V

    iget-object v0, p0, {C}->mWifiDisplayConfig:Landroid/hardware/display/SemWifiDisplayConfig;

    invoke-virtual {{v0}}, Landroid/hardware/display/SemWifiDisplayConfig;->getConnectionType()I

    move-result v0

    const/4 v2, 0x1

    if-eq v0, v2, :wfd_report_failure

    iput-object v1, p0, {C}->mConnectedDevice:Landroid/net/wifi/p2p/WifiP2pDevice;

    iput-object v1, p0, {C}->mConnectedDeviceGroupInfo:Landroid/net/wifi/p2p/WifiP2pGroup;

    iput-object v1, p0, {C}->mDesiredDevice:Landroid/net/wifi/p2p/WifiP2pDevice;

    :wfd_report_failure
    const/4 v0, 0x6

    invoke-virtual {{p0, v0}}, {C}->handleConnectionFailure(I)V

    return-void
.end method
'''


def wrap(path):
    L = open(path, encoding='utf-8').read().split('\n')
    if any('try_start_wfd_listen' in l for l in L):
        return 0
    i = next(k for k, l in enumerate(L) if LISTEN in l)
    j = next(k for k in range(i + 1, i + 4) if L[k].strip().startswith('move-result-object'))
    res = L[j].split()[-1]
    # the register holding the controller: iput-object <res>, <this>, ...->mRemoteDisplay
    k = next(k for k in range(j + 1, j + 4) if '->mRemoteDisplay:Landroid/media/RemoteDisplay;' in L[k])
    this = L[k].split()[2].rstrip(',')
    e = next(k for k in range(j, len(L)) if L[k].startswith('.end method'))
    L[e:e] = ['', '    :catch_wfd_listen', f'    move-exception {res}', '',
              f'    invoke-virtual {{{this}, {res}}}, {C}->handleRemoteDisplayStartFailure(Ljava/lang/Throwable;)V',
              '', '    return-void']
    L[j + 1:j + 1] = ['    :try_end_wfd_listen',
                      '    .catch Ljava/lang/IllegalStateException; {:try_start_wfd_listen .. :try_end_wfd_listen} :catch_wfd_listen',
                      '    .catch Ljava/lang/LinkageError; {:try_start_wfd_listen .. :try_end_wfd_listen} :catch_wfd_listen']
    L.insert(i, '    :try_start_wfd_listen')
    open(path, 'w', encoding='utf-8').write('\n'.join(L))
    return 1


ctrl = D + 'WifiDisplayController.smali'
n = wrap(ctrl) + wrap(D + 'WifiDisplayAdapter$9.smali')
s = open(ctrl, encoding='utf-8').read()
if 'handleRemoteDisplayStartFailure(Ljava/lang/Throwable;)V\n    .locals' not in s:
    open(ctrl, 'a', encoding='utf-8').write(NEW_METHOD)
print(f'wfd listen sites wrapped: {n}')
