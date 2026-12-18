#Requires AutoHotkey v2.0
#SingleInstance Force
DetectHiddenWindows true
CoordMode("ToolTip", "Screen"), CoordMode("Caret", "Screen"), CoordMode("Mouse", "Screen")
DllCall("LoadLibrary", "str", "oleacc", "ptr")   ; Acc 객체를 쥐고 있는 동안 DLL이 해제되지 않게

; ── IME 상태 조회/설정 (1 = 한글, 0 = 영문) ──
ImeWnd() {
    try hwnd := ControlGetFocus("A")
    catch
        hwnd := 0
    if !hwnd
        hwnd := WinExist("A")
    return DllCall("imm32\ImmGetDefaultIMEWnd", "ptr", hwnd, "ptr")
}

; 권한 높은 창(자격 증명/UAC 등)은 UIPI 때문에 SendMessage가 "액세스 거부(5)"로 실패 → -1 반환
IME_Get() {
    try return SendMessage(0x283, 0x001, 0, , "ahk_id " ImeWnd())   ; IMC_GETCONVERSIONMODE
    catch
        return -1
}
;한글 전환 안된다 IME_Set(m) => SendMessage(0x283, 0x002, m, , "ahk_id " ImeWnd())  ; IMC_SETCONVERSIONMODE
IME_Set(m) {
    w := "ahk_id " ImeWnd()
    try {
        SendMessage(0x283, 0x006, 1, , w)   ; IMC_SETOPENSTATUS → IME 열기
        SendMessage(0x283, 0x002, m, , w)   ; IMC_SETCONVERSIONMODE
    } catch
        return                              ; 접근 불가 창
    Sleep 30
    r := IME_Get()
    if (r != -1 && (r & 1) != m)        ; 적용이 안 됐으면
        Send "{vk15}"                   ; 한/영 키로 강제 토글
}

; ── 강제 지정 키 ──
CapsLock::SetKey(0)                      ; CapsLock → 무조건 영문
;+CapsLock::IME_Set(1), ShowState()       ; Shift+CapsLock → 무조건 한글
; ^CapsLock::SetCapsLockState(!GetKeyState("CapsLock", "T"))   ; Ctrl+CapsLock → 원래 CapsLock 토글
; +CapsLock은 그냥 CapsLock으로 작동한다?
vk15::SetKey(1)                          ;한영키 -> 한글
SetKey(m) {
    IME_Set(m)
    if k := MemApp()
        imeMem[k] := m                   ; 이 앱에서 맞춘 상태 기억
    ShowState()
}

; ── 앱별 한/영 상태 기억 ──
; WT, 크롬은 Alt+Tab으로 돌아올 때 가끔 한글로 어긋난다(작업표시줄은 영문 그대로).
; 같은 앱 창들은 한/영 상태를 공유하므로, 단축키로 마지막에 맞춘 상태를 앱별로 기억해 두고
; 그 앱으로 전환되면 1초 동안 어긋나는지 지켜보다가 기억한 상태로 되돌린다.
MEM_APPS := ["WindowsTerminal.exe", "chrome.exe"]
global imeMem := Map(), memUntil := 0       ; 기억 없음 = 아직 모름
MemApp() {                                  ; 활성 창이 대상 앱이면 그 exe 이름
    try exe := WinGetProcessName("A")
    catch
        return ""
    for a in MEM_APPS
        if (a = exe)
            return a
    return ""
}
FixMem() {
    if !(k := MemApp()) || !imeMem.Has(k)
        return false
    r := IME_Get()
    if (r = -1 || (r & 1) = imeMem[k])
        return false
    IME_Set(imeMem[k])
    return true
}

; ── 창 전환 / 새 탭 시 커서 옆에 상태 표시 ──
global lastWin := 0, lastTitle := ""
SetTimer(CheckWin, 150)
CheckWin() {
    global lastWin, lastTitle
    w := WinExist("A")
    try t := WinGetTitle("ahk_id " w)
    catch
        t := ""
    if (w != lastWin) {
        lastWin := w, lastTitle := t
        Sleep 80
        Arrived()
    } else if (t != lastTitle) {
        lastTitle := t
        if IsBrowserNewTab(t)           ; 브라우저 새 탭: Ctrl+T든 '+' 클릭이든 제목이 '새 탭'으로 바뀜
            Arrived()
    } else if (A_TickCount < memUntil && FixMem())  ; 늦게 어긋나는 경우 대비
        ShowState()
}
Arrived() {                             ; 창/탭에 새로 들어왔을 때
    global memUntil
    if MemApp()
        memUntil := A_TickCount + 1000, FixMem()
    ShowState()
}
IsBrowserNewTab(t) {
    try exe := WinGetProcessName("A")
    catch
        return false
    return (exe = "chrome.exe" || exe = "firefox.exe") && RegExMatch(t, "i)^(새 탭|New Tab)")
}

; WT 새 탭은 제목이 셸마다 달라 단축키로 감지 (기본 단축키: 새 탭, 프로필별 새 탭, 탭 복제)
#HotIf WinActive("ahk_exe WindowsTerminal.exe")
~^+t::
~^+d::
~^+1::
~^+2::
~^+3::
~^+4::
~^+5::
~^+6::
~^+7::
~^+8::
~^+9::SetTimer(Arrived, -300)           ; 새 탭이 뜨고 포커스를 받을 때까지 기다림
#HotIf

; 캐럿을 못 찾았을 때 창 종류별 고정 표시 위치 (화면 좌표). 해당 없으면 false → 마우스 옆
FixedPos(w, &x, &y) {
    k := A_ScreenDPI / 96
    try {
        exe := WinGetProcessName("ahk_id " w)
        WinGetClientPos(&cx, &cy, , &ch, "ahk_id " w)
    } catch
        return false
    switch exe, false {
        case "WindowsTerminal.exe":                 ; 왼쪽 가운데
            x := cx + 8 * k, y := cy + ch // 2
        case "chrome.exe", "msedge.exe", "firefox.exe", "whale.exe", "brave.exe":
            x := cx + 120 * k, y := cy + 48 * k     ; 주소창 왼쪽 구석
        default:
            return false
    }
    return true
}

; ── 캐럿 위치 (화면 좌표): 시스템 캐럿 → MSAA → UIA 순으로 시도 ──
GetCaretPos(&x, &y) {
    try {
        if CaretGetPos(&x, &y) && (x || y)    ; Win32 Edit, 메모장, Notepad++ 등
            return true
    }
    return AccCaretPos(&x, &y) || UiaCaretPos(&x, &y)
}

; MSAA OBJID_CARET: Chrome/Firefox/Electron 등
AccCaretPos(&x, &y) {
    static IID := 0
    if !IID {
        IID := Buffer(16)   ; IID_IAccessible
        DllCall("ole32\CLSIDFromString", "wstr", "{618736E0-3C3D-11CF-810C-00AA00389B71}", "ptr", IID)
    }
    try hwnd := ControlGetFocus("A")
    catch
        hwnd := 0
    if !hwnd
        hwnd := WinExist("A")
    pacc := 0
    if DllCall("oleacc\AccessibleObjectFromWindow", "ptr", hwnd, "uint", 0xFFFFFFF8, "ptr", IID, "ptr*", &pacc) || !pacc
        return false
    acc := ComValue(9, pacc)
    bx := Buffer(4, 0), by := Buffer(4, 0), bw := Buffer(4, 0), bh := Buffer(4, 0)
    try acc.accLocation(ComValue(0x4003, bx.Ptr), ComValue(0x4003, by.Ptr)
        , ComValue(0x4003, bw.Ptr), ComValue(0x4003, bh.Ptr), 0)
    catch
        return false
    x := NumGet(bx, "int"), y := NumGet(by, "int")
    return (x || y) && NumGet(bh, "int") > 0
}

; UIA TextPattern2.GetCaretRange: WPF/UWP/WinUI 등
UiaCaretPos(&x, &y) {
    static uia := 0, IID_TP2 := 0
    if !uia {
        try uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        catch
            return false
        IID_TP2 := Buffer(16)
        DllCall("ole32\CLSIDFromString", "wstr", "{506a921a-fcc9-409f-b23b-37eb74106872}", "ptr", IID_TP2)
    }
    el := pat := rng := 0, active := 0, ok := false
    try {
        ComCall(8, uia, "ptr*", &el)                                          ; GetFocusedElement
        if el
            ComCall(14, el, "int", 10024, "ptr", IID_TP2, "ptr*", &pat)       ; GetCurrentPatternAs(TextPattern2)
        if pat
            ComCall(10, pat, "int*", &active, "ptr*", &rng)                   ; GetCaretRange
        if rng {
            r := UiaRects(rng)
            if !r {                                                           ; 빈 범위면 한 글자로 확장
                ComCall(6, rng, "int", 0)                                     ; ExpandToEnclosingUnit(Character)
                r := UiaRects(rng)
            }
            if r && r[3] > 0
                x := Integer(r[0]), y := Integer(r[1]), ok := true
        }
    }
    for p in [rng, pat, el]
        if p
            ObjRelease(p)
    return ok
}
UiaRects(rng) {                                                               ; GetBoundingRectangles → [l, t, w, h, ...]
    psa := 0
    ComCall(10, rng, "ptr*", &psa)
    if !psa
        return 0
    a := ComValue(0x2005, psa, 1)                                             ; VT_ARRAY|VT_R8, 해제 소유
    return a.MaxIndex() >= 3 ? a : 0
}

ShowState() {
    r := IME_Get()
    if (r = -1)                         ; 접근 불가 창이면 표시 안 함
        return
    s := (r & 1) ? "한" : "A"
    caret := GetCaretPos(&x, &y)
    if caret                                ; 1순위: 캐럿 옆
        x += 12, y += 20
    else if !FixedPos(WinExist("A"), &x, &y) { ; 2순위: 창 종류별 고정 위치
        MouseGetPos(&x, &y)                 ; 3순위: 마우스 옆
        x += 12, y += 20
    }
    if hwnd := ToolTip(s, x, y)
        TipColor(hwnd, caret ? 0x90EE90 : 0)    ; 캐럿을 찾았으면 녹색 바탕
    SetTimer(HideTip, -5000)                ; 같은 함수라 이전 타이머가 리셋됨 (람다는 매번 새 타이머)
}
HideTip() => ToolTip()

; 툴팁 바탕색 지정 (BGR). 0이면 시스템 기본 툴팁 색
TipColor(hwnd, bk) {
    DllCall("uxtheme\SetWindowTheme", "ptr", hwnd, "str", "", "str", "")   ; 테마가 켜져 있으면 색 지정이 무시됨
    try {                                   ; 그 사이 툴팁이 사라졌으면 무시
        SendMessage(0x413, bk || DllCall("GetSysColor", "int", 24, "uint"), 0, hwnd)  ; TTM_SETTIPBKCOLOR (COLOR_INFOBK)
        SendMessage(0x414, DllCall("GetSysColor", "int", 23, "uint"), 0, hwnd)        ; TTM_SETTIPTEXTCOLOR (COLOR_INFOTEXT)
    }
}