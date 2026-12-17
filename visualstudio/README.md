# Visual Studio + Build Tools silencer scripts

Batch scripts to silence visual studio and build tools network communication

**Should be rerun after each update of vs and/or build tools**

Last updated: 01.07.2026  


## Contents
- [disableHosts](#disablehosts)
- [disableMsBuildNetConnections](#disablemsbuildnetconnections)
- [disablePerfWatson](#disableperfwatson)
- [disableVctipNetConnections](#disablebuildtoolsnetconnections)
- [disableVSNetConnections](#disablevsnetconnections)
- [disableVSServices](#disablevsservices)
- [disableVSTasks](#disablevstasks)
- [disableVSTelemetryAndFeedback](#disablevstelemetryandfeedback)
- [install-vs-wdk](#install-vs-wdk)



## disableHosts
VisualStudio / (BuildTools)

Adds entries of known visual studio (and some other) telemetry hosts to C:\Windows\System32\drivers\etc\hosts.
Just one direction (add active entries).

!!!  
**Triggers a "SettingsModifier:Win32/PossibleHostsFileHijack"[1] Windows Defender warning on the host file itself after reboot.**  
!!!  

### Usage
```bash
$ disableHosts.bat
```

[1] https://www.microsoft.com/en-us/wdsi/threats/malware-encyclopedia-description?name=SettingsModifier%3AWin32%2FPossibleHostsFileHijack&threatid=14994  



## disableMsBuildNetConnections
VisualStudio / BuildTools

Adds (blocking) firewall entries for all found MsBuild.exe in "C:\Program Files (x86)" and "C:\Program Files".

### Usage
```bash
$ disableVctipNetConnections.bat [/x] [/b <path>] [/h] [/v]
```

**Flags:**
- /x: Delete the specified rule(s) (instead of adding them).

**Options:**
- /b: Optional custom path to the VS or BuildTools installation other than the default one. No "\" at the end allowed.



## disablePerfWatson
VisualStudio

Renaming all occurrences of PerfWatson2 found in "C:\Program Files (x86)\" and "C:\Program Files\" to disable them.
At least in VS 2026 (18) PerfWatson2 throws annoying errors at each startup because of not found (disabled) services.
Which is circumvented this way.

### Usage
```bash
$ disablePerfWatson.bat
```



## disableVctipNetConnections
VisualStudio / BuildTools

Adds (blocking) firewall entries for all found Vctip.exe in "C:\Program Files (x86)\" and "C:\Program Files\".

### Usage
```bash
$ disableVctipNetConnections.bat [/x] [/b <path>] [/h] [/v]
```

**Flags:**
- /x: Delete the specified rule(s) (instead of adding them).

**Options:**
- /b: Optional custom path to the VS or BuildTools installation other than the default one. No "\" at the end allowed.



## disableVSNetConnections
VisualStudio

Disabling Visual Studio internet connections from 
- \*\Common7\IDE\devenv.exe
- \*\Common7\IDE\PerfWatson2.exe
- \*\Common7\ServiceHub\Hosts\ServiceHub.Host.CLR.x86\ServiceHub.VSDetouredHost.exe
- \*\Common7\ServiceHub\Hosts\ServiceHub.Host.CLR.x86\ServiceHub.IdentityHost.exe
- %ProgramFiles% (x86)\Microsoft Visual Studio\Installer\resources\app\ServiceHub\Services\Microsoft.VisualStudio.Setup.Service\BackgroundDownload.exe
- \*\VC\Tools\MSVC\\...\HostXX\xx\vctip.exe

### Usage
```bash
$ disableVSNetConnections.bat [/all] [/b] [/d] [/p] [/s] [/t] [/x] [/cb <path>] [/h] [/v]
```
**Targets:**
- /all: All following targets (default).
- /b: Block Microsoft Visual Studio\Installer\resources\app\ServiceHub\Services\Microsoft.VisualStudio.Setup.Service\BackgroundDownload.exe
- /d: Block \*\*\devenv.exe
- /p: Block \*\*\PerfWatson2.exe
- /s: Block \*\*\Common7\ServiceHub\Hosts\xx\xx.exe
- /s: Block \*\*\Team Tools\xx\xx.exe

**Options:**
- /cb: Optional custom path to the VS or BuildTools installation other than the default one. No "\" at the end allowed.

**Flags:**
- /x: Delete the specified rule(s) (instead of adding them).

**Other:**
- /v: More verbose.
- /h: Print this.

Defaults to set all targets.  

### Remarks 
Some local connections of devenv.exe seem to remain.



## disableVSServices
VisualStudio

Disabling Visual Studio 
- VSInstallerElevationService
- VSStandardCollectorService150

### Usage
```bash
$ disableVSServices.bat [/all] [/ctr] [/ie] [/c|/e|/d|/x] [/h] [/v]
```
**Targets:**
- /ie: Disable "VSInstallerElevationService"
- /ctr: Disable "VSStandardCollectorService150"

**Options:**
- /c: Check specified services
- /d: Disable specified services
- /e: Enable specified services
- /x: Delete specified services


**Other:**
- /v: More verbose.
- /h: Print this.

Defaults to disable all targets.
Be sure to rerun especially for /ubdl after each update.


## disableVSTasks
VisualStudio

Disabling Visual Studio auto update tasks
- \Microsoft\VisualStudio\VSIX Auto Update
- \Microsoft\VisualStudio\Updates\BackgroundDownload
- \Microsoft\VisualStudio\Updates\UpdateConfiguration_\<userSid\>

### Usage
```bash
$ disableVSTasks.bat [/all] [/vsau] [/ubdl] [/ucfg] [/e] [/h] [/v]
```
**Targets:**
- /vsau: Disable "Microsoft\VisualStudio\VSIX Auto Update
- /ubdl: Disable "\Microsoft\VisualStudio\Updates\BackgroundDownload
- /ucfg: Disable "\Microsoft\VisualStudio\Updates\UpdateConfiguration_\<userSid\>

**Options:**
- /e: Enable specified scheduled tasks

**VS flavour:**
* /vse: Edition. Default: Professional
* /vsy: Year. Default: 2022

**Other:**
- /v: More verbose.
- /h: Print this.

Defaults to `/d` (Disable) all targets.



## disableVSTelemetryAndFeedback
VisualStudio / (BuildTools)

Disable VisualStudio telemetry and feedback by registry modification and cleaning folders, files.
(Currently, feedback disabling is commented out.)

Mostly just copy-and-pasted from somewhere else.

```bash
$ disableVSTelemetryAndFeedback.bat
```


## install-vs-wdk
VisualStudio / BuildTools / WDK

Automatically installs a VisualStudio, BuildTools, WDK combination using a config file of installed components.
The installation is done online on the fly. 
The other option is to layout/download the installation files on the host machine, copy them to the target machine and do an offline installation there.

The config file can be provided as an argument or is tried to be automatically created if a visual studio or build tools installation is found on the machine.



```bash
$ install-bt-vs-wdk.cmd online -vs <vs_xxx.exe> [-product <p>] [-config <file.vsconfig>]
$                       [-wdk <wdksetup.exe>] [-vsix <WDK.vsix>]
$ install-bt-vs-wdk.cmd layout -vs <vs_xxx.exe> -out <dir> [-product <p>] [-config <file.vsconfig>]
                        [-lang en-US] [-wdk <wdksetup.exe>] [-vsix <WDK.vsix>]
$ install-bt-vs-wdk.cmd offline [-layout <dir>] [-product <p>]
```
Options:
Mode:
- online: do an online installation by downloading and installing the files
- layout: just download the installation files into a layout dir
- offline: use the layout dir to issue an offline installation

Params:
- -vs: the vs_buildTools.exe or vs_xxx.exe to use.
- -product: specific product: `buildtools | community | professional | enterprise`
   Without `-product` its value is taken from the bootstrapper name (`vs_<p>.exe`).
- -config: Configuration file for (speficied) product. 
- -wdk: path to the `wdksetup.exe`, if needed.
- -vsix: path to `WDK.vsix` file, if needed. (deprecated)
- -lang: the installation language
- -out: the target directory for the layout mode
- -layout: `offline` installation path to the directory filled by the `layout` step

### Remarks
`-vsix` is only for older WDK/VS combinations (e.g. VS 2022 + WDK VSIX). 
With VS 2026 use the WDK component in the config instead.

Without `-config` the selection of a installed instance of that product is exported.
If none is found, the command fails.

### Examples
```
:: layout build tools with wdk
install-vs-wdk.cmd layout -vs vs_BuildTools.exe -out C:\vsoff -wdk wdksetup.exe

:: layout community vs into the same folder
install-vs-wdk.cmd layout -vs vs_Community.exe  -out C:\vsoff

:: on the airgapped machine (installs everything it finds, then the WDK)
$ C:\vsoff\install-vs-wdk.cmd offline

:: or install just one product
$ C:\vsoff\install-vs-wdk.cmd offline -product buildtools
```
