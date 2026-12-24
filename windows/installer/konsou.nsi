; The Windows installer, for a first install and for every update.
; tool/release.dart builds it and passes PRODUCT, VERSION, SOURCE, ITEMS and
; OUTFILE.
;
; Installed copies of old Konsou (0.7.0 and before) run it with
;   /P /R /UPDATE /ARGS   small window, start Konsou after, keep the shortcuts
; and this Konsou runs it as it closes with
;   /S /UPDATE [/R]       no window
; so those switches, the folder and the registry names cannot change.

Unicode true
ManifestDPIAware true
ManifestDPIAwareness PerMonitorV2
RequestExecutionLevel user
SetCompressor /SOLID lzma

!include MUI2.nsh
!include FileFunc.nsh
!include LogicLib.nsh
!include WinVer.nsh
!include WordFunc.nsh
!include x64.nsh

; the files of this version, each at the top of the folder
!include "${ITEMS}"

!define EXE "konsou.exe"
!define PUBLISHER "konsou"
!define UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${PRODUCT}"
!define FOLDER_KEY "Software\${PUBLISHER}\${PRODUCT}"
!define SCHEME_KEY "Software\Classes\konsou"
!define ONCE_KEY "Software\Microsoft\Windows\CurrentVersion\RunOnce"

; how often, and how many ms apart, to look whether Konsou has closed
!ifndef CLOSE_TRIES
  !define CLOSE_TRIES 120
!endif
!define CLOSE_WAIT 250

; free room to leave on the disk, in MB
!ifndef SPARE
  !define SPARE 50
!endif

Name "${PRODUCT}"
OutFile "${OUTFILE}"
BrandingText "${PRODUCT} ${VERSION}"
InstallDir "$LOCALAPPDATA\${PRODUCT}"
ShowInstDetails nevershow
ShowUninstDetails nevershow

VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "${PRODUCT}"
VIAddVersionKey "FileDescription" "${PRODUCT} setup"
VIAddVersionKey "CompanyName" "${PRODUCT}"
VIAddVersionKey "LegalCopyright" "MIT license"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"

!define MUI_ICON "..\runner\resources\app_icon.ico"
!define MUI_UNICON "..\runner\resources\app_icon.ico"

!define MUI_FINISHPAGE_RUN "$INSTDIR\${EXE}"
!define MUI_FINISHPAGE_RUN_TEXT "Open ${PRODUCT}"
!define MUI_PAGE_CUSTOMFUNCTION_PRE CloseByItself
!insertmacro MUI_PAGE_INSTFILES
!define MUI_PAGE_CUSTOMFUNCTION_PRE SkipFinish
!insertmacro MUI_PAGE_FINISH

!define MUI_UNCONFIRMPAGE_TEXT_TOP "Your list stays on this PC, for when you install ${PRODUCT} again. To delete it too, do that first in ${PRODUCT}, under Settings."
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Var Passive
Var Updating
Var Reopen
Var MsiCode
Var MsiFolder
Var Moved

Function CloseByItself
  ${If} $Passive = 1
    SetAutoClose true
  ${EndIf}
FunctionEnd

; .onInstSuccess opens Konsou then
Function SkipFinish
  ${If} $Passive = 1
    Abort
  ${EndIf}
FunctionEnd

Function .onInit
  SetRegView 64
  SetShellVarContext current

  ${IfNot} ${RunningX64}
  ${OrIfNot} ${AtLeastWin10}
    MessageBox MB_ICONSTOP "${PRODUCT} needs 64-bit Windows 10 or newer." /SD IDOK
    SetErrorLevel 3
    Quit
  ${EndIf}

  ; one at a time, also when a closed Konsou left one working
  System::Call 'kernel32::CreateMutexW(p 0, i 0, w "${PRODUCT}Setup") p .r0 ?e'
  Pop $1
  ${If} $1 = 183
    MessageBox MB_ICONINFORMATION "${PRODUCT} is being installed already." /SD IDOK
    SetErrorLevel 4
    Quit
  ${EndIf}

  StrCpy $Passive 0
  StrCpy $Updating 0
  StrCpy $Reopen 0
  StrCpy $Moved 0
  ${GetParameters} $0
  ClearErrors
  ${GetOptions} $0 "/P" $1
  ${IfNot} ${Errors}
    StrCpy $Passive 1
  ${EndIf}
  ClearErrors
  ${GetOptions} $0 "/UPDATE" $1
  ${IfNot} ${Errors}
    StrCpy $Updating 1
  ${EndIf}
  ClearErrors
  ${GetOptions} $0 "/R" $1
  ${IfNot} ${Errors}
    StrCpy $Reopen 1
  ${EndIf}

  ; the folder it is in now, unless this user cannot write there
  ReadRegStr $0 HKCU "${FOLDER_KEY}" ""
  ${If} $0 != ""
    ClearErrors
    CreateDirectory "$0"
    FileOpen $1 "$0\.write" w
    ${IfNot} ${Errors}
      FileClose $1
      Delete "$0\.write"
      StrCpy $INSTDIR $0
    ${Else}
      StrCpy $Moved 1
    ${EndIf}
  ${EndIf}

  ReadRegStr $0 HKCU "${UNINSTALL_KEY}" "DisplayVersion"
  ${If} $0 != ""
    ${VersionCompare} "$0" "${VERSION}" $1
    ${If} $1 = 1
      MessageBox MB_ICONINFORMATION "You have a newer ${PRODUCT} already, version $0." /SD IDOK
      SetErrorLevel 5
      Quit
    ${EndIf}
  ${EndIf}
FunctionEnd

; Old Konsou also came as an msi for the whole PC. Leaves its code in $MsiCode
; and its folder in $MsiFolder, both empty when there is none.
Function FindMsi
  StrCpy $MsiCode ""
  StrCpy $MsiFolder ""
  StrCpy $0 0
  ${Do}
    EnumRegKey $1 HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall" $0
    ${If} $1 == ""
      ${ExitDo}
    ${EndIf}
    IntOp $0 $0 + 1
    StrCpy $2 "Software\Microsoft\Windows\CurrentVersion\Uninstall\$1"
    ReadRegStr $3 HKLM $2 "DisplayName"
    ReadRegStr $4 HKLM $2 "Publisher"
    ReadRegDWORD $5 HKLM $2 "WindowsInstaller"
    ${If} $3 == "${PRODUCT}"
    ${AndIf} $4 == "${PUBLISHER}"
    ${AndIf} $5 = 1
      StrCpy $MsiCode $1
      ReadRegStr $MsiFolder HKLM $2 "InstallLocation"
      ${ExitDo}
    ${EndIf}
  ${Loop}
FunctionEnd

; Windows asks for an administrator. Without one the old copy stays beside
; this one, and .onInstSuccess says so.
Function RemoveMsi
  ${If} $MsiCode != ""
  ${AndIfNot} ${Silent}
    DetailPrint "Removing old ${PRODUCT}"
    ExecShellWait "runas" "$SYSDIR\msiexec.exe" "/x $MsiCode /passive /norestart"
  ${EndIf}
FunctionEnd

; An exe that runs cannot be opened for writing.
!macro WaitUntilClosed UN
Function ${UN}WaitUntilClosed
  ${Do}
    StrCpy $0 0
    ${Do}
      ${IfNot} ${FileExists} "$INSTDIR\${EXE}"
        Return
      ${EndIf}
      ClearErrors
      FileOpen $1 "$INSTDIR\${EXE}" a
      ${IfNot} ${Errors}
        FileClose $1
        Return
      ${EndIf}
      IntOp $0 $0 + 1
      Sleep ${CLOSE_WAIT}
    ${LoopUntil} $0 >= ${CLOSE_TRIES}
    ; never closed by force: it may still be saving
    MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "${PRODUCT} is still open. Close it, then try again." /SD IDCANCEL IDRETRY again
    SetErrors
    Return
    again:
  ${Loop}
FunctionEnd
!macroend
!insertmacro WaitUntilClosed ""
!insertmacro WaitUntilClosed "un."

; $R9 counts what went wrong
!macro PutAside ITEM
  ${If} $R9 = 0
  ${AndIf} ${FileExists} "$INSTDIR\${ITEM}"
    ClearErrors
    Rename "$INSTDIR\${ITEM}" "$INSTDIR\.old\${ITEM}"
    ${If} ${Errors}
      ; a virus scanner may hold it for a moment
      Sleep 1000
      ClearErrors
      Rename "$INSTDIR\${ITEM}" "$INSTDIR\.old\${ITEM}"
      ${If} ${Errors}
        IntOp $R9 $R9 + 1
      ${EndIf}
    ${EndIf}
  ${EndIf}
!macroend

!macro PutIn ITEM
  ${If} $R9 = 0
    ClearErrors
    Rename "$INSTDIR\.new\${ITEM}" "$INSTDIR\${ITEM}"
    ${If} ${Errors}
      Sleep 1000
      ClearErrors
      Rename "$INSTDIR\.new\${ITEM}" "$INSTDIR\${ITEM}"
      ${If} ${Errors}
        IntOp $R9 $R9 + 1
      ${EndIf}
    ${EndIf}
  ${EndIf}
!macroend

; Brings everything in .old back to its place. $R9 stays above 0 when something
; could not move: it is then still in .old, for the next install.
Function PutBack
  StrCpy $R9 0
  ${Do}
    ; from the start each time, as every step takes one out
    FindFirst $0 $1 "$INSTDIR\.old\*"
    ${Do}
      ${If} $1 != "."
      ${AndIf} $1 != ".."
        ${ExitDo}
      ${EndIf}
      FindNext $0 $1
    ${Loop}
    FindClose $0
    ${If} $1 == ""
      RMDir "$INSTDIR\.old"
      Return
    ${EndIf}
    RMDir /r "$INSTDIR\$1"
    Delete "$INSTDIR\$1"
    ClearErrors
    Rename "$INSTDIR\.old\$1" "$INSTDIR\$1"
    ${If} ${Errors}
      StrCpy $R9 1
      Return
    ${EndIf}
  ${Loop}
FunctionEnd

; The version that was here still works. It opens again if it was to reopen.
Function LeaveAsItWas
  DeleteRegValue HKCU "${ONCE_KEY}" "${PRODUCT}Setup"
  SetOutPath "$TEMP"
  RMDir /r "$INSTDIR\.new"
  ${If} $Reopen = 1
  ${AndIf} ${FileExists} "$INSTDIR\${EXE}"
    Exec '"$INSTDIR\${EXE}"'
  ${EndIf}
FunctionEnd

; a file that cannot be written ends the install by itself
Function .onInstFailed
  Call LeaveAsItWas
FunctionEnd

!macro GiveUp WHY
  Call LeaveAsItWas
  SetErrorLevel 2
  MessageBox MB_ICONSTOP "${WHY}" /SD IDOK
  Quit
!macroend

Section "Install" MAIN
  Call FindMsi
  StrCpy $R8 $MsiCode
  ; in this folder, or one it does not name: removing it later could take the
  ; new files with it
  ${If} $MsiCode != ""
    GetFullPathName $0 "$MsiFolder"
    GetFullPathName $1 "$INSTDIR"
    ${If} $0 == $1
    ${OrIf} $MsiFolder == ""
      Call RemoveMsi
      StrCpy $MsiCode ""
    ${EndIf}
  ${EndIf}

  CreateDirectory "$INSTDIR"
  RMDir /r "$INSTDIR\.new"
  RMDir /r "$INSTDIR\.done"

  ; an install that was cut off left the old files aside. They go back before
  ; anything else can fail, so there is always a version that opens.
  ${If} ${FileExists} "$INSTDIR\.old\*.*"
    ClearErrors
    Call WaitUntilClosed
    ${If} ${Errors}
      !insertmacro GiveUp "${PRODUCT} was not updated."
    ${EndIf}
    Call PutBack
    ${If} $R9 <> 0
      !insertmacro GiveUp "${PRODUCT} could not be updated. Restart the PC, then try again."
    ${EndIf}
  ${EndIf}

  ${GetRoot} "$INSTDIR" $0
  ClearErrors
  ${DriveSpace} "$0\" "/D=F /S=M" $1
  ${IfNot} ${Errors}
    SectionGetSize ${MAIN} $2
    IntOp $2 $2 / 1024
    IntOp $2 $2 + ${SPARE}
    ${If} $1 < $2
      !insertmacro GiveUp "${PRODUCT} was not installed. It needs $2 MB free on $0."
    ${EndIf}
  ${EndIf}

  ; everything is unpacked beside the old files first, so what can fail has
  ; done so before any of them moves
  ClearErrors
  SetOutPath "$INSTDIR\.new"
  File /r "${SOURCE}\*"
  SetOutPath "$TEMP"
  ${If} ${Errors}
    !insertmacro GiveUp "${PRODUCT} could not be installed. Is the disk full?"
  ${EndIf}

  ClearErrors
  Call WaitUntilClosed
  ${If} ${Errors}
    !insertmacro GiveUp "${PRODUCT} was not updated."
  ${EndIf}

  ; if the PC goes off between here and the last move, Windows finishes it at
  ; the next sign-in
  WriteRegStr HKCU "${ONCE_KEY}" "${PRODUCT}Setup" '"$EXEPATH" /S /UPDATE'
  CreateDirectory "$INSTDIR\.old"
  StrCpy $R9 0
  !insertmacro EachItem PutAside
  !insertmacro EachItem PutIn
  ${If} $R9 <> 0
    Call PutBack
    !insertmacro GiveUp "${PRODUCT} could not be updated. The version you have still works."
  ${EndIf}
  ; in one step: what is left in .old counts as a cut-off install
  Rename "$INSTDIR\.old" "$INSTDIR\.done"
  DeleteRegValue HKCU "${ONCE_KEY}" "${PRODUCT}Setup"
  RMDir /r "$INSTDIR\.done"
  RMDir /r "$INSTDIR\.new"

  WriteUninstaller "$INSTDIR\uninstall.exe"
  WriteRegStr HKCU "${FOLDER_KEY}" "" $INSTDIR
  WriteRegStr HKCU "${UNINSTALL_KEY}" "MainBinaryName" "${EXE}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayName" "${PRODUCT}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayIcon" '"$INSTDIR\${EXE}"'
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "Publisher" "${PUBLISHER}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "InstallLocation" '"$INSTDIR"'
  WriteRegStr HKCU "${UNINSTALL_KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegStr HKCU "${UNINSTALL_KEY}" "QuietUninstallString" '"$INSTDIR\uninstall.exe" /S'
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "NoRepair" 1
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "EstimatedSize" $0

  ; old Konsou opened konsou:// links, this one has none
  ReadRegStr $0 HKCU "${SCHEME_KEY}\shell\open\command" ""
  ${If} $0 == '"$INSTDIR\${EXE}" "%1"'
    DeleteRegKey HKCU "${SCHEME_KEY}"
  ${EndIf}

  Call RemoveMsi

  ; an update leaves the shortcuts as the user has them, unless they open a
  ; copy in another folder; the msi took its own
  ${If} $R8 != ""
  ${AndIfNot} ${Silent}
    StrCpy $Moved 1
  ${EndIf}
  ${If} $Updating = 0
  ${OrIf} $Moved = 1
    CreateShortcut "$SMPROGRAMS\${PRODUCT}.lnk" "$INSTDIR\${EXE}"
    CreateShortcut "$DESKTOP\${PRODUCT}.lnk" "$INSTDIR\${EXE}"
  ${EndIf}
SectionEnd

Function .onInstSuccess
  ${If} $Reopen = 1
    ${If} $Passive = 1
    ${OrIf} ${Silent}
      Exec '"$INSTDIR\${EXE}"'
    ${EndIf}
  ${EndIf}
  ${IfNot} ${Silent}
    Call FindMsi
    ${If} $MsiCode != ""
      MessageBox MB_ICONINFORMATION "The old ${PRODUCT} is still on this PC beside the new one. Remove it in Windows Settings, under Installed apps: what you change in it does not reach the new one."
    ${EndIf}
  ${EndIf}
FunctionEnd

Function un.onInit
  SetRegView 64
  SetShellVarContext current
FunctionEnd

!macro RemoveItem ITEM
  RMDir /r "$INSTDIR\${ITEM}"
  Delete "$INSTDIR\${ITEM}"
!macroend

; The list is in the roaming folder and is not touched.
Section "Uninstall"
  ClearErrors
  Call un.WaitUntilClosed
  ${If} ${Errors}
    SetErrorLevel 2
    Quit
  ${EndIf}
  !insertmacro EachItem RemoveItem
  RMDir /r "$INSTDIR\.new"
  RMDir /r "$INSTDIR\.old"
  RMDir /r "$INSTDIR\.done"
  Delete "$INSTDIR\uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\${PRODUCT}.lnk"
  Delete "$DESKTOP\${PRODUCT}.lnk"
  DeleteRegKey HKCU "${UNINSTALL_KEY}"
  DeleteRegKey HKCU "${FOLDER_KEY}"
  DeleteRegKey /ifempty HKCU "Software\${PUBLISHER}"
SectionEnd
