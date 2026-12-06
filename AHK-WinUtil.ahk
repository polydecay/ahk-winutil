#Requires AutoHotkey v2.0
#NoTrayIcon
#SingleInstance Force

; --------------------------------------------------------------------
; #region Global Configuration

SetTitleMatchMode 2
SetWinDelay 25

global G_Version := "0.2.0"
global G_CapsLockRebind := true
global G_HelpGui := 0
global G_FullscreenRestore := Map()

; #endregion

; --------------------------------------------------------------------
; #region Keybindings

; + = Shift, ^ = Ctrl, ! = Alt, # = WinKey

#SuspendExempt
Pause::return
Pause & Esc::Suspend
Pause & r::Reload
Pause & h::PrintHelp()
Pause & i::IgnoreWindowErrors(() => PrintWindowInfo(GetWindow("MouseWin")))
Pause & CapsLock::ToggleCapsLockRebind()
#SuspendExempt False

~MButton & LButton::IgnoreWindowErrors(SmartDragWindow)
~MButton & RButton::IgnoreWindowErrors(SmartDragResizeWindow)

#MButton::IgnoreWindowErrors(() => ToggleWindowAlwaysOnTop(GetWindow("MouseWin")))
#LButton::IgnoreWindowErrors(() => ToggleWindowCaption(GetWindow("MouseWin")))
#RButton::IgnoreWindowErrors(() => ToggleWindowBorders(GetWindow("MouseWin")))
+#LButton::IgnoreWindowErrors(() => ToggleWindowCaption(GetWindow("MouseWin"), true))
+#RButton::IgnoreWindowErrors(() => ToggleWindowBorders(GetWindow("MouseWin"), true))

#w::IgnoreWindowErrors(() => CloseWindow(GetWindow()))
#a::IgnoreWindowErrors(() => ToggleWindowAlwaysOnTop(GetWindow()))
#s::IgnoreWindowErrors(() => InteractiveWindowMove(GetWindow()))
#t::IgnoreWindowErrors(() => InteractiveWindowTransparency(GetWindow()))
#c::IgnoreWindowErrors(() => CenterWindow(GetWindow(), GetMouseMonitor()))
#f::IgnoreWindowErrors(() => FullscreenWindow(GetWindow(), GetMouseMonitor()))

+#z::IgnoreWindowErrors(() => SetWindowRegion(GetWindow()))
+#x::IgnoreWindowErrors(() => ClearWindowRegion(GetWindow()))

^+!LButton::
{
	while GetKeyState("LButton", "P") {
		Click
		Sleep 2
	}
}

#HotIf G_CapsLockRebind
*CapsLock::Send "{Blind}{Shift Down}{Ctrl Down}{Alt Down}"
*CapsLock Up::Send "{Blind}{Shift Up}{Ctrl Up}{Alt Up}"
#HotIf

; Zoom the whole UI instead of just the editor font size in Visual Studio Code with Ctrl + Mouse Wheel.
#HotIf WinActive("- Visual Studio Code") or WinActive("- VSCode")
^WheelUp::Send "^+{=}"
^WheelDown::Send "^-"
#HotIf

; #endregion

; --------------------------------------------------------------------
; #region Temporary Hacks

#HotIf A_ComputerName == "PD-DESKTOP"
XButton1::
{
	if A_TimeSincePriorHotkey < 150 {
		return
	}

	Send "{XButton1 Down}"
	KeyWait "XButton1"
	Send "{XButton1 Up}"
}
#HotIf

; #endregion

; --------------------------------------------------------------------
; #region Window Resizing/Positioning Functions

SmartDragWindow() {
	DpiContext := PushPerMonitorDpiAwareness()
	try {
		CoordMode "Mouse", "Screen"
		MouseGetPos &MouseX, &MouseY, &MouseWin

		; Cancel browser auto-scroll before dragging. Firefox shows its auto-scroll orb as a separate window, so re-query the target window after sending Esc.
		if IsBrowserWindow(MouseWin) {
			Send "{Esc Down}{Esc Up}"
			Sleep 2
			MouseGetPos &MouseX, &MouseY, &MouseWin
		}

		if IsProtectedWindow(MouseWin) {
			return
		}

		WinGetPos &X, &Y, &W, &H, WindowId(MouseWin)
	} finally {
		PopPerMonitorDpiAwareness(DpiContext)
	}

	EdgeSize := 16
	if ((MouseX - X < EdgeSize) || (X + W - MouseX < EdgeSize)) {
		DragWindow("X")
	} else if ((MouseY - Y < EdgeSize) || (Y + H - MouseY < EdgeSize)) {
		DragWindow("Y")
	} else {
		DragWindow()
	}
}

DragWindow(Constraint := "") {
	DpiContext := PushPerMonitorDpiAwareness()
	CoordMode "Mouse", "Screen"
	SavedWinDelay := A_WinDelay
	SetWinDelay 0

	MouseGetPos &MouseLastX, &MouseLastY, &MouseWin

	try {
		if IsProtectedWindow(MouseWin) {
			return
		}

		if WinGetMinMax(WindowId(MouseWin)) != 0 {
			return
		}

		while GetKeyState("LButton", "P") {
			MouseGetPos &MouseX, &MouseY
			if (MouseX == MouseLastX && MouseY == MouseLastY) {
				continue
			}

			WinGetPos &X, &Y,,, WindowId(MouseWin)

			if !Constraint {
				WinMove X + MouseX - MouseLastX, Y + MouseY - MouseLastY, , , WindowId(MouseWin)
			} else if (Constraint == "X") {
				WinMove X + MouseX - MouseLastX, , , , WindowId(MouseWin)
			} else if (Constraint == "Y") {
				WinMove , Y + MouseY - MouseLastY, , , WindowId(MouseWin)
			}

			MouseLastX := MouseX
			MouseLastY := MouseY
		}
	} finally {
		SetWinDelay SavedWinDelay
		PopPerMonitorDpiAwareness(DpiContext)
	}
}

SmartDragResizeWindow() {
	DpiContext := PushPerMonitorDpiAwareness()
	try {
		CoordMode "Mouse", "Screen"
		MouseGetPos &MouseX, &MouseY, &MouseWin

		; Cancel browser auto-scroll before dragging. Firefox shows its auto-scroll orb as a separate window, so re-query the target window after sending Esc.
		if IsBrowserWindow(MouseWin) {
			Send "{Esc Down}{Esc Up}"
			Sleep 2
			MouseGetPos &MouseX, &MouseY, &MouseWin
		}

		if IsProtectedWindow(MouseWin) {
			return
		}

		WinGetPos &X, &Y, &W, &H, WindowId(MouseWin)
	} finally {
		PopPerMonitorDpiAwareness(DpiContext)
	}

	EdgeSize := 16
	Constraint := ""

	if (MouseY - Y < EdgeSize) {
		Constraint := "Top"
	} else if (Y + H - MouseY < EdgeSize) {
		Constraint := "Bottom"
	}

	if (MouseX - X < EdgeSize) {
		Constraint .= "Left"
	} else if (X + W - MouseX < EdgeSize) {
		Constraint .= "Right"
	}

	DragResizeWindow(Constraint)
}

DragResizeWindow(ResizeFrom := "") {
	DpiContext := PushPerMonitorDpiAwareness()
	CoordMode "Mouse", "Screen"
	SavedWinDelay := A_WinDelay
	SetWinDelay 0

	MouseGetPos &MouseLastX, &MouseLastY, &MouseWin

	try {
		if IsProtectedWindow(MouseWin) {
			return
		}

		if WinGetMinMax(WindowId(MouseWin)) != 0 {
			return
		}

		while GetKeyState("RButton", "P") {
			MouseGetPos &MouseX, &MouseY
			if (MouseX == MouseLastX && MouseY == MouseLastY) {
				continue
			}

			WinGetPos &X, &Y, &W, &H, WindowId(MouseWin)

			if (!ResizeFrom || ResizeFrom == "BottomRight") {
				WinMove , , W + MouseX - MouseLastX, H + MouseY - MouseLastY, WindowId(MouseWin)
			} else if (ResizeFrom == "Bottom") {
				WinMove , , , H + MouseY - MouseLastY, WindowId(MouseWin)
			} else if (ResizeFrom == "BottomLeft") {
				WinMove X + MouseX - MouseLastX, , W - MouseX + MouseLastX, H + MouseY - MouseLastY, WindowId(MouseWin)
			} else if (ResizeFrom == "Left") {
				WinMove X + MouseX - MouseLastX, , W - MouseX + MouseLastX, , WindowId(MouseWin)
			} else if (ResizeFrom == "TopLeft") {
				WinMove X + MouseX - MouseLastX, Y + MouseY - MouseLastY, W - MouseX + MouseLastX, H - MouseY + MouseLastY, WindowId(MouseWin)
			} else if (ResizeFrom == "Top") {
				WinMove , Y + MouseY - MouseLastY, , H - MouseY + MouseLastY, WindowId(MouseWin)
			} else if (ResizeFrom == "TopRight") {
				WinMove , Y + MouseY - MouseLastY, W + MouseX - MouseLastX, H - MouseY + MouseLastY, WindowId(MouseWin)
			} else if (ResizeFrom == "Right") {
				WinMove , , W + MouseX - MouseLastX, , WindowId(MouseWin)
			}

			MouseLastX := MouseX
			MouseLastY := MouseY
		}
	} finally {
		SetWinDelay SavedWinDelay
		PopPerMonitorDpiAwareness(DpiContext)
	}
}

InteractiveWindowMove(Window) {
	if (Window == "") {
		return
	}
	WinGetPos &X, &Y, &W, &H, WindowId(Window)

	SizeResult := InputBox("Enter window size (W/H) or (*Mult)", "Window Size", "w235 h125")
	if (SizeResult.Result != "OK") {
		return
	}
	Size := SizeResult.Value

	if RegExMatch(Size, "^(\*\d+|\*\d*\.\d+)$") {
		Mult := StrSplit(Size, "*")[2]
		W := W * Mult
		H := H * Mult
	} else {
		if (Size == "4k") {
			Size := "3840x2160"
		} else if (Size == "1440p") {
			Size := "2560x1440"
		} else if (Size == "1080p") {
			Size := "1920x1080"
		} else if (Size == "720p") {
			Size := "1280x720"
		} else if (Size == "480p") {
			Size := "640x480"
		} else if (Size == "fullscreen" || Size == "full") {
			FullscreenWindow(Window, GetMouseMonitor())
			return
		}

		ParseOptionalPair(Size, &W, &H, W, H)
		if !(IsNumber(W) && IsNumber(H)) {
			MsgBox "Window size has to be numbers, e.g. 1280x720."
			return
		}
	}

	PosResult := InputBox("Enter window position (X/Y)", "Window Position", "w200 h125")
	if (PosResult.Result != "OK") {
		return
	}
	Pos := PosResult.Value

	ParseOptionalPair(Pos, &X, &Y, X, Y)
	if !(IsNumber(X) && IsNumber(Y)) {
		MsgBox "Window position has to be numbers, e.g. 100,100."
		return
	}

	WinMove X, Y, W, H, WindowId(Window)
}

InteractiveWindowTransparency(Window) {
	if (Window == "") {
		return
	}

	TransparencyResult := InputBox("Enter transparency (0-100)", "Window Transparency", "w200 h125")
	if (TransparencyResult.Result != "OK") {
		return
	}
	Transparency := TransparencyResult.Value

	if !RegExMatch(Transparency, "^(100(?:\.0+)?|[1-9]?\d(?:\.\d+)?)$") {
		MsgBox "Transparency has to be a number between 0 and 100."
		return
	}

	Value := Round((Transparency / 100) * 255)
	WinSetTransparent Value, WindowId(Window)
}

CenterWindow(Window, MonitorIndex) {
	if (Window == "") {
		return
	}

	WinGetPos ,, &WinWidth, &WinHeight, WindowId(Window)
	MonitorGet MonitorIndex, &MonLeft, &MonTop, &MonRight, &MonBottom

	MonWidth := MonRight - MonLeft
	MonHeight := MonBottom - MonTop

	X := (MonWidth / 2) - (WinWidth / 2) + MonLeft
	Y := (MonHeight / 2) - (WinHeight / 2) + MonTop

	WinMove X, Y, , , WindowId(Window)
}

FullscreenWindow(Window, MonitorIndex) {
	if (Window == "") {
		return
	}

	global G_FullscreenRestore

	; Prune dead HWNDs so restore state does not accumulate for closed windows.
	DeadKeys := []
	for WindowKey in G_FullscreenRestore {
		if !WinExist("ahk_id " WindowKey) {
			DeadKeys.Push(WindowKey)
		}
	}

	for WindowKey in DeadKeys {
		G_FullscreenRestore.Delete(WindowKey)
	}

	WindowKey := String(Window)
	if (G_FullscreenRestore.Has(WindowKey) && IsWindowFullscreenOnMonitor(Window, MonitorIndex)) {
		RestoreBounds := G_FullscreenRestore[WindowKey]
		G_FullscreenRestore.Delete(WindowKey)
		WinMove RestoreBounds.X, RestoreBounds.Y, RestoreBounds.W, RestoreBounds.H, WindowId(Window)
		return
	}

	WinGetPos &WinX, &WinY, &WinW, &WinH, WindowId(Window)
	G_FullscreenRestore[WindowKey] := {
		X: WinX,
		Y: WinY,
		W: WinW,
		H: WinH,
	}

	MonitorGet MonitorIndex, &MonLeft, &MonTop, &MonRight, &MonBottom

	MonWidth := MonRight - MonLeft
	MonHeight := MonBottom - MonTop

	WinMove MonLeft, MonTop, MonWidth, MonHeight, WindowId(Window)
}

; #endregion

; --------------------------------------------------------------------
; #region Window State Functions

ToggleWindowAlwaysOnTop(Window) {
	if (Window == "") {
		return
	}

	ExStyle := WinGetExStyle(WindowId(Window))
	if (ExStyle & 0x8) {
		SetWindowAlwaysOnTop(Window, false)
	} else {
		SetWindowAlwaysOnTop(Window, true)
	}
}

SetWindowAlwaysOnTop(Window, State := true) {
	if (Window == "") {
		return
	}

	WinSetAlwaysOnTop State ? 1 : 0, WindowId(Window)

	; Move the window to the bottom when disabling AlwaysOnTop to make sure it's
	; not obscuring the active window.
	if !State {
		ActiveWindow := WinExist("A")
		if (ActiveWindow != Window) {
			WinMoveBottom WindowId(Window)
		}
	}
}

ToggleWindowCaption(Window, KeepInnerSize := false) {
	if (Window == "") {
		return
	}

	BorderStyle := GetWindowBorderStyle(Window)
	if (BorderStyle == "NoCaption") {
		SetWindowCaption(Window, true, KeepInnerSize)
	} else if (BorderStyle == "NoBorders") {
		SetWindowBorders(Window, true, KeepInnerSize)
	} else {
		SetWindowCaption(Window, false, KeepInnerSize)
	}
}

SetWindowCaption(Window, Enable := true, KeepInnerSize := false) {
	if (Window == "") {
		return
	}

	; Set WS_DLGFRAME instead of WS_CAPTION because WS_CAPTION will mess with the WS_BORDER
	; style. WS_CAPTION will also resize the window by 1 pixel in all directions.
	if Enable {
		WinSetStyle "+0x400000", WindowId(Window)
	} else {
		WinSetStyle "-0x400000", WindowId(Window)
	}

	if KeepInnerSize {
		if WinGetMinMax(WindowId(Window)) != 0 {
			return
		}

		Sleep 10

		WinGetPos &X, &Y, &W, &H, WindowId(Window)
		if Enable {
			WinMove X, Y - 23, W, H + 23, WindowId(Window)
		} else {
			WinMove X, Y + 23, W, H - 23, WindowId(Window)
		}
	}
}

ToggleWindowBorders(Window, KeepInnerSize := false) {
	if (Window == "") {
		return
	}

	BorderStyle := GetWindowBorderStyle(Window)
	if (BorderStyle == "NoCaption") {
		SetWindowCaption(Window, true, KeepInnerSize)
		SetWindowBorders(Window, false, KeepInnerSize)
	} else if (BorderStyle == "NoBorders") {
		SetWindowBorders(Window, true, KeepInnerSize)
	} else {
		SetWindowBorders(Window, false, KeepInnerSize)
	}
}

SetWindowBorders(Window, Enable := true, KeepInnerSize := false) {
	if (Window == "") {
		return
	}

	if WinGetMinMax(WindowId(Window)) != 0 {
		return
	}

	if Enable {
		WinSetStyle "+0xC00000", WindowId(Window)
		WinSetStyle "+0x40000", WindowId(Window)
	} else {
		WinSetStyle "-0xC00000", WindowId(Window)
		WinSetStyle "-0x40000", WindowId(Window)
	}

	Sleep 10

	if KeepInnerSize {
		WinGetPos &X, &Y, &W, &H, WindowId(Window)
		if Enable {
			WinMove X - 8, Y - 31, W + 16, H + 39, WindowId(Window)
		} else {
			WinMove X + 8, Y + 31, W - 16, H - 39, WindowId(Window)
		}
	} else {
		NudgeWindow(Window)
	}
}

SetWindowRegion(Window) {
	if (Window == "") {
		return
	}

	CoordMode "Mouse", "Window"
	CoordMode "ToolTip", "Window"

	; The window region doesn't hide the borders so make sure they are
	; disabled before starting.
	BorderStyle := GetWindowBorderStyle(Window)
	if (BorderStyle != "NoBorders") {
		SetWindowBorders(Window, false, true)
	}

	WinGetPos ,, &W, &H, WindowId(Window)

	; Show tooltip message and get the region's top-left corner.
	ToolTip "Select TOP-LEFT Corner", 0, -25
	KeyWait "LButton", "D"
	MouseGetPos &MouseStartX, &MouseStartY
	KeyWait "LButton"

	; Show tooltip message and get the region's bottom-right corner.
	ToolTip "Select BOTTOM-RIGHT Corner", W - 166, H + 5
	KeyWait "LButton", "D"
	MouseGetPos &MouseEndX, &MouseEndY
	KeyWait "LButton"

	ToolTip()

	RegionWidth := MouseEndX - MouseStartX
	RegionHeight := MouseEndY - MouseStartY

	WinSetRegion MouseStartX "-" MouseStartY " W" RegionWidth " H" RegionHeight, WindowId(Window)
	WinActivate WindowId(Window)
}

ClearWindowRegion(Window) {
	if (Window == "") {
		return
	}

	BorderStyle := GetWindowBorderStyle(Window)
	if (BorderStyle == "NoBorders") {
		SetWindowBorders(Window, true, true)
	}

	WinSetRegion , WindowId(Window)
	NudgeWindow(Window)
}

; #endregion

; --------------------------------------------------------------------
; #region Utility Functions

PrintHelp() {
	global G_HelpGui
	global G_Version

	Text := "Pause + Esc:`t`t Toggle AHK-WinUtil on/off"
	Text .= "`n" "Pause + H:`t`t Print AHK-WinUtil help"
	Text .= "`n" "Pause + R:`t`t Reload AHK-WinUtil"
	Text .= "`n" "Pause + I:`t`t Print mouse-window information"
	Text .= "`n" "Pause + Caps:`t`t Toggle caps lock mode"

	Text .= "`n"
	Text .= "`n" "MMouse + LMouse:`t Drag mouse-window"
	Text .= "`n" "MMouse + RMouse:`t Drag-resize mouse-window"

	Text .= "`n"
	Text .= "`n" "Win + MMouse:`t`t Toggle mouse-window always-on-top"
	Text .= "`n" "Win + LMouse:`t`t Toggle mouse-window caption"
	Text .= "`n" "Win + RMouse:`t`t Toggle mouse-window borders"
	Text .= "`n" "Shift-Win + LMouse:`t Toggle mouse-window caption (inner size)"
	Text .= "`n" "Shift-Win + RMouse:`t Toggle mouse-window borders (inner size)"

	Text .= "`n"
	Text .= "`n" "Shift-Win + Z:`t`t Set window region on active-window"
	Text .= "`n" "Shift-Win + X:`t`t Clear window region on active-window"

	Text .= "`n"
	Text .= "`n" "Win + W:`t`t Close active-window"
	Text .= "`n" "Win + A:`t`t`t Toggle active-window always-on-top"
	Text .= "`n" "Win + S:`t`t`t Set window size and position"
	Text .= "`n" "Win + T:`t`t`t Set window transparency"
	Text .= "`n" "Win + C:`t`t`t Center active-window on mouse monitor"
	Text .= "`n" "Win + F:`t`t`t Fullscreen active-window on mouse monitor"

	Text .= "`n"
	Text .= "`n" "Shift-Ctrl-Alt + LMouse:`t Spam click left mouse button"

	if IsObject(G_HelpGui) {
		try G_HelpGui.Destroy()
	}

	G_HelpGui := Gui(, "AHK-WinUtil v" G_Version " - Help")
	G_HelpGui.SetFont("s10", "Segoe UI")
	G_HelpGui.Add("Text",, Text)
	G_HelpGui.Add("Text", "w450 Center cGray", "`nMade by Kim Simonsen (2026)")
	G_HelpGui.OnEvent("Close", HelpGui_Close)
	G_HelpGui.OnEvent("Escape", HelpGui_Close)
	G_HelpGui.Show()
}

HelpGui_Close(GuiObj, *) {
	global G_HelpGui
	G_HelpGui := 0
	GuiObj.Destroy()
}

PrintWindowInfo(Window) {
	if (Window == "") {
		return
	}

	Process := WinGetProcessName(WindowId(Window))
	Title := WinGetTitle(WindowId(Window))
	Class := WinGetClass(WindowId(Window))
	WinStyle := WinGetStyle(WindowId(Window))
	WinGetPos &X, &Y, &Width, &Height, WindowId(Window)

	Text := "Process: " Process
	Text .= "`n" "Title: " Title
	Text .= "`n" "Class: " Class
	Text .= "`n" "Style: " WinStyle

	Text .= "`n"
	Text .= "`n" "X: " X ", Y: " Y
	Text .= "`n" "W: " Width ", H: " Height

	MsgBox(Text, "Window Information")
}

CloseWindow(Window) {
	if (Window == "") {
		return
	}

	WinClose WindowId(Window)
}

ToggleCapsLockRebind() {
	global G_CapsLockRebind
	G_CapsLockRebind := !G_CapsLockRebind
}

; #endregion

; --------------------------------------------------------------------
; #region Helper Functions

WindowId(Window) {
	return "ahk_id " Window
}

IsWindowFullscreenOnMonitor(Window, MonitorIndex) {
	WinGetPos &WinX, &WinY, &WinW, &WinH, WindowId(Window)
	MonitorGet MonitorIndex, &MonLeft, &MonTop, &MonRight, &MonBottom

	MonWidth := MonRight - MonLeft
	MonHeight := MonBottom - MonTop
	Tolerance := 1

	return (Abs(WinX - MonLeft) <= Tolerance
		&& Abs(WinY - MonTop) <= Tolerance
		&& Abs(WinW - MonWidth) <= Tolerance
		&& Abs(WinH - MonHeight) <= Tolerance)
}

ParseOptionalPair(Input, &First, &Second, DefaultFirst, DefaultSecond) {
	First := DefaultFirst
	Second := DefaultSecond

	Input := Trim(Input)
	if (Input == "") {
		return
	}

	if RegExMatch(Input, "^(.*?)\s*(?:,|/|x|\s)\s*(.*?)$", &Match) {
		if (Match[1] != "") {
			First := Match[1]
		}
		if (Match[2] != "") {
			Second := Match[2]
		}
	} else {
		First := Input
	}
}

; Returns the active window by default. Passing "MouseWin" returns the mouse window.
; You can also pass an HWND and it will be passed through.
GetWindow(Window := "") {
	if (Window == "") {
		Window := WinExist("A")
	} else if (Window == "MouseWin") {
		MouseGetPos &_, &_, &Window
	}

	; WinExist returns 0 when there is no window, but callers check for "".
	if (!Window || IsProtectedWindow(Window)) {
		return ""
	}

	return Window
}

IgnoreWindowErrors(Action) {
	try {
		Action()
	} catch TargetError, OSError {
		return
	}
}

IsBrowserWindow(Window) {
	static ChromiumBrowsers := ["chrome.exe", "msedge.exe", "brave.exe"]

	if RegExMatch(WinGetClass(WindowId(Window)), "^Mozilla") {
		return true
	}

	PName := StrLower(WinGetProcessName(WindowId(Window)))
	for Browser in ChromiumBrowsers {
		if (PName == Browser) {
			return true
		}
	}

	return false
}

; Returns the window border style as a string.
GetWindowBorderStyle(Window) {
	if (Window == "") {
		return
	}

	WinStyle := WinGetStyle(WindowId(Window))
	if (!(WinStyle & 0xC00000) && !(WinStyle & 0x40000)) {
		return "NoBorders"
	} else if (!(WinStyle & 0x400000)) {
		return "NoCaption"
	} else {
		return "Default"
	}
}

; Protected Windows are core Windows UI elements that should probably not be moved, resized, etc.
IsProtectedWindow(Window) {
	if !Window {
		return false
	}

	PName := StrLower(WinGetProcessName(WindowId(Window)))

	if (PName == "explorer.exe") {
		Title := WinGetTitle(WindowId(Window))
		if (Title == "" || Title == "Task View" || Title == "Program Manager") {
			return true
		}
	} else if (PName == "startmenuexperiencehost.exe"
		|| PName == "searchapp.exe"
		|| PName == "searchui.exe"
		|| PName == "shellexperiencehost.exe") {
		return true
	}

	return false
}

; Nudge the window size to trigger a resize event. (This is required for
; some window operations to take effect.)
NudgeWindow(Window) {
	if (Window == "") {
		return
	}

	SavedWinDelay := A_WinDelay
	SetWinDelay 0

	try {
		WinGetPos &X, &Y, &Width, &Height, WindowId(Window)
		WinMove , , Width, Height - 1, WindowId(Window)
		WinMove , , Width, Height, WindowId(Window)
	} finally {
		SetWinDelay SavedWinDelay
	}
}

MoveMouse(Units, Times := 1, Interval := 1) {
	while (Times > 0) {
		DllCall("mouse_event", "UInt", 1, "Int", Units, "Int", 0)
		Times -= 1
		Sleep Interval
	}
}

; Temporarily use per-monitor DPI coordinates so drag math stays stable across mixed-scale monitors.
PushPerMonitorDpiAwareness() {
	static User32 := DllCall("GetModuleHandle", "Str", "user32", "Ptr")
	static SetThreadDpiAwarenessContext := User32 ? DllCall("GetProcAddress", "Ptr", User32, "AStr", "SetThreadDpiAwarenessContext", "Ptr") : 0

	if !SetThreadDpiAwarenessContext {
		return 0
	}

	return DllCall(SetThreadDpiAwarenessContext, "Ptr", -3, "Ptr")
}

; Restore the prior DPI context after drag operations finish.
PopPerMonitorDpiAwareness(DpiContext) {
	static User32 := DllCall("GetModuleHandle", "Str", "user32", "Ptr")
	static SetThreadDpiAwarenessContext := User32 ? DllCall("GetProcAddress", "Ptr", User32, "AStr", "SetThreadDpiAwarenessContext", "Ptr") : 0

	if (SetThreadDpiAwarenessContext && DpiContext) {
		DllCall(SetThreadDpiAwarenessContext, "Ptr", DpiContext, "Ptr")
	}
}

GetMouseMonitor() {
	CoordMode "Mouse", "Screen"
	MouseGetPos &MouseX, &MouseY
	MonCount := MonitorGetCount()

	Loop MonCount {
		MonitorGet A_Index, &MonLeft, &MonTop, &MonRight, &MonBottom
		if (MouseX >= MonLeft && MouseX <= MonRight && MouseY >= MonTop && MouseY <= MonBottom) {
			return A_Index
		}
	}

	return 1
}

; #endregion
