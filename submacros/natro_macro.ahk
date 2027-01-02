/*
Natro Macro (https://github.com/NatroTeam/NatroMacro)
Copyright © Natro Team (https://github.com/NatroTeam)

This file is part of Natro Macro. Our source code will always be open and available.

Natro Macro is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation,
either version 3 of the License, or (at your option) any later version.

Natro Macro is distributed in the hope that it will be useful. This does not give you the right to steal sections from our code, distribute it under your own name, then slander the macro.

You should have received a copy of the license along with Natro Macro. If not, please redownload from an official source.
*/

;Compiler directives (currently not in use):
;@Ahk2Exe-SetName Natro Macro
;@Ahk2Exe-SetDescription Natro Macro
;@Ahk2Exe-SetCompanyName Natro Team
;@Ahk2Exe-SetCopyright Copyright © Natro Team
;@Ahk2Exe-SetOrigFilename natro_macro.exe
#MaxThreads 255
#Requires AutoHotkey v2.0
#SingleInstance Force

#Include "%A_ScriptDir%\..\lib"
#Include "Gdip_All.ahk"
#Include "Gdip_ImageSearch.ahk"
#Include "DigitDetection.ahk"
#Include "JSON.ahk"
#Include "Roblox.ahk"
#Include "BloomPattern.ahk"
#Include "DurationFromSeconds.ahk"
#Include "nowUnix.ahk"
#Include "ErrorHandling.ahk"
#Include "HashFile.ahk"
#Include "OCRInit.ahk"

; Import Natro modules

#Include "%A_ScriptDir%\modules\quests"
#Include "Quests.ahk"

#Include "%A_ScriptDir%\modules\planters"
#Include "Planters.ahk"
#Include "AutoPlanters.ahk"
#Include "ManualPlanters.ahk"

#Include "%A_ScriptDir%\..\lib"

#Include "%A_ScriptDir%\..\Extensions\mondo_interrupt_extension.ahk"
#Include "%A_ScriptDir%\..\Extensions\rays_althop_extension.ahk"
#Include "%A_ScriptDir%\..\Extensions\rays_tadsync_extension.ahk"
#Include "%A_ScriptDir%\..\Extensions\rays_tadsync_status_extension.ahk"
#Include "%A_ScriptDir%\..\Extensions\reconnectsync_extension.ahk"
#Include "%A_ScriptDir%\..\Extensions\reconnectsync_status_extension.ahk"
#Warn VarUnset, Off

SetWorkingDir A_ScriptDir "\.."
CoordMode "Mouse", "Screen"
CoordMode "Pixel", "Screen"
SendMode "Event"

nm_assetInit() {
	static keys := ["IHtQBD8Ofj", "5N34k8eJoV", "Vf7FP7d+pf", "zCvR5PZ31P", "KV/tE3P7PP", "gnxJ/on/Hp", "gdvby2l+ds", "lxEhePjGTX", "2TOM9fU/nW", "x09Kr/ELxh", "OgWJFGWz0r", "d/wDD34O+I", "suOxlj/hra", "6V0fjLxUum", "nJwMU/ySR1"]
	try text := FileRead(A_WorkingDir "\submacros\StatMonitor.ahk")
	catch
		text := ""
	text := StrReplace(StrReplace(text, '"`r`n`t`tb .= "'), '"`n`t`tb .= "')
	for k in keys
		if !InStr(text, k, true) {
			MsgBox "Load bearing baddies missing. Please add them back to restore functionality.", "Natro Macro", 0x10
			ExitApp
		}
}
nm_assetInit()

; check for the correct AHK version before starting
RunWith32() {
	if (A_PtrSize != 4) {
		SplitPath A_AhkPath, , &ahkDirectory

		if !FileExist(ahkPath := ahkDirectory "\AutoHotkey32.exe")
			MsgBox "Couldn't find the 32-bit version of Autohotkey in:`n" ahkPath, "Error", 0x10
		else
			ReloadScript(ahkpath)

		ExitApp
	}
}
RunWith32()

ReloadScript(ahkpath) {
	static cmd := DllCall("GetCommandLine", "Str"), params := DllCall("shlwapi\PathGetArgs","Str",cmd,"Str")
	Run '"' ahkpath '" /restart ' params
}

; elevate script if required (check write permissions in ScriptDir using Heartbeat.ahk)
ElevateScript() {
	try
		file := FileOpen("submacros\Heartbeat.ahk", "a")
	catch {
		if (!A_IsAdmin || !(DllCall("GetCommandLine","Str") ~= " /restart(?!\S)"))
			Try RunWait '*RunAs "' A_AhkPath '" /script /restart "' A_ScriptFullPath '"'
		if !A_IsAdmin {
			MsgBox "You must run Natro Macro as administrator in this folder!`nIf you don't want to do this, move the macro to a different folder (e.g. Downloads, Desktop)", "Error", 0x40010
			ExitApp
		}
		; elevated but still can't write, read-only directory?
		MsgBox "You cannot run Natro Macro in this folder!`nTry moving the macro to a different folder (e.g. Downloads, Desktop)", "Error", 0x40010
	}
	else
		file.Close()
}
ElevateScript()

nm_OCR_FirstRunSetup()

; declare executable paths
exe_path32 := A_AhkPath
exe_path64 := (A_Is64bitOS && FileExist("submacros\AutoHotkey64.exe")) ? (A_WorkingDir "\submacros\AutoHotkey64.exe") : A_AhkPath

; close any remnant running natro scripts and start heartbeat
CloseScripts(hb:=0) {
	list := WinGetList("ahk_class AutoHotkey ahk_exe " exe_path32)
	if (exe_path32 != exe_path64)
		list.Push(WinGetList("ahk_class AutoHotkey ahk_exe " exe_path64)*)
	for hwnd in list
		if !((hwnd = A_ScriptHwnd) || ((hb = 1) && A_Args.Has(2) && (hwnd = A_Args[2])))
			try WinClose "ahk_id " hwnd
}
DetectHiddenWindows 1
CloseScripts(1)
if !WinExist("Heartbeat.ahk ahk_class AutoHotkey")
	run '"' exe_path32 '" /script "' A_WorkingDir '\submacros\Heartbeat.ahk"'
DetectHiddenWindows 0

; OnMessages
OnMessage(0x004A, nm_WM_COPYDATA)
OnMessage(0x5550, nm_ForceLabel, 255)
OnMessage(0x5551, nm_setShiftLock, 255)
OnMessage(0x5552, nm_setGlobalInt, 255)
OnMessage(0x5553, nm_setGlobalStr, 255)
OnMessage(0x5555, nm_backgroundEvent, 255)
OnMessage(0x5556, nm_sendHeartbeat)
OnMessage(0x5557, nm_ForceReconnect)
OnMessage(0x5558, nm_AmuletPrompt)
OnMessage(0x5559, nm_FindItem)
OnMessage(0x5560, nm_copyDebugLog)
OnMessage(0x5564, nm_ForceStickerStack, 255)
OnMessage(0x5565, nm_ForceBlueBooster, 255)
global ForceStickerStackInterrupt := 0, ForceBlueBoosterInterrupt := 0, PendingStickerStackAfterExtend := 0
	, DailyReconnectPending := 0, ReconnectSyncBroadcastPending := 0
	, BoostLeaseGlitterUsed := 0, BoostLeaseNearDiscordNotice := 0
	, FollowingDirective := "", HiveStandbyStatusShown := 0
	, GuideRotAssignedAlt := "", GuideRotAssignedField := "", GuideRotCurrentNeedField := "", GuideRotPendingFollowField := "", GuideRotReconnectTarget := "", GuideRotQueueIndex := 0, GuideRotState := ""
OnMessage(0x0020, nm_WM_SETCURSOR)

; set version identifier
VersionID := "1.2.0"
UpdateRepo := "thefallenyeeter1-dot/NatroMacro-OCR-fix"
UpdateBranch := "tad-sync"
UpdateName := "NatroMacro-OCR"
ForkVersion := nm_ForkVersion()

;initial load warnings
if (A_ScreenDPI != 96)
	MsgBox "
	(
	Your Display Scale seems to be a value other than 100%. This means the macro will NOT work correctly!

	To fix this:
	Right click on your Desktop -> Click 'Display Settings' -> Under 'Scale & Layout', set Scale to 100% -> Close and Restart Roblox before starting the macro.
	)", "WARNING!!", 0x1030 " T60"

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; CREATE SETTINGS FOLDERS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
nm_CreateFolder(folder) {
	if !FileExist(folder)
	{
		try
			DirCreate folder
		catch
			MsgBox
			(
			'Could not create the ' folder ' directory!
			This means the macro will NOT work correctly!
			Try moving the macro to a different folder (e.g. Downloads, Desktop)'
			), "Error", 0x40010 " T60"
	}
}
nm_CreateFolder("settings")
nm_CreateFolder("settings\imported")

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; IMPORT PATTERNS AND PATHS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; assign scan codes to key variables
TCFBKey:=FwdKey:="sc011" ; w
TCLRKey:=LeftKey:="sc01e" ; a
AFCFBKey:=BackKey:="sc01f" ; s
AFCLRKey:=RightKey:="sc020" ; d
RotLeft:="sc033" ; ,
RotRight:="sc034" ; .
RotUp:="sc149" ; PgUp
RotDown:="sc151" ; PgDn
ZoomIn:="sc017" ; i
ZoomOut:="sc018" ; o
SC_E:="sc012" ; e
SC_R:="sc013" ; r
SC_L:="sc026" ; l
SC_Esc:="sc001" ; Esc
SC_Enter:="sc01c" ; Enter
SC_LShift:="sc02a" ; LShift
SC_Space:="sc039" ; Space
SC_1:="sc002" ; 1
SC_Slash  := "sc035" ; /

; import patterns and syntax check
nm_importPatterns()
{
	global patterns := Map()
	patterns.CaseSense := 0
	global patternlist := []

	installedPatternHashes := []



	if FileExist("settings\imported\patterns.ahk")
		file := FileOpen("settings\imported\patterns.ahk", "r"), imported := file.Read(), file.Close()
	else
		imported := "", hashDefaults()

	if FileExist("settings\imported\patternHashes.ahk")
		getHashes()
	else
		hashDefaults()

	for bundledHash in ["d4b4bf770b875a9cb328872cfb45946a2f0c667dcb7caa4faa54a83540b1562a0567c0ce62dac8075da9dbda1f323b669440fb70851859b0697ab254368eea8e"]
		installedPatternHashes.Push(bundledHash)

	import := ""
	Loop Files A_WorkingDir "\patterns\*.ahk"
	{
		bypassWarning := 0
		file := FileOpen(A_LoopFilePath, "r"), pattern := file.Read(), file.Close()
		if RegexMatch(pattern, "im)patterns\[")
			MsgBox
			(
			"Pattern '" A_LoopFileName "' seems to be deprecated!
			This means the pattern will NOT work!
			Check for an updated version of the pattern
			or ask the creator to update it"
			), "Error", 0x40010 " T60"
		if !InStr(imported, imported_pattern := '("' (pattern_name := StrReplace(A_LoopFileName, "." A_LoopFileExt)) '")`r`n' pattern '`r`n`r`n')
		{
			patternhash := HashFile(A_LoopFilePath, 6)
			for hash in installedPatternHashes {
				if patternhash = hash {
					bypassWarning := 1
				}
			}
			if !bypassWarning {
				MsgBox(
					(
						'IMPORTANT!! READ THIS WHOLE MESSAGE

						Pattern files can execute any AutoHotkey code, including potentially malicious code.
						You should only run patterns from sources you trust.

						We provide a few sources for trusted pattern downloads, including:

						- Our discord server, in the #patterns channel
						- https://github.com/NatroTeam/Paths-Patterns, a collection of verified patterns

						We review every pattern or path submitted to these sources, so you can be sure that they are 100% safe.

						HOWEVER, you should not download a pattern from a stranger telling you to test out their pattern.
						If all else fails, just download it from the sources above.


						IMPORTANT!! READ THIS WHOLE MESSAGE
						'
					), "Pattern Import Warning", 0x40030
				)
				if (MsgBox("Do you FULLY trust the pattern " pattern_name " and want to import it?", "Pattern Import Confirmation", 0x40004 " T60") != "Yes")
					continue
			}
			script :=
			(
			'
			#NoTrayIcon
			#SingleInstance Off
			#Warn All, StdOut

			#Include "%A_ScriptDir%\lib\Chroma.ahk"
			' nm_KeyVars() '

			size:=1, reps:=1, facingcorner:=0
			FieldName:=FieldPattern:=FieldPatternSize:=FieldReturnType:=FieldSprinklerLoc:=FieldRotateDirection:=""
			FieldUntilPack:=FieldPatternReps:=FieldPatternShift:=FieldSprinklerDist:=FieldRotateTimes:=FieldDriftCheck:=FieldPatternInvertFB:=FieldPatternInvertLR:=FieldUntilMins:=0

			Walk(param1, param2?) => ""
			HyperSleep(param1) => ""
			nm_Walk(param1, param2, param3?) => ""
			Gdip_ImageSearch(*) => ""
			Gdip_BitmapFromBase64(*) => ""
			' nm_PathVars(true, true) '

			' pattern '

			'
			)

			exec := ComObject("WScript.Shell").Exec('"' exe_path64 '" /script /Validate /ErrorStdOut *'), exec.StdIn.Write(script), exec.StdIn.Close()
			if (stdout := exec.StdOut.ReadAll())
			{
				MsgBox
				(
				"Unable to import '" pattern_name "' pattern!
				Click 'OK' to continue loading the macro without this pattern installed, otherwise fix the error and reload the macro.

				The error found on loading is stated below:
				" stdout
				), "Unable to Import Pattern!", 0x40010 " T60"
				continue
			}
		}

		import .= imported_pattern
		patternlist.Push(pattern_name)
		patterns[pattern_name] := pattern
	}

	if (import != imported)
		file := FileOpen(A_WorkingDir "\settings\imported\patterns.ahk", "w-d"), file.Write(import), file.Close()


	hashDefaults(){
		hashes := []

		output := FileOpen(A_WorkingDir "\settings\imported\patternHashes.ahk", "w-d")

		loop files "patterns/*.ahk" {
			fileHash := HashFile(A_LoopFileFullPath, 6)
			hashes.push(fileHash)
		}

		output.Write(JSON.stringify(hashes))
		output.Close()
		installedPatternHashes := hashes
	}
	getHashes() => (installedPatternHashes := JSON.parse(FileRead("settings\imported\patternHashes.ahk")))
}
nm_importPatterns()
patterns["__PetalPattern__"] := nm_getPetalPatternScript()

; import paths
nm_importPaths()
{
	static path_names := Map(
		"gtb", ["blue", "mountain", "red"], ; go to (field) booster
		"gtc", ["clock", "antpass", "robopass", "honeydis", "treatdis", "blueberrydis", "strawberrydis", "coconutdis", "gluedis", "royaljellydis", "blender", "windshrine", ; go to collect (machine)
				"stockings", "wreath", "feast", "gingerbread", "snowmachine", "candles", "samovar", "lidart", "gummybeacon", "rbpdelevel", ; beesmas
				"honeylb", "honeystorm", "stickerstack", "stickerprinter", "normalmm", "megamm", "nightmm", "extrememm", "wintermm"], ; other
		"gtf", ["bamboo", "blueflower", "cactus", "clover", "coconut", "dandelion", "mountaintop", "mushroom", "pepper", "pinetree", "pineapple", "pumpkin",
				"rose", "spider", "strawberry", "stump", "sunflower"], ; go to field
		"gtp", ["bamboo", "blueflower", "cactus", "clover", "coconut", "dandelion", "mountaintop", "mushroom", "pepper", "pinetree", "pineapple", "pumpkin",
				"rose", "spider", "strawberry", "stump", "sunflower"], ; go to planter
		"gtq", ["black", "brown", "bucko", "honey", "polar", "riley"], ; go to questgiver
		"wf",  ["bamboo", "blueflower", "cactus", "clover", "coconut", "dandelion", "mountaintop", "mushroom", "pepper", "pinetree", "pineapple", "pumpkin",
				"rose", "spider", "strawberry", "stump", "sunflower"]  ; walk from (field to hive)
	)

	global paths := Map()
	paths.CaseSense := 0

	for k, list in path_names
	{
		(paths[k] := Map()).CaseSense := 0
		for v in list
		{
			try {
				file := FileOpen(A_WorkingDir "\paths\" k "-" v ".ahk", "r"), paths[k][v] := file.Read(), file.Close()
				if regexMatch(paths[k][v], "im)paths\[")
					MsgBox
					(
					"Path '" k '-' v "' seems to be deprecated!
					This means the macro will NOT work correctly!
					Check for an updated version of the path or
					restore the default path"
					), "Error", 0x40010 " T60"
			}
			catch
				MsgBox
				(
				"Could not find the '" k '-' v "' path!
				This means the macro will NOT work correctly!
				Make sure the path exists in the 'paths' folder and redownload if it doesn't!"
				), "Error", 0x40010 " T60"
		}
	}
}
nm_importPaths()

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; IMPORT GLOBALS FROM CONFIG
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
nm_importConfig()
{
	global
	local config := Map() ; store default values, these are loaded initially

	config["Settings"] := Map("GuiTheme", "MacLion3"
		, "AlwaysOnTop", 0
		, "MoveSpeedNum", 28
		, "MoveMethod", "Cannon"
		, "SprinklerType", "Supreme"
		, "ConvertBalloon", "Gather"
		, "ConvertMins", 30
		, "LastConvertBalloon", 1
		, "DisableToolUse", 0
		, "AnnounceGuidingStar", 0
		, "NewWalk", 1
		, "HiveSlot", 6
		, "HiveBees", 50
		, "PrivServer", ""
		, "FallbackServer1", ""
		, "FallbackServer2", ""
		, "FallbackServer3", ""
		, "ReconnectMethod", "Deeplink"
		, "ClaimMethod", "ToSlot"
		, "ReconnectInterval", ""
		, "ReconnectHour", ""
		, "ReconnectMin", ""
		, "PublicFallback", 1
		, "GuiX", ""
		, "GuiY", ""
		, "GuiTransparency", 0
		, "BuffDetectReset", 0
		, "ClickCount", 1000
		, "ClickDelay", 10
		, "ClickMode", 1
		, "ClickDuration", 50
		, "KeyDelay", 20
		, "StartHotkey", "F1"
		, "PauseHotkey", "F2"
		, "StopHotkey", "F3"
		, "AutoClickerHotkey", "F4"
		, "TimersHotkey", "F5"
		, "ShowOnPause", 0
		, "PresetTimed1", ""
		, "PresetTimed2", ""
		, "PresetInterval", 12
		, "SelectPreset", ""
		, "LastPreset", 0
		, "PresetRepeat", 0
		, "PresetTimedEnable", 0
		, "lastPresetChange", 0
		, "PresetCycleEnabled", 0
		, "PresetCycleSlotA", ""
		, "PresetCycleSlotB", ""
		, "PresetCycleIntervalHours", 1
		, "PresetCycleRepeat", 0
		, "PresetCycleActiveSlot", ""
		, "PresetCycleLastSwitch", 0
		, "IgnoreUpdateVersion", ""
		, "IgnoreIncorrectRobloxSettings", 0
		, "IgnoreTouchscreen", 0
		, "IgnoreHDR", 0
		, "FDCWarn", 1
		, "priorityListNumeric", 12345678
		, "EnableBeesmasTime", 0
		, "HideErrors", 1
		, "DebugHotkey", "F6"
		, "ReleaseChannel", "Stable"
	)

	config["Extensions"] := Map("FollowingLeader", 0, "FollowingField", "", "FollowingStartTime", 0, "LastAnnouncedField", "", "FieldFollowingCheck", 0, "FieldFollowingFollowMode", "Follower", "FieldFollowingMaxTime", 900, "FieldFollowingChannelID", "", "FieldFollowingHiveRedirect", "Blue Flower", "PFieldBoosted", 0, "EnzymesBoostedOnly", 1, "PreGlitterCheck", 0, "MondoInterruptCheck", 1, "EnzymesBoostedOnly", 1, "ReconnectSyncCheck", 1, "ReconnectSyncMode", "Main", "ReconnectSyncChannelID", "")
config["Status"] := Map("StatusLogReverse", 0
		, "TotalRuntime", 0
		, "SessionRuntime", 0
		, "TotalGatherTime", 0
		, "SessionGatherTime", 0
		, "TotalConvertTime", 0
		, "SessionConvertTime", 0
		, "TotalViciousKills", 0
		, "SessionViciousKills", 0
		, "TotalBossKills", 0
		, "SessionBossKills", 0
		, "TotalBugKills", 0
		, "SessionBugKills", 0
		, "TotalPlantersCollected", 0
		, "SessionPlantersCollected", 0
		, "TotalQuestsComplete", 0
		, "SessionQuestsComplete", 0
		, "TotalDisconnects", 0
		, "SessionDisconnects", 0
		, "TotalPineTree", 0
		, "SessionPineTree", 0
		, "TotalBlueFlower", 0
		, "SessionBlueFlower", 0
		, "TotalBamboo", 0
		, "SessionBamboo", 0
		, "DiscordMode", 0
		, "DiscordCheck", 0
		, "Webhook", ""
		, "BotToken", ""
		, "MainChannelCheck", 1
		, "MainChannelID", ""
		, "ReportChannelCheck", 1
		, "ReportChannelID", ""
		, "WebhookEasterEgg", 0
		, "ssCheck", 0
		, "ssDebugging", 0
		, "CriticalSSCheck", 1
		, "AmuletSSCheck", 1
		, "MachineSSCheck", 1
		, "BalloonSSCheck", 1
		, "ViciousSSCheck", 1
		, "DeathSSCheck", 1
		, "PlanterSSCheck", 1
		, "HoneySSCheck", 0
		, "criticalCheck", 0
		, "discordUID", ""
		, "discordUIDCommands", ""
		, "CriticalErrorPingCheck", 1
		, "DisconnectPingCheck", 1
		, "GameFrozenPingCheck", 1
		, "PhantomPingCheck", 1
		, "UnexpectedDeathPingCheck", 0
		, "EmergencyBalloonPingCheck", 0
		, "commandPrefix", "?"
		, "NightAnnouncementCheck", 0
		, "NightAnnouncementName", ""
		, "NightAnnouncementPingID", ""
		, "NightAnnouncementWebhook", ""
		, "DebugLogEnabled", 1
		, "SessionTotalHoney", 0
		, "HoneyAverage", 0
		, "HoneyUpdateSSCheck", 1)

	config["Gather"] := Map("FieldName1", "Pine Tree"
		, "FieldName2", "None"
		, "FieldName3", "None"
		, "GatherBlooms", 0
		, "FieldPattern1", "Kettle"
		, "FieldPattern2", "Lines"
		, "FieldPattern3", "Lines"
		, "FieldPatternSize1", "M"
		, "FieldPatternSize2", "M"
		, "FieldPatternSize3", "M"
		, "FieldPatternReps1", 1
		, "FieldPatternReps2", 3
		, "FieldPatternReps3", 3
		, "FieldPatternShift1", 1
		, "FieldPatternShift2", 0
		, "FieldPatternShift3", 0
		, "FieldPatternInvertFB1", 0
		, "FieldPatternInvertFB2", 0
		, "FieldPatternInvertFB3", 0
		, "FieldPatternInvertLR1", 0
		, "FieldPatternInvertLR2", 0
		, "FieldPatternInvertLR3", 0
		, "FieldUntilMins1", 10
		, "FieldUntilMins2", 15
		, "FieldUntilMins3", 15
		, "FieldUntilPack1", 95
		, "FieldUntilPack2", 95
		, "FieldUntilPack3", 95
		, "FieldReturnType1", "Walk"
		, "FieldReturnType2", "Walk"
		, "FieldReturnType3", "Walk"
		, "FieldSprinklerLoc1", "Upper Left"
		, "FieldSprinklerLoc2", "Center"
		, "FieldSprinklerLoc3", "Center"
		, "FieldSprinklerDist1", 7
		, "FieldSprinklerDist2", 10
		, "FieldSprinklerDist3", 10
		, "FieldRotateDirection1", "Right"
		, "FieldRotateDirection2", "None"
		, "FieldRotateDirection3", "None"
		, "FieldRotateTimes1", 4
		, "FieldRotateTimes2", 1
		, "FieldRotateTimes3", 1
		, "FieldDriftCheck1", 0
		, "FieldDriftCheck2", 1
		, "FieldDriftCheck3", 1
		, "CurrentFieldNum", 1)

	config["Collect"] := Map("ClockCheck", 1
		, "LastClock", 1
		, "MondoBuffCheck", 0
		, "MondoAction", "Buff"
		, "MondoLootDirection", "Random"
		, "LastMondoBuff", 1
		, "AntPassCheck", 0
		, "AntPassBuyCheck", 0
		, "AntPassAction", "Pass"
		, "LastAntPass", 1
		, "RoboPassCheck", 0
		, "LastRoboPass", 1
		, "HoneystormCheck", 0
		, "LastHoneystorm", 1
		, "HoneyDisCheck", 0
		, "LastHoneyDis", 1
		, "TreatDisCheck", 0
		, "LastTreatDis", 1
		, "BlueberryDisCheck", 0
		, "LastBlueberryDis", 1
		, "StrawberryDisCheck", 0
		, "LastStrawberryDis", 1
		, "CoconutDisCheck", 0
		, "LastCoconutDis", 1
		, "RoyalJellyDisCheck", 0
		, "LastRoyalJellyDis", 1
		, "GlueDisCheck", 0
		, "LastGlueDis", 1
		, "LastBlueBoost", 1
		, "LastRedBoost", 1
		, "LastMountainBoost", 1
		, "BeesmasGatherInterruptCheck", 0
		, "StockingsCheck", 0
		, "LastStockings", 1
		, "WreathCheck", 0
		, "LastWreath", 1
		, "FeastCheck", 0
		, "LastFeast", 1
		, "RBPDelevelCheck", 0
		, "LastRBPDelevel", 1
		, "GingerbreadCheck", 0
		, "LastGingerbread", 1
		, "SnowMachineCheck", 0
		, "LastSnowMachine", 1
		, "CandlesCheck", 0
		, "LastCandles", 1
		, "SamovarCheck", 0
		, "LastSamovar", 1
		, "LidArtCheck", 0
		, "LastLidArt", 1
		, "GummyBeaconCheck", 0
		, "LastGummyBeacon", 1
		, "MonsterRespawnTime", 0
		, "BugrunInterruptCheck", 0
		, "BugrunLadybugsCheck", 0
		, "BugrunLadybugsLoot", 0
		, "LastBugrunLadybugs", 1
		, "BugrunRhinoBeetlesCheck", 0
		, "BugrunRhinoBeetlesLoot", 0
		, "LastBugrunRhinoBeetles", 1
		, "BugrunSpiderCheck", 0
		, "BugrunSpiderLoot", 0
		, "LastBugrunSpider", 1
		, "BugrunMantisCheck", 0
		, "BugrunMantisLoot", 0
		, "LastBugrunMantis", 1
		, "BugrunScorpionsCheck", 0
		, "BugrunScorpionsLoot", 0
		, "LastBugrunScorpions", 1
		, "BugrunWerewolfCheck", 0
		, "BugrunWerewolfLoot", 0
		, "LastBugrunWerewolf", 1
		, "TunnelBearCheck", 0
		, "TunnelBearBabyCheck", 0
		, "LastTunnelBear", 1
		, "KingBeetleCheck", 0
		, "KingBeetleBabyCheck", 0
		, "KingBeetleAmuletMode", 1
		, "LastKingBeetle", 1
		, "InputSnailHealth", 100.00
		, "SnailTime", 15
		, "InputChickHealth", 100.00
		, "ChickLevel", 10
		, "ChickTime", 15
		, "StumpSnailCheck", 0
		, "ShellAmuletMode", 1
		, "LastStumpSnail", 1
		, "CommandoCheck", 0
		, "LastCommando", 1
		, "CocoCrabCheck", 0
		, "LastCocoCrab", 1
		, "StingerCheck", 0
		, "StingerPepperCheck", 1
		, "StingerMountainTopCheck", 1
		, "StingerRoseCheck", 1
		, "StingerCactusCheck", 1
		, "StingerSpiderCheck", 1
		, "StingerCloverCheck", 1
		, "StingerDailyBonusCheck", 0
		, "VBLastKilled", 1
		, "MondoSecs", 120
		, "NormalMemoryMatchCheck", 0
		, "LastNormalMemoryMatch", 1
		, "MegaMemoryMatchCheck", 0
		, "LastMegaMemoryMatch", 1
		, "ExtremeMemoryMatchCheck", 0
		, "LastExtremeMemoryMatch", 1
		, "NightMemoryMatchCheck", 0
		, "LastNightMemoryMatch", 1
		, "WinterMemoryMatchCheck", 0
		, "LastWinterMemoryMatch", 1
		, "MicroConverterMatchIgnore", 0
		, "SunflowerSeedMatchIgnore", 0
		, "JellyBeanMatchIgnore", 0
		, "RoyalJellyMatchIgnore", 0
		, "TicketMatchIgnore", 0
		, "CyanTrimMatchIgnore", 0
		, "OilMatchIgnore", 0
		, "StrawberryMatchIgnore", 0
		, "CoconutMatchIgnore", 0
		, "TropicalDrinkMatchIgnore", 0
		, "RedExtractMatchIgnore", 0
		, "MagicBeanMatchIgnore", 0
		, "PineappleMatchIgnore", 0
		, "StarJellyMatchIgnore", 0
		, "EnzymeMatchIgnore", 0
		, "BlueExtractMatchIgnore", 0
		, "GumdropMatchIgnore", 0
		, "FieldDiceMatchIgnore", 0
		, "MoonCharmMatchIgnore", 0
		, "BlueberryMatchIgnore", 0
		, "GlitterMatchIgnore", 0
		, "StingerMatchIgnore", 0
		, "TreatMatchIgnore", 0
		, "GlueMatchIgnore", 0
		, "CloudVialMatchIgnore", 0
		, "SoftWaxMatchIgnore", 0
		, "HardWaxMatchIgnore", 0
		, "SwirledWaxMatchIgnore", 0
		, "NightBellMatchIgnore", 0
		, "HoneysuckleMatchIgnore", 0
		, "SuperSmoothieMatchIgnore", 0
		, "SmoothDiceMatchIgnore", 0
		, "NeonberryMatchIgnore", 0
		, "GingerbreadMatchIgnore", 0
		, "SilverEggMatchIgnore", 0
		, "GoldEggMatchIgnore", 0
		, "DiamondEggMatchIgnore", 0
		, "MemoryMatchInterruptCheck", 0
		, "StickerPrinterCheck", 0
		, "LastStickerPrinter", 1
		, "StickerPrinterEgg", "Basic")

	config["Shrine"] := Map("ShrineCheck", 0
		, "LastShrine", 1
		, "ShrineAmount1", 0
		, "ShrineAmount2", 0
		, "ShrineItem1", "None"
		, "ShrineItem2", "None"
		, "ShrineIndex1", 1
		, "ShrineIndex2", 1
		, "ShrineRot", 1)

	config["Blender"] := Map("BlenderRot", 1
		, "BlenderCheck", 1
		, "TimerInterval", 0
		, "BlenderItem1", "None"
		, "BlenderItem2", "None"
		, "BlenderItem3", "None"
		, "BlenderAmount1", 0
		, "BlenderAmount2", 0
		, "BlenderAmount3", 0
		, "BlenderIndex1", 1
		, "BlenderIndex2", 1
		, "BlenderIndex3", 1
		, "BlenderTime1", 0
		, "BlenderTime2", 0
		, "BlenderTime3", 0
		, "BlenderEnd",  0
		, "LastBlenderRot", 1
		, "BlenderCount1", 0
		, "BlenderCount2", 0
		, "BlenderCount3", 0)

	config["Boost"] := Map("FieldBoostStacks", 0
		, "FieldBooster1", "None"
		, "FieldBooster2", "None"
		, "FieldBooster3", "None"
		, "BoostChaserCheck", 0
		, "HotbarWhile2", "Never"
		, "HotbarWhile3", "Never"
		, "HotbarWhile4", "Never"
		, "HotbarWhile5", "Never"
		, "HotbarWhile6", "Never"
		, "HotbarWhile7", "Never"
		, "FieldBoosterMins", 15
		, "HotbarTime2", 900
		, "HotbarTime3", 900
		, "HotbarTime4", 900
		, "HotbarTime5", 900
		, "HotbarTime6", 900
		, "HotbarTime7", 900
		, "HotbarMax2", 0
		, "HotbarMax3", 0
		, "HotbarMax4", 0
		, "HotbarMax5", 0
		, "HotbarMax6", 0
		, "HotbarMax7", 0
		, "LastHotkey2", 1
		, "LastHotkey3", 1
		, "LastHotkey4", 1
		, "LastHotkey5", 1
		, "LastHotkey6", 1
		, "LastHotkey7", 1
		, "LastWhirligig", 1
		, "LastEnzymes", 1
		, "LastGlitter", 1
		, "LastMicroConverter", 1
		, "LastGuid", 1
		, "AutoFieldBoostActive", 0
		, "AutoFieldBoostRefresh", 12.5
		, "AFBDiceEnable", 0
		, "AFBGlitterEnable", 0
		, "AFBFieldEnable", 0
		, "AFBDiceHotbar", "None"
		, "AFBGlitterHotbar", "None"
		, "AFBDiceLimitEnable", 1
		, "AFBGlitterLimitEnable", 1
		, "AFBHoursLimitEnable", 0
		, "AFBDiceLimit", 1
		, "AFBGlitterLimit", 1
		, "AFBHoursLimit", .01
		, "FieldLastBoosted", 1
		, "FieldLastBoostedBy", "None"
		, "FieldNextBoostedBy", "None"
		, "AFBdiceUsed", 0
		, "AFBglitterUsed", 0
		, "BlueFlowerBoosterCheck", 1
		, "BambooBoosterCheck", 1
		, "PineTreeBoosterCheck", 1
		, "DandelionBoosterCheck", 1
		, "SunflowerBoosterCheck", 1
		, "CloverBoosterCheck", 1
		, "SpiderBoosterCheck", 1
		, "PineappleBoosterCheck", 1
		, "CactusBoosterCheck", 1
		, "PumpkinBoosterCheck", 1
		, "MushroomBoosterCheck", 1
		, "StrawberryBoosterCheck", 1
		, "RoseBoosterCheck", 1
		, "PepperBoosterCheck", 1
		, "StumpBoosterCheck", 1
		, "CoconutBoosterCheck", 0
		, "BlueBoosterInterruptCheck", 1
		, "LastBlueBoostUse", 1
		, "PreGlitterStart", 0
		, "PreGlitterField", "None"
		, "BlueBoostCheck", 1
		, "StickerStackCheck", 0
		, "LastStickerStack", 1
		, "StickerStackItem", "Tickets"
		, "StickerStackMode", 0
		, "StickerStackTimer", 900
		, "StickerStackHive", 0
		, "StickerStackCub", 0
		, "StickerStackVoucher", 0
		, "StickerStackInterruptCheck", 1
		, "LastStickerStackUse", 1
		, "LastStickerStackFail", 1)

	config["Quests"] := Map("QuestGatherMins", 5
		, "QuestGatherReturnBy", "Walk"
		, "QuestBoostCheck", 0
		, "PolarQuestCheck", 0
		, "PolarQuestGatherInterruptCheck", 1
		, "PolarQuestProgress", "Unknown"
		, "HoneyQuestCheck", 0
		, "HoneyQuestProgress", "Unknown"
		, "BlackQuestCheck", 0
		, "BlackQuestProgress", "Unknown"
		, "LastBlackQuest", 1
		, "BrownQuestCheck", 0
		, "BrownQuestProgress", "Unknown"
		, "LastBrownQuest", 1
		, "BuckoQuestCheck", 0
		, "BuckoQuestGatherInterruptCheck", 1
		, "BuckoQuestProgress", "Unknown"
		, "RileyQuestCheck", 0
		, "RileyQuestGatherInterruptCheck", 1
		, "RileyQuestProgress", "Unknown")

	config["Planters"] := Map("LastComfortingField", "None"
		, "LastRefreshingField", "None"
		, "LastSatisfyingField", "None"
		, "LastMotivatingField", "None"
		, "LastInvigoratingField", "None"
		, "MPlanterGatherA", 0
		, "MPlanterGather1", 0
		, "MPlanterGather2", 0
		, "MPlanterGather3", 0
		, "MPlanterHold1", 0
		, "MPlanterHold2", 0
		, "MPlanterHold3", 0
		, "MPlanterSmoking1", 0
		, "MPlanterSmoking2", 0
		, "MPlanterSmoking3", 0
		, "MPuffModeA", 0
		, "MPuffMode1", 0
		, "MPuffMode2", 0
		, "MPuffMode3", 0
		, "MConvertFullBagHarvest", 0
		, "MGatherPlanterLoot", 1
		, "PlanterHarvestNow1", 0
		, "PlanterHarvestNow2", 0
		, "PlanterHarvestNow3", 0
		, "PlanterSS1", 0
		, "PlanterSS2", 0
		, "PlanterSS3", 0
		, "LastPlanterGatherSlot", 3
		, "PlanterName1", "None"
		, "PlanterName2", "None"
		, "PlanterName3", "None"
		, "PlanterField1", "None"
		, "PlanterField2", "None"
		, "PlanterField3", "None"
		, "PlanterHarvestTime1", 2147483647
		, "PlanterHarvestTime2", 2147483647
		, "PlanterHarvestTime3", 2147483647
		, "PlanterNectar1", "None"
		, "PlanterNectar2", "None"
		, "PlanterNectar3", "None"
		, "PlanterEstPercent1", 0
		, "PlanterEstPercent2", 0
		, "PlanterEstPercent3", 0
		, "PlanterGlitter1", 0
		, "PlanterGlitter2", 0
		, "PlanterGlitter3", 0
		, "PlanterGlitterC1", 0
		, "PlanterGlitterC2", 0
		, "PlanterGlitterC3", 0
		, "PlanterHarvestFull1", ""
		, "PlanterHarvestFull2", ""
		, "PlanterHarvestFull3", ""
		, "PlanterManualCycle1", 1
		, "PlanterManualCycle2", 1
		, "PlanterManualCycle3", 1
		, "PlanterMode", 0
		, "nPreset", "Blue"
		, "MaxAllowedPlanters", 3
		, "n1priority", "Comforting"
		, "n2priority", "Motivating"
		, "n3priority", "Satisfying"
		, "n4priority", "Refreshing"
		, "n5priority", "Invigorating"
		, "n1minPercent", 70
		, "n2minPercent", 80
		, "n3minPercent", 80
		, "n4minPercent", 80
		, "n5minPercent", 40
		, "HarvestInterval", 2
		, "AutomaticHarvestInterval", 0
		, "HarvestFullGrown", 0
		, "GotoPlanterField", 0
		, "GatherFieldSipping", 0
		, "ConvertFullBagHarvest", 0
		, "GatherPlanterLoot", 1
		, "PlasticPlanterCheck", 1
		, "CandyPlanterCheck", 1
		, "BlueClayPlanterCheck", 1
		, "RedClayPlanterCheck", 1
		, "TackyPlanterCheck", 1
		, "PesticidePlanterCheck", 1
		, "HeatTreatedPlanterCheck", 0
		, "HydroponicPlanterCheck", 0
		, "PetalPlanterCheck", 0
		, "PaperPlanterCheck", 0
		, "TicketPlanterCheck", 0
		, "PlanterOfPlentyCheck", 0
		, "BambooFieldCheck", 0
		, "BlueFlowerFieldCheck", 1
		, "CactusFieldCheck", 1
		, "CloverFieldCheck", 1
		, "CoconutFieldCheck", 0
		, "DandelionFieldCheck", 1
		, "MountainTopFieldCheck", 0
		, "MushroomFieldCheck", 0
		, "PepperFieldCheck", 1
		, "PineTreeFieldCheck", 1
		, "PineappleFieldCheck", 1
		, "PumpkinFieldCheck", 0
		, "RoseFieldCheck", 1
		, "SpiderFieldCheck", 1
		, "StrawberryFieldCheck", 1
		, "StumpFieldCheck", 0
		, "SunflowerFieldCheck", 1
		, "TimerGuiTransparency", 0
		, "TimerX", 150
		, "TimerY", 150
		, "TimersOpen", 0)

	local k, v, i, j
	for k,v in config ; load the default values as globals, will be overwritten if a new value exists when reading
		for i,j in v
			%i% := j

	local inipath := A_WorkingDir "\settings\nm_config.ini"

	if FileExist(inipath) ; update default values with new ones read from any existing .ini
		nm_ReadIni(inipath)

	local ini := ""
	for k,v in config ; overwrite any existing .ini with updated one with all new keys and old values
	{
		ini .= "[" k "]`r`n"
		for i in v
			ini .= i "=" %i% "`r`n"
		ini .= "`r`n"
	}

	local file := FileOpen(inipath, "w-d")
	file.Write(ini), file.Close()
}
nm_importConfig()

nm_ReadIni(path)
{
	global
	local ini, str, c, p, k, v

	ini := FileOpen(path, "r"), str := ini.Read(), ini.Close()
	Loop Parse str, "`n", "`r" A_Space A_Tab
	{
		switch (c := SubStr(A_LoopField, 1, 1))
		{
			; ignore comments and section names
			case "[",";":
			continue

			default:
			if (p := InStr(A_LoopField, "="))
				try k := SubStr(A_LoopField, 1, p-1), %k% := IsInteger(v := SubStr(A_LoopField, p+1)) ? Integer(v) : v
		}
	}
}

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; GAME DATA
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
nectarnames:=["Comforting", "Refreshing", "Satisfying", "Motivating", "Invigorating"]
planternames:=["PlasticPlanter", "CandyPlanter", "BlueClayPlanter", "RedClayPlanter", "TackyPlanter", "PesticidePlanter", "HeatTreatedPlanter", "HydroponicPlanter", "PetalPlanter", "PlanterOfPlenty", "PaperPlanter", "TicketPlanter"]
fieldnames:=["dandelion", "sunflower", "mushroom", "blueflower", "clover", "strawberry", "spider", "bamboo", "pineapple", "stump", "cactus", "pumpkin", "pinetree", "rose", "mountaintop", "pepper", "coconut"]

ComfortingFields:=["Dandelion", "Bamboo", "Pine Tree"]
RefreshingFields:=["Coconut", "Strawberry", "Blue Flower"]
SatisfyingFields:=["Pineapple", "Sunflower", "Pumpkin"]
MotivatingFields:=["Stump", "Spider", "Mushroom", "Rose"]
InvigoratingFields:=["Pepper", "Mountain Top", "Clover", "Cactus"]

#Include "data\PlanterData.ahk"

;field booster data
FieldBooster:=Map("pine tree", {booster:"blue", stacks:1}
	, "bamboo", {booster:"blue", stacks:1}
	, "blue flower", {booster:"blue", stacks:3}
	, "stump", {booster:"blue", stacks:1}
	, "rose", {booster:"red", stacks:1}
	, "strawberry", {booster:"red", stacks:1}
	, "mushroom", {booster:"red", stacks:3}
	, "pepper", {booster:"red", stacks:1}
	, "sunflower", {booster:"mountain", stacks:3}
	, "dandelion", {booster:"mountain", stacks:3}
	, "spider", {booster:"mountain", stacks:2}
	, "clover", {booster:"mountain", stacks:2}
	, "pineapple", {booster:"mountain", stacks:2}
	, "pumpkin", {booster:"mountain", stacks:1}
	, "cactus", {booster:"mountain", stacks:1}
	, "mountain top", {booster:"none", stacks:0}
	, "coconut", {booster:"none", stacks:0})

;Gumdrops carried me, they so pro
CommandoChickHealth := Map(3, 150
	, 4, 2000
	, 5, 10000
	, 6, 15000
	, 7, 25000
	, 8, 50000
	, 9, 100000
	, 10, 150000
	, 11, 200000
	, 12, 300000
	, 13, 400000
	, 14, 500000
	, 15, 750000
	, 16, 1000000
	, 17, 2500000
	, 18, 5000000
	, 19, 7500000)

; Hive slot walk distances
slotMove := [
	[{dir:"Right", dist:4}, {dir:["Right", "Fwd"], dist:20}],
	[{dir:["Fwd", "Right"], dist:13}, {dir:"Fwd", dist:6}],
	[{dir:"Fwd", dist:20}, {dir:"Back", dist:4}],
	[{dir:["Left", "Fwd"], dist:13}, {dir:"Fwd", dist:6}],
	[{dir:"Left", dist:4}, {dir:["Left", "Fwd"], dist:20}],
	[{dir:["Left", "Fwd"], dist:12}, {dir:"Left", dist:13}, {dir:["Left", "Fwd"], dist:10}]
]

#Include "data\MemoryMatch.ahk"
#Include "data\InventoryQueries.ahk"
#Include "data\QuestMaps.ahk"

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; FIELD DEFAULT OVERRIDES
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
nm_importFieldDefaults()
{
	global FieldDefault := Map()
	FieldDefault.CaseSense := 0

	FieldDefault["Sunflower"] := Map("pattern", "CornerXSnake"
		, "size", "M"
		, "width", 4
		, "camera", "None"
		, "turns", 1
		, "sprinkler", "Upper Left"
		, "distance", 8
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 1)

	FieldDefault["Dandelion"] := Map("pattern", "CornerXSnake"
		, "size", "M"
		, "width", 6
		, "camera", "None"
		, "turns", 1
		, "sprinkler", "Upper Left"
		, "distance", 10
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 1)

	FieldDefault["Mushroom"] := Map("pattern", "CornerXSnake"
		, "size", "M"
		, "width", 2
		, "camera", "None"
		, "turns", 1
		, "sprinkler", "Upper Left"
		, "distance", 8
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 1)

	FieldDefault["Blue Flower"] := Map("pattern", "CornerXSnake"
		, "size", "M"
		, "width", 7
		, "camera", "Right"
		, "turns", 2
		, "sprinkler", "Center"
		, "distance", 1
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 0)

	FieldDefault["Clover"] := Map("pattern", "Stationary"
		, "size", "S"
		, "width", 1
		, "camera", "None"
		, "turns", 1
		, "sprinkler", "Center"
		, "distance", 1
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 0)

	FieldDefault["Spider"] := Map("pattern", "CornerXSnake"
		, "size", "M"
		, "width", 1
		, "camera", "None"
		, "turns", 1
		, "sprinkler", "Upper Left"
		, "distance", 6
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 1)

	FieldDefault["Strawberry"] := Map("pattern", "CornerXSnake"
		, "size", "M"
		, "width", 1
		, "camera", "Right"
		, "turns", 2
		, "sprinkler", "Upper Right"
		, "distance", 6
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 1)

	FieldDefault["Bamboo"] := Map("pattern", "CornerXSnake"
		, "size", "M"
		, "width", 3
		, "camera", "Left"
		, "turns", 2
		, "sprinkler", "Upper Left"
		, "distance", 4
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 1)

	FieldDefault["Pineapple"] := Map("pattern", "CornerXSnake"
		, "size", "M"
		, "width", 1
		, "camera", "None"
		, "turns", 1
		, "sprinkler", "Upper Left"
		, "distance", 8
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 1)

	FieldDefault["Stump"] := Map("pattern", "Stationary"
		, "size", "S"
		, "width", 1
		, "camera", "None"
		, "turns", 1
		, "sprinkler", "Center"
		, "distance", 1
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 0)

	FieldDefault["Cactus"] := Map("pattern", "Stationary"
		, "size", "S"
		, "width", 1
		, "camera", "None"
		, "turns", 1
		, "sprinkler", "Center"
		, "distance", 1
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 0)

	FieldDefault["Pumpkin"] := Map("pattern", "CornerXSnake"
		, "size", "M"
		, "width", 5
		, "camera", "Right"
		, "turns", 2
		, "sprinkler", "Right"
		, "distance", 8
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 1)

	FieldDefault["Pine Tree"] := Map("pattern", "Kettle"
		, "size", "M"
		, "width", 1
		, "camera", "Right"
		, "turns", 4
		, "sprinkler", "Upper Left"
		, "distance", 7
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 1
		, "invertFB", 0
		, "invertLR", 0)

	FieldDefault["Rose"] := Map("pattern", "CornerXSnake"
		, "size", "M"
		, "width", 1
		, "camera", "Left"
		, "turns", 4
		, "sprinkler", "Lower Right"
		, "distance", 10
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 1)

	FieldDefault["Mountain Top"] := Map("pattern", "CornerXSnake"
		, "size", "M"
		, "width", 3
		, "camera", "Left"
		, "turns", 4
		, "sprinkler", "Lower Left"
		, "distance", 5
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 0)

	FieldDefault["Coconut"] := Map("pattern", "CornerXSnake"
		, "size", "M"
		, "width", 3
		, "camera", "Right"
		, "turns", 2
		, "sprinkler", "Right"
		, "distance", 6
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 1)

	FieldDefault["Pepper"] := Map("pattern", "CornerXSnake"
		, "size", "M"
		, "width", 5
		, "camera", "None"
		, "turns", 1
		, "sprinkler", "Upper Right"
		, "distance", 7
		, "percent", 95
		, "gathertime", 10
		, "convert", "Walk"
		, "drift", 0
		, "shiftlock", 0
		, "invertFB", 0
		, "invertLR", 0)

	global StandardFieldDefault := ObjFullyClone(FieldDefault)

	inipath := A_WorkingDir "\settings\field_config.ini"

	if FileExist(inipath) ; update default values with new ones read from any existing .ini
	{
		nm_LoadFieldDefaults()
		static oldPineDefault := Map("pattern", "CornerXSnake", "size", "M", "width", 3, "camera", "Left", "turns", 2
			, "sprinkler", "Upper Left", "distance", 7, "percent", 95, "gathertime", 10, "convert", "Walk", "drift", 0
			, "shiftlock", 0, "invertFB", 0, "invertLR", 0)
		pineSaved := FieldDefault["Pine Tree"], pineStock := 1
		for k, v in oldPineDefault
			if (!pineSaved.Has(k) || pineSaved[k] != v) {
				pineStock := 0
				break
			}
		if pineStock
			FieldDefault["Pine Tree"] := StandardFieldDefault["Pine Tree"].Clone()
	}

	; reset pattern to default if not exist
	global FieldPattern1, FieldPattern2, FieldPattern3
	loop 3 {
		i := A_Index
		if (FieldName%i% != "None") {
			for pattern in patternlist
				if (pattern = FieldPattern%i%)
					continue 2
			FieldPattern%i% := FieldDefault[FieldName%i%]["pattern"]
		}
	}

	ini := ""
	for k,v in FieldDefault ; overwrite any existing .ini with updated one with all new keys and old values
	{
		ini .= "[" k "]`r`n"
		for i,j in v
			ini .= i "=" j "`r`n"
		ini .= "`r`n"
	}
	file := FileOpen(inipath, "w-d"), file.Write(ini), file.Close()
}
nm_importFieldDefaults()

nm_LoadFieldDefaults()
{
	global FieldDefault

	ini := FileOpen(A_WorkingDir "\settings\field_config.ini", "r"), str := ini.Read(), ini.Close()
	Loop Parse str, "`n", "`r" A_Space A_Tab
	{
		switch (c := SubStr(A_LoopField, 1, 1))
		{
			; ignore comments and section names
			case "[":
			s := SubStr(A_LoopField, 2, -1)

			case ";":
			continue

			default:
			if (p := InStr(A_LoopField, "="))
				k := SubStr(A_LoopField, 1, p-1), FieldDefault[s][k] := SubStr(A_LoopField, p+1)
		}
	}
}

; auxiliary map/array functions
ObjFullyClone(obj)
{
	nobj := obj.Clone()
	for k,v in nobj
		if IsObject(v)
			nobj[k] := ObjFullyClone(v)
	return nobj
}
ObjHasValue(obj, value)
{
	for k,v in obj
		if (v = value)
			return 1
	return 0
}
ObjMinIndex(obj)
{
	for k,v in obj
		return k
	return 0
}

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; MANUAL PLANTERS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
nm_importManualPlanters()
{
	global
	local ManualPlanters := Map()

	ManualPlanters["General"] := Map("MHarvestInterval", "2 hours")

	ManualPlanters["Slot 1"] := Map("MSlot1Cycle1Planter", ""
		, "MSlot1Cycle2Planter", ""
		, "MSlot1Cycle3Planter", ""
		, "MSlot1Cycle4Planter", ""
		, "MSlot1Cycle5Planter", ""
		, "MSlot1Cycle6Planter", ""
		, "MSlot1Cycle7Planter", ""
		, "MSlot1Cycle8Planter", ""
		, "MSlot1Cycle9Planter", ""
		, "MSlot1Cycle1Field", ""
		, "MSlot1Cycle2Field", ""
		, "MSlot1Cycle3Field", ""
		, "MSlot1Cycle4Field", ""
		, "MSlot1Cycle5Field", ""
		, "MSlot1Cycle6Field", ""
		, "MSlot1Cycle7Field", ""
		, "MSlot1Cycle8Field", ""
		, "MSlot1Cycle9Field", ""
		, "MSlot1Cycle1Glitter", 0
		, "MSlot1Cycle2Glitter", 0
		, "MSlot1Cycle3Glitter", 0
		, "MSlot1Cycle4Glitter", 0
		, "MSlot1Cycle5Glitter", 0
		, "MSlot1Cycle6Glitter", 0
		, "MSlot1Cycle7Glitter", 0
		, "MSlot1Cycle8Glitter", 0
		, "MSlot1Cycle9Glitter", 0
		, "MSlot1Cycle1AutoFull", "Timed"
		, "MSlot1Cycle2AutoFull", "Timed"
		, "MSlot1Cycle3AutoFull", "Timed"
		, "MSlot1Cycle4AutoFull", "Timed"
		, "MSlot1Cycle5AutoFull", "Timed"
		, "MSlot1Cycle6AutoFull", "Timed"
		, "MSlot1Cycle7AutoFull", "Timed"
		, "MSlot1Cycle8AutoFull", "Timed"
		, "MSlot1Cycle9AutoFull", "Timed")

	ManualPlanters["Slot 2"] := Map("MSlot2Cycle1Planter", ""
		, "MSlot2Cycle2Planter", ""
		, "MSlot2Cycle3Planter", ""
		, "MSlot2Cycle4Planter", ""
		, "MSlot2Cycle5Planter", ""
		, "MSlot2Cycle6Planter", ""
		, "MSlot2Cycle7Planter", ""
		, "MSlot2Cycle8Planter", ""
		, "MSlot2Cycle9Planter", ""
		, "MSlot2Cycle1Field", ""
		, "MSlot2Cycle2Field", ""
		, "MSlot2Cycle3Field", ""
		, "MSlot2Cycle4Field", ""
		, "MSlot2Cycle5Field", ""
		, "MSlot2Cycle6Field", ""
		, "MSlot2Cycle7Field", ""
		, "MSlot2Cycle8Field", ""
		, "MSlot2Cycle9Field", ""
		, "MSlot2Cycle1Glitter", 0
		, "MSlot2Cycle2Glitter", 0
		, "MSlot2Cycle3Glitter", 0
		, "MSlot2Cycle4Glitter", 0
		, "MSlot2Cycle5Glitter", 0
		, "MSlot2Cycle6Glitter", 0
		, "MSlot2Cycle7Glitter", 0
		, "MSlot2Cycle8Glitter", 0
		, "MSlot2Cycle9Glitter", 0
		, "MSlot2Cycle1AutoFull", "Timed"
		, "MSlot2Cycle2AutoFull", "Timed"
		, "MSlot2Cycle3AutoFull", "Timed"
		, "MSlot2Cycle4AutoFull", "Timed"
		, "MSlot2Cycle5AutoFull", "Timed"
		, "MSlot2Cycle6AutoFull", "Timed"
		, "MSlot2Cycle7AutoFull", "Timed"
		, "MSlot2Cycle8AutoFull", "Timed"
		, "MSlot2Cycle9AutoFull", "Timed")

	ManualPlanters["Slot 3"] := Map("MSlot3Cycle1Planter", ""
		, "MSlot3Cycle2Planter", ""
		, "MSlot3Cycle3Planter", ""
		, "MSlot3Cycle4Planter", ""
		, "MSlot3Cycle5Planter", ""
		, "MSlot3Cycle6Planter", ""
		, "MSlot3Cycle7Planter", ""
		, "MSlot3Cycle8Planter", ""
		, "MSlot3Cycle9Planter", ""
		, "MSlot3Cycle1Field", ""
		, "MSlot3Cycle2Field", ""
		, "MSlot3Cycle3Field", ""
		, "MSlot3Cycle4Field", ""
		, "MSlot3Cycle5Field", ""
		, "MSlot3Cycle6Field", ""
		, "MSlot3Cycle7Field", ""
		, "MSlot3Cycle8Field", ""
		, "MSlot3Cycle9Field", ""
		, "MSlot3Cycle1Glitter", 0
		, "MSlot3Cycle2Glitter", 0
		, "MSlot3Cycle3Glitter", 0
		, "MSlot3Cycle4Glitter", 0
		, "MSlot3Cycle5Glitter", 0
		, "MSlot3Cycle6Glitter", 0
		, "MSlot3Cycle7Glitter", 0
		, "MSlot3Cycle8Glitter", 0
		, "MSlot3Cycle9Glitter", 0
		, "MSlot3Cycle1AutoFull", "Timed"
		, "MSlot3Cycle2AutoFull", "Timed"
		, "MSlot3Cycle3AutoFull", "Timed"
		, "MSlot3Cycle4AutoFull", "Timed"
		, "MSlot3Cycle5AutoFull", "Timed"
		, "MSlot3Cycle6AutoFull", "Timed"
		, "MSlot3Cycle7AutoFull", "Timed"
		, "MSlot3Cycle8AutoFull", "Timed"
		, "MSlot3Cycle9AutoFull", "Timed")

	local k, v, i, j
	for k,v in ManualPlanters ; load the default values as globals, will be overwritten if a new value exists when reading
		for i,j in v
			%i% := j

	local inipath := PlanterRules.ManualConfig

	if FileExist(inipath)
		nm_ReadIni(inipath)

	local ini := ""
	for k,v in ManualPlanters ; overwrite any existing .ini with updated one with all new keys and old values
	{
		ini .= "[" k "]`r`n"
		for i in v
			ini .= i "=" %i% "`r`n"
		ini .= "`r`n"
	}
	local file := FileOpen(inipath, "w-d")
	file.Write(ini), file.Close()
}
nm_importManualPlanters()

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; DECLARE GLOBALS AND PREPARE GUI
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
try Hotkey StopHotkey, stop, "On"

if !(OCREngine := OCRInit())
	ExitApp
pToken := Gdip_Startup()
currentWalk := {pid:"", name:""} ; stores "pid" (script process ID) and "name" (pattern/movement name)
PetalCalibCache := {context:"", ready:0, vfX:0.0, vfY:0.0, vrX:0.0, vrY:0.0, vfSign:1, vrSign:1}
PetalPatternOverride := 0

priorityList:=[], defaultPriorityList:=["Night", "Mondo", "Planter", "Bugrun", "Collect", "Quest", "Boost", "GoGather"]
for x in StrSplit(priorityListNumeric)
	priorityList.push(defaultPriorityList[x])

CheckNight:=0
LostPlanters:=""
QuestFields:=""
youDied:=0
GameFrozenCounter:=0
AFBrollingDice:=0
AFBuseGlitter:=0
AFBuseBooster:=0
MacroState:=0 ; 0=stopped, 1=paused, 2=running
resetTime := MacroStartTime:=MacroReloadTime:=nowUnix()
PausedRuntime:=0
FieldGuidDetected:=0
HasPopStar:=0
PopStarActive:=0
PreviousAction:="None"
CurrentAction:="Startup"
FieldNameList := ["Bamboo","Blue Flower","Cactus","Clover","Coconut","Dandelion","Mountain Top","Mushroom","Pepper","Pine Tree","Pineapple","Pumpkin","Rose","Spider","Strawberry","Stump","Sunflower"]
hotbarwhilelist := ["Never","Always","WhileBoosted","At Hive","Gathering","Attacking","Microconverter","Whirligig","Enzymes","GatherStart","Snowflake","Glitter"]
sprinklerImages := ["saturator"]
ReconnectDelay:=0
GatherStartTime := ConvertStartTime := 0
QuestAnt := 0
HiveConfirmed := 0
ShiftLockEnabled := 0
VBStart := 0
VBResults := {
	; status states
	success: "Killed",
	failed: "Failed",
	retry: "Retrying field",
	notfound: "Not Found",
	; detection states
	found: "Found",
	dead: "Dead"
}
VBReasons := {
	inactiveHoney: "Inactive honey",
	youDied: "You Died",
	otherPlayer: "Killed by other player",
	timeout: "Timeout",
	killed: "Killed"
}
CUSTOM_CURSOR := 1
nm_WM_SETCURSOR(*) => CUSTOM_CURSOR

ForceStart := 0
RemoteStart := 0

;ensure Gui will be visible
if (GuiX && GuiY)
{
	Loop (MonitorCount := MonitorGetCount())
	{
		MonitorGetWorkArea A_Index, &MonLeft, &MonTop, &MonRight, &MonBottom
		if(GuiX>MonLeft && GuiX<MonRight && GuiY>MonTop && GuiY<MonBottom)
			break
		if(A_Index=MonitorCount)
			guiX:=guiY:=0
	}
}
else
	guiX:=guiY:=0
BackpackPercent:=BackpackPercentFiltered:=0
ActiveHotkeys:=[]

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; RUN STATUS HANDLER
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
Run
(
'"' exe_path64 '" /script "' A_WorkingDir '\submacros\Status.ahk" '
'"' discordMode '" "' discordCheck '" "' webhook '" "' bottoken '" "' MainChannelCheck '" "' MainChannelID '" "' ReportChannelCheck '" "' ReportChannelID '" '
'"' WebhookEasterEgg '" "' ssCheck '" "' ssDebugging '" "' CriticalSSCheck '" "' AmuletSSCheck '" "' MachineSSCheck '" "' BalloonSSCheck '" "' ViciousSSCheck '" '
'"' DeathSSCheck '" "' PlanterSSCheck '" "' HoneySSCheck '" "' criticalCheck '" "' discordUID '" "' CriticalErrorPingCheck '" "' DisconnectPingCheck '" "' GameFrozenPingCheck '" '
'"' PhantomPingCheck '" "' UnexpectedDeathPingCheck '" "' EmergencyBalloonPingCheck '" "' commandPrefix '" "' NightAnnouncementCheck '" "' NightAnnouncementName '" '
'"' NightAnnouncementPingID '" "' NightAnnouncementWebhook '" "' PrivServer '" "' DebugLogEnabled '" "' MonsterRespawnTime '" "' HoneyUpdateSSCheck '" "' discordUIDCommands '"'
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; GDIP BITMAPS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
bitmaps := Map(), bitmaps.CaseSense := 0
shrine := Map(), shrine.CaseSense := 0
hBitmapsSBT := Map(), hBitmapsSBT.CaseSense := 0
#Include "%A_ScriptDir%\..\nm_image_assets"
#Include "general\bitmaps.ahk"
#Include "gui\bitmaps.ahk"
#Include "beemenu\bitmaps.ahk"
#Include "buffs\bitmaps.ahk"
#Include "convert\bitmaps.ahk"
#Include "collect\bitmaps.ahk"
#Include "kill\bitmaps.ahk"
#Include "boost\bitmaps.ahk"
#Include "inventory\bitmaps.ahk"
#Include "reconnect\bitmaps.ahk"
#Include "fdc\bitmaps.ahk"
#Include "offset\bitmaps.ahk"
#Include "perfstats\bitmaps.ahk"
#Include "gui\blendershrine_bitmaps.ahk"
#Include "sprinkler\bitmaps.ahk"
#Include "stickerstack\bitmaps.ahk"
#Include "stickerprinter\bitmaps.ahk"
#Include "memorymatch\bitmaps.ahk"
#include "reset\bitmaps.ahk"
#include "night\bitmaps.ahk"

(hBitmapsSB := Map()).CaseSense := 0
for x,y in hBitmapsSBT
	hBitmapsSB[x] := Gdip_CreateHBITMAPFromBitmap(y), Gdip_DisposeImage(y)
hBitmapsSB["None"] := 0

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; SYSTEM TRAY
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
TraySetIcon "nm_image_assets\auryn.ico"
A_TrayMenu.Delete()
A_TrayMenu.Add()
A_TrayMenu.Add("Open Logs", (*) => ListLines())
A_TrayMenu.Add("Copy Logs", nm_copyDebugLog)
A_TrayMenu.Add()
A_TrayMenu.Add("Edit Roblox FPS", robloxFPSGui)
A_TrayMenu.Add()
A_TrayMenu.Add("Edit This Script", (*) => Edit())
A_TrayMenu.Add("Suspend Hotkeys", (*) => (A_TrayMenu.ToggleCheck("Suspend Hotkeys"), Suspend()))
A_TrayMenu.Add()
A_TrayMenu.Add("Start Macro", start)
A_TrayMenu.Add("Pause Macro", nm_pause)
A_TrayMenu.Add("Stop Macro", stop)
A_TrayMenu.Add()
A_TrayMenu.Add("Show Timers", timers)
A_TrayMenu.Add()
A_TrayMenu.Add("Close", (*) => ExitApp())
A_TrayMenu.Add()
A_TrayMenu.Default := "Start Macro"

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; GUI SKINNING
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;https://www.autohotkey.com/boards/viewtopic.php?f=6&t=5841&hilit=gui+skin
DllCall(DllCall("GetProcAddress"
		, "Ptr",DllCall("LoadLibrary", "Str",A_WorkingDir "\nm_image_assets\Styles\USkin.dll")
		, "AStr","USkinInit", "Ptr")
	, "Int",0, "Int",0, "AStr",A_WorkingDir "\nm_image_assets\styles\" GuiTheme ".msstyles")
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; DEFAULT ROBLOX TYPE/PATH DETECTION
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
nm_GetRobloxUWPPath()
{
	try {
		loop Reg, "HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\Repository\Packages", "K" {
			if InStr(StrLower(A_LoopRegName),"robloxcorporation") {
				exePath := "C:\Program Files\WindowsApps\" A_LoopRegName "\Windows10Universal.exe"
				if FileExist(exePath)
					return exePath
				exePath := "C:\XboxGames\Roblox\Content\RobloxPlayerBeta.exe"
				if FileExist(exePath)
					return exePath
			}
		}
	}
}
nm_GetRobloxWebPath() => RegRead("HKCR\roblox\shell\open\command")

RobloxTypes := {
	UWP: "UWP Version",
	Bootstrapper: "Bootstrapper (Web)",
	Web: "Web Version",
	Custom: "Custom/Unknown (Web)",
	NotFound: "Not found"
}

nm_DetectRobloxType()
{
	robloxpath := defaultapp := ""

	try robloxpath := nm_GetRobloxWebPath()
	if robloxpath {
		switch {
			case robloxpath ~= "i)[a-z]+strap":
				return RobloxTypes.Bootstrapper
			case InStr(robloxpath, "RobloxPlayerBeta"):
				return RobloxTypes.Web
			case robloxpath:
				return RobloxTypes.Custom
		}
	}

	if nm_GetRobloxUWPPath()
		return RobloxTypes.UWP

	return RobloxTypes.NotFound
}
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; DETECT INCORRECT ROBLOX SETTINGS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
JoinArray(arr, sep := "`n") {
    out := ""
    for i, val in arr
        out .= (i > 1 ? sep : "") val
    return out
}
nm_LocateRobloxSettingsXML(robloxtype)
{
	static localappdata := EnvGet("LOCALAPPDATA")
	try switch robloxtype {
		case RobloxTypes.Custom, RobloxTypes.Web, RobloxTypes.Bootstrapper:
			Loop Files, localappdata "\Roblox\GlobalBasicSettings_*.xml", "F"
				if !InStr(A_LoopFileName, "Studio")
					return A_LoopFileFullPath
		case RobloxTypes.UWP:
			Loop Files, localappdata "\Packages\ROBLOXCORPORATION.ROBLOX_" StrReplace(StrSplit(nm_GetRobloxUWPPath(),"__")[2], "\Windows10Universal.exe") "\LocalState\GlobalBasicSettings_*.xml", "F"
				return A_LoopFileFullPath
			Loop Files, localappdata "\RobloxPCGDK\GlobalBasicSettings_*.xml", "F"
				return A_LoopFileFullPath
	}
}
nm_isHDREnabled(){
    static QDC_ONLY_ACTIVE_PATHS := 0x02, GET_ADVANCED_COLOR_INFO := 9, ADVANCED_COLOR_ENABLED := 0x02
    static PATH_INFO_SIZE := 72, MODE_INFO_SIZE := 64, COLOR_INFO_SIZE := 32
	static TARGET_ID_OFFSET := 28, COLOR_FLAGS_OFFSET := 20, TARGET_ADAPTER_OFFSET := 20

    if DllCall("user32\GetDisplayConfigBufferSizes",
        "UInt", QDC_ONLY_ACTIVE_PATHS,
        "UInt*", &pathCount := 0,
        "UInt*", &modeCount := 0)
        return false

    paths := Buffer(pathCount * PATH_INFO_SIZE)
    modes := Buffer(modeCount * MODE_INFO_SIZE)

    if DllCall("user32\QueryDisplayConfig",
        "UInt", QDC_ONLY_ACTIVE_PATHS,
        "UInt*", &pathCount, "Ptr", paths,
        "UInt*", &modeCount, "Ptr", modes,
        "Ptr", 0)
        return false

    colorInfo := Buffer(COLOR_INFO_SIZE, 0)

    loop pathCount {
        offset := (A_Index - 1) * PATH_INFO_SIZE

        NumPut(
            "UInt", GET_ADVANCED_COLOR_INFO,
            "UInt", COLOR_INFO_SIZE,
            "Int64", NumGet(paths, offset + TARGET_ADAPTER_OFFSET, "Int64"),
            "UInt", NumGet(paths, offset + TARGET_ID_OFFSET, "UInt"),
            colorInfo
        )

        if DllCall("user32\DisplayConfigGetDeviceInfo", "Ptr", colorInfo)
            continue

        if NumGet(colorInfo, COLOR_FLAGS_OFFSET, "UInt") & ADVANCED_COLOR_ENABLED
            return true
    }

    return false
}
nm_DisplayWarning(device, message, setting) {
	ignored := 0
	dialog := Gui("+AlwaysOnTop +Owner" MainGui.Hwnd, device " Warning")
	dialog.SetFont("s9", "Tahoma")
	dialog.Add("Text", "w400", message)
	remember := dialog.Add("CheckBox", "xm y+16 w280 h28", "Do not show again")
	dialog.Add("Button", "x+30 yp w90 h28 Default", "OK").OnEvent("Click", Accept)
	dialog.OnEvent("Close", (*) => dialog.Destroy())
	dialog.OnEvent("Escape", (*) => dialog.Destroy())
	hwnd := dialog.Hwnd
	dialog.Show("AutoSize Center")
	if !WinWaitClose(hwnd,, 60)
		dialog.Destroy()
	return ignored

	Accept(*) {
		if remember.Value {
			if MsgBox("Stop showing the " device " warning on future starts?", "Are you sure?", 0x1034 " T60") != "Yes"
				return
			IniWrite(1, "settings\nm_config.ini", "Settings", setting)
		}
		ignored := 1
		dialog.Destroy()
	}
}

;//todo: add checkProblem() conditions from debug log
nm_MsgBoxIncorrectRobloxSettings()
{
	global IgnoreIncorrectRobloxSettings
	static RecommendedRobloxSettings := Map(
		"Correct", Map(
			"All", Map(
				'"GraphicsQualityLevel">3', "Set Graphics Quality to LOWEST",
				'"PreferredTextSize">1', 'Set Text Size to LOWEST'
			),
			"UWP Version", Map(),
			"Web Version", Map(
				'"ControlMode">1', 'Turn ON Shift Lock'
			)
		),
		"Incorrect", Map(
			"All", Map(
				'"CameraYInverted">true', 'Turn OFF Inverted Camera',
				'"OnScreenProfilerEnabled">true', 'Turn OFF Microprofiler',
				'"ComputerCameraMovementMode">2', 'Set Camera Mode to CLASSIC',
				'"ComputerMovementMode">2', 'Set Movement Mode to KEYBOARD',
				'"GraphicsQualityLevel">0', "Switch to MANUAL Graphics"
			),
			"UWP Version", Map(
				'"Fullscreen">true', 'Turn OFF Fullscreen',
				'"ControlMode">1', 'Turn OFF Shift Lock'
			),
			"Web Version", Map()
		)
	)

	GuiClose(*){
		if (IsSet(IncSettingsGui) && IsObject(AFBGIncSettingsGuiui))
			IncSettingsGui.Destroy(), IncSettingsGui := ""
	}
	GuiClose()
	if IgnoreIncorrectRobloxSettings
		return 0
	robloxtype := nm_DetectRobloxType()
	xmlpath := nm_LocateRobloxSettingsXML(robloxtype)
	if !xmlpath
		return 0
	xml := FileRead(xmlpath)
	recommendations := []
	for tier, tiermap in RecommendedRobloxSettings {
		for platform, platformmap in tiermap {
			if platform = "All" || platform = robloxtype || (platform = "Web Version" && robloxtype != RobloxTypes.UWP)
				for xmltext, recommendation in platformmap {
					if tier = "Incorrect" && InStr(xml, xmltext)
						recommendations.Push("- " recommendation)
					else if tier = "Correct" && !InStr(xml, xmltext)
						recommendations.Push("- " recommendation)
				}
		}
	}
	if recommendations.Length {
		rectext := JoinArray(recommendations, "`n")
		IncSettingsGui := Gui("+AlwaysOnTop +Owner" MainGui.Hwnd, "Incorrect Roblox Settings Detected")
		IncSettingsGui.SetFont("s9", "Tahoma")
		IncSettingsGui.OnEvent("Close", (*) => GuiClose())
		IncSettingsGui.SetFont("Bold s10 c" (robloxtype = RobloxTypes.NotFound || robloxtype = RobloxTypes.UWP ? "Red" : "0a7e00"), "Tahoma")
		IncSettingsGui.Add("Text", "x10 y10 w400 +Center", "Default Roblox Installation: " robloxtype)
		IncSettingsGui.SetFont("s9 cDefault", "Tahoma")
		IncSettingsGui.Add("Text", "x10 y40 w400 +BackgroundTrans", "The detected Roblox installation might have incorrect settings, please do these:")
		IncSettingsGui.SetFont("s9 cRed", "Tahoma")
		IncSettingsGui.Add("Text", "x10 y70 w400 r" recommendations.Length " +BackgroundTrans", rectext)
		IncSettingsGui.SetFont("s8 cDefault", "Tahoma")
		IncSettingsGui.Add("Text", "x10 y" (80 + 14 * recommendations.Length) " w400 +BackgroundTrans", "You can safely ignore this message if you have already changed them.")
		IncSettingsGui.SetFont("s9", "Tahoma")
		IncSettingsGui.Add("CheckBox", "x10 y" (110 + 14 * recommendations.Length) " w200 vIncorrectSettingsCheckbox", "Do not show again")
		IncSettingsGui.SetFont("s9 cDefault Norm", "Tahoma")
		IncSettingsGui.Add("Button", "x320 y" (110 + 14 * recommendations.Length) " w90 h28 Default", "OK").OnEvent("Click"
		, (*) => (
			IncSettingsGui["IncorrectSettingsCheckbox"].Value
				? (MsgBox("You ticked the 'Do not show again' checkbox, which means you won't get any warning messages about incorrect Roblox settings anymore. Are you sure that you want to do this?", "Are you sure?", 0x1034) = "Yes"
					? (IniWrite((IgnoreIncorrectRobloxSettings := 1), "settings\nm_config.ini", "Settings", "IgnoreIncorrectRobloxSettings"), IncSettingsGui.Destroy())
					: "")
				: (IncSettingsGui.Destroy(), IgnoreIncorrectRobloxSettings := 1) ; disable for this session
		))
		IncSettingsGui.Show("AutoSize Center")
		return 1
	}
	return 0
}
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; AUTO-UPDATE
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
nm_ForkVersion()
{
	try
	{
		if RegExMatch(FileRead(A_WorkingDir "\version.txt"), "\d+\.\d+\.\d+", &found)
			return found[0]
	}
	return "0.0.0"
}
nm_CheckForUpdate(manual := 0)
{
	try AsyncHttpRequest("GET", "https://raw.githubusercontent.com/" UpdateRepo "/" UpdateBranch "/version.txt?t=" nowUnix(), (req) => nm_AutoUpdateHandler(req, manual))
	catch
		if manual
			MsgBox "Unable to check for updates!`nCheck your internet connection and try again.", "Baddie Mon Update", 0x40030 " T30"
}
nm_AutoUpdateHandler(req, manual := 0)
{
	global
	static linkShown := 0
	local newest

	if (req.readyState != 4)
		return

	if ((req.status != 200) || !RegExMatch(req.responseText, "^\s*(\d+\.\d+\.\d+)\s*$", &newest))
	{
		if manual
			MsgBox "Unable to check for updates!`nCheck your internet connection and try again.", "Baddie Mon Update", 0x40030 " T30"
		return
	}

	LatestVer := newest[1]
	if (VerCompare(ForkVersion, LatestVer) >= 0)
	{
		if manual
			MsgBox "You are up to date! (v" ForkVersion ")", "Baddie Mon Update", 0x40040 " T30"
		return
	}

	if !linkShown
	{
		linkShown := 1
		MainGui["ImageUpdateLink"].Visible := 1
		VersionWidth += 16
		MainGui["VersionText"].Move(494 - VersionWidth), MainGui["VersionText"].Redraw()
		MainGui["ImageGitHubLink"].Move(494 - VersionWidth - 23), MainGui["ImageGitHubLink"].Redraw()
		MainGui["ImageDiscordLink"].Move(494 - VersionWidth - 48), MainGui["ImageDiscordLink"].Redraw()
		try MainGui["SecretButton"].Move(494-VersionWidth-104), MainGui["SecretButton"].Redraw()
	}

	if (manual || (LatestVer != IgnoreUpdateVersion))
		nm_AutoUpdateGUI()
}
nm_AutoUpdateGUI(*)
{
	global
	local posW, hBM, UpdateText, GuiCtrl
	GuiClose(*){
		if (IsSet(UpdateGui) && IsObject(UpdateGui))
			UpdateGui.Destroy(), UpdateGui := ""
	}
	GuiClose()
	UpdateGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MainGui.Hwnd, "Baddie Mon Update")
	UpdateGui.OnEvent("Close", GuiClose), UpdateGui.OnEvent("Escape", GuiClose)
	UpdateGui.SetFont("s9 cDefault Norm", "Tahoma")
	UpdateText := UpdateGui.Add("Text", "x20 w260 +Center +BackgroundTrans", "A newer version of Baddie Mon was found!`nDo you want to update now?")

	posW := TextExtent("Baddie Mon v" ForkVersion " ⮕ v" LatestVer, UpdateText)
	UpdateGui.Add("Text", "x" 149-posW//2 " y40 +BackgroundTrans", "Baddie Mon v" ForkVersion " ⮕ ")
	UpdateGui.Add("Text", "x+0 yp +c379e37 +BackgroundTrans", "v" LatestVer)

	posW := TextExtent(UpdateName, UpdateText)
	UpdateGui.Add("Text", "x" 150-posW//2 " y54 +BackgroundTrans", UpdateName)

	hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["githubgui"]), UpdateGui.Add("Picture", "x76 y+1 w16 h16 +BackgroundTrans", "HBITMAP:*" hBM).OnEvent("Click", GitHubReleaseLink), DllCall("DeleteObject", "ptr", hBM)
	UpdateGui.Add("Text", "x+4 yp+1 c0046ee +BackgroundTrans", "Patch Notes && Updates").OnEvent("Click", GitHubReleaseLink)

	UpdateGui.SetFont("s8 w700")
	local MajorUpdate := (StrSplit(ForkVersion, ".")[1] < StrSplit(LatestVer, ".")[1])
	UpdateGui.Add("GroupBox", "x50 y+4 w200 h" (MajorUpdate ? 74 : 50), "Options")
	UpdateGui.SetFont("Norm")
	UpdateGui.Add("CheckBox", "xp+8 yp+16 Checked vCopySettings", "Copy Settings")
	UpdateGui.Add("CheckBox", "xp+92 yp vCopyPatterns Checked" (!MajorUpdate) " Disabled" MajorUpdate, "Copy Patterns")
	UpdateGui.Add("CheckBox", "xp-92 yp+16 vCopyPaths Checked" (!MajorUpdate) " Disabled" MajorUpdate, "Copy Paths")
	UpdateGui.Add("CheckBox", "xp+92 yp vDeleteOld", "Delete v" ForkVersion)
	if MajorUpdate
		UpdateGui.Add("Button", "x60 y+5 w180 h18", "Why are some options disabled?").OnEvent("Click", nm_MajorUpdateHelp)

	UpdateGui.SetFont("s9")
	UpdateGui.Add("Button", "x8 y+12 w92 h26", "Never").OnEvent("Click", nm_NeverButton)
	UpdateGui.Add("Button", "xp+96 yp wp hp vDismissButton", "Dismiss (120)").OnEvent("Click", nm_DismissButton)
	SetTimer nm_DismissLabel, -1000

	UpdateGui.SetFont("Bold")
	(GuiCtrl := UpdateGui.Add("Button", "xp+96 yp wp hp", "Update")).OnEvent("Click", nm_UpdateButton)
	UpdateGui.Show("w290 h168")
	GuiCtrl.Focus()
	WinWaitClose "ahk_id " UpdateGui.Hwnd, , 125
	GuiClose()
}
nm_DismissLabel()
{
	static countdown := unset
	global UpdateGUI
	if !IsSet(countdown)
		countdown := 120

	if UpdateGui {
		if (--countdown <= 0) {
			countdown := unset
			UpdateGui.Destroy()
		} else {
			UpdateGui["DismissButton"].Text := "Dismiss (" countdown ")"
			SetTimer nm_DismissLabel, -1000
		}
	}
	else
		countdown := unset
}
nm_DismissButton(*)
{
	global UpdateGui
	UpdateGui.Destroy(), UpdateGui := ""
}
nm_NeverButton(*)
{
	global UpdateGui
	if (MsgBox(
	(
	"Are you sure you want to disable prompts for v" LatestVer "?
	You can still update manually, or by clicking the red symbol in the bottom right corner of the GUI."
	), "Disable Automatic Update", 0x1044 " Owner" UpdateGui.Hwnd) = "Yes")
	{
		IniWrite (IgnoreUpdateVersion := LatestVer), "settings\nm_config.ini", "Settings", "IgnoreUpdateVersion"
		UpdateGui.Destroy(), UpdateGui := ""
	}
}
nm_UpdateButton(*)
{
	global UpdateGui
	url := "https://github.com/" UpdateRepo "/archive/refs/heads/" UpdateBranch ".zip"
	olddir := A_WorkingDir
	CopySettings := UpdateGui["CopySettings"].Value
	CopyPatterns := UpdateGui["CopyPatterns"].Value
	CopyPaths := UpdateGui["CopyPaths"].Value
	DeleteOld := UpdateGui["DeleteOld"].Value
	UpdateGui.Destroy(), UpdateGui := ""

	Run '"' A_WorkingDir '\submacros\update.bat" "' url '" "' olddir '" "' CopySettings '" "' CopyPatterns '" "' CopyPaths '" "' DeleteOld '" "' UpdateName '-v' LatestVer '"'
	ExitApp
}
nm_MajorUpdateHelp(*)
{
	MsgBox "v" ForkVersion " to v" LatestVer " is a major version update.`n`n"
	. "This means that backward compatibility of Paths and Patterns cannot be guaranteed, so they cannot be automatically copied.`n"
	. "However, your Settings are guaranteed to be transferable to any new version, so that option remains enabled.`n`n"
	. "For more information, you can review the convention at https://semver.org/", "Major Update", 0x1040
}

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; CREATE GUI
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
OnExit(GetOut)
MainGui := Gui((AlwaysOnTop ? "+AlwaysOnTop " : "") "+Border +OwnDialogs", "Natro Macro (Loading 0%)")
WinSetTransparent 255-floor(GuiTransparency*2.55), MainGui
MainGui.Show("x" GuiX " y" GuiY " w490 h275")
SetLoadingProgress(percent) => MainGui.Title := "Natro Macro (Loading " Round(percent) "%)"
MainGui.OnEvent("Close", (*) => ExitApp())
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.SetFont("w700")
MainGui.Add("Text", "x5 y241 w80 -Wrap +BackgroundTrans", "Current Field:")
MainGui.Add("Text", "x177 y241 w30 +BackgroundTrans", "Status:")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("Button", "x82 y240 w10 h15 vcurrentFieldUp Disabled", "<").OnEvent("Click", nm_currentFieldUp)
MainGui.Add("Button", "x165 y240 w10 h15 vcurrentFieldDown Disabled", ">").OnEvent("Click", nm_currentFieldDown)
MainGui.Add("Text", "x92 y240 w73 +center +BackgroundTrans +border vCurrentField", CurrentField:=FieldName%CurrentFieldNum%)
MainGui.Add("Text", "x220 y240 w275 +BackgroundTrans +border vstate", "Startup: UI")

; version label and links
(GuiCtrl := MainGui.Add("Text", "x435 y264 vVersionText", "Rays.v" versionID)).OnEvent("Click", nm_showAdvancedSettings), GuiCtrl.Move(494 - (VersionWidth := TextExtent("Rays.v" VersionID, GuiCtrl)))
hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["warninggui"])
MainGui.Add("Picture", "+BackgroundTrans x482 y264 w14 h14 Hidden vImageUpdateLink", "HBITMAP:*" hBM).OnEvent("Click", nm_AutoUpdateGUI)
DllCall("DeleteObject", "Ptr", hBM)
hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["githubgui"])
MainGui.Add("Picture", "+BackgroundTrans x" 494-VersionWidth-23 " y262 w18 h18 vImageGitHubLink", "HBITMAP:*" hBM)
DllCall("DeleteObject", "Ptr", hBM)
pBM := Gdip_BitmapConvertGray(bitmaps["discordgui"]), hBM := Gdip_CreateHBITMAPFromBitmap(pBM)
MainGui.Add("Picture", "+BackgroundTrans x" 494-VersionWidth-48 " y263 w21 h16 vImageDiscordLink", "HBITMAP:*" hBM)
Gdip_DisposeImage(pBM), DllCall("DeleteObject", "Ptr", hBM)

; control buttons
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("Button", "x5 y260 w65 h20 -Wrap Disabled vStartButton", " Start (" StartHotkey ")").OnEvent("Click", nm_StartButton)
MainGui.Add("Button", "x75 y260 w65 h20 -Wrap Disabled vPauseButton", " Pause (" PauseHotkey ")").OnEvent("Click", nm_PauseButton)
MainGui.Add("Button", "x145 y260 w65 h20 -Wrap Disabled vStopButton", " Stop (" StopHotkey ")").OnEvent("Click", nm_StopButton)
MainGui.Add("Button", "x215 y260 w65 h20 -Wrap Disabled vPresetGUI", " Preset").OnEvent("Click", nm_PresetGUI)
for k,v in ["PMondoGuid","PMondoGuidComplete","PFieldGuidExtend","PFieldGuidExtendMins","PFieldBoostExtend","PPopStarExtend"]
	%v%:=0
#include "*i %A_ScriptDir%\..\settings\personal.ahk"

; add tabs
TabArr := ["Gather","Collect/Kill","Boost","Quests","Planters","Status","Settings","Misc","Credits", "Extensions"], (BuffDetectReset = 1) && TabArr.Push("Advanced")
(TabCtrl := MainGui.Add("Tab", "x0 y-1 w500 h240 -Wrap", TabArr)).OnEvent("Change", (*) => TabCtrl.Focus())
SendMessage 0x1331, 0, 20, , TabCtrl ; set minimum tab width
; check for update
nm_CheckForUpdate()
; open Timers
if (TimersOpen = 1)
	run '"' exe_path32 '" /script "' A_WorkingDir '\submacros\PlanterTimers.ahk"'

; GATHER TAB
; ------------------------
TabCtrl.UseTab("Gather") ; not needed since TabCtrl creation defaults to using first tab, but specified for readability
MainGui.SetFont("w700 Underline")
MainGui.Add("Text", "x0 y25 w126 +center +BackgroundTrans", "Gathering")
MainGui.Add("Text", "x126 y25 w133 +center +BackgroundTrans", "Pattern")
MainGui.SetFont("Norm")
(GuiCtrl := MainGui.Add("CheckBox", "x263 y25 w65 h14 vGatherBlooms Checked" GatherBlooms, "Blooms")).Section := "Gather", GuiCtrl.OnEvent("Click", nm_saveConfig)
MainGui.SetFont("w700 Underline")
MainGui.Add("Text", "x331 y25 w83 +center +BackgroundTrans", "Until")
MainGui.Add("Text", "x414 y25 w86 +center +BackgroundTrans", "Sprinkler")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("Text", "x2 y39 w124 +center +BackgroundTrans", "Field Rotation")
MainGui.Add("Text", "x126 y25 w1 h206 0x7") ; 0x7 = SS_BLACKFRAME - faster drawing of lines since no text rendered
MainGui.Add("Text", "x130 y39 w112 +center +BackgroundTrans", "Pattern Shape")
MainGui.Add("Text", "x253 y39 w100 +BackgroundTrans", "Length")
MainGui.Add("Text", "x295 y39 w100 +BackgroundTrans", "Width")
MainGui.Add("Text", "x331 y25 w1 h206 0x7")
MainGui.Add("Text", "x342 y39 w100 +BackgroundTrans", "Mins")
MainGui.Add("Text", "x376 y39 w100 +BackgroundTrans", "Pack%")
MainGui.Add("Text", "x412 y25 w1 h206 0x7")
MainGui.Add("Text", "x423 y39 w100 +BackgroundTrans", "Start Location")
MainGui.Add("Text", "x5 y53 w492 h2 0x7")
MainGui.Add("Text", "xp y115 wp h1 0x7")
MainGui.Add("Text", "xp yp+60 wp h1 0x7")
MainGui.Add("Text", "xp yp+60 wp h1 0x7")
MainGui.SetFont("w700")
MainGui.Add("Text", "x4 y61 w10 +BackgroundTrans", "1:")
MainGui.Add("Text", "xp yp+60 wp +BackgroundTrans", "2:")
MainGui.Add("Text", "xp yp+60 wp +BackgroundTrans", "3:")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")

(GuiCtrl := MainGui.Add("DropDownList", "x18 y57 w106 Disabled vFieldName1", FieldNameList)).Text := FieldName1, GuiCtrl.OnEvent("Change", nm_FieldSelect1)
SetLoadingProgress(3)
(GuiCtrl := MainGui.Add("DropDownList", "xp yp+60 wp Disabled vFieldName2", ["None"])).Add(FieldNameList), GuiCtrl.Text := FieldName2, GuiCtrl.OnEvent("Change", nm_FieldSelect2)
SetLoadingProgress(6)
(GuiCtrl := MainGui.Add("DropDownList", "xp yp+60 wp Disabled vFieldName3", ["None"])).Add(FieldNameList), GuiCtrl.Text := FieldName3, GuiCtrl.OnEvent("Change", nm_FieldSelect3)
SetLoadingProgress(9)

hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["savefielddisabled"])
MainGui.Add("Picture", "x2 y86 w18 h18 Disabled vSaveFieldDefault1", "HBITMAP:*" hBM).OnEvent("Click", nm_SaveFieldDefault)
MainGui.Add("Picture", "xp yp+60 wp hp Disabled vSaveFieldDefault2", "HBITMAP:*" hBM).OnEvent("Click", nm_SaveFieldDefault)
MainGui.Add("Picture", "xp yp+60 wp hp Disabled vSaveFieldDefault3", "HBITMAP:*" hBM).OnEvent("Click", nm_SaveFieldDefault)
DllCall("DeleteObject", "ptr", hBM)

(GuiCtrl := MainGui.Add("CheckBox", "x65 y83 w50 +Center Disabled vFieldDriftCheck1 Checked" FieldDriftCheck1, "Drift`nComp")).Section := "Gather", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+60 wp +Center Disabled vFieldDriftCheck2 Checked" FieldDriftCheck2, "Drift`nComp")).Section := "Gather", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+60 wp +Center Disabled vFieldDriftCheck3 Checked" FieldDriftCheck3, "Drift`nComp")).Section := "Gather", GuiCtrl.OnEvent("Click", nm_saveConfig)

MainGui.Add("Button", "x115 y89 w9 h14 Disabled vFDCHelp1", "?").OnEvent("Click", nm_FDCHelp)
MainGui.Add("Button", "xp yp+60 w9 h14 Disabled vFDCHelp2", "?").OnEvent("Click", nm_FDCHelp)
MainGui.Add("Button", "xp yp+60 w9 h14 Disabled vFDCHelp3", "?").OnEvent("Click", nm_FDCHelp)

MainGui.Add("Button", "x22 y82 h14 w40 Disabled vCopyGather1", "Copy").OnEvent("Click", nm_CopyGatherSettings)
MainGui.Add("Button", "xp yp+15 hp wp Disabled vPasteGather1", "Paste").OnEvent("Click", nm_PasteGatherSettings)
MainGui.Add("Button", "xp yp+45 hp wp Disabled vCopyGather2", "Copy").OnEvent("Click", nm_CopyGatherSettings)
MainGui.Add("Button", "xp yp+15 hp wp Disabled vPasteGather2", "Paste").OnEvent("Click", nm_PasteGatherSettings)
MainGui.Add("Button", "xp yp+45 hp wp Disabled vCopyGather3", "Copy").OnEvent("Click", nm_CopyGatherSettings)
MainGui.Add("Button", "xp yp+15 hp wp Disabled vPasteGather3", "Paste").OnEvent("Click", nm_PasteGatherSettings)

(GuiCtrl := MainGui.Add("DropDownList", "x129 y57 w112 Disabled vFieldPattern1", patternlist)).Text := FieldPattern1
GuiCtrl.Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig), SetLoadingProgress(12)
(GuiCtrl := MainGui.Add("DropDownList", "xp yp+60 wp Disabled vFieldPattern2", patternlist)).Text := FieldPattern2
GuiCtrl.Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig), SetLoadingProgress(15)
(GuiCtrl := MainGui.Add("DropDownList", "xp yp+60 wp Disabled vFieldPattern3", patternlist)).Text := FieldPattern3
GuiCtrl.Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig), SetLoadingProgress(18)

FieldPatternSizeArr := Map("XS",1, "S",2, "M",3, "L",4, "XL",5)
MainGui.Add("Text", "x254 y60 h16 w12 0x201 +Center +BackgroundTrans vFieldPatternSize1", FieldPatternSize1)
MainGui.Add("UpDown", "xp+14 yp h16 -16 Range1-5 Disabled vFieldPatternSize1UpDown", FieldPatternSizeArr[FieldPatternSize1]).OnEvent("Change", nm_FieldPatternSize)
MainGui.Add("Text", "x254 yp+60 h16 w12 0x201 +Center +BackgroundTrans vFieldPatternSize2", FieldPatternSize2)
MainGui.Add("UpDown", "xp+14 yp h16 -16 Range1-5 Disabled vFieldPatternSize2UpDown", FieldPatternSizeArr[FieldPatternSize2]).OnEvent("Change", nm_FieldPatternSize)
MainGui.Add("Text", "x254 yp+60 h16 w12 0x201 +Center +BackgroundTrans vFieldPatternSize3", FieldPatternSize3)
MainGui.Add("UpDown", "xp+14 yp h16 -16 Range1-5 Disabled vFieldPatternSize3UpDown", FieldPatternSizeArr[FieldPatternSize3]).OnEvent("Change", nm_FieldPatternSize)

MainGui.Add("Text", "x294 y60 w28 h16 0x201 +Center")
(GuiCtrl := MainGui.Add("UpDown", "Range1-9 Disabled vFieldPatternReps1", FieldPatternReps1)).Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig)
MainGui.Add("Text", "xp yp+60 wp h16 0x201 +Center")
(GuiCtrl := MainGui.Add("UpDown", "Range1-9 Disabled vFieldPatternReps2", FieldPatternReps2)).Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig)
MainGui.Add("Text", "xp yp+60 wp h16 0x201 +Center")
(GuiCtrl := MainGui.Add("UpDown", "Range1-9 Disabled vFieldPatternReps3", FieldPatternReps3)).Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig)

(GuiCtrl := MainGui.Add("CheckBox", "x129 y82 Disabled vFieldPatternShift1 Checked" FieldPatternShift1, "Gather w/Shift-Lock")).Section := "Gather", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+60 Disabled vFieldPatternShift2 Checked" FieldPatternShift2, "Gather w/Shift-Lock")).Section := "Gather", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+60 Disabled vFieldPatternShift3 Checked" FieldPatternShift3, "Gather w/Shift-Lock")).Section := "Gather", GuiCtrl.OnEvent("Click", nm_saveConfig)

MainGui.Add("Text", "x132 y97", "Invert:")
MainGui.Add("Text", "xp yp+60", "Invert:")
MainGui.Add("Text", "xp yp+60", "Invert:")
(GuiCtrl := MainGui.Add("CheckBox", "x171 y97 Disabled vFieldPatternInvertFB1 Checked" FieldPatternInvertFB1, "F/B")).Section := "Gather", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+60 Disabled vFieldPatternInvertFB2 Checked" FieldPatternInvertFB2, "F/B")).Section := "Gather", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+60 Disabled vFieldPatternInvertFB3 Checked" FieldPatternInvertFB3, "F/B")).Section := "Gather", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "x208 y97 Disabled vFieldPatternInvertLR1 Checked" FieldPatternInvertLR1, "L/R")).Section := "Gather", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+60 Disabled vFieldPatternInvertLR2 Checked" FieldPatternInvertLR2, "L/R")).Section := "Gather", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+60 Disabled vFieldPatternInvertLR3 Checked" FieldPatternInvertLR3, "L/R")).Section := "Gather", GuiCtrl.OnEvent("Click", nm_saveConfig)
SetLoadingProgress(22)

MainGui.Add("Text", "x251 y79 +BackgroundTrans +Center", "Rotate Camera:")
MainGui.Add("Text", "xp yp+60 +BackgroundTrans +Center", "Rotate Camera:")
MainGui.Add("Text", "xp yp+60 +BackgroundTrans +Center", "Rotate Camera:")
MainGui.Add("Text", "x258 y96 w31 +Center +BackgroundTrans vFieldRotateDirection1", FieldRotateDirection1)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 Disabled vFRD1Left", "<").OnEvent("Click", nm_FieldRotateDirection)
MainGui.Add("Button", "xp+42 yp w12 h16 Disabled vFRD1Right", ">").OnEvent("Click", nm_FieldRotateDirection)
MainGui.Add("Text", "x258 yp+61 w31 +Center +BackgroundTrans vFieldRotateDirection2", FieldRotateDirection2)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 Disabled vFRD2Left", "<").OnEvent("Click", nm_FieldRotateDirection)
MainGui.Add("Button", "xp+42 yp w12 h16 Disabled vFRD2Right", ">").OnEvent("Click", nm_FieldRotateDirection)
MainGui.Add("Text", "x258 yp+61 w31 +Center +BackgroundTrans vFieldRotateDirection3", FieldRotateDirection3)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 Disabled vFRD3Left", "<").OnEvent("Click", nm_FieldRotateDirection)
MainGui.Add("Button", "xp+42 yp w12 h16 Disabled vFRD3Right", ">").OnEvent("Click", nm_FieldRotateDirection)

MainGui.Add("Text", "x301 y95 w28 h16 0x201 +Center")
(GuiCtrl := MainGui.Add("UpDown", "Range1-4 Disabled vFieldRotateTimes1", FieldRotateTimes1)).Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig)
MainGui.Add("Text", "xp yp+60 wp h16 0x201 +Center")
(GuiCtrl := MainGui.Add("UpDown", "Range1-4 Disabled vFieldRotateTimes2", FieldRotateTimes2)).Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig)
MainGui.Add("Text", "xp yp+60 wp h16 0x201 +Center")
(GuiCtrl := MainGui.Add("UpDown", "Range1-4 Disabled vFieldRotateTimes3", FieldRotateTimes3)).Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig)

(GuiCtrl := MainGui.Add("Edit", "x334 y58 w36 h20 limit4 number Disabled vFieldUntilMins1", ValidateInt(&FieldUntilMins1, 10))).Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig)
(GuiCtrl := MainGui.Add("Edit", "xp yp+60 wp h20 limit4 number Disabled vFieldUntilMins2", ValidateInt(&FieldUntilMins2, 10))).Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig)
(GuiCtrl := MainGui.Add("Edit", "xp yp+60 wp h20 limit4 number Disabled vFieldUntilMins3", ValidateInt(&FieldUntilMins3, 10))).Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig)

MainGui.Add("Text", "x375 y60 h16 w16 0x201 +Center +BackgroundTrans vFieldUntilPack1", FieldUntilPack1)
MainGui.Add("UpDown", "xp+18 yp h16 -16 Range1-20 Disabled vFieldUntilPack1UpDown", FieldUntilPack1//5).OnEvent("Change", nm_FieldUntilPack)
MainGui.Add("Text", "x375 yp+60 h16 w16 0x201 +Center +BackgroundTrans vFieldUntilPack2", FieldUntilPack2)
MainGui.Add("UpDown", "xp+18 yp h16 -16 Range1-20 Disabled vFieldUntilPack2UpDown", FieldUntilPack2//5).OnEvent("Change", nm_FieldUntilPack)
MainGui.Add("Text", "x375 yp+60 h16 w16 0x201 +Center +BackgroundTrans vFieldUntilPack3", FieldUntilPack3)
MainGui.Add("UpDown", "xp+18 yp h16 -16 Range1-20 Disabled vFieldUntilPack3UpDown", FieldUntilPack3//5).OnEvent("Change", nm_FieldUntilPack)
SetLoadingProgress(24)

MainGui.Add("Text", "x327 y79 w93 +BackgroundTrans +Center", "To Hive By:")
MainGui.Add("Text", "xp yp+60 wp +BackgroundTrans +Center", "To Hive By:")
MainGui.Add("Text", "xp yp+60 wp +BackgroundTrans +Center", "To Hive By:")
MainGui.Add("Text", "x356 y96 w33 +Center +BackgroundTrans vFieldReturnType1", FieldReturnType1)
MainGui.Add("Button", "xp-16 yp-1 w12 h16 Disabled vFRT1Left", "<").OnEvent("Click", nm_FieldReturnType)
MainGui.Add("Button", "xp+52 yp w12 h16 Disabled vFRT1Right", ">").OnEvent("Click", nm_FieldReturnType)
MainGui.Add("Text", "x356 yp+61 w33 +Center +BackgroundTrans vFieldReturnType2", FieldReturnType2)
MainGui.Add("Button", "xp-16 yp-1 w12 h16 Disabled vFRT2Left", "<").OnEvent("Click", nm_FieldReturnType)
MainGui.Add("Button", "xp+52 yp w12 h16 Disabled vFRT2Right", ">").OnEvent("Click", nm_FieldReturnType)
MainGui.Add("Text", "x356 yp+61 w33 +Center +BackgroundTrans vFieldReturnType3", FieldReturnType3)
MainGui.Add("Button", "xp-16 yp-1 w12 h16 Disabled vFRT3Left", "<").OnEvent("Click", nm_FieldReturnType)
MainGui.Add("Button", "xp+52 yp w12 h16 Disabled vFRT3Right", ">").OnEvent("Click", nm_FieldReturnType)

MainGui.Add("Text", "x427 y61 w60 +Center +BackgroundTrans vFieldSprinklerLoc1", FieldSprinklerLoc1)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 Disabled vFSL1Left", "<").OnEvent("Click", nm_FieldSprinklerLoc)
MainGui.Add("Button", "xp+71 yp w12 h16 Disabled vFSL1Right", ">").OnEvent("Click", nm_FieldSprinklerLoc)
MainGui.Add("Text", "x427 yp+61 w60 +Center +BackgroundTrans vFieldSprinklerLoc2", FieldSprinklerLoc2)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 Disabled vFSL2Left", "<").OnEvent("Click", nm_FieldSprinklerLoc)
MainGui.Add("Button", "xp+71 yp w12 h16 Disabled vFSL2Right", ">").OnEvent("Click", nm_FieldSprinklerLoc)
MainGui.Add("Text", "x427 yp+61 w60 +Center +BackgroundTrans vFieldSprinklerLoc3", FieldSprinklerLoc3)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 Disabled vFSL3Left", "<").OnEvent("Click", nm_FieldSprinklerLoc)
MainGui.Add("Button", "xp+71 yp w12 h16 Disabled vFSL3Right", ">").OnEvent("Click", nm_FieldSprinklerLoc)

MainGui.Add("Text", "x415 y79 w86 +BackgroundTrans +Center", "Distance:")
MainGui.Add("Text", "xp yp+60 wp +BackgroundTrans +Center", "Distance:")
MainGui.Add("Text", "xp yp+60 wp +BackgroundTrans +Center", "Distance:")
MainGui.Add("Text", "x440 y95 w32 h16 0x201 +Center")
(GuiCtrl := MainGui.Add("UpDown", "Range1-10 Disabled vFieldSprinklerDist1", FieldSprinklerDist1)).Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig)
MainGui.Add("Text", "xp yp+60 wp h16 0x201 +Center")
(GuiCtrl := MainGui.Add("UpDown", "Range1-10 Disabled vFieldSprinklerDist2", FieldSprinklerDist2)).Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig)
MainGui.Add("Text", "xp yp+60 wp h16 0x201 +Center")
(GuiCtrl := MainGui.Add("UpDown", "Range1-10 Disabled vFieldSprinklerDist3", FieldSprinklerDist3)).Section := "Gather", GuiCtrl.OnEvent("Change", nm_saveConfig)
SetLoadingProgress(26)

; CREDITS TAB
; ------------------------
TabCtrl.UseTab("Credits")
MainGui.Add("Picture", "+BackgroundTrans vContributorsDevImage x5 y24 AltSubmit")
MainGui.Add("Picture", "+BackgroundTrans vContributorsImage x253 y24 AltSubmit")

MainGui.SetFont("w700")
MainGui.Add("Text", "x15 y28 w225 +wrap +backgroundtrans cWhite", "Development")
MainGui.Add("Text", "x261 y28 w225 +wrap +backgroundtrans cWhite", "Supporters")

MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("Text", "x18 y43 w225 +wrap +backgroundtrans cWhite", "Special Thanks to the developers and testers!`nClick the names to view their Discord profiles!")
MainGui.Add("Text", "x264 y43 w180 +wrap +backgroundtrans cWhite", "Thank you for your donations and contributions to this project!")

MainGui.Add("Button", "x440 y46 w18 h18 vContributorsLeft Disabled", "<").OnEvent("Click", nm_ContributorsPageButton)
MainGui.Add("Button", "x464 y46 w18 h18 vContributorsRight Disabled", ">").OnEvent("Click", nm_ContributorsPageButton)

try AsyncHttpRequest("GET", "https://raw.githubusercontent.com/NatroTeam/.github/main/data/contributors.txt", nm_ContributorsHandler
, Map("accept", "application/vnd.github.v3.raw", "X-GitHub-Api-Version", "2022-11-28"))
SetLoadingProgress(27)

; MISC TAB
; ------------------------
TabCtrl.UseTab("Misc")
MainGui.SetFont("w700")
MainGui.Add("GroupBox", "x5 y24 w160 h144", "Hive Tools")
MainGui.Add("GroupBox", "x5 y168 w160 h62", "Other Tools")
MainGui.Add("GroupBox", "x170 y24 w160 h62", "Calculators")
MainGui.Add("GroupBox", "x170 y106 w160 h62", "Roblox FPS Editor")
MainGui.Add("GroupBox", "x170 y168 w160 h62 vAutoClickerButton", "AutoClicker (" AutoClickerHotkey ")")
MainGui.Add("GroupBox", "x335 y24 w160 h84", "Macro Tools")
MainGui.Add("GroupBox", "x335 y108 w160 h60", "Discord Tools")
MainGui.Add("GroupBox", "x335 y168 w160 h62", "Bugs and Suggestions")
MainGui.SetFont("s9 cDefault Norm", "Tahoma")
;hive tools
MainGui.Add("Button", "x10 y40 w150 h40 vBasicEggHatcherButton Disabled", "Gifted Basic Bee`nAuto-Hatcher").OnEvent("Click", nm_BasicEggHatcher)
MainGui.Add("Button", "x10 y82 w150 h40 vBitterberryFeederButton Disabled", "Bitterberry`nAuto-Feeder").OnEvent("Click", nm_BitterberryFeeder)
MainGui.Add("Button", "x10 y124 w150 h40 vAutoMutatorButton Disabled", "Auto Jelly / SSA Roller").OnEvent("Click", blc_mutations)
;other tools
MainGui.Add("Button", "x10 y184 w150 h42 vGenerateBeeListButton Disabled", "Export Hive Bee List`n(for Hive Builder)").OnEvent("Click", nm_GenerateBeeList)
;calculators
MainGui.Add("Button", "x175 y40 w150 h40 vBSSCalculatorsButton Disabled", "BSS Calculators`n(Google Sheets)").OnEvent("Click", nm_BSSCalculators)
;fps editor
MainGui.Add("Button", "x175 y122 w150 h40 vRobloxFPSButton Disabled", "Edit FPS").OnEvent("Click", robloxFPSGui)
;autoclicker
MainGui.Add("Button", "x175 y184 w150 h42 vAutoClickerGUI Disabled", "AutoClicker`nSettings").OnEvent("Click", nm_AutoClickerButton)
;macro tools
MainGui.Add("Button", "x340 y40 w150 h20 vHotkeyGUI Disabled", "Change Hotkeys").OnEvent("Click", nm_HotkeyGUI)
MainGui.Add("Button", "x340 y62 w150 h20 vDebugLogGUI Disabled", "Debug Options").OnEvent("Click", nm_DebugLogGUI)
MainGui.Add("Button", "x340 y84 w150 h20 vAutoStartManagerGUI Disabled", "Auto-Start Manager").OnEvent("Click", nm_AutoStartManager)
;discord tools
MainGui.Add("Button", "x340 y124 w150 h40 vNightAnnouncementGUI Disabled", "Night Detection`nAnnouncement").OnEvent("Click", nm_NightAnnouncementGUI)
;reporting
MainGui.Add("Button", "x340 y184 w150 h20 vReportBugButton Disabled", "Report Bugs").OnEvent("Click", nm_ReportBugButton)
MainGui.Add("Button", "x340 y206 w150 h20 vMakeSuggestionButton Disabled", "Make Suggestions").OnEvent("Click", nm_MakeSuggestionButton)
MainGui.SetFont("s8 cDefault Norm", "Tahoma")

; STATUS TAB
; ------------------------
TabCtrl.UseTab("Status")
MainGui.SetFont("w700")
MainGui.Add("GroupBox", "x5 y23 w240 h210", "Status Log")
MainGui.Add("GroupBox", "x250 y23 w245 h160", "Stats")
MainGui.Add("GroupBox", "x250 y185 w245 h48", "Discord Integration")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")

MainGui.Add("CheckBox", "x85 y23 Disabled vStatusLogReverse Checked" StatusLogReverse, "Reverse Order").OnEvent("Click", nm_StatusLogReverseCheck)
MainGui.Add("Text", "x10 y37 w230 r15 +BackgroundTrans -Wrap vstatuslog")

MainGui.SetFont("w700")
MainGui.Add("Text", "x255 y40", "Total")
MainGui.Add("Text", "x375 y40", "Session")

MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("Text", "x255 y55 w119 h120 -Wrap vTotalStats")
MainGui.Add("Text", "x375 y55 w119 h120 -Wrap vSessionStats")
MainGui.Add("Button", "x290 y39 w50 h15 vResetTotalStats Disabled", "Reset").OnEvent("Click", nm_ResetTotalStats)
MainGui.Add("Button", "x265 y202 w215 h24 vWebhookGUI Disabled", "Change Discord Settings").OnEvent("Click", nm_WebhookGUI)
nm_setStats()
SetLoadingProgress(28)

; SETTINGS TAB
; ------------------------
TabCtrl.UseTab("Settings")
MainGui.SetFont("w700")
MainGui.Add("GroupBox", "x5 y25 w160 h65", "Gui")
MainGui.Add("GroupBox", "x5 y95 w160 h65", "Hive")
MainGui.Add("GroupBox", "x5 y165 w160 h70", "Reset")
MainGui.Add("GroupBox", "x170 y25 w160 h35", "Input")
MainGui.Add("GroupBox", "x170 y65 w160 h170", "Reconnect")
MainGui.Add("GroupBox", "x335 y25 w160 h165", "Character")
MainGui.Add("GroupBox", "x335 y190 w160 h45", "Updates")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")

;gui settings
MainGui.Add("CheckBox", "x10 y73 Disabled vAlwaysOnTop Checked" AlwaysOnTop, "Always On Top").OnEvent("Click", nm_AlwaysOnTop)
MainGui.Add("Text", "x10 y40 w70 +BackgroundTrans", "GUI Theme:")
StylesList := []
Loop Files A_WorkingDir "\nm_image_assets\Styles\*.msstyles"
	StylesList.Push(StrReplace(A_LoopFileName, ".msstyles"))
(GuiCtrl := MainGui.Add("DropDownList", "x75 y34 w72 h100 vGuiTheme Disabled", StylesList)).Text := GuiTheme, GuiCtrl.OnEvent("Change", nm_guiThemeSelect)
MainGui.Add("Text", "x10 y57 w100 +BackgroundTrans", "GUI Transparency:")
MainGui.Add("Text", "x104 y57 w20 +Center +BackgroundTrans vGuiTransparency", GuiTransparency)
MainGui.Add("UpDown", "xp+22 yp-1 h16 -16 Range0-14 vGuiTransparencyUpDown Disabled", GuiTransparency//5).OnEvent("Change", nm_guiTransparencySet)
SetLoadingProgress(29)

;hive settings
MainGui.Add("Text", "x10 y110 w60 +BackgroundTrans", "Hive Slot:")
MainGui.SetFont("s6")
MainGui.Add("Text", "x61 y112 w60 +BackgroundTrans", "(6-5-4-3-2-1)")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("Text", "x110 y109 w34 h16 0x201 +Center")
(GuiCtrl := MainGui.Add("UpDown", "Range1-6 vHiveSlot Disabled", HiveSlot)).Section := "Settings", GuiCtrl.OnEvent("Change", nm_saveConfig)
MainGui.Add("Text", "x10 y125 w110 +BackgroundTrans", "My Hive Has:")
MainGui.Add("Edit", "x75 y124 w18 h16 Limit2 number vHiveBees Disabled", ValidateInt(&HiveBees, 50)).OnEvent("Change", nm_HiveBees)
MainGui.Add("Text", "x98 y125 w110 +BackgroundTrans", "Bees")
MainGui.Add("Button", "x150 y124 w10 h15 vHiveBeesHelp Disabled", "?").OnEvent("Click", nm_HiveBeesHelp)
MainGui.Add("Text", "x9 y142 w110 +BackgroundTrans", "Claim Method: ")
MainGui.Add("Text", "x92 yp w48 vClaimMethod +Center +BackgroundTrans", ClaimMethod)
MainGui.Add("Button", "x80 yp w12 h15 vCMLeft Disabled", "<").OnEvent("Click", nm_ClaimMethod)
MainGui.Add("Button", "x139 yp w12 h15 vCMRight Disabled", ">").OnEvent("Click", nm_ClaimMethod)
MainGui.Add("Button", "x150 yp w10 h15 vClaimMethodHelp Disabled", "?").OnEvent("Click", nm_ClaimMethodHelp)

;reset settings
MainGui.Add("Button", "x20 y183 w130 h22 vResetFieldDefaultsButton Disabled", "Reset Field Defaults").OnEvent("Click", nm_ResetFieldDefaultGUI)
MainGui.Add("Button", "x20 y207 w130 h22 vResetAllButton Disabled", "Reset All Settings").OnEvent("Click", nm_ResetConfig)

;input settings
MainGui.Add("Text", "x178 y41 w100 +BackgroundTrans", "Add Key Delay (ms):")
MainGui.Add("Text", "x278 y39 w47 h18 0x201")
MainGui.Add("UpDown", "Range0-9999 vKeyDelay Disabled", KeyDelay).OnEvent("Change", nm_saveKeyDelay)

;reconnect settings
MainGui.Add("Button", "x248 y64 w40 h16 vTestReconnectButton Disabled", "Test").OnEvent("Click", nm_testReconnect)
MainGui.Add("Text", "x178 y82 +BackgroundTrans", "Private Server Link:")
MainGui.Add("Edit", "x176 yp+13 w148 h16 vPrivServer Disabled", PrivServer).OnEvent("Change", nm_ServerLink)
MainGui.Add("Text", "x178 yp+21 +BackgroundTrans", "Join Method:")
MainGui.Add("Text", "x254 yp w48 vReconnectMethod +Center +BackgroundTrans", ReconnectMethod)
MainGui.Add("Button", "xp-12 yp-1 w12 h15 vRMLeft Disabled", "<").OnEvent("Click", nm_ReconnectMethod)
MainGui.Add("Button", "xp+59 yp w12 h15 vRMRight Disabled", ">").OnEvent("Click", nm_ReconnectMethod)
MainGui.Add("Button", "x315 yp w10 h15 vReconnectMethodHelp Disabled", "?").OnEvent("Click", nm_ReconnectMethodHelp)
MainGui.Add("Text", "x178 yp+18 +BackgroundTrans", "Daily Reconnect (optional):")
MainGui.Add("Text", "x178 yp+17 +BackgroundTrans", "Reconnect every")
MainGui.Add("Edit", "x264 yp-2 w18 h15 Number Limit2 vReconnectInterval Disabled", ValidateInt(&ReconnectInterval, "")).OnEvent("Change", nm_setReconnectInterval)
MainGui.Add("Text", "x287 yp+1 +BackgroundTrans", "hours")
MainGui.Add("Text", "x196 yp+18 +BackgroundTrans", "starting at")
MainGui.Add("Edit", "x250 yp w18 h15 Number Limit2 vReconnectHour Disabled", IsInteger(ReconnectHour) ? SubStr("0" ReconnectHour, -2) : "").OnEvent("Change", nm_setReconnectHour)
MainGui.Add("Edit", "x275 yp w18 h15 Number Limit2 vReconnectMin Disabled", IsInteger(ReconnectMin) ? SubStr("0" ReconnectMin, -2) : "").OnEvent("Change", nm_setReconnectMin)
MainGui.SetFont("w1000 s11")
MainGui.Add("Text", "x269 yp-2 +BackgroundTrans", ":")
MainGui.SetFont("s6 w700")
MainGui.Add("Text", "x295 yp+5 +BackgroundTrans", "UTC")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("Button", "x315 yp-2 w10 h15 vReconnectTimeHelp Disabled", "?").OnEvent("Click", nm_ReconnectTimeHelp)
(GuiCtrl := MainGui.Add("CheckBox", "x176 yp+17 w132 h15 vPublicFallback Disabled Checked" PublicFallback, "Fallback to Public Server")).Section := "Settings", GuiCtrl.OnEvent("Click", nm_saveConfig)
MainGui.Add("Button", "x315 yp w10 h15 vPublicFallbackHelp Disabled", "?").OnEvent("Click", nm_PublicFallbackHelp)
MainGui.Add("Text", "x178 yp+16 w200 h15 +BackgroundTrans", "Detected Roblox:")
MainGui.Add("Button", "x178 yp+15 w45 h15 vRefreshDetectedApplication Disabled", "Refresh").OnEvent("Click", nm_UpdateDetectedApplication)
MainGui.Add("Text", "x226 yp w85 h15 vDetectedApplicationText +BackgroundTrans", StrReplace(nm_DetectRobloxType(), " (Web)"))
MainGui.Add("Button", "x315 yp w10 h15 vDetectedApplicationHelp Disabled", "?").OnEvent("Click", nm_DetectedApplicationHelp)
nm_UpdateDetectedApplication()

;character settings
MainGui.Add("Text", "x345 y40 w110 +BackgroundTrans", "Movement Speed:")
MainGui.SetFont("s6")
MainGui.Add("Text", "x345 y55 w80 +right +BackgroundTrans", "(WITHOUT HASTE)")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("Edit", "x438 y43 w43 r1 limit5 vMoveSpeedNum Disabled", MoveSpeedNum).OnEvent("Change", nm_moveSpeed)
(GuiCtrl := MainGui.Add("CheckBox", "x345 y68 w125 h15 vNewWalk Disabled Checked" NewWalk, "MoveSpeed Correction")).Section := "Settings", GuiCtrl.OnEvent("Click", nm_saveConfig)
MainGui.Add("Button", "x475 y68 w10 h15 vNewWalkHelp Disabled", "?").OnEvent("Click", nm_NewWalkHelp)
MainGui.Add("Text", "x338 y90 w85 +Center +BackgroundTrans", "Move Method:")
MainGui.Add("Text", "x434 yp w48 vMoveMethod +Center +BackgroundTrans", MoveMethod)
MainGui.Add("Button", "x422 y89 w12 h16 vMMLeft Disabled", "<").OnEvent("Click", nm_MoveMethod)
MainGui.Add("Button", "x480 y89 w12 h16 vMMRight Disabled", ">").OnEvent("Click", nm_MoveMethod)
MainGui.Add("Text", "x338 y111 w85 +Center +BackgroundTrans", "Sprinkler Type:")
MainGui.Add("Text", "x434 yp w48 vSprinklerType +Center +BackgroundTrans", SprinklerType)
MainGui.Add("Button", "x422 y110 w12 h16 vSTLeft Disabled", "<").OnEvent("Click", nm_SprinklerType)
MainGui.Add("Button", "x480 y110 w12 h16 vSTRight Disabled", ">").OnEvent("Click", nm_SprinklerType)
MainGui.Add("Text", "x338 y132 w85 +Center +BackgroundTrans", "Convert Balloon:")
MainGui.Add("Text", "x434 yp w48 vConvertBalloon +Center +BackgroundTrans", ConvertBalloon)
MainGui.Add("Button", "x422 y131 w12 h16 vCBLeft Disabled", "<").OnEvent("Click", nm_ConvertBalloon)
MainGui.Add("Button", "x480 y131 w12 h16 vCBRight Disabled", ">").OnEvent("Click", nm_ConvertBalloon)
MainGui.Add("Text", "x370 y147 w110 +BackgroundTrans", "\____\___")
(GuiCtrl := MainGui.Add("Edit", "x422 y150 w30 h18 number Limit3 vConvertMins Disabled", ValidateInt(&ConvertMins, 30))).Section := "Settings", GuiCtrl.OnEvent("Change", nm_saveConfig)
MainGui.Add("Text", "x456 y152", "Mins")
(GuiCtrl := MainGui.Add("CheckBox", "x345 y171 vDisableToolUse Disabled Checked" DisableToolUse, "Disable Tool Use")).Section := "Settings", GuiCtrl.OnEvent("Click", nm_saveConfig)

;update settings
MainGui.Add("Button", "x340 y207 w150 h20 vCheckUpdates Disabled", "Check for Updates").OnEvent("Click", (*) => nm_CheckForUpdate(1))
SetLoadingProgress(30)

;COLLECT/Kill TAB
;------------------------
TabCtrl.UseTab("Collect/Kill")
;sub-tabs
MainGui.Add("Button", "x4 y21 w246 h18 vCollectSubTab Disabled", "Collect").OnEvent("Click", nm_CollectKillButton)
MainGui.Add("Button", "x250 y21 w246 h18 vKillSubTab", "Kill").OnEvent("Click", nm_CollectKillButton)
;collect
MainGui.SetFont("w700")
MainGui.Add("GroupBox", "x5 y42 w125 h124 vCollectGroupBox", "Collect")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
(GuiCtrl := MainGui.Add("CheckBox", "x10 y57 vClockCheck Disabled Checked" ClockCheck, "Clock (tickets)")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "x10 yp+18 w50 vMondoBuffCheck Disabled Checked" MondoBuffCheck, "Mondo")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
MondoActionList := ["Buff", "Kill"], PMondoGuid && MondoActionList.Push("Tag", "Guid"), MondoActionList.Default := "", MondoActionList.Length := 4
MainGui.Add("Text", "x75 yp w40 vMondoAction +Center +BackgroundTrans", MondoAction)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vMALeft Disabled", "<").OnEvent("Click", nm_MondoAction)
MainGui.Add("Button", "xp+51 yp w12 h16 vMARight Disabled", ">").OnEvent("Click", nm_MondoAction)
MainGui.Add("Text", "x14 yp+15 w110 vMondoPointText +BackgroundTrans Section Hidden" (MondoAction != "Buff" && MondoAction != "Kill"), "\__")
(GuiCtrl := MainGui.Add("Edit", "xs+20 ys+3 w30 h18 number Limit3 vMondoSecs Disabled Hidden" (MondoAction != "Buff"), ValidateInt(&MondoSecs, 120))).Section := "Collect", GuiCtrl.OnEvent("Change", nm_saveConfig)
MainGui.Add("Text", "x+4 yp+2 vMondoSecsText Hidden" (MondoAction != "Buff"), "Secs")
MainGui.Add("Text", "xs+18 ys+4 vMondoLootText Hidden" (MondoAction != "Kill"), "Loot:")
MainGui.Add("Text", "x+13 yp w45 vMondoLootDirection +Center +BackgroundTrans Hidden" (MondoAction != "Kill"), MondoLootDirection)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vMLDLeft Disabled Hidden" (MondoAction != "Kill"), "<").OnEvent("Click", nm_MondoLootDirection)
MainGui.Add("Button", "xp+56 yp w12 h16 vMLDRight Disabled Hidden" (MondoAction != "Kill"), ">").OnEvent("Click", nm_MondoLootDirection)
(GuiCtrl := MainGui.Add("CheckBox", "x10 y112 w35 vAntPassCheck Disabled Checked" AntPassCheck, "Ant")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
MainGui.Add("Text", "x60 yp w55 vAntPassAction +Center +BackgroundTrans", AntPassAction)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vAPALeft Disabled", "<").OnEvent("Click", nm_AntPassAction)
MainGui.Add("Button", "xp+66 yp w12 h16 vAPARight Disabled", ">").OnEvent("Click", nm_AntPassAction)
MainGui.Add("Text", "x14 yp+15 vAntPassPointText +BackgroundTrans", "\__")
MainGui.Add("CheckBox", "x+4 yp+5 vAntPassBuyCheck Disabled Checked" AntPassBuyCheck, "Use Tickets").OnEvent("Click", nm_AntPassBuyCheck)
(GuiCtrl := MainGui.Add("CheckBox", "x10 yp+17 vHoneystormCheck Disabled Checked" HoneystormCheck, "Honeystorm")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
;memory match
MainGui.SetFont("w700")
MainGui.Add("GroupBox", "x5 y168 w125 h68 vMemoryMatchGroupBox", "Memory Match")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
(GuiCtrl := MainGui.Add("CheckBox", "x10 yp+15 w58 vNormalMemoryMatchCheck Disabled Checked" NormalMemoryMatchCheck, "Normal")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
MainGui.Add("CheckBox", "xp yp+18 wp vNightMemoryMatchCheck Disabled Checked" NightMemoryMatchCheck, "Night").OnEvent("Click", nm_NightMemoryMatchCheck)
(GuiCtrl := MainGui.Add("CheckBox", "xp+58 yp-18 wp vMegaMemoryMatchCheck Disabled Checked" MegaMemoryMatchCheck, "Mega")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 wp vExtremeMemoryMatchCheck Disabled Checked" ExtremeMemoryMatchCheck, "Extreme")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
MainGui.Add("Button", "x43 yp+16 w49 h16 vMemoryMatchOptions Disabled", "Options").OnEvent("Click", nm_MemoryMatchOptions)
;dispensers
MainGui.SetFont("w700")
MainGui.Add("GroupBox", "x135 y42 w165 h105 vDispensersGroupBox", "Dispensers")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
(GuiCtrl := MainGui.Add("CheckBox", "x140 y57 vHoneyDisCheck Disabled Checked" HoneyDisCheck, "Honey")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vTreatDisCheck Disabled Checked" TreatDisCheck, "Treat")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vBlueberryDisCheck Disabled Checked" BlueberryDisCheck, "Blueberry")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vStrawberryDisCheck Disabled Checked" StrawberryDisCheck, "Strawberry")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vCoconutDisCheck Disabled Checked" CoconutDisCheck, "Coconut")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp+85 y57 vRoyalJellyDisCheck Disabled Checked" RoyalJellyDisCheck, "Royal Jelly")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vGlueDisCheck Disabled Checked" GlueDisCheck, "Glue")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vRoboPassCheck Disabled Checked" RoboPassCheck, "Robo Pass")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
;beesmas
beesmasActive := 0
MainGui.SetFont("w700")
MainGui.Add("GroupBox", "x135 y149 w360 h87 vBeesmasGroupBox", "Beesmas (Inactive)")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["warninggui"])
MainGui.Add("Picture", "+BackgroundTrans x261 yp w14 h14 vBeesmasFailImage", "HBITMAP:*" hBM).OnEvent("Click", BeesmasActiveFail)
DllCall("DeleteObject", "ptr", hBM)
MainGui.Add("Picture", "+BackgroundTrans x247 yp-3 w20 h20 vBeesmasImage")
(GuiCtrl := MainGui.Add("CheckBox", "x350 yp+4 vBeesmasGatherInterruptCheck Disabled", "Allow Gather Interrupt")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "x140 yp+14 Section vStockingsCheck Disabled", "Stockings")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vWreathCheck Disabled", "Honey Wreath")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vFeastCheck Disabled", "Feast")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vRBPDelevelCheck Disabled", "Robo Party De-level")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp+120 ys vGingerbreadCheck Disabled", "Gingerbread")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vSnowMachineCheck Disabled", "Snow Machine")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vCandlesCheck Disabled", "Candles")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vWinterMemoryMatchCheck Disabled", "Winter Memory Match")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp+130 ys+6 vSamovarCheck Disabled", "Samovar")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vLidArtCheck Disabled", "Lid Art")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vGummyBeaconCheck Disabled", "Gummy Beacon")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
if (EnableBeesmasTime > nowUnix())
	nm_EnableBeesmas(1)
else
	try AsyncHttpRequest("GET", "https://raw.githubusercontent.com/NatroTeam/.github/main/data/beesmas.txt", nm_BeesmasHandler
, Map("accept", "application/vnd.github.v3.raw", "X-GitHub-Api-Version", "2022-11-28"))
;Blender
MainGui.SetFont("w700")
MainGui.Add("GroupBox", "x305 y42 w190 h105 vBlenderGroupBox", "Blender")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
loop 3 {
	xCoords := 256 + (62 * A_index)
	MainGui.Add("Button", "x" xCoords " y124 w40 h15 vBlenderAdd" A_index " Disabled", (BlenderItem%A_index% = "None") ? "Add" : "Clear").OnEvent("Click", nm_setBlenderData)
	MainGui.Add("Picture", "x" xCoords " y78 h40 w40 vBlenderItem" A_index "Picture +BackgroundTrans +0xE"
		, (BlenderItem%A_index% = "None") ? "" : hBitmapsSB[BlenderItem%A_index%] ? ("HBITMAP:*" hBitmapsSB[BlenderItem%A_index%]) : "")
	MainGui.Add("Text", "x" (247 + (62 * A_index)) " y58 w60 +Center vBlenderData" A_index, "(" BlenderAmount%A_Index% ") [" ((BlenderIndex%A_index% = "Infinite") ? "∞" : BlenderIndex%A_index%) "]")
}
BlenderAdd := 0 ;setup BlenderAdd for later use in the GUI

MainGui.Add("Text", "x431 y125 w41 h16 +Center +0x200 vBlenderAmountNum Hidden")
MainGui.Add("UpDown", "vBlenderAmount Range1-999 Hidden", 1)
MainGui.Add("Text", "x435 y106 vBlenderAmountText Hidden", "Amount")
MainGui.Add("Text", "x435 y50 h13 vBlenderRepeatText Hidden", "Repeat")
MainGui.SetFont("w700 underline")
MainGui.Add("Text", "x332 y58 w80 vblendertitle1 Hidden", "Add Item")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("Text", "x307 y74 w103 h1 vblenderline1 Hidden 0x7")
MainGui.Add("Text", "x409 y49 w1 h97 vblenderline2 Hidden 0x7")
MainGui.Add("Text", "x410 y64 w83 h1 vblenderline3 Hidden 0x7")
MainGui.Add("Text", "x410 y121 w83 h1 vblenderline4 Hidden 0x7")
MainGui.Add("Text", "x431 y86 w41 h16 +Center +0x200 vBlenderIndexNum Hidden")
MainGui.Add("UpDown", "vBlenderIndex Range1-999 Hidden", 1)
MainGui.Add("CheckBox", "x427 y69 w60 vBlenderIndexOption Hidden", "Infinite").OnEvent("Click", nm_BlenderIndexOption)
MainGui.Add("Picture", "x336 y80 w40 h40 vBlenderItem Hidden +0xE")
MainGui.SetFont("s8 cDefault Bold", "Tahoma")
MainGui.Add("Button", "x312 y95 w18 h18 vBlenderLeft Hidden", "<").OnEvent("Click", ba_AddBlenderItemButton)
MainGui.Add("Button", "x385 y95 w18 h18 vBlenderRight Hidden", ">").OnEvent("Click", ba_AddBlenderItemButton)
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("Button", "x318 y125 w80 h16 +Center vBlenderAddSlot Hidden").OnEvent("Click", ba_AddBlenderItem)

;KILL
;bugrun
MainGui.SetFont("w700")
MainGui.Add("GroupBox", "x10 y42 w134 h188 vBugRunGroupBox Hidden", "Bug Run")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("CheckBox", "x76 y43 vBugRunCheck Disabled Hidden", "Select All").OnEvent("Click", nm_BugRunCheck)
MainGui.Add("Text", "x16 y62 +BackgroundTrans Hidden vTextMonsterRespawnPercent", "–       %")
MainGui.Add("Text", "x52 y55 w80 +BackgroundTrans +Center vTextMonsterRespawn Hidden", "Monster Respawn Time")
MainGui.Add("Edit", "x24 y61 w18 h16 Limit2 number vMonsterRespawnTime Disabled Hidden", ValidateNumber(&MonsterRespawnTime)).OnEvent("Change", nm_MonsterRespawnTime)
MainGui.Add("Button", "x128 y63 w12 h14 vMonsterRespawnTimeHelp Disabled Hidden", "?").OnEvent("Click", nm_MonsterRespawnTimeHelp)
GuiCtrl := MainGui.Add("CheckBox", "x16 y82 w125 h15 vBugrunInterruptCheck Disabled Hidden Checked" BugrunInterruptCheck, "Allow Gather Interrupt")
GuiCtrl.Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)

MainGui.Add("Text", "x16 y100 +BackgroundTrans Hidden vTextLoot", "Loot")
MainGui.Add("Text", "x49 y100 +BackgroundTrans Hidden vTextKill", "Kill")
MainGui.Add("Text", "x15 y114 w114 h1 0x7 Hidden vTextLineBugRun1")
MainGui.Add("Text", "x40 y100 w1 h124 0x7 Hidden vTextLineBugRun2")
(GuiCtrl := MainGui.Add("CheckBox", "x20 y120 w13 h13 vBugrunLadybugsLoot Disabled Hidden Checked" BugrunLadybugsLoot)).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 w13 h13 vBugrunRhinoBeetlesLoot Disabled Hidden Checked" BugrunRhinoBeetlesLoot)).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 w13 h13 vBugrunSpiderLoot Disabled Hidden Checked" BugrunSpiderLoot)).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 w13 h13 vBugrunMantisLoot Disabled Hidden Checked" BugrunMantisLoot)).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 w13 h13 vBugrunScorpionsLoot Disabled Hidden Checked" BugrunScorpionsLoot)).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 w13 h13 vBugrunWerewolfLoot Disabled Hidden Checked" BugrunWerewolfLoot)).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "x48 y120 vBugrunLadybugsCheck Disabled Hidden Checked" BugrunLadybugsCheck, "Ladybugs")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vBugrunRhinoBeetlesCheck Disabled Hidden Checked" BugrunRhinoBeetlesCheck, "Rhino Beetles")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vBugrunSpiderCheck Disabled Hidden Checked" BugrunSpiderCheck, "Spider")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vBugrunMantisCheck Disabled Hidden Checked" BugrunMantisCheck, "Mantis")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vBugrunScorpionsCheck Disabled Hidden Checked" BugrunScorpionsCheck, "Scorpions")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+18 vBugrunWerewolfCheck Disabled Hidden Checked" BugrunWerewolfCheck, "Werewolf")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)

;stingers
MainGui.SetFont("w700")
MainGui.Add("GroupBox", "x149 y42 w341 h60 vStingersGroupBox Hidden", "Stingers")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("CheckBox", "x217 y43 vStingerCheck Disabled Hidden Checked" StingerCheck, "Kill Vicious Bee").OnEvent("Click", nm_saveStingers)
(GuiCtrl := MainGui.Add("CheckBox", "x315 y43 vStingerDailyBonusCheck Disabled Hidden Checked" StingerDailyBonusCheck, "Only Daily Bonus")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
MainGui.Add("Text", "x168 y69 +BackgroundTrans Hidden vTextFields", "Fields:")
(GuiCtrl := MainGui.Add("CheckBox", "x220 y62 vStingerCloverCheck Disabled Hidden Checked" StingerCloverCheck, "Clover")).Section := "Collect", GuiCtrl.OnEvent("Click", (ctrl, info) => lowBees("Clover", ctrl, info))
(GuiCtrl := MainGui.Add("CheckBox", "x220 y80 vStingerSpiderCheck Disabled Hidden Checked" StingerSpiderCheck, "Spider")).Section := "Collect", GuiCtrl.OnEvent("Click", (ctrl, info) => lowBees("Spider", ctrl, info))
(GuiCtrl := MainGui.Add("CheckBox", "x305 y62 vStingerCactusCheck Disabled Hidden Checked" StingerCactusCheck, "Cactus")).Section := "Collect", GuiCtrl.OnEvent("Click", (ctrl, info) => lowBees("Cactus", ctrl, info))
(GuiCtrl := MainGui.Add("CheckBox", "x305 y80 vStingerRoseCheck Disabled Hidden Checked" StingerRoseCheck, "Rose")).Section := "Collect", GuiCtrl.OnEvent("Click", (ctrl, info) => lowBees("Rose", ctrl, info))
(GuiCtrl := MainGui.Add("CheckBox", "x390 y62 vStingerMountainTopCheck Disabled Hidden Checked" StingerMountainTopCheck, "Mountain Top")).Section := "Collect", GuiCtrl.OnEvent("Click", (ctrl, info) => lowBees("Mountain Top", ctrl, info))
(GuiCtrl := MainGui.Add("CheckBox", "x390 y80 vStingerPepperCheck Disabled Hidden Checked" StingerPepperCheck, "Pepper")).Section := "Collect", GuiCtrl.OnEvent("Click", (ctrl, info) => lowBees("Pepper", ctrl, info))
lowBees(fieldName, ctrl, info) {
	static beeAmount := Map("Clover", 0, "Spider", 5, "Cactus", 15, "Rose", 15, "Mountain Top", 25, "Pepper", 35)
	if (HiveBees >= beeAmount[fieldName] || !ctrl.Value) {
		nm_saveConfig(ctrl, info)
		return
	}

    result := MsgBox("Are you sure you want to enable " fieldName "?`nYou currently have " HiveBees " bees, but this field requires at least " beeAmount[fieldName] " bees.`n`nPress 'Yes' to enable anyway, or 'No' to keep it disabled.", "Low Bee Warning", 0x40044)
    if (result != "Yes") {
        ctrl.Value := 0  ; Revert change if user cancels
        return
    }

    nm_saveConfig(ctrl, info)
}

;bosses
MainGui.SetFont("w700")
MainGui.Add("GroupBox", "x149 y104 w341 h126 vBossesGroupBox Hidden", "Bosses")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("Button", "x209 y104 w12 h14 vBossConfigHelp Disabled Hidden", "?").OnEvent("Click", nm_BossConfigHelp)
(GuiCtrl := MainGui.Add("CheckBox", "x152 y123 vKingBeetleCheck Disabled Hidden Checked" KingBeetleCheck, "King Beetle")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+21 vTunnelBearCheck Disabled Hidden Checked" TunnelBearCheck, "Tunnel Bear")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
MainGui.Add("CheckBox", "xp yp+21 vCocoCrabCheck Disabled Hidden Checked" CocoCrabCheck, "Coco Crab").OnEvent("Click", nm_CocoCrabCheck)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+21 vStumpSnailCheck Disabled Hidden Checked" StumpSnailCheck, "Stump Snail")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+21 vCommandoCheck Disabled Hidden Checked" CommandoCheck, "Commando")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "x270 y123 w13 h13 vKingBeetleBabyCheck Disabled Hidden Checked" KingBeetleBabyCheck)).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+21 w13 h13 vTunnelBearBabyCheck Disabled Hidden Checked" TunnelBearBabyCheck)).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["babylovegui"])
MainGui.Add("Picture", "+BackgroundTrans vBabyLovePicture1 x286 y120 w18 h18 Hidden", "HBITMAP:*" hBM)
MainGui.Add("Picture", "+BackgroundTrans vBabyLovePicture2 xp yp+21 w18 h18 Hidden", "HBITMAP:*" hBM)
DllCall("DeleteObject", "ptr", hBM)
Gdip_DisposeImage(bitmaps["babylovegui"])
MainGui.Add("CheckBox", "x370 y123 w13 h13 vKingBeetleAmuletMode Disabled Hidden Checked" KingBeetleAmuletMode).OnEvent("Click", nm_saveAmulet)
MainGui.Add("CheckBox", "x229 y186 w13 h13 vShellAmuletMode Disabled Hidden Checked" ShellAmuletMode).OnEvent("Click", nm_saveAmulet)
hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["kingbeetleamu"])
MainGui.Add("Picture", "+BackgroundTrans vKingBeetleAmuPicture x386 y119 w20 h20 Hidden", "HBITMAP:*" hBM)
DllCall("DeleteObject", "ptr", hBM)
Gdip_DisposeImage(bitmaps["kingbeetleamu"])
MainGui.Add("Text", "x226 y180 w261 h1 0x7 Hidden vTextLineBosses1")
MainGui.Add("Text", "x322 yp-10 w1 h57 0x7 Hidden vTextLineBosses2")
MainGui.Add("Text", "x446 yp w1 h57 0x7 Hidden vTextLineBosses3")
MainGui.Add("Text", "x255.5 yp-3 w37 h13 Hidden vTextBosses1", "Options")
MainGui.Add("Text", "x369 yp w30 h13 Hidden vTextBosses2", "Health")
MainGui.Add("Text", "x456 yp w22 h13 Hidden vTextBosses3", "Time")
hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["supremeshellamu"])
MainGui.Add("Picture", "+BackgroundTrans vShellAmuPicture x245 y182 w20 h20 Hidden", "HBITMAP:*" hBM)
DllCall("DeleteObject", "ptr", hBM)
Gdip_DisposeImage(bitmaps["supremeshellamu"])
MainGui.Add("Text", "x410 y123 w56 vKingBeetleAmuletModeText Hidden", (KingBeetleAmuletMode = 1) ? " Keep Old" : "Do Nothing")
MainGui.Add("Text", "x269 y186 w53 vShellAmuletModeText Hidden", (ShellAmuletMode = 1) ? " Keep Old" : "Do Nothing")
MainGui.Add("Text", "x242 y207 h16 vChickLevelTextLabel Hidden", "Level:")
MainGui.Add("Text", "x272 yp-1 w34 h16 0x200 vChickLevelText +Center Hidden", "?")
MainGui.Add("UpDown", "w10 h16 vChickLevel Range3-25 Disabled Hidden", ChickLevel).OnEvent("Change", nm_setChickHealth)
MainGui.Add("Text", "x325 y186 vSnailHPText Hidden", "HP:")
MainGui.Add("Text", "xp yp+21 vChickHPText Hidden", "HP:")
MainGui.Add("Edit", "x343 y184 w60 h18 Number Limit8 vSnailHealthEdit Disabled Hidden", Round(30000000*ValidateNumber(&InputSnailHealth)/100)).OnEvent("Change", nm_setSnailHealth)
MainGui.Add("Edit", "xp yp+21 w60 h18 Number Limit8 vChickHealthEdit Disabled Hidden", Round(CommandoChickHealth[ValidateInt(&ChickLevel, 7)]*ValidateNumber(&InputChickHealth)/100)).OnEvent("Change", nm_setChickHealth)
MainGui.SetFont("s7")
MainGui.Add("Text", "x405 y188 w40 vSnailHealthText Hidden c" Format("0x{1:02x}{2:02x}{3:02x}", Round(Min(3*(100-InputSnailHealth), 150)), Round(Min(3*InputSnailHealth, 150)), 0), InputSnailHealth "%")
MainGui.Add("Text", "xp yp+21 w40 vChickHealthText Hidden c" Format("0x{1:02x}{2:02x}{3:02x}", Round(Min(3*(100-InputChickHealth), 150)), Round(Min(3*InputChickHealth, 150)), 0), InputChickHealth "%")
MainGui.SetFont("s8")
MainGui.Add("Text", "x448 y186 w22 vSnailTimeText +Center Hidden", (SnailTime = "Kill") ? SnailTime : SnailTime "m")
MainGui.Add("UpDown", "xp+22 yp-1 w10 h16 -16 Range1-4 vSnailTimeUpDown Disabled Hidden", (SnailTime = "Kill") ? 4 : SnailTime//5).OnEvent("Change", nm_SnailTime)
MainGui.Add("Text", "x448 y207 w22 vChickTimeText +Center Hidden", (ChickTime = "Kill") ? ChickTime : ChickTime "m")
MainGui.Add("UpDown", "xp+22 yp-1 w10 h16 -16 Range1-4 vChickTimeUpDown Disabled Hidden", (ChickTime = "Kill") ? 4 : ChickTime//5).OnEvent("Change", nm_ChickTime)
SetLoadingProgress(31)

;BOOST TAB
;------------------------
TabCtrl.UseTab("Boost")

;boosters
MainGui.SetFont("w700")
MainGui.Add("GroupBox", "x10 y25 w285 h72", "Field Boost")
MainGui.Add("GroupBox", "x10 y97 w285 h138", "Hotbar Slots")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")

;field booster
MainGui.Add("Text", "x15 y40 +BackgroundTrans Section", "1:")
MainGui.Add("Text", "x+14 yp w50 vFieldBooster1 +Center +BackgroundTrans", FieldBooster1)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vFB1Left Disabled", "<").OnEvent("Click", nm_FieldBooster)
MainGui.Add("Button", "xp+61 yp w12 h16 vFB1Right Disabled", ">").OnEvent("Click", nm_FieldBooster)
MainGui.Add("Text", "xs ys+18 +BackgroundTrans", "2:")
MainGui.Add("Text", "x+14 yp w50 vFieldBooster2 +Center +BackgroundTrans", FieldBooster2)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vFB2Left Disabled", "<").OnEvent("Click", nm_FieldBooster)
MainGui.Add("Button", "xp+61 yp w12 h16 vFB2Right Disabled", ">").OnEvent("Click", nm_FieldBooster)
MainGui.Add("Text", "xs ys+36 +BackgroundTrans", "3:")
MainGui.Add("Text", "x+14 yp w50 vFieldBooster3 +Center +BackgroundTrans", FieldBooster3)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vFB3Left Disabled", "<").OnEvent("Click", nm_FieldBooster)
MainGui.Add("Button", "xp+61 yp w12 h16 vFB3Right Disabled", ">").OnEvent("Click", nm_FieldBooster)
MainGui.Add("Text", "x120 y35 left +BackgroundTrans", "Separate By:")
MainGui.Add("Text", "xp+3 y+1 w12 vFieldBoosterMins +Center", FieldBoosterMins)
MainGui.Add("UpDown", "xp+14 yp-1 h16 -16 Range0-12 vFieldBoosterMinsUpDown Disabled", FieldBoosterMins//5).OnEvent("Change", nm_FieldBoosterMins)
MainGui.Add("Text", "xp+20 yp+1 w100 left +BackgroundTrans", "Mins")
MainGui.Add("CheckBox", "x109 y67 +center vBoostChaserCheck Disabled Checked" BoostChaserCheck, "Gather in`nBoosted Field").OnEvent("Click", nm_BoostChaserCheck)
MainGui.Add("Button", "x200 y65 w90 h30 vBoostedFieldSelectButton Disabled", "Select Boosted Gather Fields").OnEvent("Click", nm_BoostedFieldSelectButton)
MainGui.SetFont("w700")

;shrine
MainGui.Add("GroupBox", "x300 y25 w192 h105", "Wind Shrine")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
loop 2 {
	xCoords := 246 + (86 * A_Index)
	MainGui.Add("Button", "x" xCoords " y107 w40 h13 vShrineAdd" A_Index " Disabled", (ShrineItem%A_Index% = "None") ? "Add" : "Clear").OnEvent("Click", ba_setShrineData)
	MainGui.Add("Picture", "x" xCoords " y61 h40 w40 vShrineItem" A_Index "Picture +BackgroundTrans +0xE"
		, (ShrineItem%A_Index% = "None") ? "" : hBitmapsSB[ShrineItem%A_index%] ? ("HBITMAP:*" hBitmapsSB[ShrineItem%A_index%]) : "")
	MainGui.Add("Text", "x" (237 + (86 * A_index)) " y41 w60 +Center vShrineData" A_index, "(" ShrineAmount%A_Index% ") [" ((ShrineIndex%A_index% = "Infinite") ? "∞" : ShrineIndex%A_index%) "]")
}
ShrineAdd := 0
MainGui.Add("Text", "x426 y108 w41 h16 +Center +0x200 vShrineAmountNum Hidden")
MainGui.Add("UpDown", "vShrineAmount Range1-999 Hidden", 1)
MainGui.Add("Text", "x430 y89 vShrineAmountText Hidden", "Amount")
MainGui.Add("Text", "x430 y33 vShrineRepeatText Hidden", "Repeat")
MainGui.SetFont("w700 underline")
MainGui.Add("Text", "x327 y41 w80 vshrinetitle1 Hidden", "Add Item")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("Text", "x302 y57 w103 h1 vShrineline1 Hidden 0x7")
MainGui.Add("Text", "x404 y32 w1 h97 vShrineline2 Hidden 0x7")
MainGui.Add("Text", "x405 y47 w83 h1 vShrineline3 Hidden 0x7")
MainGui.Add("Text", "x405 y104 w83 h1 vShrineline4 Hidden 0x7")
MainGui.Add("Text", "x426 y69 w41 h16 +Center +0x200 vShrineIndexNum Hidden")
MainGui.Add("UpDown", "vShrineIndex Range1-999 Hidden", 1)
MainGui.Add("CheckBox", "x422 y52 w60 vShrineIndexOption Hidden", "Infinite").OnEvent("Click", nm_ShrineIndexOption)
MainGui.Add("Picture", "x331 y63 w40 h40 vShrineItem Hidden +0xE")
MainGui.Add("Button", "x307 y78 w18 h18 vShrineLeft Hidden", "<").OnEvent("Click", ba_AddShrineItemButton)
MainGui.Add("Button", "x380 y78 w18 h18 vShrineRight Hidden", ">").OnEvent("Click", ba_AddShrineItemButton)
MainGui.Add("Button", "x313 y108 w80 h16 +Center vShrineAddSlot Hidden").OnEvent("Click", ba_AddShrineItem)

;hotbar
Loop 6
{
	i := A_Index + 1
	MainGui.Add("Text", "x15 y" (95 + 20 * A_Index) " w10 +BackgroundTrans", i ":")
	(GuiCtrl := MainGui.Add("DropDownList", "x25 y" (92 + 20 * A_Index) " w80 vHotbarWhile" i " Disabled", hotbarwhilelist)).Text := HotbarWhile%i%, GuiCtrl.OnEvent("Change", nm_HotbarWhile)
	MainGui.Add("Text", "x113 y" (95 + 20 * A_Index) " cRed vHBOffText" i, "<-- OFF")
	MainGui.Add("Text", "x106 y" (95 + 20 * A_Index) " w120 vHBText" i " Hidden")
	MainGui.Add("Text", "x108 y" (95 + 20 * A_Index) " w62 vHBTimeText" i " +Center Hidden").OnEvent("Click", nm_HotbarEditTime)
	MainGui.Add("UpDown", "x170 y" (94 + 20 * A_Index) " w10 h16 -16 Range1-99999 vHotbarTime" i " Hidden Disabled", HotbarTime%i%).OnEvent("Change", nm_HotbarTimeUpDown)
	MainGui.Add("Text", "x188 y" (94 + 20 * A_Index) " w62 vHBConditionText" i " +Center Hidden")
	(GuiCtrl := MainGui.Add("UpDown", "x250 y" (94 + 20 * A_Index) " w10 h16 -16 Range1-100 vHotbarMax" i " Hidden Disabled", HotbarMax%i%)).Section := "Boost", GuiCtrl.OnEvent("Change", nm_hotbarMaxUpDown)
	SetLoadingProgress(31+A_Index)
}
nm_HotbarWhile()
MainGui.Add("Button", "x200 y34 w90 h30 vAutoFieldBoostButton Disabled", (AutoFieldBoostActive ? "Auto Field Boost`n[ON]" : "Auto Field Boost`n[OFF]")).OnEvent("Click", nm_autoFieldBoostGui)
MainGui.SetFont("w700")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")

;stickers
MainGui.SetFont("w700")
MainGui.Add("GroupBox", "x300 y130 w192 h105", "Stickers")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")
MainGui.Add("CheckBox", "x305 yp+16 vStickerStackCheck Disabled Checked" StickerStackCheck, "Sticker Stack").OnEvent("Click", nm_StickerStackCheck)
MainGui.Add("Text", "xp+6 yp+13 +BackgroundTrans", "\__")
MainGui.Add("Text", "x+0 yp+4 w36 +Center +BackgroundTrans Section", "Timer:")
MainGui.Add("Text", "x+12 yp w" ((StickerStackMode = 0) ? 85 : 68) " vStickerStackModeText +Center +BackgroundTrans", (StickerStackMode = 0) ? "Detect" : hmsFromSeconds(StickerStackTimer)).OnEvent("Click", nm_StickerStackModeText)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vSSMLeft Disabled", "<").OnEvent("Click", nm_StickerStackMode)
MainGui.Add("Button", "xp+96 yp w12 h16 vSSMRight Disabled", ">").OnEvent("Click", nm_StickerStackMode)
MainGui.Add("UpDown", "xp-18 yp h16 -16 Range900-86400 vStickerStackTimer Disabled Hidden" (StickerStackMode = 0), StickerStackTimer).OnEvent("Change", nm_StickerStackTimer)
MainGui.Add("Button", "xp+36 yp+1 w12 h14 vStickerStackModeHelp Disabled", "?").OnEvent("Click", nm_StickerStackModeHelp)
MainGui.Add("Text", "xs yp+17 w36 +Center +BackgroundTrans", "Item:")
MainGui.Add("Text", "x+12 yp w85 vStickerStackItem +Center +BackgroundTrans", StickerStackItem)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vSSILeft Disabled", "<").OnEvent("Click", nm_StickerStackItem)
MainGui.Add("Button", "xp+96 yp w12 h16 vSSIRight Disabled", ">").OnEvent("Click", nm_StickerStackItem)
MainGui.Add("Button", "xp+18 yp+1 w12 h14 vStickerStackItemHelp Disabled", "?").OnEvent("Click", nm_StickerStackItemHelp)
MainGui.Add("Text", "xs-27 yp+17 w36 +Center +BackgroundTrans", "Skins:")
MainGui.Add("CheckBox", "x332 yp vStickerStackHive Disabled Checked" StickerStackHive, "Hive").OnEvent("Click", nm_StickerStackSkins)
MainGui.Add("CheckBox", "x375 yp vStickerStackCub Disabled Checked" StickerStackCub, "Cub").OnEvent("Click", nm_StickerStackSkins)
MainGui.Add("CheckBox", "x416 yp w36 vStickerStackVoucher Disabled Checked" StickerStackVoucher, "Voucher").OnEvent("Click", nm_StickerStackSkins)
MainGui.Add("Button", "xs+150 yp w12 h14 vStickerStackSkinsHelp Disabled", "?").OnEvent("Click", nm_StickerStackSkinsHelp)
MainGui.Add("CheckBox", "x305 yp+19 w86 h13 vStickerPrinterCheck Disabled Checked" StickerPrinterCheck, "Sticker Printer").OnEvent("Click", nm_StickerPrinterCheck)
MainGui.Add("Text", "x+0 yp w24 +Center +BackgroundTrans", "Egg:")
MainGui.Add("Text", "x+12 yp w48 vStickerPrinterEgg +Center +BackgroundTrans", StickerPrinterEgg)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vSPELeft Disabled", "<").OnEvent("Click", nm_StickerPrinterEgg)
MainGui.Add("Button", "xp+59 yp w12 h16 vSPERight Disabled", ">").OnEvent("Click", nm_StickerPrinterEgg)
;QUESTS TAB
;------------------------
TabCtrl.UseTab("Quests")
MainGui.SetFont("w700")
MainGui.Add("GroupBox", "x5 y23 w150 h108", "Polar Bear")
MainGui.Add("GroupBox", "x5 y131 w150 h38", "Honey Bee")
MainGui.Add("GroupBox", "x5 y170 w150 h68", "Settings")
MainGui.Add("GroupBox", "x160 y23 w165 h108", "Black Bear")
MainGui.Add("GroupBox", "x160 y131 w165 h108", "Brown Bear")
MainGui.Add("GroupBox", "x330 y23 w165 h108", "Bucko Bee")
MainGui.Add("GroupBox", "x330 y131 w165 h108", "Riley Bee")

MainGui.SetFont("s8 cDefault Norm", "Tahoma")
(GuiCtrl := MainGui.Add("CheckBox", "x80 y23 vPolarQuestCheck Disabled Checked" PolarQuestCheck, "Enable")).Section := "Quests", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "x15 y37 vPolarQuestGatherInterruptCheck Disabled Checked" PolarQuestGatherInterruptCheck, "Allow Gather Interrupt")).Section := "Quests", GuiCtrl.OnEvent("Click", nm_saveConfig)
MainGui.Add("Text", "x8 y51 w145 h78 vPolarQuestProgress", StrReplace(PolarQuestProgress, "|", "`n"))

(GuiCtrl := MainGui.Add("CheckBox", "x80 y131 vHoneyQuestCheck Disabled Checked" HoneyQuestCheck, "Enable")).Section := "Quests", GuiCtrl.OnEvent("Click", nm_saveConfig)
MainGui.Add("Text", "x8 y145 w143 h20 vHoneyQuestProgress", StrReplace(HoneyQuestProgress, "|", "`n"))

MainGui.Add("Text", "x8 y184 +BackgroundTrans", "Gather Limit:")
MainGui.Add("Text", "x+4 y183 w36 h16 0x201 +Center")
(GuiCtrl := MainGui.Add("UpDown", "Range1-999 vQuestGatherMins Disabled", QuestGatherMins)).Section := "Quests", GuiCtrl.OnEvent("Change", nm_saveConfig)
MainGui.Add("Text", "x+4 y184 +BackgroundTrans", "Mins")
MainGui.Add("Text", "x8 y201 +BackgroundTrans", "To Hive By:")
MainGui.Add("Text", "x+18 yp w34 vQuestGatherReturnBy +Center +BackgroundTrans", QuestGatherReturnBy)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vQGRBLeft Disabled", "<").OnEvent("Click", nm_QuestGatherReturnBy)
MainGui.Add("Button", "xp+45 yp w12 h16 vQGRBRight Disabled", ">").OnEvent("Click", nm_QuestGatherReturnBy)
(GuiCtrl := MainGui.Add("CheckBox", "x8 yp+18 vQuestBoostCheck Disabled Checked" QuestBoostCheck, "Use Boost Tab for Quests")).Section := "Quests", GuiCtrl.OnEvent("Click", nm_saveConfig)

MainGui.Add("CheckBox", "x240 y23 vBlackQuestCheck Disabled Checked" BlackQuestCheck, "Enable").OnEvent("Click", nm_BlackQuestCheck)
MainGui.Add("Text", "x163 y38 w158 h92 vBlackQuestProgress", StrReplace(BlackQuestProgress, "|", "`n"))

(GuiCtrl := MainGui.Add("CheckBox", "x240 y131 vBrownQuestCheck Disabled Checked" BrownQuestCheck, "Enable")).Section := "Quests", GuiCtrl.OnEvent("Click", nm_saveConfig)
MainGui.Add("Text", "x163 y146 w158 h92 vBrownQuestProgress", StrReplace(BrownQuestProgress, "|", "`n"))

MainGui.Add("CheckBox", "x410 y23 vBuckoQuestCheck Disabled Checked" BuckoQuestCheck, "Enable").OnEvent("Click", nm_BuckoQuestCheck)
MainGui.Add("CheckBox", "x340 y37 vBuckoQuestGatherInterruptCheck Disabled Checked" BuckoQuestGatherInterruptCheck, "Allow Gather Interrupt").OnEvent("Click", nm_BuckoQuestCheck)
MainGui.Add("Text", "x333 y51 w158 h78 vBuckoQuestProgress", StrReplace(BuckoQuestProgress, "|", "`n"))

MainGui.Add("CheckBox", "x410 y131 vRileyQuestCheck Disabled Checked" RileyQuestCheck, "Enable").OnEvent("Click", nm_RileyQuestCheck)
MainGui.Add("CheckBox", "x340 y145 vRileyQuestGatherInterruptCheck Disabled Checked" RileyQuestGatherInterruptCheck, "Allow Gather Interrupt").OnEvent("Click", nm_RileyQuestCheck)
MainGui.Add("Text", "x333 y159 w158 h78 vRileyQuestProgress", StrReplace(RileyQuestProgress, "|", "`n"))

MainGui.SetFont("w700")
MainGui.SetFont("s8 cDefault Norm", "Tahoma")

;PLANTERS TAB
;------------------------
TabCtrl.UseTab("Planters")
MainGui.Add("Slider", "x364 y24 w130 h19 vPlanterMode Range0-2 AltSubmit Thick16 TickInterval1 Page1 Disabled", PlanterMode).OnEvent("Change", ba_PlanterSwitch)
MainGui.Add("Text", "x366 y43 h20 cRed +Center +BackgroundTrans", "OFF")
MainGui.Add("Text", "x410 y43 h20 c0xFF9200 +Center +BackgroundTrans", "MANUAL")
MainGui.Add("Text", "x478 y43 h20 cGreen +Center +BackgroundTrans", "+")

;Planters+
hidden := ((PlanterMode = 2) ? "" : " Hidden")

MainGui.Add("Text", "x23 y27 w40 h20 +BackgroundTrans vTextPresets" hidden, "Presets:")
MainGui.Add("Text", "x+14 yp w40 vNPreset +Center +BackgroundTrans" hidden, NPreset)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vNPLeft Disabled" hidden, "<").OnEvent("Click", nm_NectarPreset)
MainGui.Add("Button", "xp+51 yp w12 h16 vNPRight Disabled" hidden, ">").OnEvent("Click", nm_NectarPreset)

MainGui.Add("Text", "x18 y47 w80 h20 +center +BackgroundTrans vTextNP" hidden, "Nectar Priority")
MainGui.Add("Text", "x104 y47 w47 h30 +center +BackgroundTrans vTextMin" hidden, "Min %")
MainGui.Add("Text", "x10 y62 w137 h1 0x7 vTextLine1" hidden)
MainGui.Add("Text", "x10 y70 +BackgroundTrans vText1" hidden, 1)
MainGui.Add("Text", "x10 yp+20 +BackgroundTrans vText2" hidden, 2)
MainGui.Add("Text", "x10 yp+20 +BackgroundTrans vText3" hidden, 3)
MainGui.Add("Text", "x10 yp+20 +BackgroundTrans vText4" hidden, 4)
MainGui.Add("Text", "x10 yp+20 +BackgroundTrans vText5" hidden, 5)

MainGui.Add("Text", "x32 y70 w64 vN1priority +Center +BackgroundTrans Section" hidden, N1priority)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vNP1Left Disabled" hidden, "<").OnEvent("Click", nm_NectarPriority)
MainGui.Add("Button", "xp+75 yp w12 h16 vNP1Right Disabled" hidden, ">").OnEvent("Click", nm_NectarPriority)
MainGui.Add("Text", "xs ys+20 w64 vN2priority +Center +BackgroundTrans" hidden, N2priority)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vNP2Left Disabled" hidden, "<").OnEvent("Click", nm_NectarPriority)
MainGui.Add("Button", "xp+75 yp w12 h16 vNP2Right Disabled" hidden, ">").OnEvent("Click", nm_NectarPriority)
MainGui.Add("Text", "xs ys+40 w64 vN3priority +Center +BackgroundTrans" hidden, N3priority)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vNP3Left Disabled" hidden, "<").OnEvent("Click", nm_NectarPriority)
MainGui.Add("Button", "xp+75 yp w12 h16 vNP3Right Disabled" hidden, ">").OnEvent("Click", nm_NectarPriority)
MainGui.Add("Text", "xs ys+60 w64 vN4priority +Center +BackgroundTrans" hidden, N4priority)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vNP4Left Disabled" hidden, "<").OnEvent("Click", nm_NectarPriority)
MainGui.Add("Button", "xp+75 yp w12 h16 vNP4Right Disabled" hidden, ">").OnEvent("Click", nm_NectarPriority)
MainGui.Add("Text", "xs ys+80 w64 vN5priority +Center +BackgroundTrans" hidden, N5priority)
MainGui.Add("Button", "xp-12 yp-1 w12 h16 vNP5Left Disabled" hidden, "<").OnEvent("Click", nm_NectarPriority)
MainGui.Add("Button", "xp+75 yp w12 h16 vNP5Right Disabled" hidden, ">").OnEvent("Click", nm_NectarPriority)

MainGui.Add("Text", "x113 y70 w12 vN1minPercent +Center Section" hidden, N1minPercent)
MainGui.Add("UpDown", "xp+14 yp-1 h16 -16 Range1-9 vN1minPercentUpDown Disabled" hidden, N1minPercent//10).OnEvent("Change", nm_NectarMinPercent)
MainGui.Add("Text", "xs ys+20 w12 vN2minPercent +Center" hidden, N2minPercent)
MainGui.Add("UpDown", "xp+14 yp-1 h16 -16 Range1-9 vN2minPercentUpDown Disabled" hidden, N2minPercent//10).OnEvent("Change", nm_NectarMinPercent)
MainGui.Add("Text", "xs ys+40 w12 vN3minPercent +Center" hidden, N3minPercent)
MainGui.Add("UpDown", "xp+14 yp-1 h16 -16 Range1-9 vN3minPercentUpDown Disabled" hidden, N3minPercent//10).OnEvent("Change", nm_NectarMinPercent)
MainGui.Add("Text", "xs ys+60 w12 vN4minPercent +Center" hidden, N4minPercent)
MainGui.Add("UpDown", "xp+14 yp-1 h16 -16 Range1-9 vN4minPercentUpDown Disabled" hidden, N4minPercent//10).OnEvent("Change", nm_NectarMinPercent)
MainGui.Add("Text", "xs ys+80 w12 vN5minPercent +Center" hidden, N5minPercent)
MainGui.Add("UpDown", "xp+14 yp-1 h16 -16 Range1-9 vN5minPercentUpDown Disabled" hidden, N5minPercent//10).OnEvent("Change", nm_NectarMinPercent)

MainGui.Add("Text", "x10 y171 w137 h1 0x7 vTextLine2" hidden)
MainGui.Add("Text", "x5 y178 w70 h20 +right +BackgroundTrans vTextHarvest" hidden, "Harvest Every")
MainGui.Add("CheckBox", "x103 y194 w40 vAutomaticHarvestInterval Disabled Checked" AutomaticHarvestInterval hidden, "Auto").OnEvent("Click", ba_AutoHarvestSwitch_)
MainGui.Add("CheckBox", "x28 y194 vHarvestFullGrown Disabled Checked" HarvestFullGrown hidden, "Full Grown").OnEvent("Click", ba_HarvestFullGrownSwitch_)
MainGui.Add("CheckBox", "x2 y211 w150 h13 vgotoPlanterField Disabled Checked" gotoPlanterField hidden, "Only Gather in Planter Field").OnEvent("Click", ba_gotoPlanterFieldSwitch_)
MainGui.Add("CheckBox", "x2 y224 w150 h13 vgatherFieldSipping Disabled Checked" gatherFieldSipping hidden, "Gather Field Nectar Sipping").OnEvent("Click", ba_gatherFieldSippingSwitch_)
MainGui.Add("Text", "x80 y178 w32 h20 cRed vAutoText +BackgroundTrans" (((PlanterMode = 2) && AutomaticHarvestInterval) ? "" : " Hidden"), "[Auto]")
MainGui.Add("Text", "x80 y178 w32 h20 cRed vFullText +BackgroundTrans" (((PlanterMode = 2) && HarvestFullGrown) ? "" : " Hidden"), "[Full]")
GuiCtrl := MainGui.Add("Edit", "x80 y174 w32 h20 limit2 Number vHarvestInterval Disabled" (((PlanterMode = 2) && !HarvestFullGrown && !AutomaticHarvestInterval) ? "" : " Hidden"), ValidateNumber(&HarvestInterval, 2))
GuiCtrl.OnEvent("Change", ba_harvestInterval)
MainGui.Add("Text", "x115 y178 w70 h20 +BackgroundTrans vTextHours" hidden, "Hours")
MainGui.Add("Text", "x10 y209 w137 h1 0x7 vTextLine3" hidden)
MainGui.Add("Button", "x261 y24 w96 h18 -Wrap vTimersButton Disabled" hidden, " Show Timers (" TimersHotkey ")").OnEvent("Click", ba_showPlanterTimers)
MainGui.Add("Text", "x147 y28 w1 h182 0x7 vTextLine4" hidden)
MainGui.Add("Text", "x147 y27 w108 h20 +Center +BackgroundTrans vTextAllowedPlanters" hidden, "Allowed Planters")
MainGui.Add("Text", "x255 y43 w100 h20 +Center +BackgroundTrans vTextAllowedFields" hidden, "Allowed Fields")
MainGui.Add("Text", "x147 y42 w108 h1 0x7 vTextLine5" hidden)

(GuiCtrl := MainGui.Add("CheckBox", "x152 y45 vPlasticPlanterCheck Disabled Checked" PlasticPlanterCheck hidden, "Plastic")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+14 vCandyPlanterCheck Disabled Checked" CandyPlanterCheck hidden, "Candy")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+14 vBlueClayPlanterCheck Disabled Checked" BlueClayPlanterCheck hidden, "Blue Clay")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+14 vRedClayPlanterCheck Disabled Checked" RedClayPlanterCheck hidden, "Red Clay")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+14 vTackyPlanterCheck Disabled Checked" TackyPlanterCheck hidden, "Tacky")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+14 vPesticidePlanterCheck Disabled Checked" PesticidePlanterCheck hidden, "Pesticide")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+14 vHeatTreatedPlanterCheck Disabled Checked" HeatTreatedPlanterCheck hidden, "Heat-Treated")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+14 vHydroponicPlanterCheck Disabled Checked" HydroponicPlanterCheck hidden, "Hydroponic")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+14 vPetalPlanterCheck Disabled Checked" PetalPlanterCheck hidden, "Petal")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+14 w100 h13 vPlanterOfPlentyCheck Disabled Checked" PlanterOfPlentyCheck hidden, "Planter of Plenty")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+14 vPaperPlanterCheck Disabled Checked" PaperPlanterCheck hidden, "Paper")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp yp+14 vTicketPlanterCheck Disabled Checked" TicketPlanterCheck hidden, "Ticket")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)

MainGui.Add("Text", "x155 y217 w80 h20 +BackgroundTrans vTextMax" hidden, "Max Planters")
MainGui.Add("Text", "x222 y217 w24 vMaxAllowedPlantersText" hidden)
MainGui.Add("UpDown", "vMaxAllowedPlanters Range0-3 Disabled" hidden, MaxAllowedPlanters).OnEvent("Change", ba_maxAllowedPlantersSwitch)
MainGui.Add("Text", "x255 y28 w1 h204 0x7 vTextLine6" hidden)
MainGui.Add("Text", "x255 y58 w240 h1 0x7 vTextLine7" hidden)

MainGui.SetFont("s7")
MainGui.Add("Text", "x250 y61 w100 h20 +Center +BackgroundTrans vTextZone1" hidden, "-- starting zone --")
MainGui.Add("Text", "x250 y142 w100 h20 +Center +BackgroundTrans vTextZone2" hidden, "-- 5 bee zone --")
MainGui.Add("Text", "x250 y195 w100 h20 +Center +BackgroundTrans vTextZone3" hidden, "-- 10 bee zone --")
MainGui.Add("Text", "x375 y61 w100 h20 +Center +BackgroundTrans vTextZone4" hidden, "-- 15 bee zone --")
MainGui.Add("Text", "x375 y128 w100 h20 +Center +BackgroundTrans vTextZone5" hidden, "-- 25 bee zone --")
MainGui.Add("Text", "x375 y153 w100 h20 +Center +BackgroundTrans vTextZone6" hidden, "-- 35 bee zone --")

MainGui.SetFont("s8 cDefault Norm", "Tahoma")
(GuiCtrl := MainGui.Add("CheckBox", "x258 y72 vDandelionFieldCheck Disabled Checked" DandelionFieldCheck hidden, "Dandelion (COM)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y86 vSunflowerFieldCheck Disabled Checked" SunflowerFieldCheck hidden, "Sunflower (SAT)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y100 vMushroomFieldCheck Disabled Checked" MushroomFieldCheck hidden, "Mushroom (MOT)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y114 vBlueFlowerFieldCheck Disabled Checked" BlueFlowerFieldCheck hidden, "Blue Flower (REF)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y128 vCloverFieldCheck Disabled Checked" CloverFieldCheck hidden, "Clover (INV)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y153 vSpiderFieldCheck Disabled Checked" SpiderFieldCheck hidden, "Spider (MOT)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y167 vStrawberryFieldCheck Disabled Checked" StrawberryFieldCheck hidden, "Strawberry (REF)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y181 vBambooFieldCheck Disabled Checked" BambooFieldCheck hidden, "Bamboo (COM)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y206 w93 h13 vPineappleFieldCheck Disabled Checked" PineappleFieldCheck hidden, "Pineapple (SAT)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y220 vStumpFieldCheck Disabled Checked" StumpFieldCheck hidden, "Stump (MOT)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp+122 y72 vCactusFieldCheck Disabled Checked" CactusFieldCheck hidden, "Cactus (INV)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y86 vPumpkinFieldCheck Disabled Checked" PumpkinFieldCheck hidden, "Pumpkin (SAT)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y100 vPineTreeFieldCheck Disabled Checked" PineTreeFieldCheck hidden, "Pine Tree (COM)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y114 vRoseFieldCheck Disabled Checked" RoseFieldCheck hidden, "Rose (MOT)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y139 vMountainTopFieldCheck Disabled Checked" MountainTopFieldCheck hidden, "Mountain Top (INV)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y164 vCoconutFieldCheck Disabled Checked" CoconutFieldCheck hidden, "Coconut (REF)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "xp y178 vPepperFieldCheck Disabled Checked" PepperFieldCheck hidden, "Pepper (INV)")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)

MainGui.Add("Text", "x354 y196 w144 h36 0x7 vTextBox1" hidden)
(GuiCtrl := MainGui.Add("CheckBox", "x358 y200 w138 h13 vConvertFullBagHarvest Disabled Checked" ConvertFullBagHarvest hidden, "Convert Full Bag Harvest")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "x358 y216 w138 h13 vGatherPlanterLoot Disabled Checked" GatherPlanterLoot hidden, "Gather Planter Loot")).Section := "Planters", GuiCtrl.OnEvent("Click", nm_saveConfig)
SetLoadingProgress(38)

;Manual Planters
MPlanterList := ["", "Plastic", "Candy", "Blue Clay", "Red Clay", "Tacky", "Pesticide", "Heat Treated", "Hydroponic", "Petal", "Planter of Plenty", "Paper", "Ticket"]
(MFieldList := [""]).Push(FieldNameList*)
hidden := ((PlanterMode = 1) ? "" : " Hidden")

; Headers
MainGui.Add("Text", "x67 y23 w92 +BackgroundTrans +Center vMHeader1Text" hidden, "Cycle #1")
MainGui.Add("Text", "xp+96 yp wp +BackgroundTrans +Center vMHeader2Text" hidden, "Cycle #2")
MainGui.Add("Text", "xp+96 yp wp +BackgroundTrans +Center vMHeader3Text" hidden, "Cycle #3")

Loop 3 {
	i := A_Index
	MainGui.Add("Text", ((i = 1) ? "x5 y40" : "xs ys+29") " +Center Section vMSlot" i "PlanterText" hidden, "S" i " Planters:")
	Loop 9 {
		hiddenPlanter := (((PlanterMode == 1) && (A_Index < 4)) ? "" : " Hidden")
		(GuiCtrl := MainGui.Add("DropDownList", "x" (x := (Mod(A_Index, 3) = 1) ? "s+62" : "p+50") " ys-3 w92 vMSlot" i "Cycle" A_Index "Planter Disabled" hiddenPlanter, MPlanterList)).OnEvent("Change", mp_SaveConfig)
		if MSlot%i%Cycle%A_Index%Planter
			GuiCtrl.Text := MSlot%i%Cycle%A_Index%Planter
		x := (x = "p+50") ? "p" : x
		(GuiCtrl := MainGui.Add("DropDownList", "x" x " ys+17 w92 vMSlot" i "Cycle" A_Index "Field Disabled" hiddenPlanter, MFieldList)).OnEvent("Change", mp_SaveConfig)
		if MSlot%i%Cycle%A_Index%Field
			GuiCtrl.Text := MSlot%i%Cycle%A_Index%Field
		MainGui.Add("CheckBox", "x" x " ys+41 w46 vMSlot" i "Cycle" A_Index "Glitter Disabled" hiddenPlanter " Checked" MSlot%i%Cycle%A_Index%Glitter, "Glitter").OnEvent("Click", mp_SaveConfig)
		x := (Mod(A_Index, 3) = 1) ? "s+108" : "p+46"
		(GuiCtrl := MainGui.Add("DropDownList", "x" x " ys+38 w46 vMSlot" i "Cycle" A_Index "AutoFull Disabled" hiddenPlanter, ["Full", "Timed"])).OnEvent("Change", mp_SaveConfig)
		GuiCtrl.Text := MSlot%i%Cycle%A_Index%AutoFull
		SetLoadingProgress(17.25+i*20.25+A_Index*2.25)
	}
	MainGui.Add("Text", "xs ys+20 +Center Section vMSlot" i "FieldText" hidden, "S" i " Fields:")
	MainGui.Add("Text", "xs ys+20 +Center Section vMSlot" i "SettingsText" hidden, "S" i " Settings:")
	if (i < 3)
		MainGui.Add("Text", "xs ys+22 w350 h1 0x7 vMSlot" i "SeparatorLine" hidden)
}

; page movement
MainGui.Add("Text", "x360 y63 vMPageNumberText" hidden, "Page " (MPageIndex := 1))
MainGui.Add("Button", "xp+36 y63 w11 h14 vMPageLeft Disabled" hidden, "<").OnEvent("Click", mp_UpdatePage)
MainGui.Add("Button", "xp+13 y63 w11 h14 vMPageRight Disabled" hidden, ">").OnEvent("Click", mp_UpdatePage)
MainGui.Add("Text", "x360 y80 h1 w60 0x7 vMPagesSeparatorLine" hidden)


MainGui.Add("Text", "x371 y82 +BackgroundTrans Section +center vMCurrentCycle" hidden, "Current`nCycle:")
Loop 3 {
	MainGui.Add("Text", ((A_Index = 1) ? "x428 y63" : "x428 ys+16") " w200 +BackgroundTrans Section vMSlot" A_Index "CycleText" hidden, "Slot " A_Index ": ")
	MainGui.Add("Text", ((A_Index = 1) ? "x476 y63" : "x476 ys") " w200 +BackgroundTrans Section vMSlot" A_Index "CycleNo" hidden, PlanterManualCycle%A_Index%)
	MainGui.Add("Button", "x462 ys w11 h14 +Center vMSlot" A_Index "Left Disabled" hidden, "<").OnEvent("Click", mp_Slot%A_Index%ChangeLeft)
	MainGui.Add("Button", "x484 ys w11 h14 +Center vMSlot" A_Index "Right Disabled" hidden, ">").OnEvent("Click", mp_Slot%A_Index%ChangeRight)
}

MainGui.Add("Text", "x355 y23 h215 w1 0x7 vMSectionSeparatorLine" hidden)
MainGui.Add("Text", "x355 y58 h1 w150 0x7 vMSliderSeparatorLine" hidden)

; disable automatic harvest
MainGui.Add("Text", "x355 y112 h1 w150 0x7 Section vMPuffModeSeparatorLine" hidden)
MainGui.Add("CheckBox", "xs+5 ys+4 w150 h16 vMPuffModeA Section Disabled Checked" MPuffModeA hidden, "Disable Auto-Harvest").OnEvent("Click", mp_MPuffMode)
MainGui.Add("Text", "xs+16 ys+16 vMPuffModeText " hidden, "Slots:")
MainGui.Add("CheckBox", "xs+46 yp-1 w24 h16 vMPuffMode1 Disabled Checked" MPuffMode1 hidden, 1).OnEvent("Click", mp_SaveConfig)
MainGui.Add("CheckBox", "xs+70 yp w24 h16 vMPuffMode2 Disabled Checked" MPuffMode2 hidden, 2).OnEvent("Click", mp_SaveConfig)
MainGui.Add("CheckBox", "xs+95 yp w24 h16 vMPuffMode3 Disabled Checked" MPuffMode3 hidden, 3).OnEvent("Click", mp_SaveConfig)
MainGui.Add("Button", "x484 yp+1 w11 h14 vMPuffModeHelp Disabled" hidden, "?").OnEvent("Click", nm_MPuffModeHelp)

; gather in planter field and slots
MainGui.Add("Text", "x355 y149 h1 w156 0x7 Section vMGatherSeparatorLine" hidden)
MainGui.Add("CheckBox", "xs+5 ys+4 w150 h16 vMPlanterGatherA Section Disabled Checked" MPlanterGatherA hidden, "Gather in Planter Fields").OnEvent("Click", mp_MPlanterGatherSwitch_)
MainGui.Add("Text", "xs+16 ys+16 vMPlanterGatherText " hidden, "Slots:")
MainGui.Add("CheckBox", "xs+46 yp-1 w24 h16 vMPlanterGather1 Disabled Checked" MPlanterGather1 hidden, 1).OnEvent("Click", mp_SaveConfig)
MainGui.Add("CheckBox", "xs+70 yp w24 h16 vMPlanterGather2 Disabled Checked" MPlanterGather2 hidden, 2).OnEvent("Click", mp_SaveConfig)
MainGui.Add("CheckBox", "xs+95 yp w24 h16 vMPlanterGather3 Disabled Checked" MPlanterGather3 hidden, 3).OnEvent("Click", mp_SaveConfig)
MainGui.Add("Button", "x484 yp+1 w11 h14 vMPlanterGatherHelp Disabled" hidden, "?").OnEvent("Click", nm_MPlanterGatherHelp)

; harvest every interval
MainGui.Add("Text", "x355 y186 h1 w150 0x7 Section vMHarvestSeparatorLine" hidden)
MainGui.Add("CheckBox", "x360 ys+4 w138 h13 vMConvertFullBagHarvest Disabled Checked" MConvertFullBagHarvest hidden, "Convert Full Bag Harvest").OnEvent("Click", mp_SaveConfig)
MainGui.Add("CheckBox", "x373 ys+19 w138 h13 vMGatherPlanterLoot Disabled Checked" MGatherPlanterLoot hidden, "Gather Planter Loot").OnEvent("Click", mp_SaveConfig)
MainGui.Add("Text", "xs+6 ys+34 vMHarvestText Section" hidden, "Harvest every")
MainGui.Add("Text", "xs+65 ys w48 vMHarvestInterval +Center +BackgroundTrans " hidden, MHarvestInterval)
MainGui.Add("Button", "x471 ys w11 h14 vMHILeft Disabled" hidden, "<").OnEvent("Click", nm_MHarvestInterval)
MainGui.Add("Button", "x484 ys w11 h14 vMHIRight Disabled" hidden, ">").OnEvent("Click", nm_MHarvestInterval)


; EXTENSIONS TAB
; ------------------------

TabCtrl.UseTab("Extensions")

MainGui.SetFont("w700")

MainGui.Add("GroupBox", "x5 y23 w165 h105", "Extensions")
MainGui.Add("GroupBox", "x175 y23 w155 h105", "Interupts")
MainGui.Add("GroupBox", "x335 y23 w155 h105", "Extras")

MainGui.SetFont("s8 cDefault Norm", "Tahoma")

MainGui.Add("Button", "x15 y45 w150 h20 vFieldFollowingGUI Disabled", "Field Following").OnEvent("Click", aq_FieldFollowingGUI)
MainGui.Add("Button", "x15 y70 w150 h20 vStatMonitorEditorGUI Disabled", "StatMonitor Editor")
MainGui.Add("Button", "x15 y95 w150 h20 vReconnectSyncGUI Disabled", "Reconnect Sync").OnEvent("Click", recon_ReconnectSyncGUI)
MainGui.Add("CheckBox", "x185 y45 w135 h18 vBlueBoosterInterruptCheck Checked" BlueBoosterInterruptCheck, "Blue Booster Interrupt").OnEvent("Click", nm_BlueBoosterToggle)
MainGui.Add("CheckBox", "x185 y70 w140 h18 vStickerStackInterruptCheck" . (StickerStackInterruptCheck ? " Checked" : ""), "Sticker Stack Interrupt").OnEvent("Click", nm_StickerStackToggle)
(GuiCtrl := MainGui.Add("CheckBox", "x185 y95 w135 h18 vMondoInterruptCheck" . (MondoInterruptCheck ? " Checked" : ""), "Mondo Interrupt")).Section := "Extensions", GuiCtrl.OnEvent("Click", nm_saveConfig)
MainGui.Add("CheckBox", "x345 y45 w135 h18 vPFieldBoosted Checked" PFieldBoosted, "Glitter Extend").OnEvent("Click", aq_togglePFieldBoosted)
(GuiCtrl := MainGui.Add("CheckBox", "x345 y70 w135 h18 vPreGlitterCheck" . (PreGlitterCheck ? " Checked" : ""), "Pre-Glitter")).Section := "Extensions", GuiCtrl.OnEvent("Click", nm_saveConfig)
(GuiCtrl := MainGui.Add("CheckBox", "x345 y95 w140 h18 vEnzymesBoostedOnly" . (EnzymesBoostedOnly ? " Checked" : ""), "Boosted Enzyme Only")).Section := "Extensions", GuiCtrl.OnEvent("Click", nm_saveConfig)
MainGui.Add("Text", "x12 y134 w476 Center c666666", "Made by: @definetlynotray")
MainGui.Add("Text", "x12 y146 w476 Center c666666", "Inspired by @baspas")

TabCtrl.UseTab()
SetLoadingProgress(99)

if (BuffDetectReset = 1)
	nm_AdvancedGUI()
SetCursor(0)
SetLoadingProgress(100)

;unlock tabs
nm_LockTabs(0)
nm_setStatus("Startup", "UI")
TabCtrl.Focus()
MainGui.Title := "Natro Macro"
try nm_GuiBackground()
MainGui["StartButton"].Enabled := 1
MainGui["PauseButton"].Enabled := 1
MainGui["StopButton"].Enabled := 1
MainGui["PresetGUI"].Enabled := 1

;enable hotkeys
try {
	Hotkey StartHotkey, start, "On"
	Hotkey PauseHotkey, nm_pause, "On"
	Hotkey AutoClickerHotkey, autoclicker, "On T2"
	Hotkey TimersHotkey, timers, "On"
	Hotkey DebugHotkey, nm_copyDebugLog, "On"
}

SetTimer Background, 2000
if (A_Args.Has(1) && (A_Args[1] = 1)){
	ForceStart := 1
	SetTimer start, -1000
}

return

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; GUI FUNCTIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;buttons
nm_StartButton(GuiCtrl, *){
	MouseGetPos , , , &hCtrl, 2
	if (hCtrl = GuiCtrl.Hwnd)
		SetTimer start, -50
}
nm_PauseButton(GuiCtrl, *){
	MouseGetPos , , , &hCtrl, 2
	if (hCtrl = GuiCtrl.Hwnd)
		return nm_pause()
}
nm_StopButton(GuiCtrl, *){
	MouseGetPos , , , &hCtrl, 2
	if (hCtrl = GuiCtrl.Hwnd)
		return stop()
}

;save GUI position (on exit)
nm_saveGUIPos(){
	global GuiX, GuiY
	wp := Buffer(44)
	DllCall("GetWindowPlacement", "UInt", MainGui.Hwnd, "Ptr", wp)
	x := NumGet(wp, 28, "Int"), y := NumGet(wp, 32, "Int")
	if (x > 0)
		try IniWrite x, "settings\nm_config.ini", "Settings", "GuiX"
	if (y > 0)
		try IniWrite y, "settings\nm_config.ini", "Settings", "GuiY"
}

;tab (un)lock
nm_LockTabs(lock:=1){
	static tabs := ["Gather","Collect","Boost","Quests","Planters","Status","Settings","Misc", "Extensions", "Extensions", "Extensions", "Extensions", "Extensions", "Extensions"]
	global bitmaps

	;controls outside tabs
	if (lock = 1)
	{
		MainGui["CurrentFieldUp"].Enabled := 0
		MainGui["CurrentFieldDown"].Enabled := 0
		try MainGui["SecretButton"].Enabled := 0

		pBM := Gdip_BitmapConvertGray(bitmaps["discordgui"]), hBM := Gdip_CreateHBITMAPFromBitmap(pBM)
		MainGui["ImageDiscordLink"].Value := "HBITMAP:*" hBM, MainGui["ImageDiscordLink"].OnEvent("Click", DiscordLink, 0)
		Gdip_DisposeImage(pBM), DllCall("DeleteObject", "Ptr", hBM)

		MainGui["ImageGitHubLink"].OnEvent("Click", GitHubRepoLink, 0)

		c := "Lock"
	}
	else
	{
		MainGui["CurrentFieldUp"].Enabled := 1
		MainGui["CurrentFieldDown"].Enabled := 1
		try MainGui["SecretButton"].Enabled := 1

		hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["discordgui"])
		MainGui["ImageDiscordLink"].Value := "HBITMAP:*" hBM, MainGui["ImageDiscordLink"].OnEvent("Click", DiscordLink)
		DllCall("DeleteObject", "Ptr", hBM)

		MainGui["ImageGitHubLink"].OnEvent("Click", GitHubRepoLink)

		c := "UnLock"
	}

	for i,tab in tabs
		nm_Tab%tab%%c%()
}
nm_TabGatherLock(){
	global
	local hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["savefielddisabled"])
	MainGui["FieldName1"].Enabled := 0
	MainGui["GatherBlooms"].Enabled := 0
	MainGui["FieldPattern1"].Enabled := 0
	MainGui["FieldPatternSize1UpDown"].Enabled := 0
	MainGui["FieldPatternReps1"].Enabled := 0
	MainGui["FieldPatternShift1"].Enabled := 0
	MainGui["FieldPatternInvertFB1"].Enabled := 0
	MainGui["FieldPatternInvertLR1"].Enabled := 0
	MainGui["FieldUntilMins1"].Enabled := 0
	MainGui["FieldUntilPack1UpDown"].Enabled := 0
	MainGui["FieldSprinklerDist1"].Enabled := 0
	MainGui["FieldRotateTimes1"].Enabled := 0
	MainGui["FieldDriftCheck1"].Enabled := 0
	MainGui["FRD1Left"].Enabled := 0
	MainGui["FRD1Right"].Enabled := 0
	MainGui["FRT1Left"].Enabled := 0
	MainGui["FRT1Right"].Enabled := 0
	MainGui["FSL1Left"].Enabled := 0
	MainGui["FSL1Right"].Enabled := 0
	MainGui["FDCHelp1"].Enabled := 0
	MainGui["CopyGather1"].Enabled := 0
	MainGui["PasteGather1"].Enabled := 0
	MainGui["SaveFieldDefault1"].Enabled := 0
	MainGui["SaveFieldDefault1"].Value := "HBITMAP:*" hBM
	MainGui["FieldName2"].Enabled := 0
	MainGui["FieldPattern2"].Enabled := 0
	MainGui["FieldPatternSize2UpDown"].Enabled := 0
	MainGui["FieldPatternReps2"].Enabled := 0
	MainGui["FieldPatternShift2"].Enabled := 0
	MainGui["FieldPatternInvertFB2"].Enabled := 0
	MainGui["FieldPatternInvertLR2"].Enabled := 0
	MainGui["FieldUntilMins2"].Enabled := 0
	MainGui["FieldUntilPack2UpDown"].Enabled := 0
	MainGui["FieldSprinklerDist2"].Enabled := 0
	MainGui["FieldRotateTimes2"].Enabled := 0
	MainGui["FieldDriftCheck2"].Enabled := 0
	MainGui["FRD2Left"].Enabled := 0
	MainGui["FRD2Right"].Enabled := 0
	MainGui["FRT2Left"].Enabled := 0
	MainGui["FRT2Right"].Enabled := 0
	MainGui["FSL2Left"].Enabled := 0
	MainGui["FSL2Right"].Enabled := 0
	MainGui["FDCHelp2"].Enabled := 0
	MainGui["CopyGather2"].Enabled := 0
	MainGui["PasteGather2"].Enabled := 0
	MainGui["SaveFieldDefault2"].Enabled := 0
	MainGui["SaveFieldDefault2"].Value := "HBITMAP:*" hBM
	MainGui["FieldName3"].Enabled := 0
	MainGui["FieldPattern3"].Enabled := 0
	MainGui["FieldPatternSize3UpDown"].Enabled := 0
	MainGui["FieldPatternReps3"].Enabled := 0
	MainGui["FieldPatternShift3"].Enabled := 0
	MainGui["FieldPatternInvertFB3"].Enabled := 0
	MainGui["FieldPatternInvertLR3"].Enabled := 0
	MainGui["FieldUntilMins3"].Enabled := 0
	MainGui["FieldUntilPack3UpDown"].Enabled := 0
	MainGui["FieldSprinklerDist3"].Enabled := 0
	MainGui["FieldRotateTimes3"].Enabled := 0
	MainGui["FieldDriftCheck3"].Enabled := 0
	MainGui["FRD3Left"].Enabled := 0
	MainGui["FRD3Right"].Enabled := 0
	MainGui["FRT3Left"].Enabled := 0
	MainGui["FRT3Right"].Enabled := 0
	MainGui["FSL3Left"].Enabled := 0
	MainGui["FSL3Right"].Enabled := 0
	MainGui["FDCHelp3"].Enabled := 0
	MainGui["CopyGather3"].Enabled := 0
	MainGui["PasteGather3"].Enabled := 0
	MainGui["SaveFieldDefault3"].Enabled := 0
	MainGui["SaveFieldDefault3"].Value := "HBITMAP:*" hBM
}
nm_TabGatherUnLock(){
	global
	local hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["savefield"])
	MainGui["FieldName1"].Enabled := 1
	MainGui["FieldName2"].Enabled := 1
	MainGui["GatherBlooms"].Enabled := 1
	MainGui["FieldPattern1"].Enabled := 1
	MainGui["FieldPatternSize1UpDown"].Enabled := 1
	MainGui["FieldPatternReps1"].Enabled := 1
	MainGui["FieldPatternShift1"].Enabled := 1
	MainGui["FieldPatternInvertFB1"].Enabled := 1
	MainGui["FieldPatternInvertLR1"].Enabled := 1
	MainGui["FieldUntilMins1"].Enabled := 1
	MainGui["FieldUntilPack1UpDown"].Enabled := 1
	MainGui["FieldSprinklerDist1"].Enabled := 1
	MainGui["FieldRotateTimes1"].Enabled := 1
	MainGui["FieldDriftCheck1"].Enabled := 1
	MainGui["FRD1Left"].Enabled := 1
	MainGui["FRD1Right"].Enabled := 1
	MainGui["FRT1Left"].Enabled := 1
	MainGui["FRT1Right"].Enabled := 1
	MainGui["FSL1Left"].Enabled := 1
	MainGui["FSL1Right"].Enabled := 1
	MainGui["FDCHelp1"].Enabled := 1
	MainGui["CopyGather1"].Enabled := 1
	MainGui["PasteGather1"].Enabled := 1
	MainGui["PasteGather2"].Enabled := 1
	MainGui["SaveFieldDefault1"].Enabled := 1
	MainGui["SaveFieldDefault1"].Value := "HBITMAP:*" hBM
	if(FieldName2!="none"){
		MainGui["FieldName3"].Enabled := 1
		MainGui["FieldPattern2"].Enabled := 1
		MainGui["FieldPatternSize2UpDown"].Enabled := 1
		MainGui["FieldPatternReps2"].Enabled := 1
		MainGui["FieldPatternShift2"].Enabled := 1
		MainGui["FieldPatternInvertFB2"].Enabled := 1
		MainGui["FieldPatternInvertLR2"].Enabled := 1
		MainGui["FieldUntilMins2"].Enabled := 1
		MainGui["FieldUntilPack2UpDown"].Enabled := 1
		MainGui["FieldSprinklerDist2"].Enabled := 1
		MainGui["FieldRotateTimes2"].Enabled := 1
		MainGui["FieldDriftCheck2"].Enabled := 1
		MainGui["FRD2Left"].Enabled := 1
		MainGui["FRD2Right"].Enabled := 1
		MainGui["FRT2Left"].Enabled := 1
		MainGui["FRT2Right"].Enabled := 1
		MainGui["FSL2Left"].Enabled := 1
		MainGui["FSL2Right"].Enabled := 1
		MainGui["FDCHelp2"].Enabled := 1
		MainGui["CopyGather2"].Enabled := 1
		MainGui["PasteGather3"].Enabled := 1
		MainGui["SaveFieldDefault2"].Enabled := 1
		MainGui["SaveFieldDefault2"].Value := "HBITMAP:*" hBM
	}
	if(FieldName3!="none"){
		MainGui["FieldPattern3"].Enabled := 1
		MainGui["FieldPatternSize3UpDown"].Enabled := 1
		MainGui["FieldPatternReps3"].Enabled := 1
		MainGui["FieldPatternShift3"].Enabled := 1
		MainGui["FieldPatternInvertFB3"].Enabled := 1
		MainGui["FieldPatternInvertLR3"].Enabled := 1
		MainGui["FieldUntilMins3"].Enabled := 1
		MainGui["FieldUntilPack3UpDown"].Enabled := 1
		MainGui["FieldSprinklerDist3"].Enabled := 1
		MainGui["FieldRotateTimes3"].Enabled := 1
		MainGui["FieldDriftCheck3"].Enabled := 1
		MainGui["FRD3Left"].Enabled := 1
		MainGui["FRD3Right"].Enabled := 1
		MainGui["FRT3Left"].Enabled := 1
		MainGui["FRT3Right"].Enabled := 1
		MainGui["FSL3Left"].Enabled := 1
		MainGui["FSL3Right"].Enabled := 1
		MainGui["FDCHelp3"].Enabled := 1
		MainGui["CopyGather3"].Enabled := 1
		MainGui["SaveFieldDefault3"].Enabled := 1
		MainGui["SaveFieldDefault3"].Value := "HBITMAP:*" hBM
	}
	DllCall("DeleteObject", "ptr", hBM)
}
nm_TabCollectLock(){
	global
	;collect
	MainGui["BlenderAddSlot"].Enabled := 0
	MainGui["BlenderAdd1"].Enabled := 0
	MainGui["BlenderAdd2"].Enabled := 0
	MainGui["BlenderAdd3"].Enabled := 0
	MainGui["BlenderAmount"].Enabled := 0
	MainGui["BlenderIndex"].Enabled := 0
	MainGui["BlenderIndexOption"].Enabled := 0
	MainGui["BlenderLeft"].Enabled := 0
	MainGui["BlenderRight"].Enabled := 0
	MainGui["ClockCheck"].Enabled := 0
	MainGui["MondoBuffCheck"].Enabled := 0
	MainGui["MondoSecs"].Enabled := 0
	MainGui["MLDLeft"].Enabled := 0
	MainGui["MLDRight"].Enabled := 0
	MainGui["MALeft"].Enabled := 0
	MainGui["MARight"].Enabled := 0
	MainGui["RoboPassCheck"].Enabled := 0
	MainGui["HoneystormCheck"].Enabled := 0
	MainGui["AntPassCheck"].Enabled := 0
	MainGui["AntPassBuyCheck"].Enabled := 0
	MainGui["APALeft"].Enabled := 0
	MainGui["APARight"].Enabled := 0
	MainGui["HoneyDisCheck"].Enabled := 0
	MainGui["TreatDisCheck"].Enabled := 0
	MainGui["BlueberryDisCheck"].Enabled := 0
	MainGui["StrawberryDisCheck"].Enabled := 0
	MainGui["CoconutDisCheck"].Enabled := 0
	MainGui["RoyalJellyDisCheck"].Enabled := 0
	MainGui["GlueDisCheck"].Enabled := 0
	MainGui["BeesmasGatherInterruptCheck"].Enabled := 0
	MainGui["StockingsCheck"].Enabled := 0
	MainGui["WreathCheck"].Enabled := 0
	MainGui["FeastCheck"].Enabled := 0
	MainGui["RBPDelevelCheck"].Enabled := 0
	MainGui["GingerbreadCheck"].Enabled := 0
	MainGui["SnowMachineCheck"].Enabled := 0
	MainGui["CandlesCheck"].Enabled := 0
	MainGui["WinterMemoryMatchCheck"].Enabled := 0
	MainGui["SamovarCheck"].Enabled := 0
	MainGui["LidArtCheck"].Enabled := 0
	MainGui["GummyBeaconCheck"].Enabled := 0
	MainGui["NormalMemoryMatchCheck"].Enabled := 0
	MainGui["MegaMemoryMatchCheck"].Enabled := 0
	MainGui["NightMemoryMatchCheck"].Enabled := 0
	MainGui["ExtremeMemoryMatchCheck"].Enabled := 0
	MainGui["MemoryMatchOptions"].Enabled := 0
	;kill
	MainGui["BugRunCheck"].Enabled := 0
	MainGui["MonsterRespawnTime"].Enabled := 0
	MainGui["MonsterRespawnTimeHelp"].Enabled := 0
	MainGui["BugrunInterruptCheck"].Enabled := 0
	MainGui["BugrunLadybugsCheck"].Enabled := 0
	MainGui["BugrunRhinoBeetlesCheck"].Enabled := 0
	MainGui["BugrunSpiderCheck"].Enabled := 0
	MainGui["BugrunMantisCheck"].Enabled := 0
	MainGui["BugrunScorpionsCheck"].Enabled := 0
	MainGui["BugrunWerewolfCheck"].Enabled := 0
	MainGui["BugrunLadybugsLoot"].Enabled := 0
	MainGui["BugrunRhinoBeetlesLoot"].Enabled := 0
	MainGui["BugrunSpiderLoot"].Enabled := 0
	MainGui["BugrunMantisLoot"].Enabled := 0
	MainGui["BugrunScorpionsLoot"].Enabled := 0
	MainGui["BugrunWerewolfLoot"].Enabled := 0
	MainGui["StingerCheck"].Enabled := 0
	MainGui["StingerDailyBonusCheck"].Enabled := 0
	MainGui["StingerCloverCheck"].Enabled := 0
	MainGui["StingerSpiderCheck"].Enabled := 0
	MainGui["StingerCactusCheck"].Enabled := 0
	MainGui["StingerRoseCheck"].Enabled := 0
	MainGui["StingerMountainTopCheck"].Enabled := 0
	MainGui["StingerPepperCheck"].Enabled := 0
	MainGui["TunnelBearCheck"].Enabled := 0
	MainGui["TunnelBearBabyCheck"].Enabled := 0
	MainGui["KingBeetleCheck"].Enabled := 0
	MainGui["KingBeetleBabyCheck"].Enabled := 0
	MainGui["KingBeetleAmuletMode"].Enabled := 0
	MainGui["CocoCrabCheck"].Enabled := 0
	MainGui["StumpSnailCheck"].Enabled := 0
	MainGui["ShellAmuletMode"].Enabled := 0
	MainGui["SnailHealthEdit"].Enabled := 0
	MainGui["SnailTimeUpDown"].Enabled := 0
	MainGui["CommandoCheck"].Enabled := 0
	MainGui["ChickLevel"].Enabled := 0
	MainGui["ChickHealthEdit"].Enabled := 0
	MainGui["ChickTimeUpDown"].Enabled := 0
	MainGui["BossConfigHelp"].Enabled := 0
}
nm_TabCollectUnLock(){
	global
	;collect
	MainGui["BlenderAddSlot"].Enabled := 1
	MainGui["BlenderAdd1"].Enabled := 1
	MainGui["BlenderAdd2"].Enabled := 1
	MainGui["BlenderAdd3"].Enabled := 1
	MainGui["BlenderAmount"].Enabled := 1
	MainGui["BlenderIndexOption"].Enabled := 1
	MainGui["BlenderIndex"].Enabled := 1
	MainGui["BlenderLeft"].Enabled := 1
	MainGui["BlenderRight"].Enabled := 1
	MainGui["ClockCheck"].Enabled := 1
	MainGui["MondoBuffCheck"].Enabled := 1
	MainGui["MondoSecs"].Enabled := 1
	MainGui["MLDLeft"].Enabled := 1
	MainGui["MLDRight"].Enabled := 1
	MainGui["MALeft"].Enabled := 1
	MainGui["MARight"].Enabled := 1
	MainGui["RoboPassCheck"].Enabled := 1
	MainGui["HoneystormCheck"].Enabled := 1
	MainGui["AntPassCheck"].Enabled := 1
	MainGui["AntPassBuyCheck"].Enabled := 1
	MainGui["APALeft"].Enabled := 1
	MainGui["APARight"].Enabled := 1
	MainGui["HoneyDisCheck"].Enabled := 1
	MainGui["TreatDisCheck"].Enabled := 1
	MainGui["BlueberryDisCheck"].Enabled := 1
	MainGui["StrawberryDisCheck"].Enabled := 1
	MainGui["CoconutDisCheck"].Enabled := 1
	MainGui["RoyalJellyDisCheck"].Enabled := 1
	MainGui["GlueDisCheck"].Enabled := 1
	if (beesmasActive = 1)
	{
		MainGui["BeesmasGatherInterruptCheck"].Enabled := 1
		MainGui["StockingsCheck"].Enabled := 1
		MainGui["WreathCheck"].Enabled := 1
		MainGui["FeastCheck"].Enabled := 1
		MainGui["RBPDelevelCheck"].Enabled := 1
		MainGui["GingerbreadCheck"].Enabled := 1
		MainGui["SnowMachineCheck"].Enabled := 1
		MainGui["CandlesCheck"].Enabled := 1
		MainGui["WinterMemoryMatchCheck"].Enabled := 1
		MainGui["SamovarCheck"].Enabled := 1
		MainGui["LidArtCheck"].Enabled := 1
		MainGui["GummyBeaconCheck"].Enabled := 1
	}
	MainGui["NormalMemoryMatchCheck"].Enabled := 1
	MainGui["MegaMemoryMatchCheck"].Enabled := 1
	MainGui["NightMemoryMatchCheck"].Enabled := 1
	MainGui["ExtremeMemoryMatchCheck"].Enabled := 1
	MainGui["MemoryMatchOptions"].Enabled := 1
	;kill
	MainGui["BugRunCheck"].Enabled := 1
	MainGui["MonsterRespawnTime"].Enabled := 1
	MainGui["MonsterRespawnTimeHelp"].Enabled := 1
	MainGui["BugrunInterruptCheck"].Enabled := 1
	MainGui["BugrunLadybugsCheck"].Enabled := 1
	MainGui["BugrunRhinoBeetlesCheck"].Enabled := 1
	MainGui["BugrunSpiderCheck"].Enabled := 1
	MainGui["BugrunMantisCheck"].Enabled := 1
	MainGui["BugrunScorpionsCheck"].Enabled := 1
	MainGui["BugrunWerewolfCheck"].Enabled := 1
	MainGui["BugrunLadybugsLoot"].Enabled := 1
	MainGui["BugrunRhinoBeetlesLoot"].Enabled := 1
	MainGui["BugrunSpiderLoot"].Enabled := 1
	MainGui["BugrunMantisLoot"].Enabled := 1
	MainGui["BugrunScorpionsLoot"].Enabled := 1
	MainGui["BugrunWerewolfLoot"].Enabled := 1
	MainGui["StingerCheck"].Enabled := 1
	if (StingerCheck = 1)
	{
		MainGui["StingerDailyBonusCheck"].Enabled := 1
		MainGui["StingerCloverCheck"].Enabled := 1
		MainGui["StingerSpiderCheck"].Enabled := 1
		MainGui["StingerCactusCheck"].Enabled := 1
		MainGui["StingerRoseCheck"].Enabled := 1
		MainGui["StingerMountainTopCheck"].Enabled := 1
		MainGui["StingerPepperCheck"].Enabled := 1
	}
	MainGui["TunnelBearCheck"].Enabled := 1
	MainGui["TunnelBearBabyCheck"].Enabled := 1
	MainGui["KingBeetleCheck"].Enabled := 1
	MainGui["KingBeetleBabyCheck"].Enabled := 1
	MainGui["KingBeetleAmuletMode"].Enabled := 1
	MainGui["CocoCrabCheck"].Enabled := 1
	MainGui["StumpSnailCheck"].Enabled := 1
	MainGui["ShellAmuletMode"].Enabled := 1
	MainGui["SnailHealthEdit"].Enabled := 1
	MainGui["SnailTimeUpDown"].Enabled := 1
	MainGui["CommandoCheck"].Enabled := 1
	MainGui["ChickLevel"].Enabled := 1
	MainGui["ChickHealthEdit"].Enabled := 1
	MainGui["ChickTimeUpDown"].Enabled := 1
	MainGui["BossConfigHelp"].Enabled := 1
}
nm_TabBoostLock(){
	global
	MainGui["ShrineAddSlot"].Enabled := 0
	MainGui["ShrineAdd1"].Enabled := 0
	MainGui["ShrineAdd2"].Enabled := 0
	MainGui["ShrineAmount"].Enabled := 0
	MainGui["ShrineIndex"].Enabled := 0
	MainGui["ShrineIndexOption"].Enabled := 0
	MainGui["ShrineLeft"].Enabled := 0
	MainGui["ShrineRight"].Enabled := 0
	MainGui["FB1Left"].Enabled := 0
	MainGui["FB1Right"].Enabled := 0
	MainGui["FB2Left"].Enabled := 0
	MainGui["FB2Right"].Enabled := 0
	MainGui["FB3Left"].Enabled := 0
	MainGui["FB3Right"].Enabled := 0
	MainGui["FieldBoosterMinsUpDown"].Enabled := 0
	MainGui["BoostChaserCheck"].Enabled := 0
	MainGui["AutoFieldBoostButton"].Enabled := 0
	MainGui["BoostedFieldSelectButton"].Enabled := 0
	MainGui["HotbarWhile2"].Enabled := 0
	MainGui["HotbarWhile3"].Enabled := 0
	MainGui["HotbarWhile4"].Enabled := 0
	MainGui["HotbarWhile5"].Enabled := 0
	MainGui["HotbarWhile6"].Enabled := 0
	MainGui["HotbarWhile7"].Enabled := 0
	MainGui["HotbarTime2"].Enabled := 0
	MainGui["HotbarTime3"].Enabled := 0
	MainGui["HotbarTime4"].Enabled := 0
	MainGui["HotbarTime5"].Enabled := 0
	MainGui["HotbarTime6"].Enabled := 0
	MainGui["HotbarTime7"].Enabled := 0
	MainGui["HotbarMax2"].Enabled := 0
	MainGui["HotbarMax3"].Enabled := 0
	MainGui["HotbarMax4"].Enabled := 0
	MainGui["HotbarMax5"].Enabled := 0
	MainGui["HotbarMax6"].Enabled := 0
	MainGui["HotbarMax7"].Enabled := 0
	MainGui["StickerStackCheck"].Enabled := 0
	MainGui["SSILeft"].Enabled := 0
	MainGui["SSIRight"].Enabled := 0
	MainGui["SSMLeft"].Enabled := 0
	MainGui["SSMRight"].Enabled := 0
	MainGui["StickerStackTimer"].Enabled := 0
	MainGui["StickerStackItemHelp"].Enabled := 0
	MainGui["StickerStackModeHelp"].Enabled := 0
	MainGui["StickerStackHive"].Enabled := 0
	MainGui["StickerStackCub"].Enabled := 0
	MainGui["StickerStackVoucher"].Enabled := 0
	MainGui["StickerStackSkinsHelp"].Enabled := 0
	MainGui["StickerPrinterCheck"].Enabled := 0
	MainGui["SPELeft"].Enabled := 0
	MainGui["SPERight"].Enabled := 0
}
nm_TabBoostUnLock(){
	global
	MainGui["ShrineAddSlot"].Enabled := 1
	MainGui["ShrineAdd1"].Enabled := 1
	MainGui["ShrineAdd2"].Enabled := 1
	MainGui["ShrineAmount"].Enabled := 1
	MainGui["ShrineIndexOption"].Enabled := 1
	MainGui["ShrineIndex"].Enabled := 1
	MainGui["ShrineLeft"].Enabled := 1
	MainGui["ShrineRight"].Enabled := 1
	MainGui["FB1Left"].Enabled := 1
	MainGui["FB1Right"].Enabled := 1
	nm_FieldBooster()
	MainGui["FieldBoosterMinsUpDown"].Enabled := 1
	MainGui["BoostChaserCheck"].Enabled := 1
	MainGui["AutoFieldBoostButton"].Enabled := 1
	MainGui["BoostedFieldSelectButton"].Enabled := 1
	MainGui["HotbarWhile2"].Enabled := 1
	MainGui["HotbarWhile3"].Enabled := 1
	MainGui["HotbarWhile4"].Enabled := 1
	MainGui["HotbarWhile5"].Enabled := 1
	MainGui["HotbarWhile6"].Enabled := 1
	MainGui["HotbarWhile7"].Enabled := 1
	MainGui["HotbarTime2"].Enabled := 1
	MainGui["HotbarTime3"].Enabled := 1
	MainGui["HotbarTime4"].Enabled := 1
	MainGui["HotbarTime5"].Enabled := 1
	MainGui["HotbarTime6"].Enabled := 1
	MainGui["HotbarTime7"].Enabled := 1
	MainGui["HotbarMax2"].Enabled := 1
	MainGui["HotbarMax3"].Enabled := 1
	MainGui["HotbarMax4"].Enabled := 1
	MainGui["HotbarMax5"].Enabled := 1
	MainGui["HotbarMax6"].Enabled := 1
	MainGui["HotbarMax7"].Enabled := 1
	MainGui["StickerStackCheck"].Enabled := 1
	if (StickerStackCheck = 1) {
		MainGui["SSILeft"].Enabled := 1
		MainGui["SSIRight"].Enabled := 1
		MainGui["SSMLeft"].Enabled := 1
		MainGui["SSMRight"].Enabled := 1
		MainGui["StickerStackTimer"].Enabled := 1
		MainGui["StickerStackItemHelp"].Enabled := 1
		MainGui["StickerStackModeHelp"].Enabled := 1
		MainGui["StickerStackSkinsHelp"].Enabled := 1
		if InStr(StickerStackItem, "Sticker") {
			MainGui["StickerStackHive"].Enabled := 1
			MainGui["StickerStackCub"].Enabled := 1
			MainGui["StickerStackVoucher"].Enabled := 1
		}
	}
	MainGui["StickerPrinterCheck"].Enabled := 1
	if (StickerPrinterCheck = 1) {
		MainGui["SPELeft"].Enabled := 1
		MainGui["SPERight"].Enabled := 1
	}
}
nm_TabQuestsLock(){
	global
	MainGui["PolarQuestCheck"].Enabled := 0
	MainGui["PolarQuestGatherInterruptCheck"].Enabled := 0
	MainGui["BuckoQuestCheck"].Enabled := 0
	MainGui["BuckoQuestGatherInterruptCheck"].Enabled := 0
	MainGui["RileyQuestCheck"].Enabled := 0
	MainGui["RileyQuestGatherInterruptCheck"].Enabled := 0
	MainGui["HoneyQuestCheck"].Enabled := 0
	MainGui["BlackQuestCheck"].Enabled := 0
	MainGui["BrownQuestCheck"].Enabled := 0
	MainGui["QuestGatherMins"].Enabled := 0
	MainGui["QuestBoostCheck"].Enabled := 0
	MainGui["QGRBLeft"].Enabled := 0
	MainGui["QGRBRight"].Enabled := 0
}
nm_TabQuestsUnLock(){
	global
	MainGui["PolarQuestCheck"].Enabled := 1
	MainGui["PolarQuestGatherInterruptCheck"].Enabled := 1
	MainGui["BuckoQuestCheck"].Enabled := 1
	MainGui["BuckoQuestGatherInterruptCheck"].Enabled := 1
	MainGui["RileyQuestCheck"].Enabled := 1
	MainGui["RileyQuestGatherInterruptCheck"].Enabled := 1
	MainGui["HoneyQuestCheck"].Enabled := 1
	MainGui["BlackQuestCheck"].Enabled := 1
	MainGui["BrownQuestCheck"].Enabled := 1
	MainGui["QuestGatherMins"].Enabled := 1
	MainGui["QuestBoostCheck"].Enabled := 1
	MainGui["QGRBLeft"].Enabled := 1
	MainGui["QGRBRight"].Enabled := 1
}
nm_TabPlantersLock(){
	global
	MainGui["PlanterMode"].Enabled := 0
	;planters+
	MainGui["TimersButton"].Enabled := 0
	MainGui["NPLeft"].Enabled := 0
	MainGui["NPRight"].Enabled := 0
	Loop 5 {
		MainGui["NP" A_Index "Left"].Enabled := 0
		MainGui["NP" A_Index "Right"].Enabled := 0
	}
	MainGui["N1MinPercentUpDown"].Enabled := 0
	MainGui["N2MinPercentUpDown"].Enabled := 0
	MainGui["N3MinPercentUpDown"].Enabled := 0
	MainGui["N4MinPercentUpDown"].Enabled := 0
	MainGui["N5MinPercentUpDown"].Enabled := 0
	MainGui["MaxAllowedPlanters"].Enabled := 0
	MainGui["AutomaticHarvestInterval"].Enabled := 0
	MainGui["HarvestFullGrown"].Enabled := 0
	MainGui["gotoPlanterField"].Enabled := 0
	MainGui["gatherFieldSipping"].Enabled := 0
	MainGui["ConvertFullBagHarvest"].Enabled := 0
	MainGui["GatherPlanterLoot"].Enabled := 0
	MainGui["HarvestInterval"].Enabled := 0
	MainGui["PlasticPlanterCheck"].Enabled := 0
	MainGui["CandyPlanterCheck"].Enabled := 0
	MainGui["BlueClayPlanterCheck"].Enabled := 0
	MainGui["RedClayPlanterCheck"].Enabled := 0
	MainGui["TackyPlanterCheck"].Enabled := 0
	MainGui["PesticidePlanterCheck"].Enabled := 0
	MainGui["HeatTreatedPlanterCheck"].Enabled := 0
	MainGui["HydroponicPlanterCheck"].Enabled := 0
	MainGui["PetalPlanterCheck"].Enabled := 0
	MainGui["PlanterOfPlentyCheck"].Enabled := 0
	MainGui["PaperPlanterCheck"].Enabled := 0
	MainGui["TicketPlanterCheck"].Enabled := 0
	MainGui["DandelionFieldCheck"].Enabled := 0
	MainGui["SunflowerFieldCheck"].Enabled := 0
	MainGui["MushroomFieldCheck"].Enabled := 0
	MainGui["BlueFlowerFieldCheck"].Enabled := 0
	MainGui["CloverFieldCheck"].Enabled := 0
	MainGui["SpiderFieldCheck"].Enabled := 0
	MainGui["StrawberryFieldCheck"].Enabled := 0
	MainGui["BambooFieldCheck"].Enabled := 0
	MainGui["PineappleFieldCheck"].Enabled := 0
	MainGui["StumpFieldCheck"].Enabled := 0
	MainGui["CactusFieldCheck"].Enabled := 0
	MainGui["PumpkinFieldCheck"].Enabled := 0
	MainGui["PineTreeFieldCheck"].Enabled := 0
	MainGui["RoseFieldCheck"].Enabled := 0
	MainGui["MountainTopFieldCheck"].Enabled := 0
	MainGui["CoconutFieldCheck"].Enabled := 0
	MainGui["PepperFieldCheck"].Enabled := 0
	;manual
	MainGui["MHILeft"].Enabled := 0
	MainGui["MHIRight"].Enabled := 0
	Static ManualPlantersControls := ["MPageLeft", "MPageRight", "MSlot1Left", "MSlot1Right", "MSlot2Left", "MSlot2Right", "MSlot3Left", "MSlot3Right"
	, "MPuffModeA", "MPuffMode1", "MPuffMode2", "MPuffMode3", "MPuffModeHelp", "MPlanterGatherA", "MPlanterGather1", "MPlanterGather2", "MPlanterGather3", "MPlanterGatherHelp", "MConvertFullBagHarvest", "MGatherPlanterLoot"
	, "MSlot1Cycle1Planter", "MSlot1Cycle2Planter", "MSlot1Cycle3Planter", "MSlot1Cycle4Planter", "MSlot1Cycle5Planter", "MSlot1Cycle6Planter", "MSlot1Cycle7Planter", "MSlot1Cycle8Planter", "MSlot1Cycle9Planter"
	, "MSlot1Cycle1Field", "MSlot1Cycle2Field", "MSlot1Cycle3Field", "MSlot1Cycle4Field", "MSlot1Cycle5Field", "MSlot1Cycle6Field", "MSlot1Cycle7Field", "MSlot1Cycle8Field", "MSlot1Cycle9Field"
	, "MSlot1Cycle1Glitter", "MSlot1Cycle2Glitter", "MSlot1Cycle3Glitter", "MSlot1Cycle4Glitter", "MSlot1Cycle5Glitter", "MSlot1Cycle6Glitter", "MSlot1Cycle7Glitter", "MSlot1Cycle8Glitter", "MSlot1Cycle9Glitter"
	, "MSlot1Cycle1AutoFull", "MSlot1Cycle2AutoFull", "MSlot1Cycle3AutoFull", "MSlot1Cycle4AutoFull", "MSlot1Cycle5AutoFull", "MSlot1Cycle6AutoFull", "MSlot1Cycle7AutoFull", "MSlot1Cycle8AutoFull", "MSlot1Cycle9AutoFull"
	, "MSlot2Cycle1Planter", "MSlot2Cycle2Planter", "MSlot2Cycle3Planter", "MSlot2Cycle4Planter", "MSlot2Cycle5Planter", "MSlot2Cycle6Planter", "MSlot2Cycle7Planter", "MSlot2Cycle8Planter", "MSlot2Cycle9Planter"
	, "MSlot2Cycle1Field", "MSlot2Cycle2Field", "MSlot2Cycle3Field", "MSlot2Cycle4Field", "MSlot2Cycle5Field", "MSlot2Cycle6Field", "MSlot2Cycle7Field", "MSlot2Cycle8Field", "MSlot2Cycle9Field"
	, "MSlot2Cycle1Glitter", "MSlot2Cycle2Glitter", "MSlot2Cycle3Glitter", "MSlot2Cycle4Glitter", "MSlot2Cycle5Glitter", "MSlot2Cycle6Glitter", "MSlot2Cycle7Glitter", "MSlot2Cycle8Glitter", "MSlot2Cycle9Glitter"
	, "MSlot2Cycle1AutoFull", "MSlot2Cycle2AutoFull", "MSlot2Cycle3AutoFull", "MSlot2Cycle4AutoFull", "MSlot2Cycle5AutoFull", "MSlot2Cycle6AutoFull", "MSlot2Cycle7AutoFull", "MSlot2Cycle8AutoFull", "MSlot2Cycle9AutoFull"
	, "MSlot3Cycle1Planter", "MSlot3Cycle2Planter", "MSlot3Cycle3Planter", "MSlot3Cycle4Planter", "MSlot3Cycle5Planter", "MSlot3Cycle6Planter", "MSlot3Cycle7Planter", "MSlot3Cycle8Planter", "MSlot3Cycle9Planter"
	, "MSlot3Cycle1Field", "MSlot3Cycle2Field", "MSlot3Cycle3Field", "MSlot3Cycle4Field", "MSlot3Cycle5Field", "MSlot3Cycle6Field", "MSlot3Cycle7Field", "MSlot3Cycle8Field", "MSlot3Cycle9Field"
	, "MSlot3Cycle1Glitter", "MSlot3Cycle2Glitter", "MSlot3Cycle3Glitter", "MSlot3Cycle4Glitter", "MSlot3Cycle5Glitter", "MSlot3Cycle6Glitter", "MSlot3Cycle7Glitter", "MSlot3Cycle8Glitter", "MSlot3Cycle9Glitter"
	, "MSlot3Cycle1AutoFull", "MSlot3Cycle2AutoFull", "MSlot3Cycle3AutoFull", "MSlot3Cycle4AutoFull", "MSlot3Cycle5AutoFull", "MSlot3Cycle6AutoFull", "MSlot3Cycle7AutoFull", "MSlot3Cycle8AutoFull", "MSlot3Cycle9AutoFull"]
	For v in ManualPlantersControls
		MainGui[v].Enabled := 0
}
nm_TabPlantersUnLock(){
	global
	MainGui["PlanterMode"].Enabled := 1
	;planters+
	MainGui["TimersButton"].Enabled := 1
	MainGui["NPLeft"].Enabled := 1
	MainGui["NPRight"].Enabled := 1
	MainGui["NP1Left"].Enabled := 1
	MainGui["NP1Right"].Enabled := 1
	nm_NectarPriority()
	MainGui["N1MinPercentUpDown"].Enabled := 1
	MainGui["N2MinPercentUpDown"].Enabled := 1
	MainGui["N3MinPercentUpDown"].Enabled := 1
	MainGui["N4MinPercentUpDown"].Enabled := 1
	MainGui["N5MinPercentUpDown"].Enabled := 1
	MainGui["MaxAllowedPlanters"].Enabled := 1
	MainGui["AutomaticHarvestInterval"].Enabled := 1
	MainGui["HarvestFullGrown"].Enabled := 1
	MainGui["gotoPlanterField"].Enabled := 1
	MainGui["gatherFieldSipping"].Enabled := 1
	MainGui["ConvertFullBagHarvest"].Enabled := 1
	MainGui["GatherPlanterLoot"].Enabled := 1
	MainGui["HarvestInterval"].Enabled := 1
	MainGui["PlasticPlanterCheck"].Enabled := 1
	MainGui["CandyPlanterCheck"].Enabled := 1
	MainGui["BlueClayPlanterCheck"].Enabled := 1
	MainGui["RedClayPlanterCheck"].Enabled := 1
	MainGui["TackyPlanterCheck"].Enabled := 1
	MainGui["PesticidePlanterCheck"].Enabled := 1
	MainGui["HeatTreatedPlanterCheck"].Enabled := 1
	MainGui["HydroponicPlanterCheck"].Enabled := 1
	MainGui["PetalPlanterCheck"].Enabled := 1
	MainGui["PlanterOfPlentyCheck"].Enabled := 1
	MainGui["PaperPlanterCheck"].Enabled := 1
	MainGui["TicketPlanterCheck"].Enabled := 1
	MainGui["DandelionFieldCheck"].Enabled := 1
	MainGui["SunflowerFieldCheck"].Enabled := 1
	MainGui["MushroomFieldCheck"].Enabled := 1
	MainGui["BlueFlowerFieldCheck"].Enabled := 1
	MainGui["CloverFieldCheck"].Enabled := 1
	MainGui["SpiderFieldCheck"].Enabled := 1
	MainGui["StrawberryFieldCheck"].Enabled := 1
	MainGui["BambooFieldCheck"].Enabled := 1
	MainGui["PineappleFieldCheck"].Enabled := 1
	MainGui["StumpFieldCheck"].Enabled := 1
	MainGui["CactusFieldCheck"].Enabled := 1
	MainGui["PumpkinFieldCheck"].Enabled := 1
	MainGui["PineTreeFieldCheck"].Enabled := 1
	MainGui["RoseFieldCheck"].Enabled := 1
	MainGui["MountainTopFieldCheck"].Enabled := 1
	MainGui["CoconutFieldCheck"].Enabled := 1
	MainGui["PepperFieldCheck"].Enabled := 1
	;manual
	MainGui["MHILeft"].Enabled := 1
	MainGui["MHIRight"].Enabled := 1
	MainGui["MSlot1Cycle1Planter"].Enabled := 1
	MainGui["MPuffModeA"].Enabled := 1
	MainGui["MPuffModeHelp"].Enabled := 1
	MainGui["MPlanterGatherA"].Enabled := 1
	MainGui["MPlanterGatherHelp"].Enabled := 1
	MainGui["MConvertFullBagHarvest"].Enabled := 1
	MainGui["MGatherPlanterLoot"].Enabled := 1
	mp_UpdatePage()
	mp_UpdateControls()
}
nm_TabStatusLock(){
	MainGui["StatusLogReverse"].Enabled := 0
	MainGui["ResetTotalStats"].Enabled := 0
	MainGui["WebhookGUI"].Enabled := 0
}
nm_TabStatusUnLock(){
	MainGui["StatusLogReverse"].Enabled := 1
	MainGui["ResetTotalStats"].Enabled := 1
	MainGui["WebhookGUI"].Enabled := 1
}
nm_TabSettingsLock(){
	global
	MainGui["GuiTheme"].Enabled := 0
	MainGui["GuiTransparencyUpDown"].Enabled := 0
	MainGui["AlwaysOnTop"].Enabled := 0
	MainGui["KeyDelay"].Enabled := 0
	MainGui["MoveSpeedNum"].Enabled := 0
	MainGui["RMLeft"].Enabled := 0
	MainGui["RMRight"].Enabled := 0
	MainGui["MMLeft"].Enabled := 0
	MainGui["MMRight"].Enabled := 0
	MainGui["STLeft"].Enabled := 0
	MainGui["STRight"].Enabled := 0
	MainGui["CBLeft"].Enabled := 0
	MainGui["CBRight"].Enabled := 0
	MainGui["CMLeft"].Enabled := 0
	MainGui["CMRight"].Enabled := 0
	MainGui["ConvertMins"].Enabled := 0
	MainGui["DisableToolUse"].Enabled := 0
	MainGui["AnnounceGuidingStar"].Enabled := 0
	MainGui["HideErrors"].Enabled := 0
	MainGui["NewWalk"].Enabled := 0
	MainGui["HiveSlot"].Enabled := 0
	MainGui["HiveBees"].Enabled := 0
	MainGui["HiveBeesHelp"].Enabled := 0
	MainGui["PrivServer"].Enabled := 0
	MainGui["PublicFallback"].Enabled := 0
	MainGui["ResetFieldDefaultsButton"].Enabled := 0
	MainGui["ResetAllButton"].Enabled := 0
	MainGui["TestReconnectButton"].Enabled := 0
	MainGui["ReconnectMethodHelp"].Enabled := 0
	MainGui["ReconnectInterval"].Enabled := 0
	MainGui["ReconnectHour"].Enabled := 0
	MainGui["ReconnectMin"].Enabled := 0
	MainGui["ReconnectTimeHelp"].Enabled := 0
	MainGui["PublicFallbackHelp"].Enabled := 0
	MainGui["RefreshDetectedApplication"].Enabled := 0
	MainGui["DetectedApplicationHelp"].Enabled := 0
	MainGui["NewWalkHelp"].Enabled := 0
	MainGui["ClaimMethodHelp"].Enabled := 0
	MainGui["CheckUpdates"].Enabled := 0
}
nm_TabSettingsUnLock(){
	global
	MainGui["GuiTheme"].Enabled := 1
	MainGui["GuiTransparencyUpDown"].Enabled := 1
	MainGui["AlwaysOnTop"].Enabled := 1
	MainGui["KeyDelay"].Enabled := 1
	MainGui["MoveSpeedNum"].Enabled := 1
	MainGui["RMLeft"].Enabled := 1
	MainGui["RMRight"].Enabled := 1
	MainGui["MMLeft"].Enabled := 1
	MainGui["MMRight"].Enabled := 1
	MainGui["STLeft"].Enabled := 1
	MainGui["STRight"].Enabled := 1
	MainGui["CBLeft"].Enabled := 1
	MainGui["CBRight"].Enabled := 1
	MainGui["CMLeft"].Enabled := 1
	MainGui["CMRight"].Enabled := 1
	if (ConvertBalloon="every")
		MainGui["ConvertMins"].Enabled := 1
	MainGui["DisableToolUse"].Enabled := 1
	MainGui["AnnounceGuidingStar"].Enabled := 1
	MainGui["HideErrors"].Enabled := 1
	MainGui["NewWalk"].Enabled := 1
	MainGui["HiveSlot"].Enabled := 1
	MainGui["HiveBees"].Enabled := 1
	MainGui["HiveBeesHelp"].Enabled := 1
	MainGui["PrivServer"].Enabled := 1
	MainGui["PublicFallback"].Enabled := 1
	MainGui["ResetFieldDefaultsButton"].Enabled := 1
	MainGui["ResetAllButton"].Enabled := 1
	MainGui["TestReconnectButton"].Enabled := 1
	MainGui["ReconnectMethodHelp"].Enabled := 1
	MainGui["ReconnectInterval"].Enabled := 1
	MainGui["ReconnectHour"].Enabled := 1
	MainGui["ReconnectMin"].Enabled := 1
	MainGui["ReconnectTimeHelp"].Enabled := 1
	MainGui["PublicFallbackHelp"].Enabled := 1
	MainGui["RefreshDetectedApplication"].Enabled := 1
	MainGui["DetectedApplicationHelp"].Enabled := 1
	MainGui["NewWalkHelp"].Enabled := 1
	MainGui["ClaimMethodHelp"].Enabled := 1
	MainGui["CheckUpdates"].Enabled := 1
}
nm_TabMiscLock(){
	MainGui["BasicEggHatcherButton"].Enabled := 0
	MainGui["BitterberryFeederButton"].Enabled := 0
	MainGui["GenerateBeeListButton"].Enabled := 0
	MainGui["BSSCalculatorsButton"].Enabled := 0
	MainGui["AutoClickerGUI"].Enabled := 0
	MainGui["RobloxFPSButton"].Enabled := 0
	MainGui["HotkeyGUI"].Enabled := 0
	MainGui["DebugLogGUI"].Enabled := 0
	MainGui["AutoStartManagerGUI"].Enabled := 0
	MainGui["NightAnnouncementGUI"].Enabled := 0
	MainGui["ReportBugButton"].Enabled := 0
	MainGui["MakeSuggestionButton"].Enabled := 0
	MainGui["AutoMutatorButton"].Enabled := 0
}
nm_TabMiscUnLock(){
	MainGui["BasicEggHatcherButton"].Enabled := 1
	MainGui["BitterberryFeederButton"].Enabled := 1
	MainGui["GenerateBeeListButton"].Enabled := 1
	MainGui["BSSCalculatorsButton"].Enabled := 1
	MainGui["AutoClickerGUI"].Enabled := 1
	MainGui["RobloxFPSButton"].Enabled := 1
	MainGui["HotkeyGUI"].Enabled := 1
	MainGui["DebugLogGUI"].Enabled := 1
	MainGui["AutoStartManagerGUI"].Enabled := 1
	MainGui["NightAnnouncementGUI"].Enabled := 1
	MainGui["ReportBugButton"].Enabled := 1
	MainGui["MakeSuggestionButton"].Enabled := 1
	MainGui["AutoMutatorButton"].Enabled := 1
}

;update config
nm_saveConfig(GuiCtrl, *){
	global
	switch GuiCtrl.Type, 0 {
		case "DDL":
		%GuiCtrl.Name% := GuiCtrl.Text
		default: ; "CheckBox", "Edit", "UpDown", "Slider"
		%GuiCtrl.Name% := GuiCtrl.Value
	}
	IniWrite %GuiCtrl.Name%, "settings\nm_config.ini", GuiCtrl.Section, GuiCtrl.Name
}

;link buttons
DiscordLink(*){
	nm_RunDiscord("invite/xbkXjwWh8U")
}
GitHubRepoLink(*){
	Run "https://github.com/NatroTeam/NatroMacro"
}
GitHubReleaseLink(*){
	Run "https://github.com/" UpdateRepo "/commits/" UpdateBranch
}
nm_RunDiscord(path){
	static cmd := Buffer(512), init := (DllCall("shlwapi\AssocQueryString", "Int",0, "Int",1, "Str","discord", "Str","open", "Ptr",cmd.Ptr, "IntP",512),
		DllCall("Shell32\SHEvaluateSystemCommandTemplate", "Ptr",cmd.Ptr, "PtrP",&pEXE:=0,"Ptr",0,"PtrP",&pPARAMS:=0))
	, exe := (pEXE > 0) ? StrGet(pEXE) : ""
	, params := (pPARAMS > 0) ? StrGet(pPARAMS) : ""
	, appenabled := (StrLen(exe) > 0)

	Run appenabled ? ('"' exe '" ' StrReplace(params, "%1", "discord://-/" path)) : ('"https://discord.com/' path '"')
}

;(used to update GUI with info fetched from GitHub)
AsyncHttpRequest(method, url, func?, headers?)
{
	req := ComObject("Msxml2.XMLHTTP")
	req.open(method, url, true)
	if IsSet(headers)
		for h, v in headers
			req.setRequestHeader(h, v)
	IsSet(func) && (req.onreadystatechange := func.Bind(req))
	req.send()
}

;current field up/down
nm_currentFieldUp(*){
	global CurrentField, CurrentFieldNum
	if(CurrentFieldNum=1) { ;wrap around to bottom
		if(FieldName3!="None") {
			CurrentFieldNum:=3
			CurrentField:=FieldName3
		} else if (FieldName2!="None") {
			CurrentFieldNum:=2
			CurrentField:=FieldName2
		} else {
			CurrentFieldNum:=1
			CurrentField:=FieldName1
		}
	} else if(CurrentFieldNum=2) {
		CurrentFieldNum:=1
		CurrentField:=FieldName1
	} else if(CurrentFieldNum=3) {
		CurrentFieldNum:=2
		CurrentField:=FieldName2
	}
	MainGui["CurrentField"].Text := CurrentField
	IniWrite CurrentFieldNum, "settings\nm_config.ini", "Gather", "CurrentFieldNum"
}
nm_currentFieldDown(*){
	global CurrentField, CurrentFieldNum
	if(CurrentFieldNum=1) {
		if(FieldName2!="None") {
			CurrentFieldNum:=2
			CurrentField:=FieldName2
		} else { ;default to 1
			CurrentFieldNum:=1
			CurrentField:=FieldName1
		}
	} else if(CurrentFieldNum=2) {
		if(FieldName3!="None") {
			CurrentFieldNum:=3
			CurrentField:=FieldName3
		} else { ;default to 1
			CurrentFieldNum:=1
			CurrentField:=FieldName1
		}
	} else if(CurrentFieldNum=3) {
		CurrentFieldNum:=1
		CurrentField:=FieldName1
	}
	MainGui["CurrentField"].Text := CurrentField
	IniWrite CurrentFieldNum, "settings\nm_config.ini", "Gather", "CurrentFieldNum"
}

;error balloon tip (used to show info on incorrect inputs)
nm_ShowErrorBalloonTip(Ctrl, Title, Text){
	EBT := Buffer(4 * A_PtrSize, 0)
	NumPut("UInt", 4 * A_PtrSize
		, "Ptr", StrPtr(Title)
		, "Ptr", StrPtr(Text)
		, "UInt", 3, EBT)
	DllCall("SendMessage", "UPtr", Ctrl.Hwnd, "UInt", 0x1503, "Ptr", 0, "Ptr", EBT.Ptr, "Ptr")
}

;cursor changing
SetCursor(name:=0){
    global CUSTOM_CURSOR
    static cursor_types := Map(
		"IDC_APPSTARTING", 32650,
		"IDC_ARROW", 32512,
		"IDC_CROSS", 32515,
		"IDC_HAND", 32649,
		"IDC_HELP", 32651,
		"IDC_IBEAM", 32513,
		"IDC_NO", 32648,
		"IDC_SIZEALL", 32646,
		"IDC_SIZENESW", 32643,
		"IDC_SIZENWSE", 32642,
		"IDC_SIZEWE", 32644,
		"IDC_SIZENS", 32645,
		"IDC_UPARROW", 32516,
		"IDC_WAIT", 32514
	)

	if !name {
        CUSTOM_CURSOR := 0
		DllCall("SetCursor", "Ptr", 0)
        return
    }
    CUSTOM_CURSOR := 1

    if !cursor_types.Has(name)
        throw Error("Invalid cursor type. see https://learn.microsoft.com/en-us/windows/win32/menurc/about-cursors")

	HCURSOR := DllCall("LoadCursor", "Ptr", 0, "uint", cursor_types[name])
	DllCall("SetCursor", "Ptr", HCURSOR)
}

;text control positioning functions
CenterText(Text1, Text2, Font, w:=260)
{
	w1 := TextExtent(Text1.Text, Font), w2 := TextExtent(Text2.Text, Font)
	Text1.Move(x1 := (w - w1 - w2)//2, , w1), Text2.Move(x1 + w1, , w2)
	Text1.Redraw(), Text2.Redraw()
}
TextExtent(text, textCtrl)
{
	hDC := DllCall("GetDC", "Ptr", textCtrl.Hwnd, "Ptr")
	hFold := DllCall("SelectObject", "Ptr", hDC, "Ptr", SendMessage(0x31, , , textCtrl), "Ptr")
	nSize := Buffer(8)
	DllCall("GetTextExtentPoint32", "Ptr", hDC, "Str", text, "Int", StrLen(text), "Ptr", nSize)
	DllCall("SelectObject", "Ptr", hDC, "Ptr", hFold)
	DllCall("ReleaseDC", "Ptr", textCtrl.Hwnd, "Ptr", hDC)
	return NumGet(nSize, 0, "UInt")
}

;miscellaneous functions
ValidateNumber(&var, default := 0) => IsNumber(var) ? var : (var := default)
ValidateInt(&var, default := 0) => IsInteger(var) ? var : (var := default)

; GATHER TAB
; ------------------------
nm_FieldSelect1(GuiCtrl?, *){
	global FieldName1, CurrentFieldNum, CurrentField
	if IsSet(GuiCtrl) {
		FieldName1 := MainGui["FieldName1"].Text
		nm_FieldDefaults(1)
		IniWrite FieldName1, "settings\nm_config.ini", "Gather", "FieldName1"
	}
	CurrentFieldNum:=1
	IniWrite CurrentFieldNum, "settings\nm_config.ini", "Gather", "CurrentFieldNum"
	MainGui["CurrentField"].Text := FieldName1
	CurrentField:=FieldName1
	nm_WebhookEasterEgg()
}
nm_FieldSelect2(GuiCtrl?, *){
	global
	local hBM
	if IsSet(GuiCtrl)
		FieldName2 := MainGui["FieldName2"].Text
	if(FieldName2!="none"){
		MainGui["FieldName3"].Enabled := 1
		MainGui["FieldPattern2"].Enabled := 1
		MainGui["FieldPatternSize2UpDown"].Enabled := 1
		MainGui["FieldPatternReps2"].Enabled := 1
		MainGui["FieldPatternShift2"].Enabled := 1
		MainGui["FieldPatternInvertFB2"].Enabled := 1
		MainGui["FieldPatternInvertLR2"].Enabled := 1
		MainGui["FieldUntilMins2"].Enabled := 1
		MainGui["FieldUntilPack2UpDown"].Enabled := 1
		MainGui["FieldSprinklerDist2"].Enabled := 1
		MainGui["FieldRotateTimes2"].Enabled := 1
		MainGui["FieldDriftCheck2"].Enabled := 1
		MainGui["FRD2Left"].Enabled := 1
		MainGui["FRD2Right"].Enabled := 1
		MainGui["FRT2Left"].Enabled := 1
		MainGui["FRT2Right"].Enabled := 1
		MainGui["FSL2Left"].Enabled := 1
		MainGui["FSL2Right"].Enabled := 1
		MainGui["FDCHelp2"].Enabled := 1
		MainGui["CopyGather2"].Enabled := 1
		MainGui["PasteGather3"].Enabled := 1
		MainGui["SaveFieldDefault2"].Enabled := 1
		hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["savefield"])
		MainGui["SaveFieldDefault2"].Value := "HBITMAP:*" hBM
		DllCall("DeleteObject", "ptr", hBM)
	} else {
		FieldName1 := MainGui["FieldName1"].Text
		CurrentFieldNum:=1
		IniWrite CurrentFieldNum, "settings\nm_config.ini", "Gather", "CurrentFieldNum"
		MainGui["CurrentField"].Text := FieldName1
		CurrentField:=FieldName1
		MainGui["FieldPattern2"].Enabled := 0
		MainGui["FieldPatternSize2UpDown"].Enabled := 0
		MainGui["FieldPatternReps2"].Enabled := 0
		MainGui["FieldPatternShift2"].Enabled := 0
		MainGui["FieldPatternInvertFB2"].Enabled := 0
		MainGui["FieldPatternInvertLR2"].Enabled := 0
		MainGui["FieldUntilMins2"].Enabled := 0
		MainGui["FieldUntilPack2UpDown"].Enabled := 0
		MainGui["FieldSprinklerDist2"].Enabled := 0
		MainGui["FieldRotateTimes2"].Enabled := 0
		MainGui["FieldDriftCheck2"].Enabled := 0
		MainGui["FRD2Left"].Enabled := 0
		MainGui["FRD2Right"].Enabled := 0
		MainGui["FRT2Left"].Enabled := 0
		MainGui["FRT2Right"].Enabled := 0
		MainGui["FSL2Left"].Enabled := 0
		MainGui["FSL2Right"].Enabled := 0
		MainGui["FDCHelp2"].Enabled := 0
		MainGui["CopyGather2"].Enabled := 0
		MainGui["PasteGather3"].Enabled := 0
		MainGui["SaveFieldDefault2"].Enabled := 0
		hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["savefielddisabled"])
		MainGui["SaveFieldDefault2"].Value := "HBITMAP:*" hBM
		DllCall("DeleteObject", "ptr", hBM)
		MainGui["FieldName3"].Text := "None"
		MainGui["FieldName3"].Enabled := 0
		nm_fieldSelect3(1)
	}
	if IsSet(GuiCtrl) {
		nm_FieldDefaults(2)
		IniWrite FieldName2, "settings\nm_config.ini", "Gather", "FieldName2"
	}
	nm_WebhookEasterEgg()
}
nm_FieldSelect3(GuiCtrl?, *){
	global
	local hBM
	if IsSet(GuiCtrl)
		FieldName3 := MainGui["FieldName3"].Text
	if(FieldName3!="none"){
		MainGui["FieldPattern3"].Enabled := 1
		MainGui["FieldPatternSize3UpDown"].Enabled := 1
		MainGui["FieldPatternReps3"].Enabled := 1
		MainGui["FieldPatternShift3"].Enabled := 1
		MainGui["FieldPatternInvertFB3"].Enabled := 1
		MainGui["FieldPatternInvertLR3"].Enabled := 1
		MainGui["FieldUntilMins3"].Enabled := 1
		MainGui["FieldUntilPack3UpDown"].Enabled := 1
		MainGui["FieldSprinklerDist3"].Enabled := 1
		MainGui["FieldRotateTimes3"].Enabled := 1
		MainGui["FieldDriftCheck3"].Enabled := 1
		MainGui["FRD3Left"].Enabled := 1
		MainGui["FRD3Right"].Enabled := 1
		MainGui["FRT3Left"].Enabled := 1
		MainGui["FRT3Right"].Enabled := 1
		MainGui["FSL3Left"].Enabled := 1
		MainGui["FSL3Right"].Enabled := 1
		MainGui["FDCHelp3"].Enabled := 1
		MainGui["CopyGather3"].Enabled := 1
		MainGui["SaveFieldDefault3"].Enabled := 1
		hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["savefield"])
		MainGui["SaveFieldDefault3"].Value := "HBITMAP:*" hBM
		DllCall("DeleteObject", "ptr", hBM)
	} else {
		FieldName1 := MainGui["FieldName1"].Text
		CurrentFieldNum:=1
		IniWrite CurrentFieldNum, "settings\nm_config.ini", "Gather", "CurrentFieldNum"
		MainGui["CurrentField"].Text := FieldName1
		CurrentField:=FieldName1
		MainGui["FieldPattern3"].Enabled := 0
		MainGui["FieldPatternSize3UpDown"].Enabled := 0
		MainGui["FieldPatternReps3"].Enabled := 0
		MainGui["FieldPatternShift3"].Enabled := 0
		MainGui["FieldPatternInvertFB3"].Enabled := 0
		MainGui["FieldPatternInvertLR3"].Enabled := 0
		MainGui["FieldUntilMins3"].Enabled := 0
		MainGui["FieldUntilPack3UpDown"].Enabled := 0
		MainGui["FieldSprinklerDist3"].Enabled := 0
		MainGui["FieldRotateTimes3"].Enabled := 0
		MainGui["FieldDriftCheck3"].Enabled := 0
		MainGui["FRD3Left"].Enabled := 0
		MainGui["FRD3Right"].Enabled := 0
		MainGui["FRT3Left"].Enabled := 0
		MainGui["FRT3Right"].Enabled := 0
		MainGui["FSL3Left"].Enabled := 0
		MainGui["FSL3Right"].Enabled := 0
		MainGui["FDCHelp3"].Enabled := 0
		MainGui["CopyGather3"].Enabled := 0
		MainGui["SaveFieldDefault3"].Enabled := 0
		hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["savefielddisabled"])
		MainGui["SaveFieldDefault3"].Value := "HBITMAP:*" hBM
		DllCall("DeleteObject", "ptr", hBM)
	}
	if IsSet(GuiCtrl) {
		nm_FieldDefaults(3)
		IniWrite FieldName3, "settings\nm_config.ini", "Gather", "FieldName3"
	}
	nm_WebhookEasterEgg()
}
nm_FieldDefaults(num){
	global FieldDefault, FieldPatternSizeArr
		, FieldName1, FieldName2, FieldName3
		, FieldPattern1, FieldPattern2, FieldPattern3
		, FieldPatternSize1, FieldPatternSize2, FieldPatternSize3
		, FieldPatternReps1, FieldPatternReps2, FieldPatternReps3
		, FieldPatternShift1, FieldPatternShift2, FieldPatternShift3
		, FieldPatternInvertFB1, FieldPatternInvertFB2, FieldPatternInvertFB3
		, FieldPatternInvertLR1, FieldPatternInvertLR2, FieldPatternInvertLR3
		, FieldUntilMins1, FieldUntilMins2, FieldUntilMins3
		, FieldUntilPack1, FieldUntilPack2, FieldUntilPack3
		, FieldReturnType1, FieldReturnType2, FieldReturnType3
		, FieldSprinklerLoc1, FieldSprinklerLoc2, FieldSprinklerLoc3
		, FieldSprinklerDist1, FieldSprinklerDist2, FieldSprinklerDist3
		, FieldRotateDirection1, FieldRotateDirection2, FieldRotateDirection3
		, FieldRotateTimes1, FieldRotateTimes2, FieldRotateTimes3
		, FieldDriftCheck1, FieldDriftCheck2, FieldDriftCheck3
		, patternlist, disableSave:=1

	FieldName%num% := MainGui["FieldName" num].Text
	if(FieldName%num%="none") {
		FieldPattern%num%:="Lines"
		FieldPatternSize%num%:="M"
		FieldPatternReps%num%:=3
		FieldPatternShift%num%:=0
		FieldPatternInvertFB%num%:=0
		FieldPatternInvertLR%num%:=0
		FieldUntilMins%num%:=15
		FieldUntilPack%num%:=95
		FieldReturnType%num%:="Walk"
		FieldSprinklerLoc%num%:="Center"
		FieldSprinklerDist%num%:=10
		FieldRotateDirection%num%:="None"
		FieldRotateTimes%num%:=1
		FieldDriftCheck%num%:=1
	} else {
		FieldPattern%num%:=FieldDefault[FieldName%num%]["pattern"]
		FieldPatternSize%num%:=FieldDefault[FieldName%num%]["size"]
		FieldPatternReps%num%:=FieldDefault[FieldName%num%]["width"]
		FieldPatternShift%num%:=FieldDefault[FieldName%num%]["shiftlock"]
		FieldPatternInvertFB%num%:=FieldDefault[FieldName%num%]["invertFB"]
		FieldPatternInvertLR%num%:=FieldDefault[FieldName%num%]["invertLR"]
		FieldUntilMins%num%:=FieldDefault[FieldName%num%]["gathertime"]
		FieldUntilPack%num%:=FieldDefault[FieldName%num%]["percent"]
		FieldReturnType%num%:=FieldDefault[FieldName%num%]["convert"]
		FieldSprinklerLoc%num%:=FieldDefault[FieldName%num%]["sprinkler"]
		FieldSprinklerDist%num%:=FieldDefault[FieldName%num%]["distance"]
		FieldRotateDirection%num%:=FieldDefault[FieldName%num%]["camera"]
		FieldRotateTimes%num%:=FieldDefault[FieldName%num%]["turns"]
		FieldDriftCheck%num%:=FieldDefault[FieldName%num%]["drift"]
	}
	MainGui["FieldPattern" num].Text := FieldPattern%num%
	MainGui["FieldPatternSize" num].Text := FieldPatternSize%num%
	MainGui["FieldPatternSize" num "UpDown"].Value := FieldPatternSizeArr[FieldPatternSize%num%]
	MainGui["FieldPatternReps" num].Value := FieldPatternReps%num%
	MainGui["FieldPatternShift" num].Value := FieldPatternShift%num%
	MainGui["FieldPatternInvertFB" num].Value := FieldPatternInvertFB%num%
	MainGui["FieldPatternInvertLR" num].Value := FieldPatternInvertLR%num%
	MainGui["FieldUntilMins" num].Value := FieldUntilMins%num%
	MainGui["FieldUntilPack" num].Text := FieldUntilPack%num%
	MainGui["FieldUntilPack" num "UpDown"].Value := FieldUntilPack%num%//5
	MainGui["FieldReturnType" num].Text := FieldReturnType%num%
	MainGui["FieldSprinklerLoc" num].Text := FieldSprinklerLoc%num%
	MainGui["FieldSprinklerDist" num].Value := FieldSprinklerDist%num%
	MainGui["FieldRotateDirection" num].Text := FieldRotateDirection%num%
	MainGui["FieldRotateTimes" num].Value := FieldRotateTimes%num%
	MainGui["FieldDriftCheck" num].Value := FieldDriftCheck%num%
	IniWrite FieldPattern%num%, "settings\nm_config.ini", "Gather", "FieldPattern" num
	IniWrite FieldPatternSize%num%, "settings\nm_config.ini", "Gather", "FieldPatternSize" num
	IniWrite FieldPatternReps%num%, "settings\nm_config.ini", "Gather", "FieldPatternReps" num
	IniWrite FieldPatternShift%num%, "settings\nm_config.ini", "Gather", "FieldPatternShift" num
	IniWrite FieldPatternInvertFB%num%, "settings\nm_config.ini", "Gather", "FieldPatternInvertFB" num
	IniWrite FieldPatternInvertLR%num%, "settings\nm_config.ini", "Gather", "FieldPatternInvertLR" num
	IniWrite FieldUntilMins%num%, "settings\nm_config.ini", "Gather", "FieldUntilMins" num
	IniWrite FieldUntilPack%num%, "settings\nm_config.ini", "Gather", "FieldUntilPack" num
	IniWrite FieldReturnType%num%, "settings\nm_config.ini", "Gather", "FieldReturnType" num
	IniWrite FieldSprinklerLoc%num%, "settings\nm_config.ini", "Gather", "FieldSprinklerLoc" num
	IniWrite FieldSprinklerDist%num%, "settings\nm_config.ini", "Gather", "FieldSprinklerDist" num
	IniWrite FieldRotateDirection%num%, "settings\nm_config.ini", "Gather", "FieldRotateDirection" num
	IniWrite FieldRotateTimes%num%, "settings\nm_config.ini", "Gather", "FieldRotateTimes" num
	IniWrite FieldDriftCheck%num%, "settings\nm_config.ini", "Gather", "FieldDriftCheck" num
	disableSave:=0
}
nm_FDCHelp(*){
	MsgBox "
	(
	DESCRIPTION:
	Field Drift Compensation is a way to stop what we call field drift (AKA falling/running out of the field.)
	Enabling this checkbox will re-align you to your saturator every so often by searching for the neon blue pixel and moving towards it.

	Note that this feature requires The Supreme Saturator, otherwise you will drift more. If you would like more info, join our Discord.
	)", "Field Drift Compensation", 0x40000
}
nm_FieldPatternSize(GuiCtrl, *){
	global
	static arr := ["XS","S","M","L","XL"]
	local k
	MainGui[k := StrReplace(GuiCtrl.Name, "UpDown")].Text := %k% := arr[GuiCtrl.Value]
	IniWrite %k%, "settings\nm_config.ini", "Gather", k
}
nm_FieldRotateDirection(GuiCtrl, *){
	global
	static val := ["None", "Left", "Right"], l := val.Length
	local i, index

	switch GuiCtrl.Name, 0
	{
		case "FRD1Left", "FRD1Right":
		index := 1
		case "FRD2Left", "FRD2Right":
		index := 2
		case "FRD3Left", "FRD3Right":
		index := 3
	}

	i := (FieldRotateDirection%index% = "None") ? 1 : (FieldRotateDirection%index% = "Left") ? 2 : 3

	MainGui["FieldRotateDirection" index].Text := FieldRotateDirection%index% := val[(GuiCtrl.Name = "FRD" index "Right") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	IniWrite FieldRotateDirection%index%, "settings\nm_config.ini", "Gather", "FieldRotateDirection" index
}
nm_FieldUntilPack(GuiCtrl, *){
	global
	local k
	MainGui[k := StrReplace(GuiCtrl.Name, "UpDown")].Text := %k% := GuiCtrl.Value * 5
	IniWrite %k%, "settings\nm_config.ini", "Gather", k
}
nm_FieldReturnType(GuiCtrl, *){
	global
	static val := ["Walk", "Reset"], l := val.Length
	local i, index

	switch GuiCtrl.Name, 0
	{
		case "FRT1Left", "FRT1Right":
		index := 1
		case "FRT2Left", "FRT2Right":
		index := 2
		case "FRT3Left", "FRT3Right":
		index := 3
	}

	i := (FieldReturnType%index% = "Walk") ? 1 : 2

	MainGui["FieldReturnType" index].Text := FieldReturnType%index% := val[(GuiCtrl.Name = "FRT" index "Right") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	IniWrite FieldReturnType%index%, "settings\nm_config.ini", "Gather", "FieldReturnType" index
}
nm_FieldSprinklerLoc(GuiCtrl, *){
	global
	static val := ["Center", "Upper Left", "Upper", "Upper Right", "Right", "Lower Right", "Lower", "Lower Left", "Left"], l := val.Length
	local i, index

	switch GuiCtrl.Name, 0
	{
		case "FSL1Left", "FSL1Right":
		index := 1
		case "FSL2Left", "FSL2Right":
		index := 2
		case "FSL3Left", "FSL3Right":
		index := 3
	}

	switch FieldSprinklerLoc%index%, 0
	{
		case "Center":
		i := 1
		case "Upper Left":
		i := 2
		case "Upper":
		i := 3
		case "Upper Right":
		i := 4
		case "Right":
		i := 5
		case "Lower Right":
		i := 6
		case "Lower":
		i := 7
		case "Lower Left":
		i := 8
		default:
		i := 9
	}

	MainGui["FieldSprinklerLoc" index].Text := FieldSprinklerLoc%index% := val[(GuiCtrl.Name = "FSL" index "Right") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	IniWrite FieldSprinklerLoc%index%, "settings\nm_config.ini", "Gather", "FieldSprinklerLoc" index
}
nm_SaveFieldDefault(GuiCtrl, *){
	global
	local i,k,v
	i := SubStr(GuiCtrl.Name, -1)
	if (FieldName%i% != "None")
	{
		if (MsgBox("Update " FieldName%i% " default settings with the currently selected settings? These will become the default settings when you change to this field.`n`n"
			. "The macro will use the updated settings when gathering for Quests/Planters.", "Change Field Defaults", 0x40044 " Owner" MainGui.Hwnd) = "Yes")
		{
			FieldDefault[FieldName%i%]["pattern"]:=FieldPattern%i%
			FieldDefault[FieldName%i%]["size"]:=FieldPatternSize%i%
			FieldDefault[FieldName%i%]["width"]:=FieldPatternReps%i%
			FieldDefault[FieldName%i%]["shiftlock"]:=FieldPatternShift%i%
			FieldDefault[FieldName%i%]["invertFB"]:=FieldPatternInvertFB%i%
			FieldDefault[FieldName%i%]["invertLR"]:=FieldPatternInvertLR%i%
			FieldDefault[FieldName%i%]["gathertime"]:=FieldUntilMins%i%
			FieldDefault[FieldName%i%]["percent"]:=FieldUntilPack%i%
			FieldDefault[FieldName%i%]["convert"]:=FieldReturnType%i%
			FieldDefault[FieldName%i%]["sprinkler"]:=FieldSprinklerLoc%i%
			FieldDefault[FieldName%i%]["distance"]:=FieldSprinklerDist%i%
			FieldDefault[FieldName%i%]["camera"]:=FieldRotateDirection%i%
			FieldDefault[FieldName%i%]["turns"]:=FieldRotateTimes%i%
			FieldDefault[FieldName%i%]["drift"]:=FieldDriftCheck%i%
			for k,v in FieldDefault[FieldName%i%]
				IniWrite v, "settings\field_config.ini", FieldName%i%, k
		}
	}
}
nm_CopyGatherSettings(GuiCtrl, *){
	static q := Chr(34), ob := Chr(123), cb := Chr(125)
	local i := SubStr(GuiCtrl.Name, -1)
	A_Clipboard := ob q "Name" q ":" q FieldName%i% q ","
		. q "Pattern" q ":" q FieldPattern%i% q ","
		. q "DriftCheck" q ":" FieldDriftCheck%i% ","
		. q "PatternInvertFB" q ":" FieldPatternInvertFB%i% ","
		. q "PatternInvertLR" q ":" FieldPatternInvertLR%i% ","
		. q "PatternReps" q ":" FieldPatternReps%i% ","
		. q "PatternShift" q ":" FieldPatternShift%i% ","
		. q "PatternSize" q ":" q FieldPatternSize%i% q ","
		. q "ReturnType" q ":" q FieldReturnType%i% q ","
		. q "RotateDirection" q ":" q FieldRotateDirection%i% q ","
		. q "RotateTimes" q ":" FieldRotateTimes%i% ","
		. q "SprinklerDist" q ":" FieldSprinklerDist%i% ","
		. q "SprinklerLoc" q ":" q FieldSprinklerLoc%i% q ","
		. q "UntilMins" q ":" FieldUntilMins%i% ","
		. q "UntilPack" q ":" FieldUntilPack%i% cb
}
nm_PasteGatherSettings(GuiCtrl, *){
	global
	static validation := Map("DriftCheck", "^(0|1)$"
		, "PatternInvertFB", "^(0|1)$"
		, "PatternInvertLR", "^(0|1)$"
		, "PatternReps", "^[1-9]$"
		, "PatternShift", "^(0|1)$"
		, "PatternSize", "i)^(XS|S|M|L|XL)$"
		, "ReturnType", "i)^(Walk|Reset)$"
		, "RotateDirection", "i)^(None|Left|Right)$"
		, "RotateTimes", "^[1-4]$"
		, "SprinklerDist", "^([1-9]|10)$"
		, "SprinklerLoc", "i)^(Center|Upper Left|Upper|Upper Right|Right|Lower Right|Lower|Lower Left|Left)$"
		, "UntilMins", "^\d{1,4}$"
		, "UntilPack", "^(5|10|15|20|25|30|35|40|45|50|55|60|65|70|75|80|85|90|95|100)$"), q := Chr(34)
	local i := SubStr(GuiCtrl.Name, -1), obj, ctrl

	If (!RegExMatch(A_Clipboard, "^\s*\{.*\}\s*$")){
		MsgBox "Your String Format is incorrect!`nMake sure you also copy the " q "{" q " and the " q "}" q, "WARNING!!", 0x1030 " T60"
		Return
	}
	obj := json.parse(A_Clipboard)
	if obj.Has("Name") {
		if ObjHasValue(FieldNameList, obj["Name"]) {
			FieldName%i% := obj["Name"]
			IniWrite obj["Name"], "settings\nm_config.ini", "Gather", "FieldName" i
			MainGui["FieldName" i].Text := FieldName%i%
		} else
			MsgBox "The Field Name you tried to import is NOT valid!`nMake sure you copied the string correctly.`nSpecific: " obj["Name"], "WARNING!!", 0x1030 " T60"
	}
	if obj.Has("Pattern") {
		if ObjHasValue(patternlist, obj["Pattern"]) {
			FieldPattern%i% := obj["Pattern"]
			IniWrite obj["Pattern"], "settings\nm_config.ini", "Gather", "FieldPattern" i
			MainGui["FieldPattern" i].Text := FieldPattern%i%
		} else
			MsgBox "The Pattern you tried to import is NOT valid!`nMake sure you copied the string correctly and have the pattern installed.`nSpecific: " obj["Pattern"], "WARNING!!", 0x1030 " T60"
	}
	for k,v in validation {
		if obj.Has(k) {
			if (obj[k] ~= v) {
				Field%k%%i% := obj[k]
				IniWrite obj[k], "settings\nm_config.ini", "Gather", "Field" k i
				ctrl := MainGui["Field" k i]
				switch ctrl.Type, 0 {
					case "DDL", "Text":
					ctrl.Text := obj[k]
					default:
					ctrl.Value := obj[k]
				}
			} else
				MsgBox "The item you tried to import is NOT valid!`nMake sure you copied the string correctly.`nSpecific: " k ":" obj[k], "WARNING!!", 0x1030 " T60"
		}
	}
	nm_FieldSelect%i%()
}
nm_WebhookEasterEgg(){
	global WebhookEasterEgg
	FieldName1 := MainGui["FieldName1"].Text
	FieldName2 := MainGui["FieldName2"].Text
	FieldName3 := MainGui["FieldName3"].Text
	if ((FieldName1 = FieldName2) && (FieldName2 = FieldName3))
	{
		If(MsgBox("You found an easter egg!`nEnable Rainbow Webhook?", , 0x1024 " Owner" MainGui.Hwnd) = "Yes")
			WebhookEasterEgg := 1
		else
			WebhookEasterEgg := 0
		IniWrite WebhookEasterEgg, "settings\nm_config.ini", "Status", "WebhookEasterEgg"
		PostSubmacroMessage("Status", 0x5552, 5, WebhookEasterEgg)
	}
}

; COLLECT/KILL TAB
; ------------------------
nm_CollectKillButton(GuiCtrl, *){
	global
	static CollectControls := ["CollectGroupBox","DispensersGroupBox","BeesmasGroupBox","BlenderGroupBox","BeesmasFailImage","BeesmasImage"
		,"ClockCheck","MondoBuffCheck","MondoAction","AntPassCheck","AntPassPointText","AntPassBuyCheck","AntPassAction","RoboPassCheck","HoneystormCheck"
		,"HoneyDisCheck","TreatDisCheck","BlueberryDisCheck","StrawberryDisCheck","CoconutDisCheck","RoyalJellyDisCheck","GlueDisCheck"
		,"MALeft","MARight","APALeft","APARight"
		,"BeesmasGatherInterruptCheck","StockingsCheck","WreathCheck","FeastCheck","RBPDelevelCheck","GingerbreadCheck","SnowMachineCheck","CandlesCheck","WinterMemoryMatchCheck","SamovarCheck","LidArtCheck","GummyBeaconCheck"
		,"MemoryMatchGroupBox","NormalMemoryMatchCheck","MegaMemoryMatchCheck","NightMemoryMatchCheck","ExtremeMemoryMatchCheck","MemoryMatchOptions"]
	, KillControls := ["BugRunGroupBox","BugRunCheck","MonsterRespawnTime","TextMonsterRespawnPercent","TextMonsterRespawn","MonsterRespawnTimeHelp"
		,"BugrunInterruptCheck","TextLoot","TextKill","TextLineBugRun1","TextLineBugRun2"
		,"BugrunLadybugsLoot","BugrunRhinoBeetlesLoot","BugrunSpiderLoot","BugrunMantisLoot","BugrunScorpionsLoot","BugrunWerewolfLoot"
		,"BugrunLadybugsCheck","BugrunRhinoBeetlesCheck","BugrunSpiderCheck","BugrunMantisCheck","BugrunScorpionsCheck","BugrunWerewolfCheck"
		,"StingersGroupBox","StingerCheck","StingerDailyBonusCheck","TextFields","StingerCloverCheck","StingerSpiderCheck","StingerCactusCheck","StingerRoseCheck","StingerMountainTopCheck","StingerPepperCheck"
		,"BossesGroupBox","TunnelBearCheck","KingBeetleCheck","CocoCrabCheck","StumpSnailCheck","CommandoCheck","TunnelBearBabyCheck","KingBeetleBabyCheck"
		,"BabyLovePicture1","BabyLovePicture2","KingBeetleAmuletMode","ShellAmuletMode","KingBeetleAmuPicture","ShellAmuPicture","KingBeetleAmuletModeText","ShellAmuletModeText"
		,"ChickLevelTextLabel","ChickLevelText","ChickLevel","SnailHPText","SnailHealthEdit","SnailHealthText","ChickHPText","ChickHealthEdit","ChickHealthText","SnailTimeText","SnailTimeUpDown","ChickTimeText","ChickTimeUpDown"
		,"BossConfigHelp","TextLineBosses1","TextLineBosses2","TextLineBosses3","TextBosses1","TextBosses2","TextBosses3"]
	, BlenderMain := ["BlenderItem1Picture", "BlenderItem2Picture", "BlenderItem3Picture", "BlenderAdd1", "BlenderAdd2", "BlenderAdd3", "BlenderData1", "BlenderData2", "BlenderData3"]
	, BlenderSide := ["BlenderAmount", "BlenderAmountNum", "BlenderAmountText"
		, "BlenderRepeatText", "BlenderIndex", "BlenderIndexNum"
		, "BlenderItem", "BlenderLeft", "BlenderRight", "BlenderAddSlot", "BlenderIndexOption"
		, "blenderline1", "blenderline2", "blenderline3", "blenderline4", "blendertitle1"]
	, MondoKillControls := ["MondoLootText", "MondoLootDirection", "MLDLeft", "MLDRight"]
	, MondoBuffControls := ["MondoSecs", "MondoSecsText"]

	local p, i, c, k, v, arr

	p := (GuiCtrl.Name = "KillSubTab")
	MainGui["CollectSubTab"].Enabled := p
	MainGui["KillSubTab"].Enabled := !p

	for i,c in [0,1] ; hide first, then show
	{
		if (((i = 1) && (p = 1)) || ((i = 2) && (p = 0))) ; hide/show all collect controls
		{
			for k,v in CollectControls
				MainGui[v].Visible := c
			if ((MondoAction = "Buff") || (MondoAction = "Kill"))
			{
				MainGui["MondoPointText"].Visible := c
				for k,v in Mondo%MondoAction%Controls
					MainGui[v].Visible := c
			}
			arr := (BlenderAdd > 0) ? "BlenderSide" : "BlenderMain"
			for k,v in %arr%
				MainGui[v].Visible := c
		}

		if (((i = 1) && (p = 0)) || ((i = 2) && (p = 1))) ; hide/show all kill controls
		{
			for k,v in KillControls
				MainGui[v].Visible := c
		}
	}
}
nm_MondoAction(GuiCtrl?, *){
	global MondoAction, MondoActionList

	for v in MondoActionList
		if IsSet(v)
			l := A_Index
	switch MondoAction, 0
	{
		case MondoActionList[1]:
		i := 1
		case MondoActionList[2]:
		i := 2
		case MondoActionList[3]:
		i := 3
		default:
		i := 4
	}

	MainGui["MondoAction"].Text := MondoAction := MondoActionList[(GuiCtrl.Name = "MARight") ? (Mod(i, l) + 1) : (GuiCtrl.Name = "MALeft") ? (Mod(l + i - 2, l) + 1) : i]
	MainGui["MondoPointText"].Visible := (MondoAction = "Buff") || (MondoAction = "Kill")
	MainGui["MondoSecs"].Visible := MainGui["MondoSecsText"].Visible := (MondoAction = "Buff")
	MainGui["MondoLootText"].Visible := MainGui["MondoLootDirection"].Visible := MainGui["MLDLeft"].Visible := MainGui["MLDRight"].Visible := (MondoAction = "Kill")
	IniWrite MondoAction, "settings\nm_config.ini", "Collect", "MondoAction"
}
nm_MondoLootDirection(GuiCtrl, *){
	global MondoLootDirection
	static val := ["Left", "Right", "Random", "Ignore"], l := val.Length

	i := (MondoLootDirection = "Left") ? 1 : (MondoLootDirection = "Right") ? 2 : (MondoLootDirection = "Random") ? 3 : 4

	MainGui["MondoLootDirection"].Text := MondoLootDirection := val[(GuiCtrl.Name = "MLDRight") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	IniWrite MondoLootDirection, "settings\nm_config.ini", "Collect", "MondoLootDirection"
}
nm_AntPassAction(GuiCtrl, *){
	global AntPassAction
	static val := ["Pass", "Challenge"], l := val.Length

	i := (AntPassAction = "Pass") ? 1 : 2

	MainGui["AntPassAction"].Text := AntPassAction := val[(GuiCtrl.Name = "APARight") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	IniWrite AntPassAction, "settings\nm_config.ini", "Collect", "AntPassAction"
}
nm_AntPassBuyCheck(*){
	global
	AntPassBuyCheck := MainGui["AntPassBuyCheck"].Value
	IniWrite AntPassBuyCheck, "settings\nm_config.ini", "Collect", "AntPassBuyCheck"
	if AntPassBuyCheck
		msgbox "
		(
		This option will make the macro buy Ant Passes with Tickets when:
		 1. You have no Ant Passes in your inventory.
		 2. The Free Ant Pass Dispenser is under cooldown.
		 3. You have a quest that requires you to kill ants.
		)", "Ant Pass", "Owner" MainGui.Hwnd
}
nm_BlenderIndexOption(*) {
	global BlenderIndexOption, BlenderIndex
	BlenderIndexOption := MainGui["BlenderIndexOption"].Value
	if (BlenderIndexOption)
		MainGui["BlenderIndex"].Enabled := 0
	else
		MainGui["BlenderIndex"].Enabled := 1
}
nm_setBlenderData(GuiCtrl, *){
	global
	local i := SubStr(GuiCtrl.Name, -1)
	static uiList := ["BlenderItem", "BlenderLeft", "BlenderRight", "BlenderAddSlot", "BlenderAmountText", "BlenderAmount"
		, "BlenderAmountNum", "BlenderRepeatText", "BlenderIndexOption", "BlenderIndexNum", "BlenderIndex"
		, "blenderline1", "blendertitle1", "blenderline2", "blenderline3", "blenderline4"]

	if (BlenderItem%i% = "None") {
		BlenderaddIndex := i, BlenderAdd := i
		loop 3 {
			MainGui["BlenderAdd" A_Index].Visible := 0
			MainGui["BlenderData" A_Index].Visible := 0
			MainGui["BlenderItem" A_Index "Picture"].Visible := 0
		}

		MainGui["BlenderAmount"].Value := BlenderAmount%i%
		MainGui["BlenderIndex"].Value := ((BlenderIndex%i% != "Infinite" && BlenderIndex%i% != "∞") ? BlenderIndex%i% : 1)
		ba_AddBlenderItemButton()
		MainGui["BlenderIndexOption"].Value := 0
		MainGui["BlenderIndex"].Enabled := 1
		MainGui["BlenderAddSlot"].Text := "Add to Slot " BlenderaddIndex

		For ui in uiList
			MainGui[ui].Visible := 1
	} else {
		BlenderItem%i% := "None", BlenderAmount%i% := 0, BlenderIndex%i% := 1, BlenderTime%i% := 0

		IniWrite "None", "settings\nm_config.ini", "Blender", "BlenderItem" i
		IniWrite 0, "settings\nm_config.ini", "Blender", "BlenderAmount" i
		IniWrite 1, "settings\nm_config.ini", "Blender", "BlenderIndex" i
		IniWrite 0, "settings\nm_config.ini", "Blender", "BlenderTime" i

		MainGui["BlenderAdd" i].Text := ((BlenderItem%i% = "None" || BlenderItem%i% = "") ? "Add" : "Clear")
		MainGui["BlenderData" i].Text := "(" BlenderAmount%i% ") [" ((BlenderIndex%i% = "Infinite") ? "∞" : BlenderIndex%i%) "]"

		MainGui["BlenderItem" i "Picture"].Value := ""
	}
}
ba_AddBlenderItemButton(GuiCtrl?, *){
	global AddBlenderItem, BlenderAdd, hBitmapsSB
	static items := ["RedExtract", "BlueExtract", "Enzymes", "Oil", "Glue", "TropicalDrink", "Gumdrops"
		, "MoonCharms", "Glitter", "StarJelly", "PurplePotion", "SoftWax", "HardWax", "SwirledWax"
		, "CausticWax", "FieldDice", "SmoothDice", "LoadedDice", "SuperSmoothie", "Turpentine"], i := 0, h := 0

	if (h != BlenderAdd)
		i := 0, h := BlenderAdd
	i := Mod(items.Length + i + (IsSet(GuiCtrl) ? ((GuiCtrl.Name = "BlenderLeft") ? -1 : 1) : 0), items.Length), AddBlenderItem := items[i+1]
	SetImage(MainGui["BlenderItem"].Hwnd, hBitmapsSB[AddBlenderItem])
}
ba_AddBlenderItem(*){
	global
	local BlenderIndex, BlenderAmount, BlenderIndexOption, BlenderIndex
	static uiList := ["BlenderItem", "BlenderLeft", "BlenderRight", "BlenderAddSlot", "BlenderAmountText", "BlenderAmount"
		, "BlenderAmountNum", "BlenderRepeatText", "BlenderIndexOption", "BlenderIndex", "BlenderIndexNum"
		, "blenderline1", "blenderline2", "blenderline3", "blenderline4", "blendertitle1"]

	BlenderIndex := MainGui["BlenderIndex"].Value
	BlenderAmount := MainGui["BlenderAmount"].Value
	BlenderIndexOption := MainGui["BlenderIndexOption"].Value
	BlenderIndex := ((BlenderIndexOption) ? "Infinite" : BlenderIndex)

	IniWrite (BlenderItem%BlenderaddIndex% := AddBlenderItem), "settings\nm_config.ini", "Blender", "BlenderItem" BlenderaddIndex
	IniWrite (BlenderIndex%BlenderaddIndex% := BlenderIndex), "settings\nm_config.ini", "Blender", "BlenderIndex" BlenderaddIndex
	IniWrite (BlenderAmount%BlenderaddIndex% := BlenderAmount), "settings\nm_config.ini", "Blender", "BlenderAmount" BlenderaddIndex

	MainGui["BlenderItem" BlenderaddIndex "Picture"].Value := hBitmapsSB[BlenderItem%BlenderaddIndex%] ? ("HBITMAP:*" hBitmapsSB[BlenderItem%BlenderaddIndex%]) : ""
	MainGui["BlenderData" BlenderaddIndex].Text := "(" BlenderAmount%BlenderaddIndex% ") [" ((BlenderIndex%BlenderaddIndex% = "Infinite") ? "∞" : BlenderIndex%BlenderaddIndex%) "]"
	MainGui["BlenderAdd" BlenderaddIndex].Text := ((AddBlenderItem = "None" || AddBlenderItem = "") ? "Add" : "Clear")

	For ui in uiList
		MainGui[ui].Visible := 0
	loop 3 {
		MainGui["BlenderAdd" A_Index].Visible := 1
		MainGui["BlenderData" A_Index].Visible := 1
		MainGui["BlenderItem" A_Index "Picture"].Visible := 1
	}
	BlenderAdd := 0
}
nm_BeesmasHandler(req)
{
	if (req.readyState != 4)
		return

	if (req.status = 200)
		nm_EnableBeesmas(Trim(req.responseText, " `t`r`n"))
}
BeesmasActiveFail(*){
	if MsgBox('
		(
		Could not fetch Beesmas data from GitHub!
		To enable Beesmas features automatically, make sure you have a working internet connection and then reload the macro!

		If you would like to enable Beesmas manually, select "Yes". This will open a menu where you can specifiy the amount of days you would like to manually enable beesmas for.
		)', "Error", 0x1134 " Owner" MainGui.Hwnd) != "Yes"
			return
	loop {
		input := InputBox("How many days would you like to enable beesmas for?`r`n1 = 1 day`r`n7 = 1 week`r`n14 = 2 weeks`r`n...`r`nMake sure to round the days up.", "Manual Beesmas Enable", "T30")
		if (input.Result != "OK")
			return
		if (input.Value > 0 && input.Value < 90){
			IniWrite nowUnix()+Round(input.Value)*86400, "settings\nm_config.ini", "Settings", "EnableBeesmasTime" ; divied by seconds in a day (result is now unix in days)
			nm_EnableBeesmas(1)
			return Msgbox("Success! Beesmas is manually enabled for " Round(input.Value) " days.", "Manual Beesmas Enable", "Iconi")
		}
		if (input.Value > 90) {
			if MsgBox("You set the value to be higher than 90, which could be unnecessary. Make sure to set the value according to the beesmas timer on the right of the screen.",  "Manual Beesmas Enable", "IconX 0x5") == "Cancel"
				return
		}
		else if MsgBox("That input doesn't seem right, make sure you're entering a number between 1 and 90.",  "Manual Beesmas Enable", "IconX 0x5") == "Cancel"
			return
	}
}
nm_EnableBeesmas(toggle){
	global beesmasActive
	if toggle {
		beesmasActive := 1

		MainGui["BeesmasGroupBox"].Text := "Beesmas (Active)"

		hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["beesmas"])
		MainGui["BeesmasImage"].Value := "HBITMAP:*" hBM
		DllCall("DeleteObject", "ptr", hBM)

		for ctrl in ["BeesmasGatherInterruptCheck","StockingsCheck","WreathCheck","FeastCheck","RBPDelevelCheck","GingerbreadCheck","SnowMachineCheck","CandlesCheck","WinterMemoryMatchCheck","SamovarCheck","LidArtCheck","GummyBeaconCheck"]
		{
			MainGui[ctrl].Enabled := 1
			try MainGui[ctrl].Value := %ctrl%
		}

		sprinklerImages.Push("saturatorWS")
		MainGui["BeesmasFailImage"].Value := ""
	}
	else MainGui["BeesmasFailImage"].Value := ""
}
nm_NightMemoryMatchCheck(*){
	global NightMemoryMatchCheck
	PostSubmacroMessage("Background", 0x5554, 7, NightMemoryMatchCheck := MainGui["NightMemoryMatchCheck"].Value)
	IniWrite NightMemoryMatchCheck, "settings\nm_config.ini", "Collect", "NightMemoryMatchCheck"
	if (NightMemoryMatchCheck = 1)
		MsgBox "The night memory match path is heavily affected by lag and haste! This is because there are no good anchor points to align to. It works best at standard movespeeds and without haste. If it doesn't work for you, we recommend disabling it.", "Night Memory Match", 0x1030 " Owner" MainGui.Hwnd
}
nm_MemoryMatchOptions(*){
	global MMGui, MicroConverterMatchIgnore, SunflowerSeedMatchIgnore, JellyBeanMatchIgnore, RoyalJellyMatchIgnore, TicketMatchIgnore
		, CyanTrimMatchIgnore, OilMatchIgnore, StrawberryMatchIgnore, CoconutMatchIgnore, TropicalDrinkMatchIgnore, RedExtractMatchIgnore
		, MagicBeanMatchIgnore, PineappleMatchIgnore, StarJellyMatchIgnore, EnzymeMatchIgnore, BlueExtractMatchIgnore, GumdropMatchIgnore
		, FieldDiceMatchIgnore, MoonCharmMatchIgnore, BlueberryMatchIgnore, GlitterMatchIgnore, StingerMatchIgnore, TreatMatchIgnore, GlueMatchIgnore
		, CloudVialMatchIgnore, SoftWaxMatchIgnore, HardWaxMatchIgnore, SwirledWaxMatchIgnore, NightBellMatchIgnore, HoneysuckleMatchIgnore
		, SuperSmoothieMatchIgnore, SmoothDiceMatchIgnore, NeonberryMatchIgnore, GingerbreadMatchIgnore
		, SilverEggMatchIgnore, GoldEggMatchIgnore, DiamondEggMatchIgnore
	local MatchIgnoreGui := ""

	GuiClose(*){
		if (IsSet(MMGui) && IsObject(MMGui))
			MMGui.Destroy(), MMGui := ""
	}
	GuiClose()

	MMGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MainGui.Hwnd, "Memory Match Options")
	MMGui.OnEvent("Close", GuiClose)
	MMGui.SetFont("s8 cDefault Norm", "Tahoma")
	MMGui.Add("Text", "x6 y6 w360 Center Section", "
	(
	Enable the option below to stop gathering when a Memory Match is ready.
	Night Memory Match will always interrupt gathering, even if this option is disabled, so that it jumps on the Moons during nighttime.
	)")
	(GuiCtrl := MMGui.Add("CheckBox", "x122 y+3 vMemoryMatchInterruptCheck Checked" MemoryMatchInterruptCheck, "Allow Gather Interrupt")).Section := "Collect", GuiCtrl.OnEvent("Click", nm_saveConfig)
	TextCtrl := MMGui.Add("Text", "x6 y+8 w360 Center Section", "
	(
	Pick the items you do NOT want to match in Memory Match games below!
	The macro will IGNORE these items and look for every other item.
	Rare items like Mythic Egg that aren't on this list will always be looked for.
	Click on the item names to configure settings for each Memory Match!
	)")
	for item, data in MemoryMatch {
		MMGui.Add("CheckBox", "xs+" 8+(A_Index-1)//13*120 " ys+" 57+Mod(A_Index-1,13)*16 " w13 h13 v" item " Check3 Checked" ((%item%MatchIgnore = 0) ? 0 : (%item%MatchIgnore = data.games) ? 1 : -1)).OnEvent("Click", MatchIgnoreCheck)
		MMGui.Add("Button", "x+2 yp-1 w" TextExtent(data.name, TextCtrl)+8 " h15 v" item "Button", data.name).OnEvent("Click", MatchIgnoreButton)
	}
	MMGui.Show("w360 h330")

	MatchIgnoreCheck(GuiCtrl, *) {
		item := GuiCtrl.Name, %item%MatchIgnore := (GuiCtrl.Value := (%item%MatchIgnore = 0)) ? MemoryMatch[item].games : 0
		if (IsObject(MatchIgnoreGui) && (MatchIgnoreGui.Item = item))
			for ctrl in MatchIgnoreGui
				if (ctrl.Type = "CheckBox")
					ctrl.Value := (%item%MatchIgnore & MemoryMatchGames[ctrl.Name].bit > 0)
		IniWrite %item%MatchIgnore, "settings\nm_config.ini", "Collect", item "MatchIgnore"
	}

	MatchIgnoreButton(GuiCtrl, *) {
		item := StrReplace(GuiCtrl.Name, "Button")
		if IsObject(MatchIgnoreGui) {
			prevItem := MatchIgnoreGui.Item
			MatchIgnoreGui.Destroy(), MatchIgnoreGui := ""
			if (item = prevItem)
				return
		}

		(MatchIgnoreGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MMGui.Hwnd, "Ignore " MemoryMatch[item].name)).Item := item
		MatchIgnoreGui.OnEvent("Close", (*) => (MatchIgnoreGui.Destroy(), MatchIgnoreGui := ""))
		MatchIgnoreGui.SetFont("s8 cDefault Norm", "Tahoma")
		for game in ["Normal", "Mega", "Night", "Extreme", "Winter"]
			bit := MemoryMatchGames[game].bit, MatchIgnoreGui.Add("CheckBox", "x+1 y36 v" game " Disabled" (MemoryMatch[item].games & bit = 0) " Checked" (%item%MatchIgnore & bit > 0), game).OnEvent("Click", MatchIgnoreGameCheck)
		MatchIgnoreGui.Add("Text", "x6 y4 w275 Center", "Choose the Memory Match games you want to ignore " MemoryMatch[item].name " for:")
		WinGetPos(&x, &y, , , GuiCtrl)
		MatchIgnoreGui.Show("x" x-112 " y" y-82 " w275 h44")

		MatchIgnoreGameCheck(GuiCtrl, *) {
			bit := MemoryMatchGames[GuiCtrl.Name].bit, %item%MatchIgnore := (GuiCtrl.Value = 0) ? (%item%MatchIgnore & ~bit) : (%item%MatchIgnore | bit)
			MMGui[item].Value := (%item%MatchIgnore = 0) ? 0 : (%item%MatchIgnore = MemoryMatch[item].games) ? 1 : -1
			IniWrite %item%MatchIgnore, "settings\nm_config.ini", "Collect", item "MatchIgnore"
		}
	}
}
;kill
nm_BugrunCheck(*){
	global
	local ctrl
	static ctrlList := ["BugrunInterruptCheck", "BugrunLadybugsCheck", "BugrunRhinoBeetlesCheck", "BugrunSpiderCheck", "BugrunMantisCheck", "BugrunScorpionsCheck", "BugrunWerewolfCheck"
		, "BugrunLadybugsLoot", "BugrunRhinoBeetlesLoot", "BugrunSpiderLoot", "BugrunMantisLoot", "BugrunScorpionsLoot", "BugrunWerewolfLoot"]

	for ctrl in ctrlList {
		MainGui[ctrl].Value := %ctrl% := MainGui["BugrunCheck"].Value
		IniWrite %ctrl%, "settings\nm_config.ini", "Collect", ctrl
	}
}
nm_MonsterRespawnTime(GuiCtrl, *){
	global MonsterRespawnTime
	p := EditGetCurrentCol(GuiCtrl)
	NewMonsterRespawnTime := GuiCtrl.Value

	if (IsInteger(NewMonsterRespawnTime) && (NewMonsterRespawnTime > 40)) ; integer and more than 40
	{
		GuiCtrl.Value := MonsterRespawnTime
		SendMessage 0xB1, p-2, p-2, GuiCtrl
		nm_ShowErrorBalloonTip(GuiCtrl, "Unacceptable Number", "You cannot enter a number above 40!")
	}
	else
	{
		MonsterRespawnTime := NewMonsterRespawnTime
		IniWrite MonsterRespawnTime, "settings\nm_config.ini", "Collect", "MonsterRespawnTime"
	}
}
nm_MonsterRespawnTimeHelp(*){ ; monster respawn time information
	MsgBox "
	(
	DESCRIPTION:
	Enter the sum of all of your Monster Respawn Time buffs here. These can come from:
	- Gifted Vicious Bee (-15%)
	- Stick Bug Amulet (up to -10%)
	- Icicles Beequip (-1% to -5%)

	EXAMPLE:
	I have a Gifted Vicious Bee (-15%), a Stick Bug Amulet with -8% Monster Respawn Time, and 2 Icicles Beequips with -2% Monster Respawn Time each.
	I will enter '27' in the input box.
	)", "Monster Respawn Time", 0x40000
}
nm_saveStingers(*){
	global
	static fields := ["Pepper","MountainTop","Rose","Cactus","Spider","Clover"]
	local field
	IniWrite (StingerCheck := MainGui["StingerCheck"].Value), "settings\nm_config.ini", "Collect", "StingerCheck"
	for field in fields
		MainGui["Stinger" field "Check"].Enabled := StingerCheck
	MainGui["StingerDailyBonusCheck"].Enabled := StingerCheck
}
nm_BossConfigHelp(*){ ; monster respawn time information
	MsgBox "
	(
	DESCRIPTION:
	The Bosses menu allows for you to customize whether to wait for baby love, to keep your old amulet or keep it on the screen for manual input and to configure the health and time interval for Snail and chick.

	Baby Love:
	The baby love option will allow for the macro to wait a certain amount of time to try to get a baby love token to increase loot luck. This option is only for king beetle and tunnel bear.

	Boss Amulet options:
	Enabling the checkbox will allow for the macro to automatically keep your old amulet so that you don't lose your perfect amulet.
	Unchecking this box will allow for the amulet prompt to stay on screen for manual input whether to keep or replace.
	The only bosses with this feature are Stump Snail and King beetle

	Boss health/time settings:
	Enter the boss's health in the text box.
	The health needs to be written in without commas separating the health and it will automatically be converted into a percentage.
	As for the time, the time options are in 5,10,15 minutes with another option being the kill option.
	The Kill option will basically attack the boss until the boss dies or if you die.
	The only bosses with this feature are Stump Snail and Commando Chick.
	)", "Boss configuration", 0x40000
}
nm_saveAmulet(GuiCtrl, *){
	global
	MainGui[GuiCtrl.Name "Text"].Text := ((%GuiCtrl.Name% := GuiCtrl.Value) = 1) ? " Keep Old" : "Do Nothing"
	IniWrite GuiCtrl.Value, "settings\nm_config.ini", "Collect", GuiCtrl.Name
}
nm_CocoCrabCheck(*){
	global
	IniWrite (CocoCrabCheck := MainGui["CocoCrabCheck"].Value), "settings\nm_config.ini", "Collect", "CocoCrabCheck"
	if (CocoCrabCheck = 1)
		MsgBox "Being able to kill Coco Crab with the macro depends heavily on your hive level, attack, number of bees, and server lag!", "Coconut Crab", 0x1030 " Owner" MainGui.Hwnd
}
nm_setSnailHealth(GuiCtrl, *)
{
	global InputSnailHealth
	p := EditGetCurrentCol(GuiCtrl)
	inputHP := MainGui["SnailHealthEdit"].Value

	if (IsInteger(inputHP) && (inputHP > 30000000)) ; invalid HP
	{
		MainGui["SnailHealthEdit"].Value := Round(30000000*InputSnailHealth/100)
		SendMessage 0xB1, p-2, p-2, GuiCtrl
		nm_ShowErrorBalloonTip(GuiCtrl, "Unacceptable Number", "You cannot enter a number above 30M!")
	}
	else
	{
		InputSnailHealth := Round(((inputHP || 0) / 30000000) * 100, 2)
		MainGui["SnailHealthText"].Opt("+c" Format("0x{1:02x}{2:02x}{3:02x}", Round(Min(3*(100-InputSnailHealth), 150)), Round(Min(3*InputSnailHealth, 150)), 0) " +Redraw")
		MainGui["SnailHealthText"].Text := InputSnailHealth "%"
		IniWrite InputSnailHealth, "settings\nm_config.ini", "Collect", "InputSnailHealth"
	}
}
nm_setChickHealth(GuiCtrl, *)
{
	global InputChickHealth, CommandoChickHealth

	inputHP := MainGui["ChickHealthEdit"].Value
	ChickLevel := MainGui["ChickLevel"].Value
	MaxHealth := CommandoChickHealth.Has(ChickLevel) ? CommandoChickHealth[ChickLevel] : 10000000

	if (GuiCtrl.Name = "ChickHealthEdit")
	{
		if (IsInteger(inputHP) && (inputHP > MaxHealth))
		{
			p := EditGetCurrentCol(GuiCtrl)
			GuiCtrl.Value := MaxHealth
			SendMessage 0xB1, p-2, p-2, GuiCtrl
			nm_ShowErrorBalloonTip(GuiCtrl, "Unacceptable Number", "You cannot enter a number above " MaxHealth " for this level!")
		}
	}
	else if (inputHP > MaxHealth)
		MainGui["ChickHealthEdit"].Value := (inputHP := MaxHealth)
	MainGui["ChickLevelText"].Text := ChickLevel

	InputChickHealth := Round(Min(100, ((inputHP || 0) / (CommandoChickHealth.Has(ChickLevel) ? CommandoChickHealth[ChickLevel] : 10000000)) * 100), 2)
	MainGui["ChickHealthText"].Opt("+c" Format("0x{1:02x}{2:02x}{3:02x}", Round(Min(3*(100-InputChickHealth), 150)), Round(Min(3*InputChickHealth, 150)), 0) " +Redraw")
	MainGui["ChickHealthText"].Text := InputChickHealth "%"
	IniWrite ChickLevel, "settings\nm_config.ini", "Collect", "ChickLevel"
	IniWrite InputChickHealth, "settings\nm_config.ini", "Collect", "InputChickHealth"
}
nm_SnailTime(*){
	global SnailTime
	static arr := [5,10,15,"Kill"]
	SnailTimeUpDown := MainGui["SnailTimeUpDown"].Value
	MainGui["SnailTimeText"].Text := ((SnailTime := arr[SnailTimeUpDown]) = "Kill") ? SnailTime : SnailTime "m"
	IniWrite SnailTime, "settings\nm_config.ini", "Collect", "SnailTime"
}
nm_ChickTime(*){
	global ChickTime
	static arr := [5,10,15,"Kill"]
	ChickTimeUpDown := MainGui["ChickTimeUpDown"].Value
	MainGui["ChickTimeText"].Text := ((ChickTime := arr[ChickTimeUpDown]) = "Kill") ? ChickTime : ChickTime "m"
	IniWrite ChickTime, "settings\nm_config.ini", "Collect", "ChickTime"
}

; BOOST TAB
; ------------------------
nm_FieldBooster(GuiCtrl?, *){
	global
	static val := ["None", "Blue", "Red", "Mountain"]
	local i, l, index, n, j, arr := []

	switch IsSet(GuiCtrl) ? GuiCtrl.Name : "", 0
	{
		case "FB2Left", "FB2Right":
		index := 2
		case "FB3Left", "FB3Right":
		index := 3
		default:
		index := 1
	}

	for k,v in val
	{
		if (k > 1)
			Loop (index - 1)
				if (v = FieldBooster%A_Index%)
					continue 2
		arr.Push(v)
	}
	l := arr.Length

	switch FieldBooster%index%, 0
	{
		case arr[1]:
		i := 1
		case arr[2]:
		i := 2
		case arr[3]:
		i := 3
		default:
		i := l
	}

	MainGui["FieldBooster" index].Text := (FieldBooster%index% := arr[IsSet(GuiCtrl) ? ((GuiCtrl.Name = "FB" index "Right") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)) : i])

	Loop 3 {
		n := A_Index
		Loop (n - 1) {
			if (FieldBooster%n% = FieldBooster%A_Index%) {
				MainGui["FieldBooster" n].Text := FieldBooster%n% := "None"
				if IsSet(GuiCtrl)
					IniWrite FieldBooster%n%, "settings\nm_config.ini", "Boost", "FieldBooster" n
			}
		}
		if (FieldBooster%n% = "None") {
			Loop (3 - n) {
				j := n + A_Index
				MainGui["FB" j "Left"].Enabled := 0
				MainGui["FB" j "Right"].Enabled := 0
				if (FieldBooster%j% != "None") {
					MainGui["FieldBooster" j].Text := FieldBooster%j% := "None"
					if IsSet(GuiCtrl)
						IniWrite FieldBooster%j%, "settings\nm_config.ini", "Boost", "FieldBooster" j
				}
			}
			break
		} else if (n < 3) {
			j := n + 1
			MainGui["FB" j "Left"].Enabled := 1
			MainGui["FB" j "Right"].Enabled := 1
		}
	}

	if IsSet(GuiCtrl)
		IniWrite FieldBooster%index%, "settings\nm_config.ini", "Boost", "FieldBooster" index
}
nm_FieldBoosterMins(*){
	global FieldBoosterMins
	MainGui["FieldBoosterMins"].Text := FieldBoosterMins := MainGui["FieldBoosterMinsUpDown"].Value * 5
	IniWrite FieldBoosterMins, "settings\nm_config.ini", "Boost", "FieldBoosterMins"
}
nm_HotbarWhile(GuiCtrl?, *){
	global HotbarWhile2, HotbarWhile3, HotbarWhile4, HotbarWhile5, HotbarWhile6, HotbarWhile7
		, HotbarTime2, HotbarTime3, HotbarTime4, HotbarTime5, HotbarTime6, HotbarTime7
		, HotbarMax2, HotbarMax3, HotbarMax4, HotbarMax5, HotbarMax6, HotbarMax7
		, hHB2, hHB3, hHB4, hHB5, hHB6, hHB7
		, PFieldBoosted, hotbarwhilelist, beesmasActive, MainGui

	Loop 6 {
		i := A_Index + 1
		if (!IsSet(GuiCtrl) || (GuiCtrl.Name = "HotbarWhile" i)) {
			HotbarWhile%i% := MainGui["HotbarWhile" i].Text
			switch HotbarWhile%i%, 0
			{
				case "microconverter":
				MainGui["HBText" i].Text := PFieldBoosted ? "@ Boosted" : "@ Full Pack"
				MainGui["HotbarTime" i].Visible := 0
				MainGui["HBTimeText" i].Visible := 0
				MainGui["HBConditionText" i].Visible := 0
				MainGui["HotbarMax" i].Visible := 0
				MainGui["HBText" i].Visible := 1

				case "whirligig":
				MainGui["HBText" i].Text := PFieldBoosted ? "@ Boosted" : "@ Hive Return"
				MainGui["HotbarTime" i].Visible := 0
				MainGui["HBTimeText" i].Visible := 0
				MainGui["HBConditionText" i].Visible := 0
				MainGui["HotbarMax" i].Visible := 0
				MainGui["HBText" i].Visible := 1

				case "enzymes":
				MainGui["HBText" i].Text := "@ Balloon Convert"
				MainGui["HotbarTime" i].Visible := 0
				MainGui["HBTimeText" i].Visible := 0
				MainGui["HBConditionText" i].Visible := 0
				MainGui["HotbarMax" i].Visible := 0
				MainGui["HBText" i].Visible := 1

				case "glitter":
				MainGui["HBText" i].Text := "@ Boosted"
				MainGui["HotbarTime" i].Visible := 0
				MainGui["HBTimeText" i].Visible := 0
				MainGui["HBConditionText" i].Visible := 0
				MainGui["HotbarMax" i].Visible := 0
				MainGui["HBText" i].Visible := 1

				case "snowflake":
				if (beesmasActive = 0)
				{
					if IsSet(GuiCtrl)
					{
						MsgBox "This option is only available during Beesmas!", "Snowflake", 0x1030
						HotbarWhile%i% := "Never"
						MainGui["HotbarWhile" i].Text := "Never"
						MainGui["HotbarTime" i].Visible := 0
						MainGui["HBTimeText" i].Visible := 0
						MainGui["HBConditionText" i].Visible := 0
						MainGui["HotbarMax" i].Visible := 0
						MainGui["HBText" i].Visible := 0
					}
				}
				else
				{
					HotbarMax%i% := MainGui["HotbarMax" i].Value
					HotbarTime%i% := MainGui["HotbarTime" i].Value
					MainGui["HBConditionText" i].Text := "Until: " HotbarMax%i% "%"
					MainGui["HBTimeText" i].Text := hmsFromSeconds(HotbarTime%i%)
					MainGui["HBText" i].Visible := 0
					MainGui["HotbarTime" i].Visible := 1
					MainGui["HBTimeText" i].Visible := 1
					MainGui["HBConditionText" i].Visible := 1
					MainGui["HotbarMax" i].Visible := 1
				}

				case "never":
				MainGui["HotbarTime" i].Visible := 0
				MainGui["HBTimeText" i].Visible := 0
				MainGui["HBConditionText" i].Visible := 0
				MainGui["HotbarMax" i].Visible := 0
				MainGui["HBText" i].Visible := 0

				default:
				HotbarTime%i% := MainGui["HotbarTime" i].Value
				MainGui["HBTimeText" i].Text := hmsFromSeconds(HotbarTime%i%)
				MainGui["HBConditionText" i].Visible := 0
				MainGui["HotbarMax" i].Visible := 0
				MainGui["HBText" i].Visible := 0
				MainGui["HotbarTime" i].Visible := 1
				MainGui["HBTimeText" i].Visible := 1
			}
			IniWrite HotbarWhile%i%, "settings\nm_config.ini", "Boost", "HotbarWhile" i
		}
	}
}
nm_HotbarTimeUpDown(GuiCtrl, *){
	global
	local i := SubStr(GuiCtrl.Name, -1)
	HotbarTime%i% := MainGui["HotbarTime" i].Value
	MainGui["HBTimeText" i].Text := hmsFromSeconds(HotbarTime%i%)
	IniWrite HotbarTime%i%, "settings\nm_config.ini", "Boost", "HotbarTime" i
}
nm_HotbarEditTime(GuiCtrl, *){
	global HotbarTime2, HotbarTime3, HotbarTime4, HotbarTime5, HotbarTime6, HotbarTime7
	MainGui.Opt("+OwnDialogs")
	i := SubStr(GuiCtrl.Name, -1)
	time := InputBox("Enter the number of seconds (1-99999) to wait between each use of Hotbar " i ":", "Hotbar Slot Time", "T30").Value
	if (time ~= "i)^\d{1,5}$")
	{
		MainGui["HotbarTime" i].Value := HotbarTime%i% := time
		MainGui["HBTimeText" i].Text := hmsFromSeconds(HotbarTime%i%)
		IniWrite HotbarTime%i%, "settings\nm_config.ini", "Boost", "HotbarTime" i
	}
	else if (time != "")
		MsgBox "You must enter a valid number of seconds between 1 and 99999!", "Hotbar Slot Time", 0x40030 " T20"
}
nm_hotbarMaxUpDown(GuiCtrl, *){
	global
	local i := SubStr(GuiCtrl.Name, -1)
	MainGui["HBConditionText" i].Text := "Until: " GuiCtrl.Value "%"
	IniWrite (HotbarMax%i% := GuiCtrl.Value), "settings\nm_config.ini", "Boost", "HotbarMax" i
}
nm_ShrineIndexOption(*) {
	global ShrineIndexOption, ShrineIndex
	ShrineIndexOption := MainGui["ShrineIndexOption"].Value
	if(ShrineIndexOption)
		MainGui["ShrineIndex"].Enabled := 0
	else
		MainGui["ShrineIndex"].Enabled := 1
}
ba_setShrineData(GuiCtrl, *){
	global
	local i := SubStr(GuiCtrl.Name, -1)
	static uiList := ["ShrineItem", "ShrineLeft", "ShrineRight", "ShrineAddSlot", "ShrineAmountText", "ShrineAmount"
		, "ShrineAmountNum", "ShrineRepeatText", "ShrineIndexOption", "ShrineIndexNum", "ShrineIndex"
		, "shrineline1", "shrinetitle1", "shrineline2", "shrineline3", "shrineline4"]

	if (ShrineItem%i% = "None") {
		ShrineaddIndex := i, ShrineAdd := i
		loop 2 {
			MainGui["ShrineAdd" A_Index].Visible := 0
			MainGui["ShrineData" A_Index].Visible := 0
			MainGui["ShrineItem" A_Index "Picture"].Visible := 0
		}

		MainGui["ShrineAmount"].Value := ShrineAmount%i%
		MainGui["ShrineIndex"].Value := ((ShrineIndex%i% != "Infinite" && ShrineIndex%i% != "∞") ? ShrineIndex%i% : 1)
		ba_AddShrineItemButton()
		MainGui["ShrineIndexOption"].Value := 0
		MainGui["ShrineIndex"].Enabled := 1
		MainGui["ShrineAddSlot"].Text := "Add to Slot " shrineaddIndex

		For ui in uiList
			MainGui[ui].Visible := 1
	} else {
		ShrineItem%i% := "None", ShrineAmount%i% := 0, ShrineIndex%i% := 1

		IniWrite "None", "settings\nm_config.ini", "Shrine", "ShrineItem" i
		IniWrite 0, "settings\nm_config.ini", "Shrine", "ShrineAmount" i
		IniWrite 1, "settings\nm_config.ini", "Shrine", "ShrineIndex" i

		MainGui["ShrineAdd" i].Text := ((ShrineItem%i% = "None" || ShrineItem%i% = "") ? "Add" : "Clear")
		MainGui["ShrineData" i].Text := "(" ShrineAmount%i% ") [" ((ShrineIndex%i% = "Infinite") ? "∞" : ShrineIndex%i%) "]"

		MainGui["ShrineItem" i "Picture"].Value := ""
	}
}
ba_AddShrineItemButton(GuiCtrl?, *){
	global AddShrineItem, ShrineAdd, hBitmapsSB
	static items := ["RedExtract", "BlueExtract", "BlueBerry", "Pineapple", "StrawBerry"
		, "Sunflower", "Enzymes", "Oil", "Glue", "TropicalDrink", "Gumdrops", "MoonCharms"
		, "Glitter", "StarJelly", "PurplePotion", "CloudVial", "AntPass", "SoftWax"
		, "HardWax", "SwirledWax", "CausticWax", "FieldDice", "SmoothDice", "LoadedDice", "Turpentine"], i := 0, h := 0

	if (h != ShrineAdd)
		i := 0, h := ShrineAdd
	i := Mod(items.Length + i + (IsSet(GuiCtrl) ? ((GuiCtrl.Name = "ShrineLeft") ? -1 : 1) : 0), items.Length), AddShrineItem := items[i+1]
	SetImage(MainGui["ShrineItem"].Hwnd, hBitmapsSB[AddShrineItem])
}
ba_AddShrineItem(*){
	global
	local ShrineIndex, ShrineAmount, ShrineIndexOption, ShrineIndex
	static uiList := ["ShrineItem", "ShrineLeft", "ShrineRight", "ShrineAddSlot", "ShrineAmountText", "ShrineAmount"
		, "ShrineAmountNum", "ShrineRepeatText", "ShrineIndex", "ShrineIndexOption", "ShrineIndexNum", "ShrineIndex"
		, "shrineline1", "shrinetitle1", "shrineline2", "shrineline3", "shrineline4"]

	ShrineIndex := MainGui["ShrineIndex"].Value
	ShrineAmount := MainGui["ShrineAmount"].Value
	ShrineIndexOption := MainGui["ShrineIndexOption"].Value
	ShrineIndex := ((ShrineIndexOption) ? "Infinite" : ShrineIndex)

	IniWrite (ShrineItem%ShrineaddIndex% := AddShrineItem), "settings\nm_config.ini", "Shrine", "ShrineItem" ShrineaddIndex
	IniWrite (ShrineIndex%ShrineaddIndex% := ShrineIndex), "settings\nm_config.ini", "Shrine", "ShrineIndex" ShrineaddIndex
	IniWrite (ShrineAmount%ShrineaddIndex% := ShrineAmount), "settings\nm_config.ini", "Shrine", "ShrineAmount" ShrineaddIndex

	MainGui["ShrineItem" ShrineaddIndex "Picture"].Value := hBitmapsSB[ShrineItem%ShrineaddIndex%] ? ("HBITMAP:*" hBitmapsSB[ShrineItem%ShrineaddIndex%]) : ""
	MainGui["ShrineData" ShrineaddIndex].Text := "(" ShrineAmount%ShrineaddIndex% ") [" ((ShrineIndex%ShrineaddIndex% = "Infinite") ? "∞" : ShrineIndex%ShrineaddIndex%) "]"
	MainGui["ShrineAdd" ShrineaddIndex].Text := ((AddShrineItem = "None" || AddShrineItem = "") ? "Add" : "Clear")

	For ui in uiList
		MainGui[ui].Visible := 0
	loop 2 {
		MainGui["ShrineAdd" A_Index].Visible := 1
		MainGui["ShrineData" A_Index].Visible := 1
		MainGui["ShrineItem" A_Index "Picture"].Visible := 1
	}
	ShrineAdd := 0
}
nm_StickerStackCheck(*){
	global
	local c
	StickerStackCheck := MainGui["StickerStackCheck"].Value
	c := (StickerStackCheck = 1)
	MainGui["SSILeft"].Enabled := c
	MainGui["SSIRight"].Enabled := c
	MainGui["SSMLeft"].Enabled := c
	MainGui["SSMRight"].Enabled := c
	MainGui["StickerStackTimer"].Enabled := c
	MainGui["StickerStackItemHelp"].Enabled := c
	MainGui["StickerStackModeHelp"].Enabled := c
	MainGui["StickerStackSkinsHelp"].Enabled := c
	if (((c = 1) && InStr(StickerStackItem, "Sticker")) || (c = 0)) {
		MainGui["StickerStackHive"].Enabled := c
		MainGui["StickerStackCub"].Enabled := c
		MainGui["StickerStackVoucher"].Enabled := c
	}
	IniWrite StickerStackCheck, "settings\nm_config.ini", "Boost", "StickerStackCheck"
}
nm_StickerStackItem(GuiCtrl, *){
	global StickerStackItem
	static val := ["Tickets", "Sticker", "Sticker+Tickets"], l := val.Length

	if (StickerStackItem = "Tickets")
	{
		if (msgbox("Consider trading all of your valuable stickers to alternative account, to ensure that you do not lose any valuable stickers. Are you sure you want to use Stickers?", "Sticker Stack", 0x1034 " T60 Owner" MainGui.Hwnd) = "Yes")
			i := 1
		else
			return
	}
	else
		i := (StickerStackItem = "Sticker") ? 2 : 3

	MainGui["StickerStackItem"].Text := StickerStackItem := val[(GuiCtrl.Name = "SSIRight") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	MainGui["StickerStackHive"].Enabled := MainGui["StickerStackCub"].Enabled := MainGui["StickerStackVoucher"].Enabled := (InStr(StickerStackItem, "Sticker") > 0)
	IniWrite StickerStackItem, "settings\nm_config.ini", "Boost", "StickerStackItem"
}
nm_StickerStackMode(GuiCtrl?, *){
	global StickerStackMode

	if IsSet(GuiCtrl)
		StickerStackMode := (StickerStackMode != 1)

	if (StickerStackMode = 0) {
		MainGui["StickerStackModeText"].Move(, , 85), MainGui["StickerStackModeText"].Redraw(), MainGui["StickerStackModeText"].Text := "Detect"
		MainGui["StickerStackTimer"].Visible := 0
	} else {
		MainGui["StickerStackModeText"].Move(, , 68), MainGui["StickerStackModeText"].Redraw(), MainGui["StickerStackModeText"].Text := hmsFromSeconds(StickerStackTimer)
		MainGui["StickerStackTimer"].Visible := 1
	}

	IniWrite StickerStackMode, "settings\nm_config.ini", "Boost", "StickerStackMode"
}
nm_StickerStackTimer(*){
	global StickerStackTimer
	StickerStackTimer := MainGui["StickerStackTimer"].Value
	MainGui["StickerStackModeText"].Opt("-Redraw"), MainGui["StickerStackModeText"].Text := hmsFromSeconds(StickerStackTimer), MainGui["StickerStackModeText"].Opt("+Redraw")
	IniWrite StickerStackTimer, "settings\nm_config.ini", "Boost", "StickerStackTimer"
}
nm_StickerStackModeText(*){
	global StickerStackMode, StickerStackTimer
	if (StickerStackMode = 1) {
		if IsInteger(time := InputBox("Enter the number of seconds (900-86400) to wait between each use of the Sticker Stack:", "Sticker Stack Timer", "T60").Value)
		{
			if ((time >= 900) && (time <= 86400)) {
				MainGui["StickerStackTimer"].Value := StickerStackTimer := time
				MainGui["StickerStackModeText"].Text := hmsFromSeconds(StickerStackTimer)
				IniWrite StickerStackTimer, "settings\nm_config.ini", "Boost", "StickerStackTimer"
			} else {
				msgbox "You must enter an integer between 900 and 86400!", "Sticker Stack Timer", 0x40030 " T20"
			}
		} else {
			msgbox "You must enter an integer!", "Sticker Stack Timer", 0x40030 " T20"
		}
	}
}
nm_StickerStackSkins(GuiCtrl, *){
	global
	%GuiCtrl.Name% := GuiCtrl.Value
	if (%GuiCtrl.Name% = 1) {
		%GuiCtrl.Name% := GuiCtrl.Value := 0
		if (msgbox("You have enabled the use of " StrReplace(GuiCtrl.Name, "StickerStack") . (GuiCtrl.Name != "StickerStackVoucher" ? " Skins":"s") " on the Sticker Stack!`nAre you sure you want to enable this?", "WARNING!!", 0x40034 " T60") = "Yes")
			%GuiCtrl.Name% := GuiCtrl.Value := 1
	}
	IniWrite GuiCtrl.Value, "settings\nm_config.ini", "Boost", GuiCtrl.Name
}
nm_StickerStackItemHelp(*){
	msgbox "
	(
	Choose the item you prefer to use for activating the Sticker Stack!

	'Tickets' is the default option: it will use the 25 Tickets option to activate the boost.

	'Sticker' is an option if you want to stack your Stickers. It will always use your first Sticker if there is one, otherwise it will stop using the Sticker Stack.

	'Sticker+Tickets' is an option that uses all of your Stickers first, then uses your Tickets once you have run out of Stickers.
	)", "Sticker Stack Item", 0x40000 " T60"
}
nm_StickerStackModeHelp(*){
	msgbox "
	(
	Choose how long you want to wait between each Sticker Stack boost!

	'Detect' is the default option: it will detect the time each boost lasts and will go back to activate the Sticker Stack when it's over.

	The other option is a custom timer, you can set it to any value between 15 minutes and 24 hours, the macro will activate Sticker Stack at this time interval.

	NOTE: If you change from a custom timer to 'Detect', the macro will still use your custom timer for the time until your next visit to the Sticker Stack.
	)", "Sticker Stack Timer", 0x40000 " T60"
}
nm_StickerStackSkinsHelp(*){
	msgbox "
	(
	Choose which Stickers you want to stack on the Sticker Stack.

	If 'Hive' is checked, the macro will donate Hive Skins to the Sticker Stack after all normal Stickers have been used up. Otherwise, these will not be used.

	If 'Cub' is checked, the macro will donate Cub Skins to the Sticker Stack after all normal Stickers and Hive Skins (if enabled) have been used up. Otherwise, these will not be used.

	If 'Voucher' is checked, the macro will donate Vouchers to the Sticker Stack after all normal Stickers, Hive Skins, and Cubs (if enabled) have been used up. Otherwise, these will not be used.

	)", "Sticker Stack Skins", 0x40000 " T60"
}
nm_StickerPrinterCheck(*){
	global
	StickerPrinterCheck := MainGui["StickerPrinterCheck"].Value
	MainGui["SPELeft"].Enabled := MainGui["SPERight"].Enabled := (StickerPrinterCheck = 1)
	IniWrite StickerPrinterCheck, "settings\nm_config.ini", "Collect", "StickerPrinterCheck"
}
nm_StickerPrinterEgg(GuiCtrl, *){
	global StickerPrinterEgg
	static val := ["Basic", "Silver", "Gold", "Diamond", "Mythic"], l := val.Length

	switch StickerPrinterEgg, 0
	{
		case "Basic":
		i := 1
		case "Silver":
		i := 2
		case "Gold":
		i := 3
		case "Diamond":
		i := 4
		default:
		i := 5
	}

	MainGui["StickerPrinterEgg"].Text := StickerPrinterEgg := val[(GuiCtrl.Name = "SPERight") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	IniWrite StickerPrinterEgg, "settings\nm_config.ini", "Collect", "StickerPrinterEgg"
}
nm_BoostChaserCheck(*){
	global BoostChaserCheck, AutoFieldBoostActive
	IniWrite (BoostChaserCheck := MainGui["BoostChaserCheck"].Value), "settings\nm_config.ini", "Boost", "BoostChaserCheck"
	;disable AutoFieldBoost (mutually exclusive features)
	if (BoostChaserCheck = 1) {
		(IsSet(AFBGui) && IsObject(AFBGui)) && (AFBGui["AutoFieldBoostActive"].Value := AutoFieldBoostActive := 0)
		IniWrite 0, "settings\nm_config.ini", "Boost", "AutoFieldBoostActive"
		MainGui["AutoFieldBoostButton"].Text := "Auto Field Boost`n[OFF]"
	}
}
nm_StickerStackToggle(*){
	global StickerStackInterruptCheck, MainGui
	StickerStackInterruptCheck := MainGui["StickerStackInterruptCheck"].Value
	IniWrite StickerStackInterruptCheck, "settings\nm_config.ini", "Boost", "StickerStackInterruptCheck"
}

nm_BlueBoosterToggle(*){
	global BlueBoosterInterruptCheck, MainGui
	BlueBoosterInterruptCheck := MainGui["BlueBoosterInterruptCheck"].Value
	IniWrite BlueBoosterInterruptCheck, "settings\nm_config.ini", "Boost", "BlueBoosterInterruptCheck"
}

nm_BoostedFieldSelectButton(*){
	global
	local GuiCtrl
	GuiClose(*){
		if (IsSet(BoostedFieldSelectGui) && IsObject(BoostedFieldSelectGui))
			BoostedFieldSelectGui.Destroy(), BoostedFieldSelectGui := ""
	}
	GuiClose()
	BoostedFieldSelectGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MainGui.Hwnd, "Select boosted gather fields")
	BoostedFieldSelectGui.OnEvent("Close", GuiClose)
	BoostedFieldSelectGui.Add("Text", "x9 y10", "
	(
	This option allows you to select which fields to gather in, if boosted.
	If the free field booster boosts a field that is not selected here,
	the macro will ignore it and continue with other tasks.
	)")
	BoostedFieldSelectGui.SetFont("Norm")
	BoostedFieldSelectGui.Add("Text", "x10 y54", "Blue")
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp-2 yp+18 vBlueFlowerBoosterCheck Checked" BlueFlowerBoosterCheck, "Blue Flower")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp yp+14 vBambooBoosterCheck Checked" BambooBoosterCheck, "Bamboo")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp yp+14 vPineTreeBoosterCheck Checked" PineTreeBoosterCheck, "Pine Tree")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp yp+14 vStumpBoosterCheck Checked" StumpBoosterCheck, "Stump")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)

	BoostedFieldSelectGui.Add("Text", "x10 y138", "Other")
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp-2 yp+18 vCoconutBoosterCheck Checked" CoconutBoosterCheck, "Coconut")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_coconutBoosterCheck)

	BoostedFieldSelectGui.Add("Text", "x134 y54", "Mountain top")
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp-2 yp+18 vDandelionBoosterCheck Checked" DandelionBoosterCheck, "Dandelion")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp yp+14 vSunflowerBoosterCheck Checked" SunflowerBoosterCheck, "Sunflower")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp yp+14 vCloverBoosterCheck Checked" CloverBoosterCheck, "Clover")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp yp+14 vSpiderBoosterCheck Checked" SpiderBoosterCheck, "Spider")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp yp+14 vPineappleBoosterCheck Checked" PineappleBoosterCheck, "Pineapple")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp yp+14 vCactusBoosterCheck Checked" CactusBoosterCheck, "Cactus")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp yp+14 vPumpkinBoosterCheck Checked" PumpkinBoosterCheck, "Pumpkin")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)

	BoostedFieldSelectGui.Add("Text", "x256 y54", "Red")
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp-2 yp+18 vMushroomBoosterCheck Checked" MushroomBoosterCheck, "Mushroom")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp yp+14 vStrawberryBoosterCheck Checked" StrawberryBoosterCheck, "Strawberry")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp yp+14 vRoseBoosterCheck Checked" RoseBoosterCheck, "Rose")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)
	(GuiCtrl := BoostedFieldSelectGui.Add("CheckBox", "xp yp+14 vPepperBoosterCheck Checked" PepperBoosterCheck, "Pepper")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)
	BoostedFieldSelectGui.Show("w335 h175")
}
nm_coconutBoosterCheck(*){
	global CoconutBoosterCheck, CoconutDisCheck, BoostChaserCheck
	BoostedFieldSelectGui.Opt("+OwnDialogs")
	IniWrite (CoconutBoosterCheck := BoostedFieldSelectGui["CoconutBoosterCheck"].Value), "settings\nm_config.ini", "Boost", "CoconutBoosterCheck"
	if(BoostChaserCheck && CoconutBoosterCheck) {
		MainGui["CoconutDisCheck"].Value := CoconutDisCheck := 1
		IniWrite 1, "settings\nm_config.ini", "Collect", "CoconutDisCheck"
		msgbox "Coconut Dispenser collection has been automatically enabled in the Collect Tab. This will allow the macro to boost and gather in coconut field every four hours.", "Coconut Dispenser Enabled!"
	}
}
nm_autoFieldBoostGui(*){
	global
	local GuiCtrl
	GuiClose(*){
		if (IsSet(AFBGui) && IsObject(AFBGui))
			AFBGui.Destroy(), AFBGui := ""
	}
	GuiClose()
	AFBGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MainGui.Hwnd, "Auto Field Boost Settings")
	AFBGui.OnEvent("Close", GuiClose)
	AFBGui.SetFont("s8 cDefault Norm", "Tahoma")
	AFBGui.Add("CheckBox", "x5 y5 vAutoFieldBoostActive Checked" AutoFieldBoostActive, "Activate Automatic Field Boost for Gathering Field:").OnEvent("Click", nm_autoFieldBoostCheck)
	AFBGui.SetFont("w800 cBlue")
	AFBGui.Add("Text", "x270 y5 left vAFBcurrentField", currentField)
	AFBGui.SetFont("s8 cDefault Norm", "Tahoma")
	AFBGui.Add("Button", "x20 y22 w120 h15", "What does this do?").OnEvent("Click", nm_AFBHelpButton)
	AFBGui.Add("Text", "x5 y42 w355 h1 0x7")
	AFBGui.Add("Text", "x20 y48", "Re-Buff Field Boost Every:")
	(GuiCtrl := AFBGui.Add("DropDownList", "x147 y46 w45 h150 vAutoFieldBoostRefresh", [8,8.5,9,9.5,10,10.5,11,11.5,12,12.5,13,13.5,14,14.5,15])).Text := AutoFieldBoostRefresh
	GuiCtrl.Section := "Boost", GuiCtrl.OnEvent("Change", nm_saveConfig)
	AFBGui.Add("Text", "x195 y48", "Minutes")
	AFBGui.Add("Button", "x5 y48 w10 h15", "?").OnEvent("Click", nm_AFBRebuffHelpButton)
	AFBGui.Add("Text", "x20 y70 +BackgroundTrans", "Use")
	AFBGui.Add("Text", "x5 y86 w355 h1 0x7")
	AFBGui.SetFont("s10")
	AFBGui.Add("Button", "x5 y90 w10 h15", "?").OnEvent("Click", nm_AFBDiceEnableHelpButton)
	AFBGui.Add("CheckBox", "x20 y90 vAFBDiceEnable Checked" AFBDiceEnable, "Dice:").OnEvent("Click", nm_AFBDiceEnableCheck)
	AFBGui.Add("Button", "x5 y113 w10 h15", "?").OnEvent("Click", nm_AFBGlitterEnableHelpButton)
	AFBGui.Add("CheckBox", "x20 y113 vAFBGlitterEnable Checked" AFBGlitterEnable, "Glitter:").OnEvent("Click", nm_AFBGlitterEnableCheck)
	AFBGui.Add("Button", "x5 y136 w10 h15", "?").OnEvent("Click", nm_AFBFieldEnableHelpButton)
	(GuiCtrl := AFBGui.Add("CheckBox", "x20 y136 vAFBFieldEnable Checked" AFBFieldEnable, "Free Field Boosters")).Section := "Boost", GuiCtrl.OnEvent("Click", nm_saveConfig)
	AFBGui.SetFont("s8 cDefault Norm", "Tahoma")
	AFBGui.Add("Text", "x80 y70 +BackgroundTrans", "Hotbar Slot")
	(GuiCtrl := AFBGui.Add("DropDownList", "x80 y88 w50 h120 vAFBDiceHotbar Disabled" (!AFBDiceEnable), ["None",2,3,4,5,6,7])).Text := AFBDiceHotbar, GuiCtrl.Section := "Boost", GuiCtrl.OnEvent("Change", nm_saveConfig)
	(GuiCtrl := AFBGui.Add("DropDownList", "x80 y110 w50 h120 vAFBGlitterHotbar Disabled" (!AFBGlitterEnable), ["None",2,3,4,5,6,7])).Text := AFBGlitterHotbar, GuiCtrl.Section := "Boost", GuiCtrl.OnEvent("Change", nm_saveConfig)
	AFBGui.Add("Text", "x160 y73 +BackgroundTrans", "|")
	AFBGui.Add("Text", "x160 y83 +BackgroundTrans", "|")
	AFBGui.Add("Text", "x160 y93 +BackgroundTrans", "|")
	AFBGui.Add("Text", "x160 y103 +BackgroundTrans", "|")
	AFBGui.Add("Text", "x160 y113 +BackgroundTrans", "|")
	AFBGui.Add("Text", "x160 y123 +BackgroundTrans", "|")
	AFBGui.Add("Text", "x160 y133 +BackgroundTrans", "|")
	AFBGui.Add("Text", "x160 y143 +BackgroundTrans", "|")
	AFBGui.Add("Text", "x160 y153 +BackgroundTrans", "|")
	AFBGui.Add("Text", "x160 y163 +BackgroundTrans", "|")
	AFBGui.Add("Button", "x170 y70 w10 h15", "?").OnEvent("Click", nm_AFBDeactivationLimitsHelpButton)
	AFBGui.Add("Text", "x185 y70 cRED +BackgroundTrans", "DEACTIVATION LIMITS:")
	AFBGui.Add("Text", "x298 y42 +BackgroundTrans", "Reset Used:")
	AFBGui.Add("Button", "x318 y55 w40 h15", "Dice").OnEvent("Click", nm_resetUsedDice)
	AFBGui.Add("Button", "x318 y70 w40 h15", "Glitter").OnEvent("Click", nm_resetUsedGlitter)
	;AFBGui.Add("Text", "x155 y40 +BackgroundTrans", "Set Limits")
	AFBGui.Add("Button", "x170 y90 w10 h15", "?").OnEvent("Click", nm_AFBDiceLimitEnableHelpButton)
	(GuiCtrl := AFBGui.Add("DropDownList", "x185 y88 w50 h120 vAFBDiceLimitEnableSel Disabled" (!AFBDiceEnable), ["Limit", "None"])).Text := AFBDiceLimitEnable ? "Limit" : "None", GuiCtrl.OnEvent("Change", nm_AFBDiceLimitEnable)
	AFBGui.Add("Button", "x170 y113 w10 h15", "?").OnEvent("Click", nm_AFBGlitterLimitEnableHelpButton)
	(GuiCtrl := AFBGui.Add("DropDownList", "x185 y110 w50 h120 vAFBGlitterLimitEnableSel Disabled" (!AFBGlitterEnable), ["Limit", "None"])).Text := AFBGlitterLimitEnable ? "Limit" : "None", GuiCtrl.OnEvent("Change", nm_AFBGlitterLimitEnable)
	AFBGui.Add("Button", "x170 y156 w10 h15", "?").OnEvent("Click", nm_AFBHoursLimitEnableHelpButton)
	(GuiCtrl := AFBGui.Add("DropDownList", "x185 y152 w50 h120 vAFBHoursLimitEnableSel", ["Limit", "None"])).Text := AFBHoursLimitEnable ? "Limit" : "None", GuiCtrl.OnEvent("Change", nm_AFBHoursLimitEnable)
	AFBGui.Add("Text", "x240 y90 +BackgroundTrans", "to")
	AFBGui.Add("Text", "x305 y90 +BackgroundTrans", "Dice Used")
	AFBGui.Add("Text", "x240 y113 +BackgroundTrans", "to")
	AFBGui.Add("Text", "x305 y113 +BackgroundTrans", "Glitter Used")
	AFBGui.Add("Text", "x240 y156 +BackgroundTrans", "to")
	AFBGui.Add("Text", "x305 y156 +BackgroundTrans", "Hours")
	(GuiCtrl := AFBGui.Add("Edit", "x255 y88 w45 h20 limit6 number vAFBDiceLimit Disabled" (!AFBDiceLimitEnable || !AFBDiceEnable), AFBDiceLimit)).Section := "Boost", GuiCtrl.OnEvent("Change", nm_saveConfig)
	(GuiCtrl := AFBGui.Add("Edit", "x255 y110 w45 h20 limit6 number vAFBGlitterLimit Disabled" (!AFBGlitterLimitEnable || !AFBGlitterEnable), AFBGlitterLimit)).Section := "Boost", GuiCtrl.OnEvent("Change", nm_saveConfig)
	AFBGui.Add("Text", "x185 y136 +BackgroundTrans", "Deactivate Field Boosting After:")
	(GuiCtrl := AFBGui.Add("Edit", "x255 y152 w45 h20 limit6 Number vAFBHoursLimit Disabled" (!AFBHoursLimitEnable), AFBHoursLimit)).Section := "Boost", GuiCtrl.OnEvent("Change", nm_saveConfig)
	;AFBGui.Add("Text", "x5 y123 +BackgroundTrans", "________________________________________________________")
	AFBGui.Show("w360 h170")
}
nm_AFBHelpButton(*){
	MsgBox "
	(
	PURPOSE:
	This option will use the selected Dice, Glitter, and Field Boosters automatically to build and maintain a field boost for your current gathering field (as defined in the Main tab).

	THIS DOES NOT:
	* quickly build your boost multiplier up to x4.  If this is what you want then it is best to manually do this before using this feature.
	* use items from your inventory.  You must include the Dice and Glitter on your hotbar and make sure the slots match the settings.

	HOW IT WORKS:
	This field boost will be Re-buffed at the interval defined in the settings.
	It will use the items that are selected in the following priority:
	1) Free Field Booster, 2) Dice, 3) Glitter.
	The Dice and Glitter item uses will be alternated so it can stack field boosts.
	If there are any deactivation limits set, this option will disable itself once both the Dice and Glitter or the Hours limits have been reached.

	RECOMMENDATIONS:
	It is highly recommended to disable all other macro options except your gathering field.
	This will ensure you are actually benefiting from the use of your materials!

	Please reference the various "?" buttons for additional information.
	)", "Auto Field Boost Description"
}
nm_AFBRebuffHelpButton(*){
	MsgBox "This setting defines the time interval between each Field Boost buff.", "Re-Buff Field Boost"
}
nm_AFBDiceEnableHelpButton(*){
	MsgBox "
	(
	This setting indicates if you would like to use Field Dice (NOT Smooth or Loaded) to boost your current gathering field.
	The Hotbar Slot indicates which slot on your hotbar contains these dice.

	These Dice will be re-rolled until your your gathering field is boosted.
	If Glitter is also selected the macro will alternate between using Dice and Glitter so it will stack Field Boost multipliers.

	CAUTION!!
	This can use up a lot of dice quickly!
	If you would like to limit the number of dice used for this, then make sure to set a limit for them in the DEACTIVATION LIMITS.
	)", "Enable Dice Use"
}
nm_AFBGlitterEnableHelpButton(*){
	MsgBox "
	(
	This setting indicates if you would like to use Glitter to boost your current gathering field.
	The Hotbar Slot indicates which slot on your hotbar contains these dice.

	The macro will only attempt to use Glitter if you are currently in the field.
	If Dice is also selected the macro will alternate between using Dice and Glitter so it will stack Field Boost multipliers.
	)", "Enable Glitter Use"
}
nm_AFBFieldEnableHelpButton(*){
	MsgBox "
	(
	This setting indicates if you would like to use the Free Field Boosters (Blue, Red, or Mountain Top) to boost your current gathering field.

	The macro will determine which Field Booster applies for your current gathering field and will use the Free Field Booster first if it available.
	If this does not boost your gathering field, the macro will use Dice or Glitter instead (if enabled in settings).
	)", "Enable Free Field Booster Use"
}
nm_AFBDeactivationLimitsHelpButton(*){
	MsgBox "
	(
	These settings are limits that you can set to deactivate (turn off) Auto Field Boost.

	If any of the limits defined are met, then Auto Field Boost will be deactivated.
	)", "Deactivation Limits"
}
nm_AFBDiceLimitEnableHelpButton(*){
	MsgBox "
	(
	The setting of "Limit" will cause Auto Field Boost to become deactivated (turned off) after the specified total number of dice are used.

	The setting of "None" indicates that there is no Dice use limit.
	The macro will continue to use Dice for as long as Auto Field Boost is enabled.

	NOTE:
	The counter for the used Dice is reset each time you activate Auto Field Boost, enable Dice, or press the Reset Used: 'Dice' button.
	)", "Dice Limit Deactivation"
}
nm_AFBGlitterLimitEnableHelpButton(*){
	MsgBox "
	(
	The setting of "Limit" will cause Auto Field Boost to become deactivated (turned off) after the specified total number of Glitter are used.

	The setting of "None" indicates that there is no Glitter use limit.
	The macro will continue to use Glitter for as long as Auto Field Boost is enabled.

	NOTE:
	The counter for the used Glitter is reset each time you activate Auto Field Boost, enable Glitter, or press the Reset Used: 'Glitter' button.
	)", "Glitter Limit Deactivation"
}
nm_AFBHoursLimitEnableHelpButton(*){
	MsgBox "
	(
	The setting of "Limit" will cause Auto Field Boost to become deactivated (turned off) after the specified total number of Hours have elapsed since starting the macro.

	The setting of "None" indicates that there is no Hours limit.
	The macro will continue use Dice and/or Glitter (if enabled in settings) for as long as Auto Field Boost is enabled.

	NOTE:
	The counter for the elapsed Hours is reset each time you stop the macro (F3).
	)", "Hours Limit Deactivation"
}
nm_resetUsedDice(*){
	global AFBdiceUsed:=0
	IniWrite AFBdiceUsed, "settings\nm_config.ini", "Boost", "AFBdiceUsed"
}
nm_resetUsedGlitter(*){
	global AFBglitterUsed:=0
	IniWrite 0, "settings\nm_config.ini", "Boost", "AFBglitterUsed"
}
nm_autoFieldBoostCheck(*){
	global
	if ((AutoFieldBoostActive := AFBGui["AutoFieldBoostActive"].Value) = 1) {
		if (MsgBox("
		(
		You have selected to "Activate Automatic Field Boost".

		If no DEACTIVATION LIMITS are set then this option will continue to use the selected items until they are completely gone.

		Please make ABSOLUTELY SURE that the settings you have selected are correct!
		)", "WARNING!!", 1) = "Ok")
		{
			AFBGui["AutoFieldBoostActive"].Value := AutoFieldBoostActive := 1
			IniWrite AFBdiceUsed:=0, "settings\nm_config.ini", "Boost", "AFBdiceUsed"
			IniWrite AFBglitterUsed:=0, "settings\nm_config.ini", "Boost", "AFBglitterUsed"
			MainGui["BoostChaserCheck"].Value := BoostChaserCheck := 0
			IniWrite 0, "settings\nm_config.ini", "Boost", "BoostChaserCheck"
		} else {
			AFBGui["AutoFieldBoostActive"].Value := AutoFieldBoostActive := 0
			MainGui["AutoFieldBoostButton"].Text := "Auto Field Boost`n[OFF]"
		}
	}
	IniWrite AutoFieldBoostActive, "settings\nm_config.ini", "Boost", "AutoFieldBoostActive"
	MainGui["AutoFieldBoostButton"].Text := AutoFieldBoostActive ? "Auto Field Boost`n[ON]" : "Auto Field Boost`n[OFF]"
}
nm_AFBDiceEnableCheck(*){
	global
	AFBDiceEnable := AFBGui["AFBDiceEnable"].Value
	AFBDiceLimitEnableSel := AFBGui["AFBDiceLimitEnableSel"].Text
	if(not AFBDiceEnable){
		AFBGui["AFBDiceHotbar"].Enabled := 0
		AFBGui["AFBDiceLimitEnableSel"].Enabled := 0
		AFBGui["AFBDiceLimit"].Enabled := 0
	} else {
		AFBGui["AFBDiceHotbar"].Enabled := 1
		AFBGui["AFBDiceLimitEnableSel"].Enabled := 1
		AFBGui["AFBDiceLimit"].Enabled := (AFBDiceLimitEnableSel="Limit")
		IniWrite AFBdiceUsed:=0, "settings\nm_config.ini", "Boost", "AFBdiceUsed"
	}
	IniWrite AFBDiceEnable, "settings\nm_config.ini", "Boost", "AFBDiceEnable"
}
nm_AFBGlitterEnableCheck(*){
	global
	AFBGlitterEnable := AFBGui["AFBGlitterEnable"].Value
	AFBGlitterLimitEnableSel := AFBGui["AFBGlitterLimitEnableSel"].Text
	if(not AFBGlitterEnable){
		AFBGui["AFBGlitterHotbar"].Enabled := 0
		AFBGui["AFBGlitterLimitEnableSel"].Enabled := 0
		AFBGui["AFBGlitterLimit"].Enabled := 0
	} else {
		AFBGui["AFBGlitterHotbar"].Enabled := 1
		AFBGui["AFBGlitterLimitEnableSel"].Enabled := 1
		AFBGui["AFBGlitterLimit"].Enabled := (AFBGlitterLimitEnableSel="Limit")
		IniWrite AFBglitterUsed:=0, "settings\nm_config.ini", "Boost", "AFBGlitterUsed"
	}
	IniWrite AFBGlitterEnable, "settings\nm_config.ini", "Boost", "AFBGlitterEnable"
}
nm_AFBDiceLimitEnable(*){
	global
	AFBDiceLimitEnableSel := AFBGui["AFBDiceLimitEnableSel"].Text
	IniWrite (AFBGui["AFBDiceLimit"].Enabled := (AFBDiceLimitEnableSel="Limit")), "settings\nm_config.ini", "Boost", "AFBDiceLimitEnable"
}
nm_AFBGlitterLimitEnable(*){
	global
	AFBGlitterLimitEnableSel := AFBGui["AFBGlitterLimitEnableSel"].Text
	IniWrite (AFBGui["AFBGlitterLimit"].Enabled := (AFBGlitterLimitEnableSel="Limit")), "settings\nm_config.ini", "Boost", "AFBGlitterLimitEnable"
}
nm_AFBHoursLimitEnable(*){
	global
	AFBHoursLimitEnableSel := AFBGui["AFBHoursLimitEnableSel"].Text
	IniWrite (AFBGui["AFBHoursLimit"].Enabled := (AFBHoursLimitEnableSel="Limit")), "settings\nm_config.ini", "Boost", "AFBHoursLimitEnable"
}

; QUESTS TAB
; ------------------------
nm_BlackQuestCheck(*){
	global
	IniWrite (BlackQuestCheck := MainGui["BlackQuestCheck"].Value), "settings\nm_config.ini", "Quests", "BlackQuestCheck"
	if (BlackQuestCheck = 1)
		MsgBox "This option only works for the repeatable quests. You must first complete the main questline before this option will work properly.", "Black Bear Quest", "Owner" MainGui.Hwnd
}
nm_BuckoQuestCheck(*){
	global
	IniWrite (BuckoQuestCheck := MainGui["BuckoQuestCheck"].Value), "settings\nm_config.ini", "Quests", "BuckoQuestCheck"
	IniWrite (BuckoQuestGatherInterruptCheck := MainGui["BuckoQuestGatherInterruptCheck"].Value), "settings\nm_config.ini", "Quests", "BuckoQuestGatherInterruptCheck"
	if ((BuckoQuestCheck = 1) && (AntPassCheck = 0)) {
		IniWrite (MainGui["AntPassCheck"].Value := AntPassCheck := 1), "settings\nm_config.ini", "Collect", "AntPassCheck"
		IniWrite (MainGui["AntPassAction"].Text := AntPassAction := "Pass"), "settings\nm_config.ini", "Collect", "AntPassAction"
		MsgBox 'Ant Pass collection has been automatically enabled so the passes can be stockpiled for the "Picnic" quest.', "Bucko Bee Quest", "Owner" MainGui.Hwnd
	}
}
nm_RileyQuestCheck(*){
	global
	IniWrite (RileyQuestCheck := MainGui["RileyQuestCheck"].Value), "settings\nm_config.ini", "Quests", "RileyQuestCheck"
	IniWrite (RileyQuestGatherInterruptCheck := MainGui["RileyQuestGatherInterruptCheck"].Value), "settings\nm_config.ini", "Quests", "RileyQuestGatherInterruptCheck"
	if ((RileyQuestCheck = 1) && (AntPassCheck = 0)) {
		IniWrite (MainGui["AntPassCheck"].Value := AntPassCheck := 1), "settings\nm_config.ini", "Collect", "AntPassCheck"
		IniWrite (MainGui["AntPassAction"].Text := AntPassAction := "Pass"), "settings\nm_config.ini", "Collect", "AntPassAction"
		MsgBox 'Ant Pass collection has been automatically enabled so the passes can be stockpiled for the "Picnic" quest.', "Riley Bee Quest", "Owner" MainGui.Hwnd
	}
}
nm_QuestGatherReturnBy(GuiCtrl, *){
	global QuestGatherReturnBy
	static val := ["Walk", "Reset"], l := val.Length

	i := (QuestGatherReturnBy = "Walk") ? 1 : 2

	MainGui["QuestGatherReturnBy"].Text := QuestGatherReturnBy := val[(GuiCtrl.Name = "QGRBRight") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	IniWrite QuestGatherReturnBy, "settings\nm_config.ini", "Quests", "QuestGatherReturnBy"
}

; PLANTERS TAB
; ------------------------
ba_planterSwitch(*){
	global
	static PlantersPlusControls := ["N1Priority","N2Priority","N3Priority","N4Priority","N5Priority"
		,"N1MinPercent","N2MinPercent","N3MinPercent","N4MinPercent","N5MinPercent"
		,"N1MinPercentUpDown","N2MinPercentUpDown","N3MinPercentUpDown","N4MinPercentUpDown","N5MinPercentUpDown"
		,"DandelionFieldCheck","SunflowerFieldCheck","MushroomFieldCheck","BlueFlowerFieldCheck","CloverFieldCheck","SpiderFieldCheck","StrawberryFieldCheck","BambooFieldCheck"
		,"PineappleFieldCheck","StumpFieldCheck","PumpkinFieldCheck","PineTreeFieldCheck","RoseFieldCheck","MountainTopFieldCheck","CactusFieldCheck","CoconutFieldCheck","PepperFieldCheck"
		,"Text1","Text2","Text3","Text4","Text5"
		,"TextLine1","TextLine2","TextLine3","TextLine4","TextLine5","TextLine6","TextLine7"
		,"TextZone1","TextZone2","TextZone3","TextZone4","TextZone5","TextZone6"
		,"NPreset","TextPresets","TextNp","TextMin"
		,"PlasticPlanterCheck","CandyPlanterCheck","BlueClayPlanterCheck","RedClayPlanterCheck","TackyPlanterCheck","PesticidePlanterCheck"
		,"HeatTreatedPlanterCheck","HydroponicPlanterCheck","PetalPlanterCheck","PlanterOfPlentyCheck","PaperPlanterCheck","TicketPlanterCheck"
		,"TextHarvest","HarvestFullGrown","gotoPlanterField","gatherFieldSipping","TextHours","TextMax","MaxAllowedPlanters","MaxAllowedPlantersText"
		,"TextAllowedPlanters","TextAllowedFields","TimersButton","AutomaticHarvestInterval","ConvertFullBagHarvest","GatherPlanterLoot","TextBox1"
		,"NPLeft","NPRight","NP1Left","NP1Right","NP2Left","NP2Right","NP3Left","NP3Right","NP4Left","NP4Right","NP5Left","NP5Right"]
	, ManualPlantersControls := ["MHeader1Text","MHeader2Text","MHeader3Text"
		,"MSlot1PlanterText","MSlot1FieldText","MSlot1SettingsText","MSlot1SeparatorLine"
		,"MSlot2PlanterText","MSlot2FieldText","MSlot2SettingsText","MSlot2SeparatorLine"
		,"MSlot3PlanterText","MSlot3FieldText","MSlot3SettingsText"
		,"MSectionSeparatorLine","MSliderSeparatorLine"
		,"MSlot1CycleText","MSlot1CycleNo","MSlot1Left","MSlot1Right","MSlot2CycleText","MSlot2CycleNo","MSlot2Left","MSlot2Right","MSlot3CycleText","MSlot3CycleNo","MSlot3Left","MSlot3Right"
		,"MCurrentCycle","MHarvestText","MHarvestInterval","MHarvestSeparatorLine","MPageLeft","MPageNumberText","MPageRight", "MPagesSeparatorLine"
		,"MPuffModeSeparatorLine","MPuffModeHelp","MPuffModeText","MPuffModeA","MPuffMode1","MPuffMode2","MPuffMode3"
		,"MGatherSeparatorLine","MPlanterGatherHelp","MPlanterGatherText","MPlanterGatherA","MPlanterGather1","MPlanterGather2","MPlanterGather3","MConvertFullBagHarvest","MGatherPlanterLoot"
		,"MHILeft","MHIRight"]
	, ManualPlantersOptions := ["Planter","Field","Glitter","AutoFull"]
	local i, c, k, v

	PlanterMode := MainGui["PlanterMode"].Value
	MainGui["PlanterMode"].Enabled := 0

	for i,c in [0,1] ; hide first, then show
	{
		if (((i = 1) && (PlanterMode != 2)) || ((i = 2) && (PlanterMode = 2))) ; hide/show all planters+ controls
		{
			for k,v in PlantersPlusControls
				MainGui[v].Visible := c
			MainGui[HarvestFullGrown ? "FullText" : AutomaticHarvestInterval ? "AutoText" : "HarvestInterval"].Visible := c
		}

		if (((i = 1) && (PlanterMode != 1)) || ((i = 2) && (PlanterMode = 1))) ; hide/show all manual planters controls
		{
			for k,v in ManualPlantersControls
				MainGui[v].Visible := c
			Loop 3
			{
				i := A_Index
				for k,v in ManualPlantersOptions
					Loop 3
						MainGui["MSlot" A_Index "Cycle" (3 * (MPageIndex - 1) + i) v].Visible := c
			}
		}
	}

	; handle MaxAllowedPlanters
	MaxAllowedPlanters := MainGui["MaxAllowedPlanters"].Value
	if ((PlanterMode = 2) && (MaxAllowedPlanters = 0)) {
		MaxAllowedPlanters:=3
		IniWrite MaxAllowedPlanters, "settings\nm_config.ini", "Planters", "MaxAllowedPlanters"
		MainGui["MaxAllowedPlanters"].Value := 3
	}

	; handle PlanterTimers window
	if (PlanterMode = 0)
	{
		DetectHiddenWindows 1
		if WinExist("PlanterTimers.ahk ahk_class AutoHotkey")
			WinClose
		DetectHiddenWindows 0
	}

	IniWrite PlanterMode, "settings\nm_config.ini", "Planters", "PlanterMode"
	MainGui["PlanterMode"].Enabled := 1
}
ba_showPlanterTimers(*){
	global TimerGuiTransparency, TimerX, TimerY
	DetectHiddenWindows 1
	if WinExist("PlanterTimers.ahk ahk_class AutoHotkey")
		WinClose
	else
		Run '"' exe_path32 '" /script "' A_WorkingDir '\submacros\PlanterTimers.ahk"'
	DetectHiddenWindows 0
}
;Manual Planters
mp_UpdatePage(GuiCtrl?, *)
{
	Static ManualPlantersOptions := ["Planter","Field","Glitter","AutoFull"], LastPageIndex := 1

	Global MPageIndex += IsSet(GuiCtrl) ? ((GuiCtrl.Name = "MPageLeft") ? -1 : 1) : 0

	MainGui["MPageLeft"].Enabled := (MPageIndex != 1)
	MainGui["MPageRight"].Enabled := (MPageIndex != 3)

	If IsSet(GuiCtrl) {
		MainGui["MPageNumberText"].Text := "Page " MPageIndex

		Loop 3 {
			MainGui["MHeader" A_Index "Text"].Text := "Cycle #" ((MPageIndex - 1) * 3 + A_Index)
			i := A_Index
			for v in ManualPlantersOptions {
				Loop 3 {
					MainGui["MSlot" A_Index "Cycle" (3 * (LastPageIndex - 1) + i) v].Visible := 0
					MainGui["MSlot" A_Index "Cycle" (3 * (MPageIndex - 1) + i) v].Visible := 1
				}
			}
		}

		LastPageIndex := MPageIndex
	}
}

mp_UpdateControls() {
	global
	local i, j

	Loop 3 {
		i := A_Index
		Loop 9 {
			MainGui["MSlot" i "Cycle" A_Index "Planter"].Text := (MSlot%i%Cycle%A_Index%Planter ? MSlot%i%Cycle%A_Index%Planter : "")
			MainGui["MSlot" i "Cycle" A_Index "Field"].Text := (MSlot%i%Cycle%A_Index%Field ? MSlot%i%Cycle%A_Index%Field : "")
			MainGui["MSlot" i "Cycle" A_Index "Glitter"].Value := MSlot%i%Cycle%A_Index%Glitter
			MainGui["MSlot" i "Cycle" A_Index "AutoFull"].Text := MSlot%i%Cycle%A_Index%AutoFull
		}
	}

	Loop 3 {
		i := A_Index
		Loop 9 {
			j := A_Index - 1
			If (A_Index != 1)
				MainGui["MSlot" i "Cycle" A_Index "Planter"].Enabled := (MSlot%i%Cycle%j%Field ? 1 : 0)
			MainGui["MSlot" i "Cycle" A_Index "Field"].Enabled := (MSlot%i%Cycle%A_Index%Planter ? 1 : 0)
			MainGui["MSlot" i "Cycle" A_Index "Glitter"].Enabled := (MSlot%i%Cycle%A_Index%Field ? 1 : 0)
			MainGui["MSlot" i "Cycle" A_Index "AutoFull"].Enabled := (MSlot%i%Cycle%A_Index%Field ? 1 : 0)
		}
		j := A_Index - 1
		If (i > 1)
			MainGui["MSlot" i "Cycle1Planter"].Enabled := (MSlot%j%Cycle1Field ? 1 : 0)
	}

	MainGui["MPlanterGather1"].Enabled := (MPlanterGatherA ? 1 : 0)
	MainGui["MPlanterGather2"].Enabled := (MPlanterGatherA ? 1 : 0)
	MainGui["MPlanterGather3"].Enabled := (MPlanterGatherA ? 1 : 0)

	MainGui["MPuffMode1"].Enabled := (MPuffModeA ? 1 : 0)
	MainGui["MPuffMode2"].Enabled := (MPuffModeA ? 1 : 0)
	MainGui["MPuffMode3"].Enabled := (MPuffModeA ? 1 : 0)

	mp_UpdateCycles()

}

mp_SaveConfig(*) {
	global
	local i, j
	global MSlot1Cycle1Planter, MSlot1Cycle2Planter, MSlot1Cycle3Planter, MSlot1Cycle4Planter, MSlot1Cycle5Planter, MSlot1Cycle6Planter, MSlot1Cycle7Planter, MSlot1Cycle8Planter, MSlot1Cycle9Planter
	, MSlot1Cycle1Field, MSlot1Cycle2Field, MSlot1Cycle3Field, MSlot1Cycle4Field, MSlot1Cycle5Field, MSlot1Cycle6Field, MSlot1Cycle7Field, MSlot1Cycle8Field, MSlot1Cycle9Field
	, MSlot1Cycle1Glitter, MSlot1Cycle2Glitter, MSlot1Cycle3Glitter, MSlot1Cycle4Glitter, MSlot1Cycle5Glitter, MSlot1Cycle6Glitter, MSlot1Cycle7Glitter, MSlot1Cycle8Glitter, MSlot1Cycle9Glitter
	, MSlot1Cycle1AutoFull, MSlot1Cycle2AutoFull, MSlot1Cycle3AutoFull, MSlot1Cycle4AutoFull, MSlot1Cycle5AutoFull, MSlot1Cycle6AutoFull, MSlot1Cycle7AutoFull, MSlot1Cycle8AutoFull, MSlot1Cycle9AutoFull
	, MSlot2Cycle1Planter, MSlot2Cycle2Planter, MSlot2Cycle3Planter, MSlot2Cycle4Planter, MSlot2Cycle5Planter, MSlot2Cycle6Planter, MSlot2Cycle7Planter, MSlot2Cycle8Planter, MSlot2Cycle9Planter
	, MSlot2Cycle1Field, MSlot2Cycle2Field, MSlot2Cycle3Field, MSlot2Cycle4Field, MSlot2Cycle5Field, MSlot2Cycle6Field, MSlot2Cycle7Field, MSlot2Cycle8Field, MSlot2Cycle9Field
	, MSlot2Cycle1Glitter, MSlot2Cycle2Glitter, MSlot2Cycle3Glitter, MSlot2Cycle4Glitter, MSlot2Cycle5Glitter, MSlot2Cycle6Glitter, MSlot2Cycle7Glitter, MSlot2Cycle8Glitter, MSlot2Cycle9Glitter
	, MSlot2Cycle1AutoFull, MSlot2Cycle2AutoFull, MSlot2Cycle3AutoFull, MSlot2Cycle4AutoFull, MSlot2Cycle5AutoFull, MSlot2Cycle6AutoFull, MSlot2Cycle7AutoFull, MSlot2Cycle8AutoFull, MSlot2Cycle9AutoFull
	, MSlot3Cycle1Planter, MSlot3Cycle2Planter, MSlot3Cycle3Planter, MSlot3Cycle4Planter, MSlot3Cycle5Planter, MSlot3Cycle6Planter, MSlot3Cycle7Planter, MSlot3Cycle8Planter, MSlot3Cycle9Planter
	, MSlot3Cycle1Field, MSlot3Cycle2Field, MSlot3Cycle3Field, MSlot3Cycle4Field, MSlot3Cycle5Field, MSlot3Cycle6Field, MSlot3Cycle7Field, MSlot3Cycle8Field, MSlot3Cycle9Field
	, MSlot3Cycle1Glitter, MSlot3Cycle2Glitter, MSlot3Cycle3Glitter, MSlot3Cycle4Glitter, MSlot3Cycle5Glitter, MSlot3Cycle6Glitter, MSlot3Cycle7Glitter, MSlot3Cycle8Glitter, MSlot3Cycle9Glitter
	, MSlot3Cycle1AutoFull, MSlot3Cycle2AutoFull, MSlot3Cycle3AutoFull, MSlot3Cycle4AutoFull, MSlot3Cycle5AutoFull, MSlot3Cycle6AutoFull, MSlot3Cycle7AutoFull, MSlot3Cycle8AutoFull, MSlot3Cycle9AutoFull

	Loop 3 {
		i := A_Index
		Loop 9 {
			MSlot%i%Cycle%A_Index%Planter := MainGui["MSlot" i "Cycle" A_Index "Planter"].Text
			MSlot%i%Cycle%A_Index%Field := MainGui["MSlot" i "Cycle" A_Index "Field"].Text
			MSlot%i%Cycle%A_Index%Glitter := MainGui["MSlot" i "Cycle" A_Index "Glitter"].Value
			MSlot%i%Cycle%A_Index%AutoFull := MainGui["MSlot" i "Cycle" A_Index "AutoFull"].Text
		}
	}

	MPuffModeA := MainGui["MPuffModeA"].Value
	MPuffMode1 := MainGui["MPuffMode1"].Value
	MPuffMode2 := MainGui["MPuffMode2"].Value
	MPuffMode3 := MainGui["MPuffMode3"].Value

	MPlanterGatherA := MainGui["MPlanterGatherA"].Value
	MPlanterGather1 := MainGui["MPlanterGather1"].Value
	MPlanterGather2 := MainGui["MPlanterGather2"].Value
	MPlanterGather3 := MainGui["MPlanterGather3"].Value

	MConvertFullBagHarvest := MainGui["MConvertFullBagHarvest"].Value
	MGatherPlanterLoot := MainGui["MGatherPlanterLoot"].Value

	Loop 3 {
		i := A_Index
		Loop 9 {
			j := A_Index - 1
			If (A_Index != 1)
				MSlot%i%Cycle%A_Index%Planter := MSlot%i%Cycle%j%Field ? MSlot%i%Cycle%A_Index%Planter : ""
			MSlot%i%Cycle%A_Index%Field := MSlot%i%Cycle%A_Index%Planter ? MSlot%i%Cycle%A_Index%Field : ""
			MSlot%i%Cycle%A_Index%Glitter := MSlot%i%Cycle%A_Index%Field ? MSlot%i%Cycle%A_Index%Glitter : 0
			MSlot%i%Cycle%A_Index%AutoFull := MSlot%i%Cycle%A_Index%Field ? MSlot%i%Cycle%A_Index%AutoFull : "Timed"
		}
		j := A_Index + 1
		If (i < 3)
			MSlot%j%Cycle1Planter := MSlot%i%Cycle1Field ? MSlot%j%Cycle1Planter : ""
	}

	Loop 3 {
		i := A_Index
		Loop 9 {
			IniWrite MSlot%i%Cycle%A_Index%Planter, PlanterRules.ManualConfig, "Slot " i, "MSlot" i "Cycle" A_Index "Planter"
			IniWrite MSlot%i%Cycle%A_Index%Field, PlanterRules.ManualConfig, "Slot " i, "MSlot" i "Cycle" A_Index "Field"
			IniWrite MSlot%i%Cycle%A_Index%Glitter, PlanterRules.ManualConfig, "Slot " i, "MSlot" i "Cycle" A_Index "Glitter"
			IniWrite MSlot%i%Cycle%A_Index%AutoFull, PlanterRules.ManualConfig, "Slot " i, "MSlot" i "Cycle" A_Index "AutoFull"
		}
	}

	IniWrite MPuffModeA, "settings\nm_config.ini", "Planters", "MPuffModeA"
	IniWrite MPuffMode1, "settings\nm_config.ini", "Planters", "MPuffMode1"
	IniWrite MPuffMode2, "settings\nm_config.ini", "Planters", "MPuffMode2"
	IniWrite MPuffMode3, "settings\nm_config.ini", "Planters", "MPuffMode3"
	IniWrite MPlanterGatherA, "settings\nm_config.ini", "Planters", "MPlanterGatherA"
	IniWrite MPlanterGather1, "settings\nm_config.ini", "Planters", "MPlanterGather1"
	IniWrite MPlanterGather2, "settings\nm_config.ini", "Planters", "MPlanterGather2"
	IniWrite MPlanterGather3, "settings\nm_config.ini", "Planters", "MPlanterGather3"
	IniWrite MConvertFullBagHarvest, "settings\nm_config.ini", "Planters", "MConvertFullBagHarvest"
	IniWrite MGatherPlanterLoot, "settings\nm_config.ini", "Planters", "MGatherPlanterLoot"

	mp_UpdateControls()

}

mp_UpdateCycles() {
	global
	local i
	global MSlot1MaxCycle, MSlot2MaxCycle, MSlot3MaxCycle

	Loop 3 {
		i := A_Index, MSlot%A_Index%MaxCycle := 9
		Loop 9 {
			If (!MSlot%i%Cycle%A_Index%Field) {
				MSlot%i%MaxCycle := Max(A_Index - 1, 1)
				break
			}
		}

		PlanterManualCycle%i% := Min(MSlot%i%MaxCycle, PlanterManualCycle%i%)
		IniWrite PlanterManualCycle%i%, "settings\nm_config.ini", "Planters", "PlanterManualCycle" i

		MainGui["MSlot" i "Left"].Enabled := (PlanterManualCycle%i% != 1)
		MainGui["MSlot" i "Right"].Enabled := (PlanterManualCycle%i% < MSlot%i%MaxCycle)
		MainGui["MSlot" i "CycleNo"].Text := PlanterManualCycle%i%
	}
}

mp_Slot1ChangeLeft(*) {
	Global PlanterManualCycle1 -= 1
	mp_UpdateCycles()
}

mp_Slot1ChangeRight(*) {
	Global PlanterManualCycle1 += 1
	mp_UpdateCycles()
}

mp_Slot2ChangeLeft(*) {
	Global PlanterManualCycle2 -= 1
	mp_UpdateCycles()
}

mp_Slot2ChangeRight(*) {
	Global PlanterManualCycle2 += 1
	mp_UpdateCycles()
}

mp_Slot3ChangeLeft(*) {
	Global PlanterManualCycle3 -= 1
	mp_UpdateCycles()
}

mp_Slot3ChangeRight(*) {
	Global PlanterManualCycle3 += 1
	mp_UpdateCycles()
}
mp_MPuffMode(*){
	global
	MPuffModeA := MainGui["MPuffModeA"].Value
	if(MPuffModeA) {
		MainGui["MPuffModeA"].Value := 0
		if (MsgBox("
		(
		Enabling 'Disable auto harvest' will cause the macro NOT to harvest the planter when ready.

		Instead, it will 'hold' the full-grown planter until you harvest it either manually or through remote control.
		This option is designed for users trying to grow smoking planters for puffshroom runs, and allows you to check before harvesting.
		More information on how to use this feature is available in the 'Disable auto harvest' ? Help button.

		Do you wish to proceed with disabling auto harvest?
		)", "WARNING!", 1) = "Ok")
		{
			MainGui["MPuffModeA"].Value := 1
		} else {
			MainGui["MPuffModeA"].Value := 0
		}
	}
	mp_SaveConfig()
}
mp_MPlanterGatherSwitch_(*){
	global MPlanterGatherA
	MPlanterGatherA := MainGui["MPlanterGatherA"].Value
	if(MPlanterGatherA) {
		MainGui["MPlanterGatherA"].Value := 0
		if (MsgBox("
		(
		You have selected to "Gather only in planter field".

		Seleting this option will cause the macro to IGNORE the gathering fields specified in the Gather tab, and gather ONLY in planter fields for the slots you select using this option instead.

		This option can result in faster planter growth depending on your polar power, but will also result in less pollen/honey collection overall.
		More information on how to use this feature is available in the 'Gather in planter field' ? Help button.

		Do you wish to proceed with gathering in planter field?
		)", "WARNING!", 1) = "Ok")
		{
			MainGui["MPlanterGatherA"].Value := 1
		} else {
			MainGui["MPlanterGatherA"].Value := 0
		}
	}
	mp_SaveConfig()
}
nm_MPuffModeHelp(*){ ; disable auto harvest information for manual planters
	MsgBox "
	(
	DESCRIPTION:
	This option is designed for users trying to grow smoking planters for puffshrooms.
	Enabling it for a planter slot will cause the macro NOT to harvest the planter.
	Instead, it will 'hold' the planter until you harvest and clear it either manually or through remote control.
	This allows you to check whether it is smoking before harvesting.

	To use this feature:
	- Choose which slots to disable auto harvest for, depending on how many planters you wish to use for puffshrooms versus loot or nectar.
	- If you have set up a Discord webhook and would like a ping and screenshot of the planter when full grown, select Planter Progress in Natro Status tab > Change Discord Settings.
	- When ready, either:
	 - harvest manually in game, clear the planter in the Planter Timers pop-up (F5), and move to next cycle by pressing + in the planter tab
	 - or do nothing if the planter is smoking and you wish to keep holding it.
	- If you turn off 'Disable Auto Harvest' or switch to Planters Plus mode, the macro will harvest any planters marked holding or smoking.

	Advanced options:
	If you have set up remote control, after receiving a ping you can also optionally set your planter to smoking to help you keep track, or release from hold and plant next using these commands:
	- ?planter smoking [1][2][3]
	- ?planter harvest [1][2][3]
	See these planter commands and your planter status using ?planter

	See our Discord server for more details on how to set up and use webhook or remote control!
	)", "Disable auto harvest", 0x40000
}
nm_MPlanterGatherHelp(*){ ; gather in planter field information for manual planters
	MsgBox "
	(
	DESCRIPTION:
	Gather in planter field will enable you to gather only in the fields where planters are placed, instead of the fields selected in your gather tab.
	You can choose which planter slots you wish to gather in. If you choose more than one planter slot to gather in, the macro will rotate between each selected slot.
	If there are no slots available for planter gather (none selected, none with planters, or all 'holding' if 'disable auto harvest' mode is also selected), the macro will revert to gathering in the fields specified in the gather tab.
	)", "Gather in planter field", 0x40000
}
nm_MHarvestInterval(GuiCtrl, *){
	global MHarvestInterval
	static val := ["30 mins", "1 hour", "2 hours", "3 hours", "4 hours", "5 hours", "6 hours"], l := val.Length

	switch MHarvestInterval, 0
	{
		case "30 mins":
		i := 1
		case "1 hour":
		i := 2
		default:
		i := 3
		case "3 hours":
		i := 4
		case "4 hours":
		i := 5
		case "5 hours":
		i := 6
		case "6 hours":
		i := 7
	}

	MainGui["MHarvestInterval"].Text := MHarvestInterval := val[(GuiCtrl.Name = "MHIRight") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	IniWrite MHarvestInterval, PlanterRules.ManualConfig, "General", "MHarvestInterval"
}
;Planters~
nm_NectarPreset(GuiCtrl, *){
	global
	static val := ["Custom", "Blue", "Red", "White"], l := val.Length
	local i

	i := (NPreset = "Custom") ? 1 : (NPreset = "Blue") ? 2 : (NPreset = "Red") ? 3 : 4

	MainGui["NPreset"].Text := NPreset := val[(GuiCtrl.Name = "NPRight") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	IniWrite NPreset, "settings\nm_config.ini", "Planters", "NPreset"

	switch NPreset, 0
	{
		case "Blue":
		MainGui["n1Priority"].Text := n1Priority := "Comforting"
		MainGui["n2Priority"].Text := n2Priority := "Motivating"
		MainGui["n3Priority"].Text := n3Priority := "Satisfying"
		MainGui["n4Priority"].Text := n4Priority := "Refreshing"
		MainGui["n5Priority"].Text := n5Priority := "Invigorating"
		nm_NectarPriority()
		MainGui["n1minPercent"].Text := 70, MainGui["n1minPercentUpDown"].Value := 7 ;COM
		MainGui["n2minPercent"].Text := 80, MainGui["n2minPercentUpDown"].Value := 8 ;MOT
		MainGui["n3minPercent"].Text := 80, MainGui["n3minPercentUpDown"].Value := 8 ;SAT
		MainGui["n4minPercent"].Text := 80, MainGui["n4minPercentUpDown"].Value := 8 ;REF
		MainGui["n5minPercent"].Text := 40, MainGui["n5minPercentUpDown"].Value := 4 ;INV
		;COM
		MainGui["DandelionFieldCheck"].Value := 1
		MainGui["BambooFieldCheck"].Value := 0
		MainGui["PineTreeFieldCheck"].Value := 1
		;MOT
		MainGui["MushroomFieldCheck"].Value := 0
		MainGui["SpiderFieldCheck"].Value := 1
		MainGui["RoseFieldCheck"].Value := 1
		MainGui["StumpFieldCheck"].Value := 0
		;SAT
		MainGui["SunflowerFieldCheck"].Value := 1
		MainGui["PineappleFieldCheck"].Value := 1
		MainGui["PumpkinFieldCheck"].Value := 0
		;REF
		MainGui["BlueFlowerFieldCheck"].Value := 1
		MainGui["StrawberryFieldCheck"].Value := 1
		MainGui["CoconutFieldCheck"].Value := 0
		;INV
		MainGui["CloverFieldCheck"].Value := 1
		MainGui["CactusFieldCheck"].Value := 1
		MainGui["MountainTopFieldCheck"].Value := 0
		MainGui["PepperFieldCheck"].Value := 1

		case "Red":
		MainGui["n1Priority"].Text := n1Priority := "Invigorating"
		MainGui["n2Priority"].Text := n2Priority := "Refreshing"
		MainGui["n3Priority"].Text := n3Priority := "Motivating"
		MainGui["n4Priority"].Text := n4Priority := "Satisfying"
		MainGui["n5Priority"].Text := n5Priority := "Comforting"
		nm_NectarPriority()
		MainGui["n1minPercent"].Text := 70, MainGui["n1minPercentUpDown"].Value := 7 ;INV
		MainGui["n2minPercent"].Text := 80, MainGui["n2minPercentUpDown"].Value := 8 ;REF
		MainGui["n3minPercent"].Text := 80, MainGui["n3minPercentUpDown"].Value := 8 ;MOT
		MainGui["n4minPercent"].Text := 80, MainGui["n4minPercentUpDown"].Value := 8 ;SAT
		MainGui["n5minPercent"].Text := 40, MainGui["n5minPercentUpDown"].Value := 4 ;COM
		;INV
		MainGui["CloverFieldCheck"].Value := 0
		MainGui["CactusFieldCheck"].Value := 1
		MainGui["MountainTopFieldCheck"].Value := 0
		MainGui["PepperFieldCheck"].Value := 1
		;REF
		MainGui["BlueFlowerFieldCheck"].Value := 1
		MainGui["StrawberryFieldCheck"].Value := 1
		MainGui["CoconutFieldCheck"].Value := 0
		;MOT
		MainGui["MushroomFieldCheck"].Value := 0
		MainGui["SpiderFieldCheck"].Value := 1
		MainGui["RoseFieldCheck"].Value := 1
		MainGui["StumpFieldCheck"].Value := 0
		;SAT
		MainGui["SunflowerFieldCheck"].Value := 1
		MainGui["PineappleFieldCheck"].Value := 1
		MainGui["PumpkinFieldCheck"].Value := 1
		;COM
		MainGui["DandelionFieldCheck"].Value := 1
		MainGui["BambooFieldCheck"].Value := 1
		MainGui["PineTreeFieldCheck"].Value := 1

		case "White":
		MainGui["n1Priority"].Text := n1Priority := "Satisfying"
		MainGui["n2Priority"].Text := n2Priority := "Motivating"
		MainGui["n3Priority"].Text := n3Priority := "Refreshing"
		MainGui["n4Priority"].Text := n4Priority := "Comforting"
		MainGui["n5Priority"].Text := n5Priority := "Invigorating"
		nm_NectarPriority()
		MainGui["n1minPercent"].Text := 70, MainGui["n1minPercentUpDown"].Value := 7 ;SAT
		MainGui["n2minPercent"].Text := 80, MainGui["n2minPercentUpDown"].Value := 8 ;MOT
		MainGui["n3minPercent"].Text := 80, MainGui["n3minPercentUpDown"].Value := 8 ;REF
		MainGui["n4minPercent"].Text := 80, MainGui["n4minPercentUpDown"].Value := 8 ;COM
		MainGui["n5minPercent"].Text := 40, MainGui["n5minPercentUpDown"].Value := 4 ;INV
		;SAT
		MainGui["SunflowerFieldCheck"].Value := 1
		MainGui["PineappleFieldCheck"].Value := 1
		MainGui["PumpkinFieldCheck"].Value := 0
		;MOT
		MainGui["MushroomFieldCheck"].Value := 0
		MainGui["SpiderFieldCheck"].Value := 1
		MainGui["RoseFieldCheck"].Value := 1
		MainGui["StumpFieldCheck"].Value := 0
		;REF
		MainGui["BlueFlowerFieldCheck"].Value := 1
		MainGui["StrawberryFieldCheck"].Value := 1
		MainGui["CoconutFieldCheck"].Value := 0
		;COM
		MainGui["DandelionFieldCheck"].Value := 1
		MainGui["BambooFieldCheck"].Value := 1
		MainGui["PineTreeFieldCheck"].Value := 1
		;INV
		MainGui["CloverFieldCheck"].Value := 1
		MainGui["CactusFieldCheck"].Value := 1
		MainGui["MountainTopFieldCheck"].Value := 0
		MainGui["PepperFieldCheck"].Value := 1
	}
	ba_saveConfig_()
}
nm_NectarPriority(GuiCtrl?, *){
	global
	static val := ["None", "Comforting", "Refreshing", "Satisfying", "Motivating", "Invigorating"]
	local i, l, index, n, j, arr := []

	switch IsSet(GuiCtrl) ? GuiCtrl.Name : ""
	{
		case "NP2Left", "NP2Right":
		index := 2
		case "NP3Left", "NP3Right":
		index := 3
		case "NP4Left", "NP4Right":
		index := 4
		case "NP5Left", "NP5Right":
		index := 5
		default:
		index := 1
	}

	for k,v in val
	{
		if (k > 1)
			Loop (index - 1)
				if (v = N%A_Index%priority)
					continue 2
		arr.Push(v)
	}
	l := arr.Length

	switch N%index%priority, 0
	{
		case arr[1]:
		i := 1
		case arr[2]:
		i := 2
		case arr[3]:
		i := 3
		case arr[4]:
		i := 4
		case arr[5]:
		i := 5
		default:
		i := l
	}

	MainGui["N" index "priority"].Text := N%index%priority := arr[IsSet(GuiCtrl) ? ((GuiCtrl.Name = "NP" index "Right") ? Mod(i, l) + 1 : Mod(l + i - 2, l) + 1) : i]

	Loop 5 {
		n := A_Index
		Loop (n - 1) {
			if (N%n%priority = N%A_Index%priority) {
				MainGui["N" n "priority"].Text := N%n%priority := "None"
				if IsSet(GuiCtrl)
					IniWrite N%n%priority, "settings\nm_config.ini", "Planters", "N" n "priority"
			}
		}
		if (N%n%priority = "None") {
			Loop (5 - n) {
				j := n + A_Index
				MainGui["NP" j "Left"].Enabled := 0
				MainGui["NP" j "Right"].Enabled := 0
				MainGui["N" j "MinPercentUpDown"].Enabled := 0
				if (N%j%priority != "None") {
					MainGui["N" j "priority"].Text := N%j%priority := "None"
					if IsSet(GuiCtrl)
						IniWrite N%j%priority, "settings\nm_config.ini", "Planters", "N" j "priority"
				}
			}
			break
		} else if (A_Index < 5) {
			j := n + 1
			MainGui["NP" j "Left"].Enabled := 1
			MainGui["NP" j "Right"].Enabled := 1
			MainGui["N" j "MinPercentUpDown"].Enabled := 1
		}
	}

	if IsSet(GuiCtrl) {
		IniWrite N%index%priority, "settings\nm_config.ini", "Planters", "N" index "priority"
		if (NPreset != "Custom") {
			MainGui["NPreset"].Text := (NPreset := "Custom")
			IniWrite NPreset, "settings\nm_config.ini", "Planters", "NPreset"
		}
	}
}
nm_NectarMinPercent(GuiCtrl, *){
	global
	local k
	MainGui[k := StrReplace(GuiCtrl.Name, "UpDown")].Text := %k% := GuiCtrl.Value * 10
	IniWrite %k%, "settings\nm_config.ini", "Planters", k
	if (NPreset != "Custom") {
		MainGui["NPreset"].Text := NPreset := "Custom"
		IniWrite NPreset, "settings\nm_config.ini", "Planters", "NPreset"
	}
}
ba_harvestInterval(*){
	global HarvestInterval
	HarvestInterval := MainGui["HarvestInterval"].Value
	if HarvestInterval is number
	{
		if HarvestInterval>0
		{
			HarvestInterval:=HarvestInterval
			ba_saveConfig_()
		} else {
			MainGui["HarvestInterval"].Value := HarvestInterval
		}
	} else {
		MainGui["HarvestInterval"].Value := HarvestInterval
	}
}
ba_HarvestFullGrownSwitch_(*){
	global HarvestFullGrown
	HarvestFullGrown := MainGui["HarvestFullGrown"].Value
	if(HarvestFullGrown) {
		MainGui["HarvestInterval"].Visible := 0
		MainGui["AutoText"].Visible := 0
		MainGui["FullText"].Visible := 1
		MainGui["AutomaticHarvestInterval"].Value := 0
	} else {
		MainGui["HarvestInterval"].Visible := 1
		MainGui["FullText"].Visible := 0
		MainGui["AutoText"].Visible := 0
	}
	ba_saveConfig_()
}
ba_AutoHarvestSwitch_(*){
	global AutomaticHarvestInterval
	AutomaticHarvestInterval := MainGui["AutomaticHarvestInterval"].Value
	if(AutomaticHarvestInterval) {
		MainGui["HarvestInterval"].Visible := 0
		MainGui["FullText"].Visible := 0
		MainGui["AutoText"].Visible := 1
		MainGui["HarvestFullGrown"].Value := 0
	} else {
		MainGui["HarvestInterval"].Visible := 1
		MainGui["FullText"].Visible := 0
		MainGui["AutoText"].Visible := 0
	}
	ba_saveConfig_()
}
ba_gotoPlanterFieldSwitch_(*){
	global gotoPlanterField
	GotoPlanterField := MainGui["GotoPlanterField"].Value
	if(GotoPlanterField){
		MainGui["GotoPlanterField"].Value := 0
		if (MsgBox("
		(
		You have selected to "Only Gather in Planter Field".

		I understand that by selecting this option will cause the macro to IGNORE the gathering fields specified in the Main tab.

		Enabling this option will make you gather in a field that contains a planter as selected by Planters+ instead.

		I understand that this option will result in gathering Nectar much faster but will also result in less pollen/honey collection overall.
		)", "WARNING!!", 1) = "Ok")
		{
			MainGui["GotoPlanterField"].Value := 1
		} else {
			MainGui["GotoPlanterField"].Value := 0
		}
	}
	ba_saveConfig_()
}
ba_gatherFieldSippingSwitch_(*){
	global GatherFieldSipping
	GatherFieldSipping := MainGui["GatherFieldSipping"].Value
	if(GatherFieldSipping){
		MainGui["GatherFieldSipping"].Value := 0
		if (MsgBox("
		(
		You have selected to "Gather Field Nectar Sipping".

		This option will force planters to always be placed in your current gathering field if you need the nectar type that field provides.
		This is done regardless of the allowed field selections.
		This will allow your bees to sip from the planter and greatly increase the amount of nectar gained.
		)", "INFORMATION", 1) = "Ok")
		{
			MainGui["GatherFieldSipping"].Value := 1
		} else {
			MainGui["GatherFieldSipping"].Value := 0
		}
	}
	ba_saveConfig_()
}
ba_maxAllowedPlantersSwitch(*){
	global
	MaxAllowedPlanters := MainGui["MaxAllowedPlanters"].Value
	if(MaxAllowedPlanters=0){
		MainGui["PlanterMode"].Value := 1
		ba_planterSwitch()
	} else {
		MainGui["PlanterMode"].Value := 2
	}
	ba_saveConfig_()
}
ba_saveConfig_(*){ ;//todo: needs replacing!
	global
	nPreset := MainGui["nPreset"].Text
	n1priority := MainGui["n1priority"].Text
	n2priority := MainGui["n2priority"].Text
	n3priority := MainGui["n3priority"].Text
	n4priority := MainGui["n4priority"].Text
	n5priority := MainGui["n5priority"].Text
	n1minPercent := MainGui["n1minPercent"].Text
	n2minPercent := MainGui["n2minPercent"].Text
	n3minPercent := MainGui["n3minPercent"].Text
	n4minPercent := MainGui["n4minPercent"].Text
	n5minPercent := MainGui["n5minPercent"].Text
	HarvestInterval := MainGui["HarvestInterval"].Value
	AutomaticHarvestInterval := MainGui["AutomaticHarvestInterval"].Value
	HarvestFullGrown := MainGui["HarvestFullGrown"].Value
	GotoPlanterField := MainGui["GotoPlanterField"].Value
	GatherFieldSipping := MainGui["GatherFieldSipping"].Value
	ConvertFullBagHarvest := MainGui["ConvertFullBagHarvest"].Value
	GatherPlanterLoot := MainGui["GatherPlanterLoot"].Value
	PlasticPlanterCheck := MainGui["PlasticPlanterCheck"].Value
	CandyPlanterCheck := MainGui["CandyPlanterCheck"].Value
	BlueClayPlanterCheck := MainGui["BlueClayPlanterCheck"].Value
	RedClayPlanterCheck := MainGui["RedClayPlanterCheck"].Value
	TackyPlanterCheck := MainGui["TackyPlanterCheck"].Value
	PesticidePlanterCheck := MainGui["PesticidePlanterCheck"].Value
	HeatTreatedPlanterCheck := MainGui["HeatTreatedPlanterCheck"].Value
	HydroponicPlanterCheck := MainGui["HydroponicPlanterCheck"].Value
	PetalPlanterCheck := MainGui["PetalPlanterCheck"].Value
	PaperPlanterCheck := MainGui["PaperPlanterCheck"].Value
	TicketPlanterCheck := MainGui["TicketPlanterCheck"].Value
	PlanterOfPlentyCheck := MainGui["PlanterOfPlentyCheck"].Value
	BambooFieldCheck := MainGui["BambooFieldCheck"].Value
	BlueFlowerFieldCheck := MainGui["BlueFlowerFieldCheck"].Value
	CactusFieldCheck := MainGui["CactusFieldCheck"].Value
	CloverFieldCheck := MainGui["CloverFieldCheck"].Value
	CoconutFieldCheck := MainGui["CoconutFieldCheck"].Value
	DandelionFieldCheck := MainGui["DandelionFieldCheck"].Value
	MountainTopFieldCheck := MainGui["MountainTopFieldCheck"].Value
	MushroomFieldCheck := MainGui["MushroomFieldCheck"].Value
	PepperFieldCheck := MainGui["PepperFieldCheck"].Value
	PineTreeFieldCheck := MainGui["PineTreeFieldCheck"].Value
	PineappleFieldCheck := MainGui["PineappleFieldCheck"].Value
	PumpkinFieldCheck := MainGui["PumpkinFieldCheck"].Value
	RoseFieldCheck := MainGui["RoseFieldCheck"].Value
	SpiderFieldCheck := MainGui["SpiderFieldCheck"].Value
	StrawberryFieldCheck := MainGui["StrawberryFieldCheck"].Value
	StumpFieldCheck := MainGui["StumpFieldCheck"].Value
	SunflowerFieldCheck := MainGui["SunflowerFieldCheck"].Value
	PlanterMode := MainGui["PlanterMode"].Value
	MaxAllowedPlanters := MainGui["MaxAllowedPlanters"].Value
	IniWrite nPreset, "settings\nm_config.ini", "Planters", "nPreset"
	IniWrite n1priority, "settings\nm_config.ini", "Planters", "n1priority"
	IniWrite n2priority, "settings\nm_config.ini", "Planters", "n2priority"
	IniWrite n3priority, "settings\nm_config.ini", "Planters", "n3priority"
	IniWrite n4priority, "settings\nm_config.ini", "Planters", "n4priority"
	IniWrite n5priority, "settings\nm_config.ini", "Planters", "n5priority"
	IniWrite n1minPercent, "settings\nm_config.ini", "Planters", "n1minPercent"
	IniWrite n2minPercent, "settings\nm_config.ini", "Planters", "n2minPercent"
	IniWrite n3minPercent, "settings\nm_config.ini", "Planters", "n3minPercent"
	IniWrite n4minPercent, "settings\nm_config.ini", "Planters", "n4minPercent"
	IniWrite n5minPercent, "settings\nm_config.ini", "Planters", "n5minPercent"
	IniWrite PlasticPlanterCheck, "settings\nm_config.ini", "Planters", "PlasticPlanterCheck"
	IniWrite CandyPlanterCheck, "settings\nm_config.ini", "Planters", "CandyPlanterCheck"
	IniWrite BlueClayPlanterCheck, "settings\nm_config.ini", "Planters", "BlueClayPlanterCheck"
	IniWrite RedClayPlanterCheck, "settings\nm_config.ini", "Planters", "RedClayPlanterCheck"
	IniWrite TackyPlanterCheck, "settings\nm_config.ini", "Planters", "TackyPlanterCheck"
	IniWrite PesticidePlanterCheck, "settings\nm_config.ini", "Planters", "PesticidePlanterCheck"
	IniWrite HeatTreatedPlanterCheck, "settings\nm_config.ini", "Planters", "HeatTreatedPlanterCheck"
	IniWrite HydroponicPlanterCheck, "settings\nm_config.ini", "Planters", "HydroponicPlanterCheck"
	IniWrite PetalPlanterCheck, "settings\nm_config.ini", "Planters", "PetalPlanterCheck"
	IniWrite PaperPlanterCheck, "settings\nm_config.ini", "Planters", "PaperPlanterCheck"
	IniWrite TicketPlanterCheck, "settings\nm_config.ini", "Planters", "TicketPlanterCheck"
	IniWrite PlanterOfPlentyCheck, "settings\nm_config.ini", "Planters", "PlanterOfPlentyCheck"
	IniWrite BambooFieldCheck, "settings\nm_config.ini", "Planters", "BambooFieldCheck"
	IniWrite BlueFlowerFieldCheck, "settings\nm_config.ini", "Planters", "BlueFlowerFieldCheck"
	IniWrite CactusFieldCheck, "settings\nm_config.ini", "Planters", "CactusFieldCheck"
	IniWrite CloverFieldCheck, "settings\nm_config.ini", "Planters", "CloverFieldCheck"
	IniWrite CoconutFieldCheck, "settings\nm_config.ini", "Planters", "CoconutFieldCheck"
	IniWrite DandelionFieldCheck, "settings\nm_config.ini", "Planters", "DandelionFieldCheck"
	IniWrite MountainTopFieldCheck, "settings\nm_config.ini", "Planters", "MountainTopFieldCheck"
	IniWrite MushroomFieldCheck, "settings\nm_config.ini", "Planters", "MushroomFieldCheck"
	IniWrite PepperFieldCheck, "settings\nm_config.ini", "Planters", "PepperFieldCheck"
	IniWrite PineTreeFieldCheck, "settings\nm_config.ini", "Planters", "PineTreeFieldCheck"
	IniWrite PineappleFieldCheck, "settings\nm_config.ini", "Planters", "PineappleFieldCheck"
	IniWrite PumpkinFieldCheck, "settings\nm_config.ini", "Planters", "PumpkinFieldCheck"
	IniWrite RoseFieldCheck, "settings\nm_config.ini", "Planters", "RoseFieldCheck"
	IniWrite SpiderFieldCheck, "settings\nm_config.ini", "Planters", "SpiderFieldCheck"
	IniWrite StrawberryFieldCheck, "settings\nm_config.ini", "Planters", "StrawberryFieldCheck"
	IniWrite StumpFieldCheck, "settings\nm_config.ini", "Planters", "StumpFieldCheck"
	IniWrite SunflowerFieldCheck, "settings\nm_config.ini", "Planters", "SunflowerFieldCheck"
	IniWrite PlanterMode, "settings\nm_config.ini", "Planters", "PlanterMode"
	IniWrite MaxAllowedPlanters, "settings\nm_config.ini", "Planters", "MaxAllowedPlanters"
	IniWrite HarvestInterval, "settings\nm_config.ini", "Planters", "HarvestInterval"
	IniWrite AutomaticHarvestInterval, "settings\nm_config.ini", "Planters", "AutomaticHarvestInterval"
	IniWrite HarvestFullGrown, "settings\nm_config.ini", "Planters", "HarvestFullGrown"
	IniWrite GotoPlanterField, "settings\nm_config.ini", "Planters", "GotoPlanterField"
	IniWrite GatherFieldSipping, "settings\nm_config.ini", "Planters", "GatherFieldSipping"
	IniWrite ConvertFullBagHarvest, "settings\nm_config.ini", "Planters", "ConvertFullBagHarvest"
	IniWrite GatherPlanterLoot, "settings\nm_config.ini", "Planters", "GatherPlanterLoot"
}

; STATUS TAB
; ------------------------
nm_StatusLogReverseCheck(*){
	global StatusLogReverse
	StatusLogReverse := MainGui["StatusLogReverse"].Value
	MainGui["StatusLogReverse"].Enabled := 0
	IniWrite StatusLogReverse, "settings\nm_config.ini", "Status", "StatusLogReverse"
	if (StatusLogReverse) {
		nm_setStatus("GUI", "Status Log Reversed")
	} else {
		nm_setStatus("GUI", "Status Log NOT Reversed")
	}
	MainGui["StatusLogReverse"].Enabled := 1
}
nm_ResetTotalStats(*){
	global
	IniWrite TotalRuntime:=0, "settings\nm_config.ini", "Status", "TotalRuntime"
	IniWrite TotalGatherTime:=0, "settings\nm_config.ini", "Status", "TotalGatherTime"
	IniWrite TotalConvertTime:=0, "settings\nm_config.ini", "Status", "TotalConvertTime"
	IniWrite TotalViciousKills:=0, "settings\nm_config.ini", "Status", "TotalViciousKills"
	IniWrite TotalBossKills:=0, "settings\nm_config.ini", "Status", "TotalBossKills"
	IniWrite TotalBugKills:=0, "settings\nm_config.ini", "Status", "TotalBugKills"
	IniWrite TotalPlantersCollected:=0, "settings\nm_config.ini", "Status", "TotalPlantersCollected"
	IniWrite TotalQuestsComplete:=0, "settings\nm_config.ini", "Status", "TotalQuestsComplete"
	IniWrite TotalDisconnects:=0, "settings\nm_config.ini", "Status", "TotalDisconnects"
	IniWrite TotalPineTree:=0, "settings\nm_config.ini", "Status", "TotalPineTree"
	IniWrite TotalBlueFlower:=0, "settings\nm_config.ini", "Status", "TotalBlueFlower"
	IniWrite TotalBamboo:=0, "settings\nm_config.ini", "Status", "TotalBamboo"
	nm_setStats()
}
nm_ResetSessionStats(*){
	global
	IniWrite SessionRuntime:=0, "settings\nm_config.ini", "Status", "SessionRuntime"
	IniWrite SessionGatherTime:=0, "settings\nm_config.ini", "Status", "SessionGatherTime"
	IniWrite SessionConvertTime:=0, "settings\nm_config.ini", "Status", "SessionConvertTime"
	IniWrite SessionViciousKills:=0, "settings\nm_config.ini", "Status", "SessionViciousKills"
	IniWrite SessionBossKills:=0, "settings\nm_config.ini", "Status", "SessionBossKills"
	IniWrite SessionBugKills:=0, "settings\nm_config.ini", "Status", "SessionBugKills"
	IniWrite SessionPlantersCollected:=0, "settings\nm_config.ini", "Status", "SessionPlantersCollected"
	IniWrite SessionQuestsComplete:=0, "settings\nm_config.ini", "Status", "SessionQuestsComplete"
	IniWrite SessionDisconnects:=0, "settings\nm_config.ini", "Status", "SessionDisconnects"
	IniWrite SessionPineTree:=0, "settings\nm_config.ini", "Status", "SessionPineTree"
	IniWrite SessionBlueFlower:=0, "settings\nm_config.ini", "Status", "SessionBlueFlower"
	IniWrite SessionBamboo:=0, "settings\nm_config.ini", "Status", "SessionBamboo"
	nm_setStats()
}
nm_WebhookGUI(*){
	global
	local script, exec, shell

	try ProcessClose WGUIPID

	script :=
	(
	'
	#NoTrayIcon
	#SingleInstance Force
	#MaxThreads 255
	#Include "%A_ScriptDir%\lib"
	#Include "Gdip_All.ahk"
	#Include "Gdip_ImageSearch.ahk"

	DetectHiddenWindows 1

	pToken := Gdip_Startup()

	(bitmaps := Map()).CaseSense := 0
	#Include "%A_ScriptDir%\nm_image_assets\webhook_gui\bitmaps.ahk"

	; config
	discordMode := ' discordMode '
	discordCheck := ' discordCheck '

	webhook := "' webhook '"
	bottoken := "' bottoken '"

	MainChannelCheck := ' MainChannelCheck '
	MainChannelID := "' MainChannelID '"
	ReportChannelCheck := ' ReportChannelCheck '
	ReportChannelID := "' ReportChannelID '"

	ssCheck := ' ssCheck '
	CriticalSSCheck := ' CriticalSSCheck '
	AmuletSSCheck := ' AmuletSSCheck '
	MachineSSCheck := ' MachineSSCheck '
	BalloonSSCheck := ' BalloonSSCheck '
	ViciousSSCheck := ' ViciousSSCheck '
	DeathSSCheck := ' DeathSSCheck '
	PlanterSSCheck := ' PlanterSSCheck '
	HoneySSCheck := ' HoneySSCheck '

	criticalCheck := ' criticalCheck '
	discordUID := "' discordUID '"
	discordUIDCommands := "' discordUIDCommands  '"
	CriticalErrorPingCheck := ' CriticalErrorPingCheck '
	DisconnectPingCheck := ' DisconnectPingCheck '
	GameFrozenPingCheck := ' GameFrozenPingCheck '
	PhantomPingCheck := ' PhantomPingCheck '
	UnexpectedDeathPingCheck := ' UnexpectedDeathPingCheck '
	EmergencyBalloonPingCheck := ' EmergencyBalloonPingCheck '
	HoneyUpdateSSCheck := ' HoneyUpdateSSCheck '

	enum := Map("discordMode", 1
		, "discordCheck", 2
		, "MainChannelCheck", 3
		, "ReportChannelCheck", 4
		, "ssCheck", 6
		, "CriticalSSCheck", 8
		, "AmuletSSCheck", 9
		, "MachineSSCheck", 10
		, "BalloonSSCheck", 11
		, "ViciousSSCheck", 12
		, "DeathSSCheck", 13
		, "PlanterSSCheck", 14
		, "HoneySSCheck", 15
		, "criticalCheck", 16
		, "CriticalErrorPingCheck", 17
		, "DisconnectPingCheck", 18
		, "GameFrozenPingCheck", 19
		, "PhantomPingCheck", 20
		, "UnexpectedDeathPingCheck", 21
		, "EmergencyBalloonPingCheck", 22
		, "HoneyUpdateSSCheck", 363)

	str_enum := Map("webhook", 1
		, "bottoken", 2
		, "MainChannelID", 3
		, "ReportChannelID", 4
		, "discordUID", 5
		, "discordUIDCommands", 80)

	w := 500, h := 577
	DiscordGui := Gui("-Caption +E0x80000 +E0x8000000 +LastFound +AlwaysOnTop +ToolWindow +OwnDialogs -DPIScale")
	hMain := DiscordGui.Hwnd
	DiscordGui.OnEvent("Close", (*) => ExitApp()), DiscordGui.OnEvent("Escape", (*) => ExitApp())
	DiscordGui.Show("NA")
	DiscordGui.Add("Text", "x8 y0 w" w-16 " h32 vTitle")
	DiscordGui.Add("Text", "x18 y5 w32 h24 vChangeMode")
	DiscordGui.Add("Text", "x" w-42 " y4 w26 h26 vClose")

	for k,v in enum
		if (v != 1)
			DiscordGui.Add("Text", "Hidden v" k)
	DiscordGui.Add("Text", "Hidden vCopyDiscord")
	DiscordGui.Add("Text", "Hidden vPasteDiscord")
	DiscordGui.Add("Text", "Hidden vPasteMainID")
	DiscordGui.Add("Text", "Hidden vPasteReportID")
	DiscordGui.Add("Text", "Hidden vPasteUserID")
	DiscordGui.Add("Text", "Hidden vPasteUserID2")

	; setup
	hbm := CreateDIBSection(w, h)
	hdc := CreateCompatibleDC()
	obm := SelectObject(hdc, hbm)
	G := Gdip_GraphicsFromHDC(hdc)
	Gdip_SetSmoothingMode(G, 2)
	Gdip_SetInterpolationMode(G, 2)
	UpdateLayeredWindow(hMain, hdc, (A_ScreenWidth-w)//2, (A_ScreenHeight-h+80*(!discordMode))//2, w, h-80*(!discordMode))
	nm_WebhookGUI()
	return

	nm_WebhookGUI()
	{
		global
		local k,v,x,y,w,h,str
		static ss_list := ["critical","amulet","machine","balloon","vicious","death","planter","honey", "honeyUpdate"]
		static ping_list := ["criticalerror","disconnect","gamefrozen","phantom","unexpecteddeath","emergencyballoon"]

		Gdip_GraphicsClear(G)
		w := 500, h := 420 + discordMode * 157

		; edge shadow
		Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_CreateLineBrushFromRect(0, 0, w, h, 0x00000000, 0x78000000), 14, 6, w-16, h-16, 12), Gdip_DeleteBrush(pBrush)

		; title bar and control
		pBrush := Gdip_BrushCreateSolid(0xff5865f2), Gdip_FillRoundedRectanglePath(G, pBrush, 8, 0, w-16, 30, 12), Gdip_FillRectangle(G, pBrush, 8, 13, w-16, 20), Gdip_DeleteBrush(pBrush)
		Gdip_DrawImage(G, bitmaps["logo_mode" discordMode], 18, 5)
		Gdip_DrawImage(G, bitmaps["text_mode" discordMode], w//2 - Gdip_GetImageWidth(bitmaps["text_mode" discordMode])//2, 9)
		Gdip_DrawImage(G, bitmaps["close"], w-42, 4)

		; main background
		pBrush := Gdip_BrushCreateSolid(0xff131416)
		Gdip_FillRectangle(G, pBrush, 8, 32, w-16, h-80), Gdip_FillRoundedRectanglePath(G, pBrush, 8, h-100, w-16, 84, 12)
		Gdip_DeleteBrush(pBrush)

		; webhook url / bot token
		Gdip_DrawImage(G, bitmaps[(discordMode = 0) ? "text_webhookurl" : "text_bottoken"], 22, 47)
		x := 30 + Gdip_GetImageWidth(bitmaps[(discordMode = 0) ? "text_webhookurl" : "text_bottoken"])
		Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(discordCheck ? 0xff4bb543 : 0xffff3333), x, 42, 40, 24, 12), Gdip_DeleteBrush(pBrush)
		Gdip_FillEllipse(G, pBrush := Gdip_BrushCreateSolid(0xffffffff), x + (discordCheck ? 19 : 3), 45, 18, 18), Gdip_DeleteBrush(pBrush)
		DiscordGui["DiscordCheck"].Move(x, 42, 40, 24), DiscordGui["DiscordCheck"].Visible := 1
		Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff323942), 20, 72, w-40, 50, 20), Gdip_DeleteBrush(pBrush)
		pBrush := Gdip_BrushCreateSolid(0xff222932)
		Gdip_FillRoundedRectanglePath(G, pBrush, 20, 72, w-136, 50, 20), Gdip_FillRectangle(G, pBrush, w-148, 72, 32, 50)
		Gdip_DeleteBrush(pBrush)
		Gdip_DrawOrientedString(G, str := (discordMode = 0) ? webhook : bottoken, "Calibri", (StrLen(str) < 56) ? 19 : (StrLen(str) < 84) ? 17 : 13, 1, 32,
			72 + 3 * ((StrLen(str) >= 56) && (StrLen(str) < 84)), w-160, 50 - 6 * ((StrLen(str) >= 56) && (StrLen(str) < 84)), 0, pBrush := Gdip_BrushCreateSolid(0xffffffff), 0, 1), Gdip_DeleteBrush(pBrush)
		Gdip_DrawImage(G, bitmaps["copy"], w-110, 72)
		DiscordGui["CopyDiscord"].Move(w-106, 72, 32, 50), DiscordGui["CopyDiscord"].Visible := discordCheck
		Gdip_DrawImage(G, bitmaps["paste"], w-65, 72)
		DiscordGui["PasteDiscord"].Move(w-61, 72, 32, 50), DiscordGui["PasteDiscord"].Visible := discordCheck


		; channel ids
		if (discordMode = 1)
		{
			if MainChannelCheck
				Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff4bb543), 24, 130, 20, 20, 4), Gdip_DeleteBrush(pBrush), Gdip_DrawImage(G, bitmaps["check"], 25, 131)
			else
				Gdip_DrawRoundedRectanglePath(G, pPen := Gdip_CreatePen(0xff808080, 4), 25, 131, 18, 18, 4), Gdip_DeletePen(pPen)
			DiscordGui["MainChannelCheck"].Move(25, 131, 18, 18), DiscordGui["MainChannelCheck"].Visible := discordCheck
			Gdip_DrawImage(G, bitmaps["text_mainchannelid"], 52, 134)
			Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff323942), 22, 158, w//2-36, 40, 15), Gdip_DeleteBrush(pBrush)
			pBrush := Gdip_BrushCreateSolid(0xff222932)
			Gdip_FillRoundedRectanglePath(G, pBrush, 22, 158, w//2-76, 40, 15), Gdip_FillRectangle(G, pBrush, w//2-86, 158, 32, 40)
			Gdip_DeleteBrush(pBrush)
			Gdip_DrawOrientedString(G, MainChannelID, "Calibri", 16, 1, 22, 168, w//2-74, 40, 0, pBrush := Gdip_BrushCreateSolid(0xffffffff), 0, 1), Gdip_DeleteBrush(pBrush)
			Gdip_DrawImage(G, bitmaps["paste"], w//2-50, 158, 32, 40)
			DiscordGui["PasteMainID"].Move(w//2-47, 158, 26, 40), DiscordGui["PasteMainID"].Visible := discordCheck

			if ReportChannelCheck
				Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff4bb543), w//2+16, 130, 20, 20, 4), Gdip_DeleteBrush(pBrush), Gdip_DrawImage(G, bitmaps["check"], w//2+17, 131)
			else
				Gdip_DrawRoundedRectanglePath(G, pPen := Gdip_CreatePen(0xff808080, 4), w//2+17, 131, 18, 18, 4), Gdip_DeletePen(pPen)
			DiscordGui["ReportChannelCheck"].Move(w//2+17, 131, 18, 18), DiscordGui["ReportChannelCheck"].Visible := discordCheck
			Gdip_DrawImage(G, bitmaps["text_reportchannelid"], w//2+44, 134)
			Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff323942), w//2+14, 158, w//2-36, 40, 15), Gdip_DeleteBrush(pBrush)
			pBrush := Gdip_BrushCreateSolid(0xff222932)
			Gdip_FillRoundedRectanglePath(G, pBrush, w//2+14, 158, w//2-76, 40, 15), Gdip_FillRectangle(G, pBrush, w-94, 158, 32, 40)
			Gdip_DeleteBrush(pBrush)
			Gdip_DrawOrientedString(G, ReportChannelID, "Calibri", 16, 1, w//2+14, 168, w//2-74, 40, 0, pBrush := Gdip_BrushCreateSolid(0xffffffff), 0, 1), Gdip_DeleteBrush(pBrush)
			Gdip_DrawImage(G, bitmaps["paste"], w-58, 158, 32, 40)
			DiscordGui["PasteReportID"].Move(w-55, 158, 26, 40), DiscordGui["PasteReportID"].Visible := discordCheck
		}
		else
		{
			DiscordGui["MainChannelCheck"].Move(0, 0, 0, 0)
			DiscordGui["ReportChannelCheck"].Move(0, 0, 0, 0)
			DiscordGui["PasteMainID"].Move(0, 0, 0, 0)
			DiscordGui["PasteReportID"].Move(0, 0, 0, 0)
			DiscordGui["MainChannelCheck"].Visible := 0
			DiscordGui["ReportChannelCheck"].Visible := 0
			DiscordGui["PasteMainID"].Visible := 0
			DiscordGui["PasteReportID"].Visible := 0
      		DiscordGui["PasteUserID2"].Visible := 0
		}

		; screenshots
		Gdip_DrawImage(G, bitmaps["text_screenshots"], 22, h-282-discordMode*77)
		x := 30 + Gdip_GetImageWidth(bitmaps["text_screenshots"])
		Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(ssCheck ? 0xff4bb543 : 0xffff3333), x, h-286-discordMode*77, 40, 24, 12), Gdip_DeleteBrush(pBrush)
		Gdip_FillEllipse(G, pBrush := Gdip_BrushCreateSolid(0xffffffff), x + (ssCheck ? 19 : 3), h-283-discordMode*77, 18, 18), Gdip_DeleteBrush(pBrush)
		DiscordGui["SSCheck"].Move(x, h-286-discordMode*77, 40, 24), DiscordGui["SSCheck"].Visible := discordCheck
		for k,v in ss_list
		{
			if (%v%SSCheck = 1)
				Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff4bb543), 24, h-283-discordMode*77 + k * 26, 20, 20, 4), Gdip_DeleteBrush(pBrush), Gdip_DrawImage(G, bitmaps["check"], 25, h-282-discordMode*77 + k * 26)
			else
				Gdip_DrawRoundedRectanglePath(G, pPen := Gdip_CreatePen(0xff808080, 4), 25, h-282-discordMode*77 + k * 26, 18, 18, 4), Gdip_DeletePen(pPen)
			DiscordGui[v "SSCheck"].Move(25, h-282-discordMode*77 + k * 26, 18, 18), DiscordGui[v "SSCheck"].Visible := (discordCheck && ssCheck)
			Gdip_DrawImage(G, bitmaps["text_" v], 52, h-278-discordMode*77 + k * 26)
		}
		if (discordMode == 1) {
			; User ID (Commands)
			Gdip_DrawImage(G, bitmaps["text_userid2"], w//2+16, h-360)
			Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff323942), w//2+14, h-333, w//2-36, 40, 15), Gdip_DeleteBrush(pBrush)
			pBrush := Gdip_BrushCreateSolid(0xff222932)
			Gdip_FillRoundedRectanglePath(G, pBrush, w//2+14, h-333, w//2-76, 40, 15), Gdip_FillRectangle(G, pBrush, w-94, h-333, 32, 40)
			Gdip_DrawOrientedString(G, discordUIDCommands, "Calibri", 16, 1, w//2+14, h-323, w//2-74, 40, 0, pBrush := Gdip_BrushCreateSolid(0xffffffff), 0, 1), Gdip_DeleteBrush(pBrush)
			Gdip_DrawImage(G, bitmaps["paste"], w-58, h-333, 32, 40)
			DiscordGui["PasteUserID2"].Move(w-55, h-333, 26, 40), DiscordGui["PasteUserID2"].Visible := true
		}

		; pings
		Gdip_DrawImage(G, bitmaps["text_userid"], w//2+16, h-283)
		x := w//2+24 + Gdip_GetImageWidth(bitmaps["text_userid"])
		Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(criticalCheck ? 0xff4bb543 : 0xffff3333), x, h-286, 40, 24, 12), Gdip_DeleteBrush(pBrush)
		Gdip_FillEllipse(G, pBrush := Gdip_BrushCreateSolid(0xffffffff), x + (criticalCheck ? 19 : 3), h-283, 18, 18), Gdip_DeleteBrush(pBrush)
		DiscordGui["CriticalCheck"].Move(x, h-286, 40, 24), DiscordGui["CriticalCheck"].Visible := discordCheck
		Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff323942), w//2+14, h-256, w//2-36, 40, 15), Gdip_DeleteBrush(pBrush)
		pBrush := Gdip_BrushCreateSolid(0xff222932)
		Gdip_FillRoundedRectanglePath(G, pBrush, w//2+14, h-256, w//2-76, 40, 15), Gdip_FillRectangle(G, pBrush, w-94, h-256, 32, 40)
		Gdip_DeleteBrush(pBrush)
		Gdip_DrawOrientedString(G, discordUID, "Calibri", 16, 1, w//2+14, h-246, w//2-74, 40, 0, pBrush := Gdip_BrushCreateSolid(0xffffffff), 0, 1), Gdip_DeleteBrush(pBrush)
		Gdip_DrawImage(G, bitmaps["paste"], w-58, h-256, 32, 40)
		DiscordGui["PasteUserID"].Move(w-55, h-256, 26, 40), DiscordGui["PasteUserID"].Visible := (discordCheck && criticalCheck)
		for k,v in ping_list
		{
			if (%v%PingCheck = 1)
				Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff4bb543), w//2+18, h-231 + k * 26, 20, 20, 4), Gdip_DeleteBrush(pBrush), Gdip_DrawImage(G, bitmaps["check"], w//2+19, h-230 + k * 26)
			else
				Gdip_DrawRoundedRectanglePath(G, pPen := Gdip_CreatePen(0xff808080, 4), w//2+19, h-230 + k * 26, 18, 18, 4), Gdip_DeletePen(pPen)
			DiscordGui[v "PingCheck"].Move(w//2+19, h-230 + k * 26, 18, 18), DiscordGui[v "PingCheck"].Visible := (discordCheck && criticalCheck)
			Gdip_DrawImage(G, bitmaps["text_" v], w//2+46, h-226 + k * 26)
		}

		; grey out disabled options
		if (discordCheck = 0)
			Gdip_FillRectangle(G, pBrush := Gdip_BrushCreateSolid(0x80131416), 16, 70, w-32, h-90), Gdip_DeleteBrush(pBrush)
		else
		{
			if (ssCheck = 0)
				Gdip_FillRectangle(G, pBrush := Gdip_BrushCreateSolid(0x80131416), 16, h-260-discordMode*77, w//2-24, 235), Gdip_DeleteBrush(pBrush)
			if (criticalCheck = 0)
				Gdip_FillRectangle(G, pBrush := Gdip_BrushCreateSolid(0x80131416), w//2+8, h-260, w//2-24, 235), Gdip_DeleteBrush(pBrush)
		}

		UpdateLayeredWindow(hMain, hdc, , , w, h)
		OnMessage(0x201, WM_LBUTTONDOWN)
		OnMessage(0x200, WM_MOUSEMOVE)
		OnExit(ExitFunc)
	}

	WM_LBUTTONDOWN(*)
	{
		global
		local hCtrl, k, pBrush, pPen, ctrl_x, ctrl_y, ctrl_w, ctrl_h, s, str
		MouseGetPos , , , &hCtrl, 2
		if !hCtrl
			return

		name := DiscordGui[hCtrl].Name
		switch name, 0
		{
			case "Title":
			PostMessage 0xA1, 2

			case "ChangeMode":
			discordMode := !discordMode
			nm_WebhookGUI()
			UpdateInt("discordMode")

			case "Close":
			ReplaceSystemCursors()
			ExitApp

			case "DiscordCheck":
			discordCheck := !discordCheck
			nm_WebhookGUI()
			UpdateInt("discordCheck")

			case "SSCheck":
			ssCheck := !ssCheck
			nm_WebhookGUI()
			UpdateInt("ssCheck")

			case "CriticalCheck":
			criticalCheck := !criticalCheck
			nm_WebhookGUI()
			UpdateInt("criticalCheck")

			case "MainChannelCheck", "ReportChannelCheck", "CriticalSSCheck", "AmuletSSCheck", "MachineSSCheck", "BalloonSSCheck", "ViciousSSCheck", "DeathSSCheck", "PlanterSSCheck", "HoneySSCheck"
				, "CriticalErrorPingCheck", "DisconnectPingCheck", "GameFrozenPingCheck", "PhantomPingCheck", "UnexpectedDeathPingCheck", "EmergencyBalloonPingCheck", "HoneyUpdateSSCheck":
			k := name
			ControlGetPos &ctrl_x, &ctrl_y, &ctrl_w, &ctrl_h, hCtrl
			%k% := !%k%
			Gdip_FillRectangle(G, pBrush := Gdip_BrushCreateSolid(0xff131416), ctrl_x-3, ctrl_y-3, ctrl_w+6, ctrl_h+6), Gdip_DeleteBrush(pBrush)
			if (%k% = 1)
				Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff4bb543), ctrl_x-1, ctrl_y-1, 20, 20, 4), Gdip_DeleteBrush(pBrush), Gdip_DrawImage(G, bitmaps["check"], ctrl_x, ctrl_y)
			else
				Gdip_DrawRoundedRectanglePath(G, pPen := Gdip_CreatePen(0xff808080, 4), ctrl_x, ctrl_y, 18, 18, 4), Gdip_DeletePen(pPen)
			Gdip_FillRectangle(G, pBrush := Gdip_BrushCreateSolid(0x40131416), ctrl_x-2, ctrl_y-2, ctrl_w+4, ctrl_h+4), Gdip_DeleteBrush(pBrush)
			UpdateLayeredWindow(hMain, hdc)
			UpdateInt(k)

			case "CopyDiscord":
			ControlGetPos , &ctrl_y, , &ctrl_h, hCtrl
			Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff222932), 21, ctrl_y+1, w-138, ctrl_h-2, 20), Gdip_FillRectangle(G, pBrush, w-148, ctrl_y+1, 28, ctrl_h-2), Gdip_DeleteBrush(pBrush)
			Gdip_DrawOrientedString(G, "Copied to Clipboard!", "Calibri", 22, 1, 32, ctrl_y+11, w-160, ctrl_h-11, 0, pBrush := Gdip_BrushCreateSolid(0xff00a000), 0, 1), Gdip_DeleteBrush(pBrush)
			UpdateLayeredWindow(hMain, hdc)
			A_Clipboard := (discordMode = 0) ? webhook : bottoken
			SetTimer nm_WebhookGUI, -1000, 1

			case "PasteDiscord":
			ControlGetPos , &ctrl_y, , &ctrl_h, hCtrl
			Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff222932), 21, ctrl_y+1, w-138, ctrl_h-2, 20), Gdip_FillRectangle(G, pBrush, w-148, ctrl_y+1, 28, ctrl_h-2), Gdip_DeleteBrush(pBrush)
			Gdip_DrawOrientedString(G, (s := (((discordMode = 0) && RegExMatch(A_Clipboard, "i)https:\/\/(canary\.|ptb\.)?(discord|discordapp)\.com\/api\/webhooks\/([\d]+)\/([a-z0-9_-]+)", &str) && (str := str[0])) || ((discordMode = 1) && RegExMatch(A_Clipboard, "i)^[\w-.]{50,83}$", &str) && (str := str[0])))) ? (((discordMode = 0) ? webhook : bottoken) := str) : ("No valid " ((discordMode = 0) ? "Webhook URL" : "Bot Token") " found``nin Clipboard!"), "Calibri", (s = 0) ? 20 : ((StrLen(str) < 56) ? 19 : (StrLen(str) < 84) ? 17 : 13), 1, 32, ctrl_y + 3 * ((StrLen(str) >= 56) && (StrLen(str) < 84)), w-160, ctrl_h - 6 * ((StrLen(str) >= 56) && (StrLen(str) < 84)), 0, pBrush := Gdip_BrushCreateSolid((s = 0) ? 0xffff3030 : 0xffffa500), 0, 1), Gdip_DeleteBrush(pBrush)
			UpdateLayeredWindow(hMain, hdc)
			SetTimer nm_WebhookGUI, -1000, 1
			(s != 0) && UpdateStr((discordMode = 0) ? "webhook" : "bottoken")

			case "PasteMainID":
			ControlGetPos , &ctrl_y, , &ctrl_h, hCtrl
			Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff222932), 23, ctrl_y+1, w//2-78, ctrl_h-2, 15), Gdip_FillRectangle(G, pBrush, w//2-86, ctrl_y+1, 28, ctrl_h-2), Gdip_DeleteBrush(pBrush)
			Gdip_DrawOrientedString(G, ((s := RegExMatch(A_Clipboard, "i)^\d{17,20}$", &str)) && (str := str[0])) ? (MainChannelID := str) : "Invalid Channel ID!", "Calibri", 16, 1, 22, ctrl_y+10, w//2-74, ctrl_h, 0, pBrush := Gdip_BrushCreateSolid((s = 0) ? 0xffff3030 : 0xffffa500), 0, 1), Gdip_DeleteBrush(pBrush)
			UpdateLayeredWindow(hMain, hdc)
			SetTimer nm_WebhookGUI, -1000, 1
			(s != 0) && UpdateStr("MainChannelID")

			case "PasteReportID":
			ControlGetPos , &ctrl_y, , &ctrl_h, hCtrl
			Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff222932), w//2+15, ctrl_y+1, w//2-78, ctrl_h-2, 15), Gdip_FillRectangle(G, pBrush, w-94, ctrl_y+1, 28, ctrl_h-2), Gdip_DeleteBrush(pBrush)
			Gdip_DrawOrientedString(G, ((s := RegExMatch(A_Clipboard, "i)^\d{17,20}$", &str)) && (str := str[0])) ? (ReportChannelID := str) : "Invalid Channel ID!", "Calibri", 16, 1, w//2+14, ctrl_y+10, w//2-74, ctrl_h, 0, pBrush := Gdip_BrushCreateSolid((s = 0) ? 0xffff3030 : 0xffffa500), 0, 1), Gdip_DeleteBrush(pBrush)
			UpdateLayeredWindow(hMain, hdc)
			SetTimer nm_WebhookGUI, -1000, 1
			(s != 0) && UpdateStr("ReportChannelID")

			case "PasteUserID":
			ControlGetPos , &ctrl_y, , &ctrl_h, hCtrl
			Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff222932), w//2+15, ctrl_y+1, w//2-78, ctrl_h-2, 15), Gdip_FillRectangle(G, pBrush, w-94, ctrl_y+1, 28, ctrl_h-2), Gdip_DeleteBrush(pBrush)
			Gdip_DrawOrientedString(G, ((s := RegExMatch(A_Clipboard, "i)^&?\d{17,20}$", &str)) && (str := str[0])) ? (discordUID := str) : "Invalid User ID!", "Calibri", 16, 1, w//2+14, ctrl_y+10, w//2-74, ctrl_h, 0, pBrush := Gdip_BrushCreateSolid((s = 0) ? 0xffff3030 : 0xffffa500), 0, 1), Gdip_DeleteBrush(pBrush)
			UpdateLayeredWindow(hMain, hdc)
			SetTimer nm_WebhookGUI, -1000, 1
			(s != 0) && UpdateStr("discordUID")

			case "PasteUserID2":
			ControlGetPos , &ctrl_y, , &ctrl_h, hCtrl
			Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff222932), w//2+15, ctrl_y+1, w//2-78, ctrl_h-2, 15), Gdip_FillRectangle(G, pBrush, w-94, ctrl_y+1, 28, ctrl_h-2), Gdip_DeleteBrush(pBrush)
			Gdip_DrawOrientedString(G, ((s := RegExMatch(A_Clipboard, "i)^&?\d{17,20}$", &str)) && (str := str[0])) ? (discordUIDCommands := str) : "Invalid User ID!", "Calibri", 16, 1, w//2+14, ctrl_y+10, w//2-74, ctrl_h, 0, pBrush := Gdip_BrushCreateSolid((s = 0) ? 0xffff3030 : 0xffffa500), 0, 1), Gdip_DeleteBrush(pBrush)
			UpdateLayeredWindow(hMain, hdc)
			SetTimer nm_WebhookGUI, -1000, 1
			(s != 0) && UpdateStr("discordUIDCommands")
		}
	}

	WM_MOUSEMOVE(*)
	{
		global
		local hCtrl, pBrush, pPen, k, hover_x, hover_y, hover_w, hover_h
		MouseGetPos , , , &hCtrl, 2

		if (!hCtrl || (hCtrl = DiscordGui["Title"].Hwnd))
			return 0

		name := DiscordGui[hCtrl].Name
		switch name, 0
		{
			case "ChangeMode", "Close", "DiscordCheck", "SSCheck", "CriticalCheck", "CopyDiscord", "PasteDiscord", "PasteMainID", "PasteReportID", "PasteUserID", "PasteUserID2":
			hover_ctrl := hCtrl
			ReplaceSystemCursors("IDC_HAND")
			while (hCtrl = hover_ctrl)
			{
				Sleep 20
				MouseGetPos , , , &hCtrl, 2
			}
			ReplaceSystemCursors()

			case "MainChannelCheck", "ReportChannelCheck", "CriticalSSCheck", "AmuletSSCheck", "MachineSSCheck", "BalloonSSCheck", "ViciousSSCheck", "DeathSSCheck", "PlanterSSCheck", "HoneySSCheck", "CriticalErrorPingCheck", "DisconnectPingCheck", "GameFrozenPingCheck", "PhantomPingCheck", "UnexpectedDeathPingCheck", "EmergencyBalloonPingCheck", "HoneyUpdateSSCheck":
			hover_ctrl := hCtrl
			k := name
			ControlGetPos &hover_x, &hover_y, &hover_w, &hover_h, hCtrl
			Gdip_FillRectangle(G, pBrush := Gdip_BrushCreateSolid(0x40131416), hover_x-2, hover_y-2, hover_w+4, hover_h+4), Gdip_DeleteBrush(pBrush)

			ReplaceSystemCursors("IDC_HAND")
			UpdateLayeredWindow(hMain, hdc)

			while (hCtrl = hover_ctrl)
			{
				Sleep 20
				MouseGetPos , , , &hCtrl, 2
			}

			Gdip_FillRectangle(G, pBrush := Gdip_BrushCreateSolid(0xff131416), hover_x-3, hover_y-3, hover_w+6, hover_h+6), Gdip_DeleteBrush(pBrush)
			if (%k% = 1)
				Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_BrushCreateSolid(0xff4bb543), hover_x-1, hover_y-1, 20, 20, 4), Gdip_DeleteBrush(pBrush), Gdip_DrawImage(G, bitmaps["check"], hover_x, hover_y)
			else
				Gdip_DrawRoundedRectanglePath(G, pPen := Gdip_CreatePen(0xff808080, 4), hover_x, hover_y, 18, 18, 4), Gdip_DeletePen(pPen)

			ReplaceSystemCursors()
			UpdateLayeredWindow(hMain, hdc)
		}
	}

	UpdateInt(var)
	{
		global
		local v := %var%
		IniWrite v, "settings\nm_config.ini", "Status", var
		if WinExist("natro_macro.ahk ahk_class AutoHotkey")
			PostMessage 0x5552, enum[var], v
		if WinExist("Status.ahk ahk_class AutoHotkey")
			PostMessage 0x5552, enum[var], v
	}

	UpdateStr(var)
	{
		global
		IniWrite %var%, "settings\nm_config.ini", "Status", var
		if WinExist("natro_macro.ahk ahk_class AutoHotkey")
			PostMessage 0x5553, str_enum[var], 7
		if WinExist("Status.ahk ahk_class AutoHotkey")
			PostMessage 0x5553, str_enum[var], 7
	}

	ReplaceSystemCursors(IDC := "")
	{
		static IMAGE_CURSOR := 2, SPI_SETCURSORS := 0x57
			, SysCursors := Map(  "IDC_APPSTARTING", 32650
								, "IDC_ARROW"      , 32512
								, "IDC_CROSS"      , 32515
								, "IDC_HAND"       , 32649
								, "IDC_HELP"       , 32651
								, "IDC_IBEAM"      , 32513
								, "IDC_NO"         , 32648
								, "IDC_SIZEALL"    , 32646
								, "IDC_SIZENESW"   , 32643
								, "IDC_SIZENWSE"   , 32642
								, "IDC_SIZEWE"     , 32644
								, "IDC_SIZENS"     , 32645
								, "IDC_UPARROW"    , 32516
								, "IDC_WAIT"       , 32514 )
		if !IDC
			DllCall("SystemParametersInfo", "UInt", SPI_SETCURSORS, "UInt", 0, "UInt", 0, "UInt", 0)
		else
		{
			hCursor := DllCall("LoadCursor", "Ptr", 0, "UInt", SysCursors[IDC], "Ptr")
			for k, v in SysCursors
			{
				hCopy := DllCall("CopyImage", "Ptr", hCursor, "UInt", IMAGE_CURSOR, "Int", 0, "Int", 0, "UInt", 0, "Ptr")
				DllCall("SetSystemCursor", "Ptr", hCopy, "UInt", v)
			}
		}
	}

	ExitFunc(*)
	{
		DiscordGui.Destroy()
		try Gdip_Shutdown(pToken)
		ReplaceSystemCursors()
	}
	'
	)

	shell := ComObject("WScript.Shell")
	exec := shell.Exec('"' exe_path64 '" /script /force *')
	exec.StdIn.Write(script), exec.StdIn.Close()

	return (WGUIPID := exec.ProcessID)
}

; SETTINGS TAB
; ------------------------
nm_guiThemeSelect(*){
	GuiTheme := MainGui["GuiTheme"].Text
	IniWrite GuiTheme, "settings\nm_config.ini", "Settings", "GuiTheme"
	reload
	Sleep 10000
}
nm_GuiBackground() {
	static bgGui := 0, focus := [0.33, 0.30, 0.30, 0.40, 0.35, 0.33, 0.35, 0.45, 0.33, 0.53, 0.40, 0.20, 0.30, 0.22, 0.25]
	try text := FileRead(A_WorkingDir "\submacros\StatMonitor.ahk")
	catch
		return
	text := StrReplace(StrReplace(text, '"`r`n`t`tb .= "'), '"`n`t`tb .= "')
	imgs := [], marker := '`t`tb := "', p := InStr(text, "`nReportBackgrounds()", true)
	while (p && (p := InStr(text, marker, true, p))) {
		dataPos := p + StrLen(marker), p := InStr(text, '"', true, dataPos)
		imgs.Push([dataPos, p - dataPos])
	}
	WinGetClientPos &x, &y, &w, &h, MainGui
	if (!imgs.Length || w < 1 || h < 1)
		return
	pick := Random(1, imgs.Length)
	if ((pImg := Gdip_BitmapFromBase64(SubStr(text, imgs[pick]*))) <= 0)
		return
	iw := Gdip_GetImageWidth(pImg), ih := Gdip_GetImageHeight(pImg)
	scale := Max(w / iw, h / ih), sw := w / scale, sh := h / scale
	sy := Max(0, Min(ih - sh, ih * ((pick <= focus.Length) ? focus[pick] : 0.35) - sh / 2))
	bgGui := Gui("-Caption +E0x80000 +E0x8000000 +E0x20 +ToolWindow -DPIScale +Owner" MainGui.Hwnd)
	bgGui.Show("NA")
	hbm := CreateDIBSection(w, h), hdc := CreateCompatibleDC(), obm := SelectObject(hdc, hbm)
	G := Gdip_GraphicsFromHDC(hdc)
	Gdip_SetInterpolationMode(G, 7)
	Gdip_DrawImage(G, pImg, 0, 0, w, h, (iw - sw) / 2, sy, sw, sh)
	UpdateLayeredWindow(bgGui.Hwnd, hdc, x, y, w, h, 64)
	Gdip_DeleteGraphics(G), Gdip_DisposeImage(pImg)
	SelectObject(hdc, obm), DeleteObject(hbm), DeleteDC(hdc)
	OnMessage(0x0003, followMainGui, 255)

	followMainGui(wParam, lParam, msg, hwnd) {
		if (hwnd = MainGui.Hwnd)
			DllCall("SetWindowPos", "Ptr", bgGui.Hwnd, "Ptr", 0, "Int", lParam << 48 >> 48, "Int", lParam << 32 >> 48, "Int", 0, "Int", 0, "UInt", 0x15)
	}
}
nm_guiTransparencySet(*){
	global GuiTransparency
	MainGui["GuiTransparency"].Text := GuiTransparency := MainGui["GuiTransparencyUpDown"].Value * 5
	IniWrite GuiTransparency, "settings\nm_config.ini", "Settings", "GuiTransparency"
	WinSetTransparent 255-floor(GuiTransparency*2.55), MainGui
}
nm_AlwaysOnTop(*){
	global
	IniWrite (AlwaysOnTop := MainGui["AlwaysOnTop"].Value), "settings\nm_config.ini", "Settings", "AlwaysOnTop"
	MainGui.Opt((AlwaysOnTop ? "+" : "-") "AlwaysOnTop")
}
nm_HiveBees(GuiCtrl, *){
	global HiveBees
	p := EditGetCurrentCol(GuiCtrl)
	NewHiveBees := GuiCtrl.Value

	if (IsInteger(NewHiveBees) && (NewHiveBees > 50)) ; contains char other than digit, or more than 50
	{
		GuiCtrl.Value := HiveBees
		SendMessage 0xB1, p-2, p-2, GuiCtrl
		nm_ShowErrorBalloonTip(GuiCtrl, "Unacceptable Number", "You cannot enter a number above 50!")
	}
	else
	{
		HiveBees := NewHiveBees
		IniWrite HiveBees, "settings\nm_config.ini", "Settings", "HiveBees"
	}
}
nm_HiveBeesHelp(*){
	MsgBox "
	(
	DESCRIPTION:
	Enter the number of Bees you have in your Hive.
	This doesn't have to be exactly the same as your in-game amount, but the macro will use this value to determine whether it can travel to the 35 Bee Zone, use the Red Cannon, etc.

	NOTE:
	Lowering this number will increase the time your character waits at hive after converting or before going to battle.
	If you notice that your bees don't finish converting or haven't recovered to fight mobs, reduce this value but keep it above 35 to enable access to all areas in the map.
	)", "Hive Bees", 0x40000
}
nm_AnnounceGuidWarn(GuiCtrl, *){
	global AnnounceGuidingStar
	if GuiCtrl.Value = 0
		IniWrite (AnnounceGuidingStar := 0), "settings\nm_config.ini", "Settings", "AnnounceGuidingStar"
	else {
		if (MsgBox("
		(
		WARNING:
		There have been reports of players getting warned on Roblox for using this feature. It is recommended to only enable when using private servers.
		There is still a chance of being warned, or potentially banned, even in private servers. Use at your own risk.

		DESCRIPTION:
		When enabled, the macro will send a message to the Roblox chat reading <<Guiding Star in (field) until __:mm>> when the "Guiding star in (field)" text is detected on the bottom right of your screen.

		Pressing "Cancel" will disable this feature.
		)", "Announce Guiding Star", 0x40031)="Ok")
			IniWrite (GuiCtrl.Value := AnnounceGuidingStar := 1), "settings\nm_config.ini", "Settings", "AnnounceGuidingStar"
		 else
			IniWrite (GuiCtrl.Value := AnnounceGuidingStar := 0), "settings\nm_config.ini", "Settings", "AnnounceGuidingStar"
	}
}
nm_HideErrorsWarn(GuiCtrl, *){
	global HideErrors
	if GuiCtrl.Value = 1 {
		IniWrite(1, "settings\nm_config.ini", "Settings", "HideErrors")
		Msgbox("The macro will now restart to apply this change.", "Restarting to apply changes", 0x40040)
	} else {
		if (MsgBox("
		(
		WARNING:
		Disabling this feature will make all errors appear.
		This may cause the macro to freeze or behave unpredictably.

		You should only disable this if you understand what you're doing or if you're instructed to by someone who does.

		DESCRIPTION:
		When this feature is disabled, any error will be shown instead of being automatically hidden and skipped.

		The macro will restart to apply the changes.

		Pressing "Cancel" will leave this feature enabled.
		)", "Hide Errors", 0x40031)="Ok")
			IniWrite(0, "settings\nm_config.ini", "Settings", "HideErrors")
		else {
			GuiCtrl.Value := 1
			return
		}
	}
	stop()
}
nm_ResetConfig(*){
	if (MsgBox("
	(
	Are you sure you want to reset ALL Natro settings?
	This will set all settings (Gather, Planters, Boost, Quests, etc.) to the default AND reset all timers (Collect/Kill, Planters, etc.), as if you freshly started the macro.

	If you want to proceed, click 'Yes'. Backup your 'settings' folder if you're unsure.
	)", "Reset Settings", 0x40034 " Owner" MainGui.Hwnd) = "Yes")
	{
		try
			DirDelete A_WorkingDir "\settings", 1
		catch {
			MsgBox "Could not delete the whole settings folder!`n"
				. "Close any program that is using a file in it, then try again."
				, "Reset Settings", 0x40010 " Owner" MainGui.Hwnd
			return
		}
		Reload
		Sleep 10000
	}
}
nm_ResetFieldDefaultGUI(*){
	global
	local x,y,i,k,v,hBM
	GuiClose(*){
		if (IsSet(FieldDefaultGui) && IsObject(FieldDefaultGui))
			FieldDefaultGui.Destroy(), FieldDefaultGui := ""
	}
	GuiClose()
	FieldDefaultGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MainGui.Hwnd, "Reset Field Defaults")
	FieldDefaultGui.OnEvent("Close", GuiClose)
	FieldDefaultGui.SetFont("s9 cDefault Norm", "Tahoma")
	i := 0
	for k,v in StandardFieldDefault
	{
		i++
		x := 10+((i-1)//6)*110, y := 6+Mod(i-1, 6)*22
		FieldDefaultGui.Add("Button", "x" x " y" y " w100 h20 vResetFieldDefault" i, k).OnEvent("Click", nm_ResetFieldDefault)
	}
	i++
	x := 10+((i-1)//6)*110, y := 6+Mod(i-1, 6)*22
	hBM := Gdip_CreateHBITMAPFromBitmap(bitmaps["allfields"])
	FieldDefaultGui.Add("Picture", "x" x " y" y " w100 h20", "HBITMAP:*" hBM).OnEvent("Click", nm_ResetAllFieldDefaults)
	DllCall("DeleteObject", "ptr", hBM)
	FieldDefaultGui.Show("w330 h132")
}
nm_ResetFieldDefault(GuiCtrl, *){
	global FieldDefault, StandardFieldDefault
	n := SubStr(GuiCtrl.Name, 18) ; ResetFieldDefault
	for k,v in StandardFieldDefault
	{
		if (A_Index = n)
		{
			if (MsgBox(
			(
			"Reset " k " default settings to these standard settings?

			Pattern Shape: " v["pattern"] "
			Pattern Length: " v["size"] "
			Pattern Width: " v["width"] "
			Pattern Invert F/B: " (v["invertFB"] ? "Enabled" : "Disabled") "
			Pattern Invert L/R: " (v["invertLR"] ? "Enabled" : "Disabled") "
			Shift-Lock: " (v["shiftlock"] ? "Enabled" : "Disabled") "

			Until Mins: " v["gathertime"] "
			Until Pack: " v["percent"] "%
			To Hive By: " v["convert"] "

			Rotate Camera Direction: " v["camera"] "
			Rotate Camera Turns: " v["turns"] "

			Sprinkler Location: " v["sprinkler"] "
			Sprinkler Distance: " v["distance"]
			), "Reset Field Defaults", 0x40034 " Owner" MainGui.Hwnd) = "Yes")
			{
				FieldDefault[k]["pattern"]:=v["pattern"]
				FieldDefault[k]["size"]:=v["size"]
				FieldDefault[k]["width"]:=v["width"]
				FieldDefault[k]["shiftlock"]:=v["shiftlock"]
				FieldDefault[k]["invertFB"]:=v["invertFB"]
				FieldDefault[k]["invertLR"]:=v["invertLR"]
				FieldDefault[k]["gathertime"]:=v["gathertime"]
				FieldDefault[k]["percent"]:=v["percent"]
				FieldDefault[k]["convert"]:=v["convert"]
				FieldDefault[k]["sprinkler"]:=v["sprinkler"]
				FieldDefault[k]["distance"]:=v["distance"]
				FieldDefault[k]["camera"]:=v["camera"]
				FieldDefault[k]["turns"]:=v["turns"]
				FieldDefault[k]["drift"]:=v["drift"]
				for i,j in FieldDefault[k]
					IniWrite j, "settings\field_config.ini", k, i
				MsgBox "Changed " k " field defaults back to their standard settings!", "Reset Field Defaults", 0x40040 " Owner" MainGui.Hwnd
			}

			break
		}
	}
}
nm_ResetAllFieldDefaults(*){
	global FieldDefault, StandardFieldDefault
	if (MsgBox("Are you sure you want to reset all field default settings to their standard settings?", "Reset Field Defaults", 0x40034 " Owner" MainGui.Hwnd) = "Yes")
	{
		if (MsgBox("ARE YOU SUPER DUPER SURE?", "Reset Field Defaults", 0x40034 " Owner" MainGui.Hwnd) = "Yes")
		{
			ini := ""
			for k,v in StandardFieldDefault
			{
				ini .= "[" k "]`r`n"
				for i,j in v
				{
					FieldDefault[k][i] := j
					ini .= i "=" j "`r`n"
				}
				ini .= "`r`n"
			}

			file := FileOpen(A_WorkingDir "\settings\field_config.ini", "w-d"), file.Write(ini), file.Close()

			MsgBox "Changed all field defaults back to their standard settings!", "Reset Field Defaults", 0x40040 " Owner" MainGui.Hwnd
		}
	}
}
nm_testReconnect(*){
	CloseRoblox()
	if (DisconnectCheck(1) = 1)
		MsgBox "Success!", "Reconnect Test", 0x1000
}
/**
 * @see {https://devforum.roblox.com/t/parsing-deeplink-information-from-a-private-server-link-with-the-newer-format/3464724}
 * @see {https://devforum.roblox.com/t/improved-private-server-links/2628225/49}
 */
nm_ServerLink(GuiCtrl, *){
	global PrivServer, FallbackServer1, FallbackServer2, FallbackServer3
	ValidShareCode := link := 0
	p := EditGetCurrentCol(GuiCtrl)
	k := GuiCtrl.Name
	str := Trim(GuiCtrl.Value)
	RegExMatch(str, "i)roblox\.com\/([a-z]{2}\/)?games\/1537690962\/?([^\/]*)\?privateServerLinkCode=(?<code>[a-z0-9]{32})", &NewPrivLink) ; not too sure if LinkCode can have letters but better safe than sorry
	RegExMatch(str, "i)roblox\.com\/share\?code=(?<code>[a-f0-9]{32})&type=Server", &NewShareCode)


	if NewShareCode { ; fetch link
		SetCursor("IDC_APPSTARTING")
		link := "https://www.roblox.com/share?code=" NewShareCode.code "&type=Server"
		wr := ComObject("WinHttp.WinHttpRequest.5.1")
		wr.Open("GET", link, 1)
		wr.Send()

		if !(wr.WaitForResponse(3000)) || wr.Status != 200 || !InStr(wr.ResponseText, "roblox:start_place_id") ; roblox:start_place_id is not present if the link is invalid
			return failed("Failed to fetch link", "The link could not be fetched. Make sure you are using a valid Share Code link and that you copied the entire link.`r`n`r`nIt's also possible that roblox is down.")

		if !InStr(wr.ResponseText, 'content="1537690962"') ; All share code links contain a meta tag: <meta name="roblox:start_place_id" content="1537690962">. this is the BSS gameID
			return failed("Invalid Share Code", "Your link is not for Bee Swarm Simulator by Onett.")

		SetCursor()
		success(link)
	} else if NewPrivLink {
		link := "https://www.roblox.com/games/1537690962/?privateServerLinkCode=" NewPrivLink.code
		success(link)
	} else if StrLen(str) = 0 { ; removing link
		success("")
	} else {
		failed("Invalid Private Server Link", "Make sure your link is:`r`n- copied correctly and completely`r`n- for Bee Swarm Simulator by Onett")
	}

	failed(title, reason) {
		SendMessage(0xB1, p-2, p-2, GuiCtrl)
		GuiCtrl.Value := %k%
		nm_ShowErrorBalloonTip(GuiCtrl, title, reason)
	}
	success(newlink) {
		GuiCtrl.Value := %k% := newlink

		IniWrite %k%, "settings\nm_config.ini", "Settings", k

		if (k = "PrivServer") ;night announcement
			PostSubmacroMessage("Status", 0x5553, 10, 6)
	}
}
nm_ReconnectMethod(GuiCtrl, *){
	global ReconnectMethod
	static val := ["Deeplink", "Browser"], l := val.Length

	if (ReconnectMethod = "Deeplink")
	{
		if (MsgBox("
		(
		Setting Join Method to 'Browser' is not recommended!

		Even if you have a problem with the 'Deeplink' method, fixing it is a much better option than using the 'Browser' method.
		Read [?] for more information!

		Are you sure you want to change this?
		)", "Join Method", 0x1034 " T60 Owner" MainGui.Hwnd) = "Yes")
			i := 1
		else
			return
	}
	else
		i := 2

	i := (ReconnectMethod = "Deeplink") ? 1 : 2

	MainGui["ReconnectMethod"].Text := ReconnectMethod := val[(GuiCtrl.Name = "RMRight") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	IniWrite ReconnectMethod, "settings\nm_config.ini", "Settings", "ReconnectMethod"
}
nm_ClaimMethod(GuiCtrl, *){
	global ClaimMethod
	static val := ["Detect", "To Slot"], l := val.Length

	if (ClaimMethod = "To Slot")
	{
		if (MsgBox("
		(
		Using 'Detect' might have the possiblity to incorrectly detect hive slots if the red arrows are being blocked by something. The most common example is a tool, such as Tide Popper.

		Are you sure you want to use 'Detect'?
		)", "Claim Hive Method", 0x1034 " T60 Owner" MainGui.Hwnd) = "Yes")
			i := 1
		else
			return
	}
	else
		i := 2

	i := (ClaimMethod = "Detect") ? 1 : 2

	MainGui["ClaimMethod"].Text := ClaimMethod := val[(GuiCtrl.Name = "CMRight") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	IniWrite ClaimMethod, "settings\nm_config.ini", "Settings", "ClaimMethod"
}
nm_setReconnectInterval(GuiCtrl, *){
	global ReconnectInterval
	p := EditGetCurrentCol(GuiCtrl)
	NewReconnectInterval := GuiCtrl.Value

	if (IsNumber(NewReconnectInterval) && ((NewReconnectInterval = 0) || ((Mod(24, NewReconnectInterval) != 0) && NewReconnectInterval))) ; not a factor of 24 or 0
	{
		GuiCtrl.Value := ReconnectInterval
		SendMessage 0xB1, p-2, p-2, GuiCtrl
		nm_ShowErrorBalloonTip(GuiCtrl, "Unacceptable Number", "Reconnect Interval must be a factor of 24!`r`nThese are: 1, 2, 3, 4, 6, 8, 12, 24.")
	}
	else
	{
		ReconnectInterval := NewReconnectInterval
		IniWrite ReconnectInterval, "settings\nm_config.ini", "Settings", "ReconnectInterval"
	}
}
nm_setReconnectHour(GuiCtrl, *){
	global ReconnectHour
	p := EditGetCurrentCol(GuiCtrl)
	NewReconnectHour := GuiCtrl.Value

	if (IsNumber(NewReconnectHour) && (NewReconnectHour > 23)) ; not between 00 and 24
	{
		GuiCtrl.Value := ReconnectHour
		SendMessage 0xB1, p-2, p-2, GuiCtrl
		nm_ShowErrorBalloonTip(GuiCtrl, "Unacceptable Number", "Reconnect Hour must be between 00 and 23!")
	}
	else
	{
		ReconnectHour := NewReconnectHour
		IniWrite ReconnectHour, "settings\nm_config.ini", "Settings", "ReconnectHour"
	}
}
nm_setReconnectMin(GuiCtrl, *){
	global ReconnectMin
	p := EditGetCurrentCol(GuiCtrl)
	NewReconnectMin := GuiCtrl.Value

	if (IsNumber(NewReconnectMin) && (NewReconnectMin > 59)) ; not between 00 and 59
	{
		GuiCtrl.Value := ReconnectMin
		SendMessage 0xB1, p-2, p-2, GuiCtrl
		nm_ShowErrorBalloonTip(GuiCtrl, "Unacceptable Number", "Reconnect Minute must be between 00 and 59!")
	}
	else
	{
		ReconnectMin := NewReconnectMin
		IniWrite ReconnectMin, "settings\nm_config.ini", "Settings", "ReconnectMin"
	}
}
nm_ReconnectMethodHelp(*){ ; join method information
	MsgBox "
	(
	DESCRIPTION:
	This option lets you choose between 'Deeplink' and 'Browser' reconnect methods.

	'Deeplink' is the recommended method: it's faster (skips the browser step completely) and works with the Roblox Store app.
	It can also join BSS directly without the need for a redirecting game like BSS Rejoin. You can search "Roblox Developer Deeplinking" online for more info.

	'Browser' should only be used when 'Deeplink' does not work.
	This is the old/legacy method of reconnecting: it can have inconsistencies between browsers (e.g. failure to close tabs, Roblox not logged in)
	and you will not be able to join a public server directly ('Deeplink' is forced when joining public servers).
	)", "Join Method", 0x40000
}
nm_ClaimMethodHelp(*){ ; join method information
	MsgBox "
	(
	DESCRIPTION:
	This option lets you choose between 'Detect' and 'To Slot' Hive Claiming.

	'To Slot' is the more reliable option out of the bunch, this will go straight to the set hive slot without any concern as to if it's claimed or not.
	This is the best choice if you are in a private server.

	'Detect' is only recommended if you are playing in a public server for speed.
	It won't work if the red arrows pointing to unclaimed hive slots are covered, which can happen with tools like Tide Popper or Dark Scythe.
	)", "Claim Method", 0x40000
}
nm_ReconnectTimeHelp(*){
	global ReconnectHour, ReconnectMin, ReconnectInterval
	hhmmUTC := FormatTime(A_NowUTC, "HH:mm")
	hhmmLOC := FormatTime(A_Now, "HH:mm")
	s := DateDiff(A_Now, A_NowUTC, "S")
	o := Buffer(256), DllCall("GetDurationFormatEx"
		, "Ptr", 0
		, "UInt", 0
		, "Ptr", 0
		, "Int64", Abs(s)*10000000
		, "WStr", ((s>=0)?"+":"-") "hh:mm"
		, "Ptr", o.Ptr
		, "Int", 256), o := StrGet(o)

	if((!ReconnectHour && ReconnectHour!=0) || (!ReconnectMin && ReconnectMin!=0) || (Mod(24, ReconnectInterval) != 0)) {
		ReconnectTimeString:="`n<Invalid Time>"
	} else {
		ReconnectTimeString:=""
		Loop 24//ReconnectInterval {
			time := "19700101" SubStr("0" Mod(ReconnectHour+ReconnectInterval*(A_Index-1), 24), -2) SubStr("0" Mod(ReconnectMin, 60), -2) "00"
			hhmmReconnectUTC := FormatTime(time, "HH:mm")
			time := DateAdd(time, s, "S")
			hhmmReconnectLOC := FormatTime(time, "HH:mm")
			ReconnectTimeString.="`n" hhmmReconnectUTC " UTC = Local Time: " hhmmReconnectLOC
		}
	}

	MsgBox
	(
	"DEFINITION:
	UTC is the time standard commonly used across the world.
	The world's timing centers have agreed to keep their time scales closely synchronized - or coordinated - therefore the name Coordinated Universal Time.

	Why use UTC?
	This allows all players on the same server to enter the same time value into the GUI regardless of the local timezone.

	TIME NOW:
	Local Time: " hhmmLOC " (UTC" o " hours) = UTC Time: " hhmmUTC "

	RECONNECT TIMES: " ReconnectTimeString
	), "Coordinated Universal Time (UTC)", 0x40000 " Owner" MainGui.Hwnd
}
nm_PublicFallbackHelp(*){ ; public fallback information
	MsgBox "
	(
	DESCRIPTION:
	When this option is enabled, the macro will revert to attempting to join a Public Server if your Server Link failed three times.
	Otherwise, it will keep trying the Server Link you entered above until it succeeds.
	)", "Public Server Fallback", 0x40000
}
nm_UpdateDetectedApplication(*){	; detected roblox link type
	local robloxtype := nm_DetectRobloxType()
	MainGui["DetectedApplicationText"].Text := robloxtype

	if robloxtype = RobloxTypes.NotFound || robloxtype = RobloxTypes.UWP
		MainGui["DetectedApplicationText"].SetFont("c0xAA0000")
	else
		MainGui["DetectedApplicationText"].SetFont("c0x0000FF")
}
nm_DetectedApplicationHelp(*){ ; detected application information
	MsgBox "
	(
	DESCRIPTION:
	This shows if you are using Web or UWP Roblox.
	If you have multiple Roblox versions installed (including bootstrappers such as Bloxstrap), these are added to the 'roblox' link type.

	IMPORTANT:
	Natro Macro currently does not support UWP Roblox due to a recent update!
	)", "Detected Application", 0x40000
}
nm_FPSUnlockerHelp(*) {
    MsgBox "
    (
    "UWP" or "Web" Roblox refers to the difference between the Microsoft Store version (UWP) and the Roblox Player downloaded from the official website.
    You must use the web version, as the macro currently does not support UWP version.

To reset your Roblox framerate cap without the macro, follow these steps:

1. Open Roblox and join any game/server
2. Open settings (ESC)
3. Change Maximum Frame Rate to a different value

    The macro is able to do this by interacting with the launcher's XML file (GlobalSettings_*.xml).
    That file does not contain any personal data, and the macro never sends or shares your information externally.
    )", "FPS Unlocker", 0x40000
}
nm_moveSpeed(GuiCtrl, *){
	global MoveSpeedNum
	p := EditGetCurrentCol(GuiCtrl)
	NewMoveSpeed := GuiCtrl.Value
	StrReplace(NewMoveSpeed, ".", , , &n)

	if (NewMoveSpeed ~= "[^\d\.]" || (n > 1)) ; contains char other than digit or dpt, or more than 1 dpt
	{
		GuiCtrl.Value := MoveSpeedNum
		SendMessage 0xB1, p-2, p-2, GuiCtrl
	}
	else
	{
		MoveSpeedNum := NewMoveSpeed
		IniWrite MoveSpeedNum, "settings\nm_config.ini", "Settings", "MoveSpeedNum"
	}
}
nm_NewWalkHelp(*){ ; movespeed correction information
	MsgBox "
	(
	DESCRIPTION:
	When this option is enabled, the macro will detect your Haste, Bear Morph, Coconut Haste, Haste+, Oil and Super Smoothie values real-time.
	Using this information, it will calculate the distance you have moved and use that for more accurate movements.
	If working as intended, this option will dramatically reduce drift and make Traveling anywhere in game much more accurate.

	IMPORTANT:
	If you have this option enabled, make sure your 'Movement Speed' is EXACTLY as shown in BSS Settings menu without haste or other temporary buffs (e.g. write 33.6 as 33.6 without any rounding).
	Also, it is ESSENTIAL that your Display Scale is 100%, otherwise the buffs will not be detected properly.
	)", "MoveSpeed Correction", 0x40000
}
nm_MoveMethod(GuiCtrl, *){
	global MoveMethod
	static val := ["Walk", "Cannon"], l := val.Length

	i := (MoveMethod = "Walk") ? 1 : 2

	MainGui["MoveMethod"].Text := MoveMethod := val[(GuiCtrl.Name = "MMRight") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	IniWrite MoveMethod, "settings\nm_config.ini", "Settings", "MoveMethod"
}
nm_SprinklerType(GuiCtrl, *){
	global SprinklerType
	static val := ["None", "Basic", "Silver", "Golden", "Diamond", "Supreme"], l := val.Length

	switch SprinklerType, 0
	{
		case "None":
		i := 1
		case "Basic":
		i := 2
		case "Silver":
		i := 3
		case "Golden":
		i := 4
		case "Diamond":
		i := 5
		default:
		i := 6
	}

	MainGui["SprinklerType"].Text := SprinklerType := val[(GuiCtrl.Name = "STRight") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	IniWrite SprinklerType, "settings\nm_config.ini", "Settings", "SprinklerType"
}
nm_ConvertBalloon(GuiCtrl, *){
	global ConvertBalloon
	static val := ["Never", "Every", "Always", "Gather"], l := val.Length

	i := (ConvertBalloon = "Never") ? 1 : (ConvertBalloon = "Every") ? 2 : (ConvertBalloon = "Always") ? 3 : 4

	MainGui["ConvertBalloon"].Text := ConvertBalloon := val[(GuiCtrl.Name = "CBRight") ? (Mod(i, l) + 1) : (Mod(l + i - 2, l) + 1)]
	MainGui["ConvertMins"].Enabled := (ConvertBalloon = "Every")
	IniWrite ConvertBalloon, "settings\nm_config.ini", "Settings", "ConvertBalloon"
}

; MISC TAB
; ------------------------
nm_BitterberryFeeder(*)
{
	if !GetRobloxHWND()
	{
		MsgBox "You must have Bee Swarm Simulator open to use this!", "Bitterberry Auto-Feeder", 0x40030 " T20"
		return
	}

	script :=
	(
	'
	#NoTrayIcon
	; Made by @definetlynotray on discord
	#SingleInstance Force
	#Warn VarUnset, Off

	#Include "%A_ScriptDir%\lib"
	#Include "Gdip_All.ahk"
	#Include "Gdip_ImageSearch.ahk"
	#Include "Roblox.ahk"
	#Include "nm_OpenMenu.ahk"
	#Include "nm_InventorySearch.ahk"
	#Include "nowUnix.ahk"

	CoordMode "Mouse", "Screen"
	OnExit(ExitFunc)
	pToken := Gdip_Startup()

	(bitmaps := Map()).CaseSense := 0
	bitmaps["itemmenu"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACcAAAAuAQAAAACD1z1QAAAAAnRSTlMAAHaTzTgAAAB4SURBVHjanc2hDcJQGAbAex9NQCCQyA6CqGMswiaM0lGACSoQDWn6I5A4zNnDiY32aCPbuoujA1rNUIsggqZRrgmGdJAd+qwN2YdDdEiPXUCgy3lGQJ6I8VK1ZoT4cQBjVa2tUAH/uTHwvZbcMWfClBduVK2i9/YB0wgl4MlLHxIAAAAASUVORK5CYII=")
	bitmaps["questlog"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACoAAAAnAQAAAABRJucoAAAAAnRSTlMAAHaTzTgAAACASURBVHjajczBCcJAEEbhl42wuSUVmFjJphRL2dLGEuxAxQIiePCw+MswBRgY+OANMxgUoJG1gZj1Bd0lWeIIkKCrgBqjxzcfjxs4/GcKhiBXVyL7M0WEIZiCJVgDoJPPJUGtcV5ksWMHB6jCWQv0dl46ToxqzJZePHnQw9W4/QAf0C04CGYsYgAAAABJRU5ErkJggg==")
	bitmaps["beemenu"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACsAAAAsAQAAAADUI3zVAAAAAnRSTlMAAHaTzTgAAACaSURBVHjadc5BDgIhDAXQT9U4y1m6G24inkyO4lGaOUm9AW7MzMY6HyQxJjaBFwotxdW3UAEjNhCc+/1z+mXGmgCH22Ti/S5bIRoXSMgtmTASBeOFsx6td/lDIgGIJ8Czl6kVRAguGL4mW9NcC8zJUjRvlCXXZH3kxiUYW+sBgewhRPq3exIwEOhYiZHl/nS3HdIBePQBlfvtDUnsNfflK46tAAAAAElFTkSuQmCC")
	bitmaps["item"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAAMAAAAUAQMAAAByNRXfAAAAA1BMVEXU3dp/aiCuAAAAC0lEQVR42mMgEgAAACgAAU1752oAAAAASUVORK5CYII=")
	bitmaps["bitterberry"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAG8AAAAbCAMAAABFqCGFAAAB11BMVEUbKjUcKzYdLDceLDceLTgfLjkgLzohMDoiMDsjMTwkMj0kMz0lND4mND8oNkApN0EqOEMrOUMsOkQtO0UuPEYvPUcwPkgyQEkzQUo0QUs1Q0w3RU44RU85Rk86SFE8SVM9SlM+S1Q/TFVATVZCT1hDUFlEUVlFUVpGU1xHVFxJVV5KVl9LV19NWWJPW2NRXWVSXmZUYGhVYWhWYWlXYmpXY2tbZm5cZ29daG9eanFibXRibnVkb3ZlcHdoc3ptd35ueX9veoBweoFzfYN0foR1f4V2gIZ4god6hIp7hYt+h41/iY6Aio+FjpSGj5SHkJWKk5iLlJmMlZqNlpqOl5uQmJ2QmZ2Rmp6Sm5+UnKCVnaGZoaWbo6ecpKigp6uhqKyjq66mrbCnrrGnr7Kor7OrsrWss7avtrmwt7myuLu2vL+4v8G5wMK6wMO8wsS+xMa/xcfAxsjBx8nDyMrEyszGzM3HzM7Izc/Jzs/Jz9DK0NHN0tPP1NXQ1dbR1tfS19jV2drX3NzY3N3Z3d7b4ODc4OHe4uLf4+Pg5OTg5eXi5ubj5+fm6urn6+vo7Ovp7ezq7e3r7u7r7+7s8O/t8fDu8fHv8vHw8/Lx9PPx9fTy9fTz9vX09/ZX5XClAAACKElEQVR42u3W61NMYQDH8W9iu7uEhAhJURIphYRci0QiFXKJXAttQnIPXdVWK/3+WHvK6dnZfaY3O443fm9+L34zz2fmzDPnHORt+O/9BS8HJ6mlL2Xys6XJlCVTLbUxepDQJaln9b5ZSXs4J7dsKeZIzB45kvzpRY6XHYLcsiU/Ju+YpOHD8NEdPPDUD8+kL52dwcW9K2kF3cazzqYX8d5Ar9QMQ7qMk/o/JU3WZfnWnx2RVEpWPLSFvJ1FKekVvZIss9v10C9JfXAy0hsswTdu937tx0nepHMgkDCifHPFLLPbn5dQI0k18NpyX05r3ot8nq2sejz+dCVNcwfeDAwq5CW1TzzPZLttNl3CmqA0k0G+or3kd7J7uTRIqqNw7oFJcrwKSbfhvWU2fRfuSw+h1eKxdsjqBeKYT6pz0G4Z7yt0WGbTkys4IFWSPKpwr1rSjzPQbPW+4SYY4U1Dm3V2WyeIHxhOpEpRnoJJnLJ6E3BJ84nwQlS7bTaeHxquwwuLN5XIeRmvVgu1iTJJ09FeB7wys83TNjYXslXR3mg1+Be8XeTe8bt1gbgbga6Msu5wL+lWoG8L62ZkZpt3FeCa/f15VAteLfDJrYkdOFn+NtybS9w9ycw27/tS8A1ZvGXZjTPGGzuYvNfUaM0GX2bVB5mDqgoOFaWkFT+SrLPxVA6VXn5vG+GJl14eG2c99Hrgojz0jhM/4KE3lkK5PPRa4cG/+x/8DdlCsT+3EwaSAAAAAElFTkSuQmCC")
	bitmaps["feed"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAADwAAAAUAQMAAADrzcxqAAAABlBMVEUAAAD3//lCqWtQAAAAAXRSTlMAQObYZgAAAE1JREFUeNqNzbENwCAMRNHfpYxLSo/ACB4pG8SjMkImIAiwRIe46lX3+QtzAcE5wQ1cHeKQHhw10EwFwISK6YAvvCVg7LBamuM5fRGFBk/MFx8u1mbtAAAAAElFTkSuQmCC")
	bitmaps["greensuccess"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAA4AAAALCAYAAABPhbxiAAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAJcEhZcwAADsMAAA7DAcdvqGQAAAAhdEVYdENyZWF0aW9uIFRpbWUAMjAyMzowMzowOCAxNToyMzo1N/c+ABwAAAAdSURBVChTY3T+H/6fgQzABKVJBqMa8YDhr5GBAQBwxAKu5PiUjAAAAA5lWElmTU0AKgAAAAgAAAAAAAAA0lOTAAAAAElFTkSuQmCC")
	#Include "%A_ScriptDir%\nm_image_assets\offset\bitmaps.ahk"
	#Include "%A_ScriptDir%\nm_image_assets\inventory\bitmaps.ahk"
	mutationsArr := [
		{name:"AbilityPct", label:"% Ability Rate", baseName:"Ability", triggers:["rate", "abil", "ity"], rangeMin:1, rangeMax:5, unit:"%"},
		{name:"GatherPct", label:"% Gather Amount", baseName:"Gather", triggers:["gath", "heram"], rangeMin:10, rangeMax:30, unit:"%"},
		{name:"GatherFlat", label:"+ Gather Amount", baseName:"Gather", triggers:["gath", "heram"], rangeMin:2, rangeMax:10, unit:""},
		{name:"ConvertPct", label:"% Convert Amount", baseName:"Convert", triggers:["convert", "vertam"], rangeMin:10, rangeMax:30, unit:"%"},
		{name:"ConvertFlat", label:"+ Convert Amount", baseName:"Convert", triggers:["convert", "vertam"], rangeMin:20, rangeMax:80, unit:""},
		{name:"InstantPct", label:"+ Instant Conversion", baseName:"Instant", triggers:["inst", "antconv"], rangeMin:8, rangeMax:20, unit:"%"},
		{name:"CritPct", label:"+ Critical Chance", baseName:"Crit", triggers:["crit", "chance"], rangeMin:1, rangeMax:3, unit:"%"},
		{name:"AttackPct", label:"% Attack", baseName:"Attack", triggers:["attack", "att", "ack"], rangeMin:5, rangeMax:20, unit:"%"},
		{name:"AttackFlat", label:"+ Attack", baseName:"Attack", triggers:["attack", "att", "ack"], rangeMin:1, rangeMax:2, unit:""},
		{name:"EnergyPct", label:"% Energy", baseName:"Energy", triggers:["energy", "rgy"], rangeMin:10, rangeMax:40, unit:"%"},
		{name:"MovespeedFlat", label:"+ Movement Speed", baseName:"Movespeed", triggers:["movespeed", "speed", "move"], rangeMin:2, rangeMax:6, unit:""}
	]

	if (MsgBox("BITTERBERRY AUTO FEEDER v0.2 by anniespony#8135``nMake sure BEE SLOT TO MUTATE is always visible``nDO NOT MOVE THE SCREEN OR RESIZE WINDOW FROM NOW ON.``nMAKE SURE BEE IS RADIOACTIVE AT ALL TIMES!", "Bitterberry Auto-Feeder v0.2", 0x40001) = "Cancel")
		ExitApp

	bitterberrynos := InputBox("Enter the amount of bitterberry used each time", "How many bitterberry?", "w320 h180 T60").Value
	if IsInteger(bitterberrynos) {
		if (bitterberrynos > 30)
			if (MsgBox("You have entered " bitterberrynos " which is more than 30.``nAre you sure?", "Bitterberry Auto-Feeder v0.2", 0x40034) = "No")
				ExitApp
	} else {
		MsgBox "You must enter a number for Bitterberries!!``nStopping Feeder!", "Bitterberry Auto-Feeder v0.2", 0x40010
		ExitApp
	}

	if (MsgBox("After dismissing this message,``nleft click ONLY once on BEE SLOT", "Bitterberry Auto-Feeder v0.2", 0x40001) = "Cancel")
		ExitApp

	hwnd := GetRobloxHWND()
	ActivateRoblox()
	GetRobloxClientPos(hwnd)
	offsetY := GetYOffset(hwnd, &offsetfail)
	if (offsetfail = 1) {
		MsgBox "Unable to detect in-game GUI offset!``nStopping Feeder!``n``nThere are a few reasons why this can happen, including:``n - Incorrect graphics settings``n - Your `'Experience Language`' is not set to English``n - Something is covering the top of your Roblox window``n``nJoin our Discord server for support and our Knowledge Base post on this topic (Unable to detect in-game GUI offset)!", "WARNING!!", "0x40030"
		ExitApp
	}
	selectedMutations := []
	if FileExist(".\settings\mutations.ini") && IniRead(".\settings\mutations.ini", "mutations", "Mutations", 0) {
		for _, mutation in mutationsArr {
			if !IniRead(".\settings\mutations.ini", "mutations", mutation.name, 0)
				continue
			minValue := ""
			thresholdRaw := IniRead(".\settings\mutations.ini", "mutationThresholds", mutation.name "Min", "")
			if RegExMatch(thresholdRaw, "[-+]?\d+(?:\.\d+)?", &thresholdMatch)
				minValue := thresholdMatch[0] + 0
			selectedMutations.Push({
				name: mutation.name,
				label: mutation.label,
				baseName: mutation.baseName,
				triggers: mutation.triggers,
				rangeMin: mutation.rangeMin,
				rangeMax: mutation.rangeMax,
				unit: mutation.unit,
				minValue: minValue
			})
		}
	}
	ocr_enabled := selectedMutations.Length > 0
	ocr_language := ""
	mutationLogPath := ".\settings\mutation_ocr_log.csv"
	if ocr_enabled {
		for k,v in Map("Windows.Globalization.Language","{9B0252AC-0C27-44F8-B792-9793FB66C63E}", "Windows.Graphics.Imaging.BitmapDecoder","{438CCB26-BCEF-4E95-BAD6-23A822E58D01}", "Windows.Media.Ocr.OcrEngine","{5BFFA85A-3384-3540-9940-699120D428A8}") {
			CreateHString(k, &hString)
			GUID := Buffer(16), DllCall("ole32\CLSIDFromString", "WStr", v, "Ptr", GUID)
			result := DllCall("Combase.dll\RoGetActivationFactory", "Ptr", hString, "Ptr", GUID, "PtrP", &pClass:=0)
			DeleteHString(hString)
			if (result != 0) {
				ocr_enabled := 0
				break
			}
		}
		if !ocr_enabled {
			MsgBox "OCR is disabled. Bitterberry Auto-Feeder will fall back to the normal keep prompt without mutation filtering.", "Bitterberry Auto-Feeder v0.2", 0x40030
		} else {
			list := ocr("ShowAvailableLanguages")
			lang := "en-"
			Loop Parse list, "``n", "``r" {
				if (InStr(A_LoopField, lang) = 1) {
					ocr_language := A_LoopField
					break
				}
			}
			if (ocr_language = "")
				ocr_language := SubStr(list, 1, Max(InStr(list, "``n")-1, 0))
			if (ocr_language = "") {
				ocr_enabled := 0
				MsgBox "No OCR supporting languages are installed on this system. Bitterberry Auto-Feeder will fall back to the normal keep prompt without mutation filtering.", "Bitterberry Auto-Feeder v0.2", 0x40030
			}
		}
	}

	StatusBar := Gui("-Caption +E0x80000 +AlwaysOnTop +ToolWindow -DPIScale")
	StatusBar.Show("NA")
	hbm := CreateDIBSection(windowWidth, windowHeight), hdc := CreateCompatibleDC(), obm := SelectObject(hdc, hbm)
	G := Gdip_GraphicsFromHDC(hdc), Gdip_SetSmoothingMode(G, 2), Gdip_SetInterpolationMode(G, 2)
	Gdip_FillRectangle(G, pBrush := Gdip_BrushCreateSolid(0x60000000), -1, -1, windowWidth+1, windowHeight+1), Gdip_DeleteBrush(pBrush)
	UpdateLayeredWindow(StatusBar.Hwnd, hdc, windowX, windowY, windowWidth, windowHeight)

	KeyWait "LButton", "D" ; Wait for the left mouse button to be pressed down.
	MouseGetPos &beeX, &beeY
	SaveNeonBeeTarget(beeX, beeY, hwnd)
	Gdip_GraphicsClear(G), Gdip_FillRectangle(G, pBrush := Gdip_BrushCreateSolid(0xd0000000), -1, -1, windowWidth+1, 38), Gdip_DeleteBrush(pBrush)
	Gdip_TextToGraphics(G, "Mutating... Right Click or Shift to Stop!", "x0 y0 cffff5f1f Bold Center vCenter s24", "Tahoma", windowWidth, 38)
	UpdateLayeredWindow(StatusBar.Hwnd, hdc, windowX, windowY, windowWidth, 38)
	SelectObject(hdc, obm), DeleteObject(hbm), DeleteDC(hdc), Gdip_DeleteGraphics(G)
	try
	{
		Hotkey "Shift", ExitFunc, "On"
		Hotkey "RButton", ExitFunc, "On"
		Hotkey "F11", ExitFunc, "On"
	}
	Sleep 250
	if !AutoNeonBee(hwnd, offsetY, beeX, beeY, 1)
		ExitApp

	Loop
	{
		if !AutoNeonBee(hwnd, offsetY, beeX, beeY)
			break
		if ((pos := nm_InventorySearch("bitterberry", "down", , , , (A_Index = 1) ? 40 : 4)) = 0)
		{
			MsgBox "You ran out of Bitterberries!", "Bitterberry Auto-Feeder v0.2", 0x40010
			break
		}
		GetRobloxClientPos(hwnd)

		SendEvent "{Click " windowX+pos[1] " " windowY+pos[2] " 0}"
		Send "{Click Down}"
		Sleep 100
		SendEvent "{Click " beeX " " beeY " 0}"
		Sleep 100
		Send "{Click Up}"
		Loop 10
		{
			Sleep 100
			pBMScreen := Gdip_BitmapFromScreen(windowX+(54*windowWidth)//100-300 "|" windowY+offsetY+(46*windowHeight)//100-59 "|250|100")
			if (nm_OCRFindWord(pBMScreen, "Feed", &pos) = 1)
			{
				Gdip_DisposeImage(pBMScreen)
				SendEvent "{Click " windowX+(54*windowWidth)//100-300+SubStr(pos, 1, InStr(pos, ",")-1)+140 " " windowY+offsetY+(46*windowHeight)//100-59+SubStr(pos, InStr(pos, ",")+1)+5 "}" ; Click Number
				Sleep 100
				Loop StrLen(bitterberrynos)
				{
					SendEvent "{Text}" SubStr(bitterberrynos, A_Index, 1)
					Sleep 100
				}
				SendEvent "{Click " windowX+(54*windowWidth)//100-300+SubStr(pos, 1, InStr(pos, ",")-1) " " windowY+offsetY+(46*windowHeight)//100-59+SubStr(pos, InStr(pos, ",")+1) "}" ; Click Feed
				break
			}
			Gdip_DisposeImage(pBMScreen)
			if (A_Index = 10)
				continue 2
		}
		Sleep 750

	pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-295 "|" windowY+offsetY+((4*windowHeight)//10 - 15) "|150|50")
	if (Gdip_ImageSearch(pBMScreen, bitmaps["greensuccess"], , , , , , 20) = 1) {
		matchedMutation := 0
		if (ocr_enabled && selectedMutations.Length)
			matchedMutation := DetectSelectedMutation(selectedMutations, ocr_language)
		if (!ocr_enabled || !selectedMutations.Length || matchedMutation) {
			missingValue := 0
			if IsObject(matchedMutation)
				try missingValue := matchedMutation.missingValue
			if (matchedMutation && missingValue) {
				if PromptUnreadableMutation(matchedMutation.mutationDef, matchedMutation.ocrText, matchedMutation.valueInfo, "Bitterberry Auto-Feeder v0.2") {
					Gdip_DisposeImage(pBMScreen)
					break
				}
				CloseBeeWindow()
				Gdip_DisposeImage(pBMScreen)
				continue
			}
			keepMsg := "SUCCESS!!!!"
			if matchedMutation {
				keepMsg .= "``nDetected Mutation: " matchedMutation.name
				displayValue := ""
				try displayValue := matchedMutation.display
				if (displayValue = "")
					try displayValue := matchedMutation.value
				if (displayValue != "")
					keepMsg .= " (" displayValue ")"
			}
			keepMsg .= "``nKeep this?"
			detectedText := matchedMutation ? ("Matched Selected Mutation``nMutation: " matchedMutation.name . (displayValue != "" ? " (" displayValue ")" : "")) : "Matched Selected Mutation"
			BitterberrySetStatus("Detected", detectedText)
			if (MsgBox(keepMsg, "Bitterberry Auto-Feeder v0.2", 0x40024) = "Yes")
			{
					Gdip_DisposeImage(pBMScreen)
					break
				}
				else
				{
					CloseBeeWindow()
				}
			} else {
				CloseBeeWindow()
			}
		}
		Gdip_DisposeImage(pBMScreen)
	}
	ExitApp

	CloseBeeWindow() {
		global windowX, windowY, windowWidth, offsetY
		ActivateRoblox()
		SendEvent "{Click " windowX + (windowWidth//2 - 132) " " windowY + offsetY + ((4*windowHeight)//10 - 150) "}" ; Close Bee
	}
	SaveNeonBeeTarget(screenX, screenY, hwndRoblox := 0) {
		global windowX, windowY
		if !hwndRoblox
			hwndRoblox := GetRobloxHWND()
		if !hwndRoblox
			return 0
		GetRobloxClientPos(hwndRoblox)
		relX := Round(screenX - windowX)
		relY := Round(screenY - windowY)
		IniWrite(relX, ".\settings\mutations.ini", "neon", "beeX")
		IniWrite(relY, ".\settings\mutations.ini", "neon", "beeY")
		IniWrite(0, ".\settings\mutations.ini", "neon", "lastFed")
		IniWrite(0, ".\settings\mutations.ini", "neon", "expiresAt")
		return 1
	}
	AutoNeonBee(hwndRoblox, offsetY, beeX, beeY, force := 0) {
		static neonExpiresAt := 0
		global windowX, windowY, windowWidth, windowHeight
		if !force {
			expiresAt := Max(neonExpiresAt, IniRead(".\settings\mutations.ini", "neon", "expiresAt", 0) + 0)
			if (expiresAt && nowUnix() < expiresAt)
				return 1
		}
		if ((pos := nm_InventorySearch("neonberry", "down", , , , 40)) = 0) {
			MsgBox "You ran out of Neonberries!", "Bitterberry Auto-Feeder v0.2", 0x40010
			return 0
		}
		ActivateRoblox()
		GetRobloxClientPos(hwndRoblox)
		SendEvent "{Click " windowX+pos[1] " " windowY+pos[2] " 0}"
		Send "{Click Down}"
		Sleep 100
		SendEvent "{Click " beeX " " beeY " 0}"
		Sleep 100
		Send "{Click Up}"
		Loop 10 {
			Sleep 100
			pBMScreen := Gdip_BitmapFromScreen(windowX+(54*windowWidth)//100-300 "|" windowY+offsetY+(46*windowHeight)//100-59 "|250|100")
			if (nm_OCRFindWord(pBMScreen, "Feed", &feedPos) = 1) {
				Gdip_DisposeImage(pBMScreen)
				SendEvent "{Click " windowX+(54*windowWidth)//100-300+SubStr(feedPos, 1, InStr(feedPos, ",")-1)+140 " " windowY+offsetY+(46*windowHeight)//100-59+SubStr(feedPos, InStr(feedPos, ",")+1)+5 "}"
				Sleep 100
				SendEvent "{Text}1"
				Sleep 100
				SendEvent "{Click " windowX+(54*windowWidth)//100-300+SubStr(feedPos, 1, InStr(feedPos, ",")-1) " " windowY+offsetY+(46*windowHeight)//100-59+SubStr(feedPos, InStr(feedPos, ",")+1) "}"
				fedAt := nowUnix()
				neonExpiresAt := fedAt + 640
				IniWrite(fedAt, ".\settings\mutations.ini", "neon", "lastFed")
				IniWrite(neonExpiresAt, ".\settings\mutations.ini", "neon", "expiresAt")
				Sleep 750
				return 1
			}
			Gdip_DisposeImage(pBMScreen)
		}
		MsgBox "Failed to feed a Neonberry to the selected bee slot.", "Bitterberry Auto-Feeder v0.2", 0x40030
		return 0
	}

	DetectSelectedMutation(selectedMutations, ocr_language) {
		global windowX, windowY, windowWidth, windowHeight, offsetY, mutationLogPath
		mutationLeft := windowX + Round(0.5 * windowWidth - 320)
		mutationTop := windowY + offsetY + Round(0.4 * windowHeight + 17)
		pBitmap := Gdip_BitmapFromScreen(mutationLeft "|" mutationTop "|210|90")
		pEffect := Gdip_CreateEffect(5, -60, 30)
		Gdip_BitmapApplyEffect(pBitmap, pEffect)
		Gdip_DisposeEffect(pEffect)
		hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
		pIRandomAccessStream := HBitmapToRandomAccessStream(hBitmap)
		rawText := ocr(pIRandomAccessStream, ocr_language)
		text := NormalizeMutationText(rawText)
		matchText := BuildMutationMatchText(text)
		Gdip_DisposeImage(pBitmap)
		valueInfo := ReadBestMutationValue(mutationLeft, mutationTop, ocr_language, rawText)
		logDecision := "no_trigger_match"
		candidateMutation := 0
		for _, mutation in selectedMutations {
			triggerMatched := 0
			for _, trigger in mutation.triggers
				if InStr(matchText, StrLower(trigger)) {
					triggerMatched := 1
					break
				}
			if !triggerMatched
				continue
			candidateMutation := {
				name: mutation.label,
				minValue: mutation.minValue,
				mutationDef: mutation
			}
			if (valueInfo.value = "") {
				candidateMutation := {
					name: mutation.label,
					minValue: mutation.minValue,
					missingValue: 1,
					mutationDef: mutation,
					ocrText: text,
					valueInfo: valueInfo
				}
				logDecision := "missing_value"
				LogMutationRead("Bitterberry", rawText " | ValueOCR=" valueInfo.raw, text " | ValueText=" valueInfo.cleaned, FormatMutationLogValue(mutation, valueInfo), logDecision, selectedMutations, candidateMutation)
				return candidateMutation
			}
			resolvedValue := ResolveMutationValue(mutation, valueInfo)
			if !resolvedValue.valid {
				logDecision := MutationValueAmbiguous(mutation, valueInfo.value) && !valueInfo.hasPercent ? "ambiguous_value" : "out_of_range"
				continue
			}
			if ((mutation.minValue != "") && (resolvedValue.value < mutation.minValue)) {
				logDecision := "below_threshold"
				continue
			}
			candidateMutation := {
				name: mutation.label,
				value: resolvedValue.value,
				display: resolvedValue.display,
				minValue: mutation.minValue,
				raw: text,
				mutationDef: mutation
			}
			logDecision := "matched"
			LogMutationRead("Bitterberry", rawText " | ValueOCR=" valueInfo.raw, text " | ValueText=" valueInfo.cleaned, FormatMutationLogValue(mutation, valueInfo), logDecision, selectedMutations, candidateMutation)
			return candidateMutation
		}
		logMutation := 0
		if IsObject(candidateMutation)
			try logMutation := candidateMutation.mutationDef
		LogMutationRead("Bitterberry", rawText " | ValueOCR=" valueInfo.raw, text " | ValueText=" valueInfo.cleaned, FormatMutationLogValue(logMutation, valueInfo), logDecision, selectedMutations, candidateMutation)
		return 0
	}

	NormalizeMutationText(rawText) {
		text := RegExReplace(rawText, "i)mutation", " ")
		text := RegExReplace(text, "[\r\n]+", " ")
		text := RegExReplace(text, "\s+", " ")
		return Trim(text)
	}
	BuildMutationMatchText(text) {
		return StrLower(RegExReplace(text, "[^A-Za-z]", ""))
	}
	ReadBestMutationValue(mutationLeft, mutationTop, ocr_language, fullText := "") {
		bestInfo := {raw: "", cleaned: "", value: "", display: "", hasPercent: 0}
		for _, rect in [[2, 39, 112, 34], [-8, 34, 128, 40], [-14, 30, 146, 46], [0, 36, 120, 38]] {
			info := ReadMutationValueAt(mutationLeft + rect[1], mutationTop + rect[2], rect[3], rect[4], ocr_language, fullText)
			if (bestInfo.raw = "" && (info.raw != "" || info.cleaned != ""))
				bestInfo := info
			if (info.value != "")
				return info
		}
		Sleep 80
		for _, rect in [[-8, 34, 128, 40], [-14, 30, 146, 46]] {
			info := ReadMutationValueAt(mutationLeft + rect[1], mutationTop + rect[2], rect[3], rect[4], ocr_language, fullText)
			if (bestInfo.raw = "" && (info.raw != "" || info.cleaned != ""))
				bestInfo := info
			if (info.value != "")
				return info
		}
		if (fullText != "") {
			info := ExtractMutationValue(fullText, fullText)
			if (info.value != "")
				return info
			if (bestInfo.raw = "" && (info.raw != "" || info.cleaned != ""))
				bestInfo := info
		}
		return bestInfo
	}
	ReadMutationValueAt(left, top, width, height, ocr_language, fullText := "") {
		valueBitmap := Gdip_BitmapFromScreen(left "|" top "|" width "|" height)
		valueEffect := Gdip_CreateEffect(5, -60, 30)
		Gdip_BitmapApplyEffect(valueBitmap, valueEffect)
		Gdip_DisposeEffect(valueEffect)
		valueHBitmap := Gdip_CreateHBITMAPFromBitmap(valueBitmap)
		valueStream := HBitmapToRandomAccessStream(valueHBitmap)
		valueRawText := ocr(valueStream, ocr_language)
		Gdip_DisposeImage(valueBitmap)
		return ExtractMutationValue(valueRawText, fullText)
	}
	ExtractMutationValue(rawText, fullText := "") {
		valueText := Trim(rawText)
		valueText := RegExReplace(valueText, "[^\d\+\-\.\%]", "")
		valueText := RegExReplace(valueText, "\s+")
		value := ""
		display := ""
		if (!RegExMatch(valueText, "[\+\-]?\d+(?:\.\d+)?", &valueMatch) && fullText != "") {
			fallbackText := RegExReplace(fullText, "[^\d\+\-\.\%]", "")
			fallbackText := RegExReplace(fallbackText, "\s+")
			if RegExMatch(fallbackText, "[\+\-]?\d+(?:\.\d+)?", &valueMatch)
				valueText := fallbackText
		}
		if RegExMatch(valueText, "[\+\-]?\d+(?:\.\d+)?", &valueMatch) {
			display := valueMatch[0]
			value := valueMatch[0] + 0
			if (SubStr(display, 1, 1) != "+" && SubStr(display, 1, 1) != "-")
				display := "+" display
			if (InStr(valueText, "%") || InStr(fullText, "%"))
				display .= "%"
		}
		return {
			raw: rawText,
			cleaned: valueText,
			value: value,
			display: display,
			hasPercent: (InStr(valueText, "%") || InStr(fullText, "%")) ? 1 : 0
		}
	}
	FormatMutationLogValue(mutation, valueInfo) {
		if !IsObject(mutation) {
			if IsObject(valueInfo)
				try return valueInfo.cleaned
			return ""
		}
		display := FormatMutationValueDisplay(mutation, valueInfo)
		if (display != "")
			return display
		if IsObject(valueInfo)
			try return valueInfo.cleaned
		return ""
	}
	FormatMutationValueDisplay(mutation, valueInfo) {
		resolvedValue := ResolveMutationValue(mutation, valueInfo)
		return resolvedValue.valid ? resolvedValue.display : ""
	}
	ResolveMutationValue(mutation, valueInfo) {
		value := ""
		display := ""
		hasPercent := 0
		if IsObject(valueInfo) {
			try value := valueInfo.value
			try display := valueInfo.display
			try hasPercent := valueInfo.hasPercent
		}
		if (value = "")
			return {valid: 0, value: "", display: ""}
		if (display = "")
			display := "" value
		if (SubStr(display, 1, 1) != "+" && SubStr(display, 1, 1) != "-")
			display := "+" display
		if !IsObject(mutation)
			return {valid: 1, value: value, display: display}
		if (value < mutation.rangeMin || value > mutation.rangeMax)
			return {valid: 0, value: value, display: ""}
		ambiguous := MutationValueAmbiguous(mutation, value)
		if (hasPercent && mutation.unit != "%")
			return {valid: 0, value: value, display: ""}
		if (!hasPercent && ambiguous)
			return {valid: 0, value: value, display: ""}
		if (mutation.unit = "%" && !InStr(display, "%"))
			display .= "%"
		if (mutation.unit = "" && InStr(display, "%"))
			display := StrReplace(display, "%")
		return {valid: 1, value: value, display: display}
	}
	MutationValueAmbiguous(mutation, value) {
		if !IsObject(mutation)
			return 0
		switch mutation.name {
			case "GatherPct", "GatherFlat":
				return (value = 10)
			case "ConvertPct", "ConvertFlat":
				return (value >= 20 && value <= 30)
		}
		return 0
	}
	DescribeMutationForPrompt(mutation) {
		if IsObject(mutation) {
			try return mutation.baseName
			try return mutation.label
		}
		return ""
	}
	BitterberrySetStatus(newState, details) {
		statusText := "[" A_MM "/" A_DD "][" A_Hour ":" A_Min ":" A_Sec "] " newState ": Bitterberry Auto-Feeder" . Chr(10) . details
		DetectHiddenWindows 1
		if WinExist("Status.ahk ahk_class AutoHotkey")
			try SendMessage 0xC2, 0, StrPtr(statusText)
		DetectHiddenWindows 0
	}
	PromptUnreadableMutation(mutation, normalizedText, valueInfo, title) {
		mutationName := DescribeMutationForPrompt(mutation)
		valueRawText := ""
		if IsObject(valueInfo)
			try valueRawText := NormalizeMutationText(valueInfo.raw)
		notify := "Unreadable Mutation Value"
		if (mutationName != "")
			notify .= "``nMutation: " mutationName
		if (normalizedText != "")
			notify .= "``nMutation OCR: " normalizedText
		if (valueRawText != "")
			notify .= "``nValue OCR: " valueRawText
		BitterberrySetStatus("Warning", notify)
		msg := "Detected selected mutation type: " mutationName ".``nThe value could not be read after OCR retries.``nKeep this?"
		if (normalizedText != "")
			msg .= "``n``nMutation OCR: " normalizedText
		if (valueRawText != "")
			msg .= "``nValue OCR: " valueRawText
		return (MsgBox(msg, title, 0x40024) = "Yes")
	}

	LogMutationRead(source, rawText, normalizedText, parsedValue, decision, selectedMutations, candidateMutation := 0) {
		global mutationLogPath
		newline := Chr(13) . Chr(10)
		if !DirExist(".\settings")
			DirCreate(".\settings")
		if !FileExist(mutationLogPath) {
			header := "Timestamp,Source,RawOCR,NormalizedText,ParsedValue,Decision,"
				. "CandidateMutation,MinValue,SelectedFilters"
			FileAppend(header . newline, mutationLogPath, "UTF-8")
		}
		candidateName := ""
		minValue := ""
		if IsObject(candidateMutation) {
			try candidateName := candidateMutation.name
			try minValue := candidateMutation.minValue
		}
		line := LogSanitize(FormatTime(A_Now, "yyyy-MM-dd HH:mm:ss")) ","
			. LogSanitize(source) ","
			. LogSanitize(rawText) ","
			. LogSanitize(normalizedText) ","
			. LogSanitize(parsedValue) ","
			. LogSanitize(decision) ","
			. LogSanitize(candidateName) ","
			. LogSanitize(minValue) ","
			. LogSanitize(FormatMutationFilters(selectedMutations))
		FileAppend(line . newline, mutationLogPath, "UTF-8")
	}

	FormatMutationFilters(selectedMutations) {
		filterText := ""
		for _, mutation in selectedMutations {
			if (filterText != "")
				filterText .= "; "
			filterText .= mutation.label
			if (mutation.minValue != "")
				filterText .= ">=" mutation.minValue
		}
		return filterText
	}

	LogSanitize(value) {
		cr := Chr(13)
		lf := Chr(10)
		value := "" value
		value := StrReplace(value, cr . lf, " <NL> ")
		value := StrReplace(value, lf, " <NL> ")
		value := StrReplace(value, cr, " <NL> ")
		value := StrReplace(value, ",", ";")
		return value
	}

	HBitmapToRandomAccessStream(hBitmap) {
		static IID_IRandomAccessStream := "{905A0FE1-BC53-11DF-8C49-001E4FC686DA}"
				, IID_IPicture            := "{7BF80980-BF32-101A-8BBB-00AA00300CAB}"
				, PICTYPE_BITMAP := 1
				, BSOS_DEFAULT   := 0
				, sz := 8 + A_PtrSize * 2

		DllCall("Ole32\CreateStreamOnHGlobal", "Ptr", 0, "UInt", true, "PtrP", &pIStream:=0, "UInt")

		PICTDESC := Buffer(sz, 0)
		NumPut("uint", sz
			, "uint", PICTYPE_BITMAP
			, "ptr", hBitmap, PICTDESC)

		riid := CLSIDFromString(IID_IPicture)
		DllCall("OleAut32\OleCreatePictureIndirect", "Ptr", PICTDESC, "Ptr", riid, "UInt", false, "PtrP", &pIPicture:=0, "UInt")
		ComCall(15, pIPicture, "Ptr", pIStream, "UInt", true, "UIntP", &size:=0, "UInt")
		riid := CLSIDFromString(IID_IRandomAccessStream)
		DllCall("ShCore\CreateRandomAccessStreamOverStream", "Ptr", pIStream, "UInt", BSOS_DEFAULT, "Ptr", riid, "PtrP", &pIRandomAccessStream:=0, "UInt")
		ObjRelease(pIPicture)
		ObjRelease(pIStream)
		Return pIRandomAccessStream
	}

	CLSIDFromString(IID, &CLSID?) {
		CLSID := Buffer(16)
		if res := DllCall("ole32\CLSIDFromString", "WStr", IID, "Ptr", CLSID, "UInt")
			throw Error("CLSIDFromString failed. Error: " . Format("{:#x}", res))
		Return CLSID
	}

	ocr(file, lang := "FirstFromAvailableLanguages")
	{
		static OcrEngineStatics, OcrEngine, MaxDimension, LanguageFactory, Language, CurrentLanguage:="", BitmapDecoderStatics, GlobalizationPreferencesStatics
		if !IsSet(OcrEngineStatics)
		{
			CreateClass("Windows.Globalization.Language", ILanguageFactory := "{9B0252AC-0C27-44F8-B792-9793FB66C63E}", &LanguageFactory)
			CreateClass("Windows.Graphics.Imaging.BitmapDecoder", IBitmapDecoderStatics := "{438CCB26-BCEF-4E95-BAD6-23A822E58D01}", &BitmapDecoderStatics)
			CreateClass("Windows.Media.Ocr.OcrEngine", IOcrEngineStatics := "{5BFFA85A-3384-3540-9940-699120D428A8}", &OcrEngineStatics)
			ComCall(6, OcrEngineStatics, "uint*", &MaxDimension:=0)
		}
		text := ""
		if (file = "ShowAvailableLanguages")
		{
			if !IsSet(GlobalizationPreferencesStatics)
				CreateClass("Windows.System.UserProfile.GlobalizationPreferences", IGlobalizationPreferencesStatics := "{01BF4326-ED37-4E96-B0E9-C1340D1EA158}", &GlobalizationPreferencesStatics)
			ComCall(9, GlobalizationPreferencesStatics, "ptr*", &LanguageList:=0)
			ComCall(7, LanguageList, "int*", &count:=0)
			loop count
			{
				ComCall(6, LanguageList, "int", A_Index-1, "ptr*", &hString:=0)
				ComCall(6, LanguageFactory, "ptr", hString, "ptr*", &LanguageTest:=0)
				ComCall(8, OcrEngineStatics, "ptr", LanguageTest, "int*", &bool:=0)
				if (bool = 1)
				{
					ComCall(6, LanguageTest, "ptr*", &hText:=0)
					b := DllCall("Combase.dll\WindowsGetStringRawBuffer", "ptr", hText, "uint*", &length:=0, "ptr")
					text .= StrGet(b, "UTF-16") "``n"
				}
				ObjRelease(LanguageTest)
			}
			ObjRelease(LanguageList)
			return text
		}
		if (lang != CurrentLanguage) or (lang = "FirstFromAvailableLanguages")
		{
			if IsSet(OcrEngine)
			{
				ObjRelease(OcrEngine)
				if (CurrentLanguage != "FirstFromAvailableLanguages")
					ObjRelease(Language)
			}
			if (lang = "FirstFromAvailableLanguages")
				ComCall(10, OcrEngineStatics, "ptr*", &OcrEngine:=0)
			else
			{
				CreateHString(lang, &hString)
				ComCall(6, LanguageFactory, "ptr", hString, "ptr*", &Language:=0)
				DeleteHString(hString)
				ComCall(9, OcrEngineStatics, "ptr", Language, "ptr*", &OcrEngine:=0)
			}
			if (OcrEngine = 0)
			{
				msgbox "Can not use OCR language " lang ". Please install the language pack."
				ExitApp
			}
			CurrentLanguage := lang
		}
		IRandomAccessStream := file
		ComCall(14, BitmapDecoderStatics, "ptr", IRandomAccessStream, "ptr*", &BitmapDecoder:=0)
		WaitForAsync(&BitmapDecoder)
		BitmapFrame := ComObjQuery(BitmapDecoder, IBitmapFrame := "{72A49A1C-8081-438D-91BC-94ECFC8185C6}")
		ComCall(12, BitmapFrame, "uint*", &width:=0)
		ComCall(13, BitmapFrame, "uint*", &height:=0)
		if (width > MaxDimension) or (height > MaxDimension)
		{
			msgbox "Image is to big - " width "x" height ".``nIt should be maximum - " MaxDimension " pixels"
			ExitApp
		}
		BitmapFrameWithSoftwareBitmap := ComObjQuery(BitmapDecoder, IBitmapFrameWithSoftwareBitmap := "{FE287C9A-420C-4963-87AD-691436E08383}")
		ComCall(6, BitmapFrameWithSoftwareBitmap, "ptr*", &SoftwareBitmap:=0)
		WaitForAsync(&SoftwareBitmap)
		ComCall(6, OcrEngine, "ptr", SoftwareBitmap, "ptr*", &OcrResult:=0)
		WaitForAsync(&OcrResult)
		ComCall(6, OcrResult, "ptr*", &LinesList:=0)
		ComCall(7, LinesList, "int*", &count:=0)
		loop count
		{
			ComCall(6, LinesList, "int", A_Index-1, "ptr*", &OcrLine:=0)
			ComCall(7, OcrLine, "ptr*", &hText:=0)
			buf := DllCall("Combase.dll\WindowsGetStringRawBuffer", "ptr", hText, "uint*", &length:=0, "ptr")
			text .= StrGet(buf, "UTF-16") "``n"
			ObjRelease(OcrLine)
		}
		Close := ComObjQuery(IRandomAccessStream, IClosable := "{30D5A829-7FA4-4026-83BB-D75BAE4EA99E}")
		ComCall(6, Close)
		Close := ComObjQuery(SoftwareBitmap, IClosable := "{30D5A829-7FA4-4026-83BB-D75BAE4EA99E}")
		ComCall(6, Close)
		ObjRelease(IRandomAccessStream)
		ObjRelease(BitmapDecoder)
		ObjRelease(SoftwareBitmap)
		ObjRelease(OcrResult)
		ObjRelease(LinesList)
		return text
	}

	CreateClass(str, interface, &Class)
	{
		CreateHString(str, &hString)
		GUID := CLSIDFromString(interface)
		result := DllCall("Combase.dll\RoGetActivationFactory", "ptr", hString, "ptr", GUID, "ptr*", &Class:=0)
		if (result != 0)
		{
			if (result = 0x80004002)
				msgbox "No such interface supported"
			else if (result = 0x80040154)
				msgbox "Class not registered"
			else
				msgbox "error: " result
		}
		DeleteHString(hString)
	}

	CreateHString(str, &hString)
	{
		DllCall("Combase.dll\WindowsCreateString", "wstr", str, "uint", StrLen(str), "ptr*", &hString:=0)
	}

	DeleteHString(hString)
	{
		DllCall("Combase.dll\WindowsDeleteString", "ptr", hString)
	}

	WaitForAsync(&Object)
	{
		AsyncInfo := ComObjQuery(Object, IAsyncInfo := "{00000036-0000-0000-C000-000000000046}")
		loop
		{
			ComCall(7, AsyncInfo, "uint*", &status:=0)   ; IAsyncInfo.Status
			if (status != 0)
			{
				if (status != 1)
				{
					ComCall(8, AsyncInfo, "uint*", &ErrorCode:=0)   ; IAsyncInfo.ErrorCode
					msgbox "AsyncInfo status error: " ErrorCode
					ExitApp
				}
				break
			}
			sleep 10
		}
		ComCall(8, Object, "ptr*", &ObjectResult:=0)   ; GetResults
		ObjRelease(Object)
		Object := ObjectResult
	}

	ExitFunc(*)
	{
		try StatusBar.Destroy()
		try Gdip_Shutdown(pToken)
		ExitApp
	}
	'
	)

	shell := ComObject("WScript.Shell")
	exec := shell.Exec('"' exe_path64 '" /script /force *')
	exec.StdIn.Write(script), exec.StdIn.Close()
}
nm_BasicEggHatcher(*)
{
	if !GetRobloxHWND()
	{
		MsgBox "You must have Bee Swarm Simulator open to use this!", "Basic Bee Replacement Program", 0x40030 " T20"
		return
	}

	script :=
	(
	'
	#NoTrayIcon
	#SingleInstance Force
  #Warn VarUnset, Off

	#Include "%A_ScriptDir%\lib"
	#Include "data\InventoryQueries.ahk"
	#Include "Gdip_All.ahk"
	#Include "Gdip_ImageSearch.ahk"
	#Include "Roblox.ahk"
	#Include "nm_OpenMenu.ahk"
	#Include "OCRInit.ahk"
	#Include "nm_InventorySearch.ahk"

	CoordMode "Mouse", "Screen"
	OnExit(ExitFunc)
	pToken := Gdip_Startup()
	if !(OCREngine := OCRInit())
		ExitApp

	bitmaps := Map()
	bitmaps["itemmenu"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACcAAAAuAQAAAACD1z1QAAAAAnRSTlMAAHaTzTgAAAB4SURBVHjanc2hDcJQGAbAex9NQCCQyA6CqGMswiaM0lGACSoQDWn6I5A4zNnDiY32aCPbuoujA1rNUIsggqZRrgmGdJAd+qwN2YdDdEiPXUCgy3lGQJ6I8VK1ZoT4cQBjVa2tUAH/uTHwvZbcMWfClBduVK2i9/YB0wgl4MlLHxIAAAAASUVORK5CYII=")
	bitmaps["questlog"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACoAAAAnAQAAAABRJucoAAAAAnRSTlMAAHaTzTgAAACASURBVHjajczBCcJAEEbhl42wuSUVmFjJphRL2dLGEuxAxQIiePCw+MswBRgY+OANMxgUoJG1gZj1Bd0lWeIIkKCrgBqjxzcfjxs4/GcKhiBXVyL7M0WEIZiCJVgDoJPPJUGtcV5ksWMHB6jCWQv0dl46ToxqzJZePHnQw9W4/QAf0C04CGYsYgAAAABJRU5ErkJggg==")
	bitmaps["beemenu"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACsAAAAsAQAAAADUI3zVAAAAAnRSTlMAAHaTzTgAAACaSURBVHjadc5BDgIhDAXQT9U4y1m6G24inkyO4lGaOUm9AW7MzMY6HyQxJjaBFwotxdW3UAEjNhCc+/1z+mXGmgCH22Ti/S5bIRoXSMgtmTASBeOFsx6td/lDIgGIJ8Czl6kVRAguGL4mW9NcC8zJUjRvlCXXZH3kxiUYW+sBgewhRPq3exIwEOhYiZHl/nS3HdIBePQBlfvtDUnsNfflK46tAAAAAElFTkSuQmCC")
	bitmaps["item"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAAMAAAAUAQMAAAByNRXfAAAAA1BMVEXU3dp/aiCuAAAAC0lEQVR42mMgEgAAACgAAU1752oAAAAASUVORK5CYII=")
	#Include "%A_ScriptDir%\nm_image_assets\offset\bitmaps.ahk"
	common := Gdip_CreateBitmap(1,4), G := Gdip_GraphicsFromImage(common), Gdip_GraphicsClear(G,0xffae792f), Gdip_DeleteGraphics(G)
	mythic := Gdip_CreateBitmap(2,2), G := Gdip_GraphicsFromImage(mythic), Gdip_GraphicsClear(G,0xffbda4ff), Gdip_DeleteGraphics(G)
	bitmaps["giftedstar"] := Gdip_CreateBitmap(8,8), G := Gdip_GraphicsFromImage(bitmaps["giftedstar"]), Gdip_GraphicsClear(G,0xffffac33), Gdip_DeleteGraphics(G)
	if (MsgBox("WELCOME TO THE BASIC BEE REPLACEMENT PROGRAM!!!!!``nMade by anniespony#8135``n``nMake sure BEE SLOT TO CHANGE is always visible``nDO NOT MOVE THE SCREEN OR RESIZE WINDOW FROM NOW ON.``nMAKE SURE AUTO-JELLY IS DISABLED!!", "Basic Bee Replacement Program", 0x40001) = "Cancel")
		ExitApp

	if (MsgBox("After dismissing this message,``nleft click ONLY once on BEE SLOT", "Basic Bee Replacement Program", 0x40001) = "Cancel")
		ExitApp
	hwnd := GetRobloxHWND()
	ActivateRoblox()
	GetRobloxClientPos(hwnd)
	offsetY := GetYOffset(hwnd, &offsetfail)
	if (offsetfail = 1) {
		MsgBox "Unable to detect in-game GUI offset!``nStopping Hatcher!``n``nThere are a few reasons why this can happen, including:``n - Incorrect graphics settings``n - Your `'Experience Language`' is not set to English``n - Something is covering the top of your Roblox window``n``nJoin our Discord server for support and our Knowledge Base post on this topic (Unable to detect in-game GUI offset)!", "WARNING!!", 0x40030
		ExitApp
	}
	StatusBar := Gui("-Caption +E0x80000 +AlwaysOnTop +ToolWindow -DPIScale")
	StatusBar.Show("NA")
	hbm := CreateDIBSection(windowWidth, windowHeight), hdc := CreateCompatibleDC(), obm := SelectObject(hdc, hbm)
	G := Gdip_GraphicsFromHDC(hdc), Gdip_SetSmoothingMode(G, 2), Gdip_SetInterpolationMode(G, 2)
	Gdip_FillRectangle(G, pBrush := Gdip_BrushCreateSolid(0x60000000), -1, -1, windowWidth+1, windowHeight+1), Gdip_DeleteBrush(pBrush)
	UpdateLayeredWindow(StatusBar.Hwnd, hdc, windowX, windowY, windowWidth, windowHeight)
	KeyWait "LButton", "D" ; Wait for the left mouse button to be pressed down.
	MouseGetPos &beeX, &beeY
	Gdip_GraphicsClear(G), Gdip_FillRectangle(G, pBrush := Gdip_BrushCreateSolid(0xd0000000), -1, -1, windowWidth+1, 38), Gdip_DeleteBrush(pBrush)
	Gdip_TextToGraphics(G, "Hatching... Right Click or Shift to Stop!", "x0 y0 cffff5f1f Bold Center vCenter s24", "Tahoma", windowWidth, 38)
	UpdateLayeredWindow(StatusBar.Hwnd, hdc, windowX, windowY, windowWidth, 38)
	SelectObject(hdc, obm), DeleteObject(hbm), DeleteDC(hdc), Gdip_DeleteGraphics(G)
	Hotkey "Shift", ExitFunc, "On"
	Hotkey "RButton", ExitFunc, "On"
	Hotkey "F11", ExitFunc, "On"
	Sleep 250
	rj := 0
	Loop
	{
		if YesButton() {
			sleep 750
			if detect(&rj)
				break
			continue
		}
		if ((pos := (A_Index = 1) ? nm_InventorySearch("basicegg", "up", , , , 70) : (rj = 1) ? nm_InventorySearch("royaljelly", "down", , , 0, 7) : nm_InventorySearch("basicegg", "up", , , 0, 7)) = 0)
		{
			MsgBox "You ran out of " ((rj = 1) ? "Royal Jellies!" : "Basic Eggs!"), "Basic Bee Replacement Program", 0x40010
			break
		}
		GetRobloxClientPos(hwnd)
		SendEvent "{Click " windowX+pos[1] " " windowY+pos[2] " 0}"
		Send "{Click Down}"
		Sleep 100
		SendEvent "{Click " beeX " " beeY " 0}"
		Sleep 100
		Send "{Click Up}"
		Loop 10
		{
			Sleep 100
			if YesButton()
				break
			if (A_Index = 10)
			{
				rj := 1
				continue 2
			}
		}
		Sleep 750
		if detect(&rj)=1
			break
		sleep 100
	}
	detect(&rj) {
		rj := 0
		pBMScreen := Gdip_BitmapFromScreen(windowX+(windowWidth//2)-155 "|" windowY+(((4*windowHeight)//10) - 135) "|310|205")
		if (Gdip_ImageSearch(pBMScreen, mythic, , , , , , 2) = 1) { ; Mythic Hatched
			if (MsgBox("MYTHIC!!!!``nKeep this?", "Basic Bee Replacement Program", 0x40024) = "Yes")
			{
				Gdip_DisposeImage(pBMScreen)
				return 1
			}
		}
		else if (Gdip_ImageSearch(pBMScreen, common, , , , , , 2) = 1) { ; check if common
			rj := 1
			if (Gdip_ImageSearch(pBMScreen, bitmaps["giftedstar"], , , , , , 5) = 1) { ; If gifted is hatched, stop
				MsgBox "SUCCESS!!!!", "Basic Bee Replacement Program", 0x40020
				Gdip_DisposeImage(pBMScreen)
				return 1
			}
		}
		else if (Gdip_ImageSearch(pBMScreen, bitmaps["giftedstar"], , , , , , 5) = 1) { ; Non-Basic Gifted Hatched
			if (MsgBox("GIFTED!!!!``nKeep this?", "Basic Bee Replacement Program", 0x40024) = "Yes")
			{
				Gdip_DisposeImage(pBMScreen)
				return 1
			}
		}
		Gdip_DisposeImage(pBMScreen)
		return 0
	}
	YesButton(){
		pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-250 "|" windowY+windowHeight//2-52 "|500|150")
		try result := OCREngine.ReadFromGpBitmap(pBMScreen)
		catch {
			return 0
		} else {
			for word in result.Words {
				if word.Text = "Yes" {
					SendEvent "{Click " windowX+windowWidth//2-250+word.X " " windowY+windowHeight//2-52+word.Y "}"
					return 1
				}
			}
		} finally {
			Gdip_DisposeImage(pBMScreen)
		}
		return 0
	}
	ExitApp

	ExitFunc(*)
	{
		try Gdip_DisposeImage(common), Gdip_DisposeImage(mythic), Gdip_DisposeImage(bitmaps["giftedstar"])
		try StatusBar.Destroy()
		try Gdip_Shutdown(pToken)
		ExitApp
	}
	'
	)

	shell := ComObject("WScript.Shell")
	exec := shell.Exec('"' exe_path64 '" /script /force *')
	exec.StdIn.Write(script), exec.StdIn.Close()
}
nm_GenerateBeeList(*)
{
	global bitmaps
	static bees := ["basic"
		,"bomber","brave","bumble","cool","hasty","looker","rad","rascal","stubborn"
		,"bubble","bucko","commander","demo","exhausted","fire","frosty","honey","rage","riley","shocked"
		,"baby","carpenter","demon","diamond","lion","music","ninja","shy"
		,"buoyant","fuzzy","precise","spicy","tadpole","vector"
		,"bear","cobalt","crimson","digital","festive","gummy","photon","puppy","tabby","vicious","windy"]

	if !GetRobloxHWND()
	{
		MsgBox "You must have Bee Swarm Simulator open to use this!", "Export Bee List", 0x40030 " T20"
		return
	}

	; initialise object to fill
	bee_data := Map()

	; open menu
	ActivateRoblox()
	hwnd := GetRobloxHWND()
	offsetY := GetYOffset(hwnd)
	GetRobloxClientPos(hwnd)
	nm_OpenMenu()
	nm_OpenMenu("beemenu")
	MouseMove windowX+30, windowY+offsetY+200, 5

	; obtain lower bound of search
	pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY+offsetY+150 "|306|" windowHeight-offsetY-150)
	local pBMWhite, pBMRed, pBMBlue
	lb := 450
	for k,v in Map("white",0xffc4c8cb, "red",0xffc7403c, "blue",0xff4d87ca)
	{
		pBM%k% := Gdip_CreateBitmap(6, 2), G := Gdip_GraphicsFromImage(pBM%k%), Gdip_GraphicsClear(G, v), Gdip_DeleteGraphics(G)
		if (Gdip_ImageSearch(pBMScreen, pBM%k%, &lpos, , , 10, , 2, , 2) = 1)
		{
			l := SubStr(lpos, InStr(lpos, ",")+1)
			lb := Max(l+2, lb)
		}
	}
	Gdip_DisposeImage(pBMScreen)

	; loop through bees and fill object
	pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY+offsetY+150 "|306|" lb)
	ub := 0
	for k,v in bees
	{
		Loop 3
		{
			; find upper coordinate of current bee
			uc := lb
			for i,j in ["white","red","blue"]
			{
				if (Gdip_ImageSearch(pBMScreen, pBM%j%, &upos, , ub, 10, , 2) = 1)
				{
					u := SubStr(upos, InStr(upos, ",")+1)
					uc := Min(u, uc)
				}
			}

			; if bee is too low, scroll up, else, set upper bound for next
			if (lb-uc < 120)
			{
				Loop (lb//150 - 2)
				{
					MouseMove windowX+30, windowY+offsetY+200, 5
					Sleep 50
					SendInput "{WheelDown}"
				}

				; obtain reference image for scroll distance
				DllCall("GetSystemTimeAsFileTime","Int64P",&s:=0)
				pBM := Gdip_CloneBitmapArea(pBMScreen, 6, Gdip_GetImageHeight(pBMScreen)-206, 294, 200)
				Gdip_LockBits(pBM, 0, 0, 294, 200, &stride, &scan0, &bmData)
				Loop 294
				{
					x := A_Index - 1
					if ((x+6 < windowWidth//2 - 261) || ((x+6 > windowWidth//2 - 190) && (x+6 < windowWidth//2 - 186)) || ((x+6 > windowWidth//2 - 115) && (x+6 < windowWidth//2 - 111)))
					{
						Loop 200
						{
							y := A_Index - 1
							switch Gdip_GetLockBitPixel(scan0, x, y, stride)
							{
								case 0xff4d87ca, 0xffc4c8cb, 0xffc7403c, 0xff74a9e6, 0xffe1e4e7, 0xffe46764:
								default:
								Gdip_SetLockBitPixel(0x00000000, scan0, x, y, stride)
							}
						}
					}
					else
					{
						Loop 200
						{
							y := A_Index - 1
							Gdip_SetLockBitPixel(0x00000000, scan0, x, y, stride)
						}
					}
				}
				Gdip_UnlockBits(pBM, &bmData)
				DllCall("GetSystemTimeAsFileTime","Int64P",&f:=0)

				; wait for scroll end then measure distance
				Sleep 500 - (f-s)//10000
				Gdip_DisposeImage(pBMScreen)
				pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY+offsetY+150 "|306|" lb)
				ub := Max(0, ub - (((Gdip_ImageSearch(pBMScreen, pBM, &pos) = 1)) ? Min(lb - 206 - SubStr(pos, InStr(pos, ",")+1), 150 * (lb//150 - 2)) : (150 * (lb//150 - 2))))
				Gdip_DisposeImage(pBM)
			}
			else
			{
				ub := uc + 120
				break
			}
		}

		; detect number of current bee
		(digits := Map()).Default := ""
		Loop 10
		{
			n := 10-A_Index
			Gdip_ImageSearch(pBMScreen, bitmaps["beedigit" n], &pos, 0, uc+100, 100, uc+120, , , 5, 2, , "`n")
			Loop Parse pos, "`n"
				if (A_Index & 1)
					digits[Integer(A_LoopField)] := n
		}
		num := (digits.Count > 0) ? "" : 0
		for x,y in digits
			num .= y


		; detect if current bee has gifted status
		gifted := ((num > 0) && (Gdip_ImageSearch(pBMScreen, bitmaps["gifted"], , 260, uc, 306, uc+40, 2) = 1))

		bee_data[v] := Map("amount",num, "gifted",gifted)
	}

	; stringify the object into JSON format for export
	str := '{"type":"natro",'
	for k,v in bee_data
		str .= (v["amount"] > 0) ? ('"' k '":{"amount":' v["amount"] ',"gifted":' (v["gifted"] ? "true" : "false") '},') : ""
	str := RTrim(str, ",") "}"

	A_Clipboard := str
	MsgBox "Copied Bee List to clipboard!`nPaste the output into the '/hive import' command of Hive Builder to view your hive!", "Export Bee List", 0x40040 " T20"
}
nm_BSSCalculators(*){
	global
	GuiClose(*){
		if (IsSet(CalculatorsGui) && IsObject(CalculatorsGui))
			CalculatorsGui.Destroy(), CalculatorsGui := ""
	}
	GuiClose()
	CalculatorsGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MainGui.Hwnd, "BSS Calculators")
	CalculatorsGui.OnEvent("Close", GuiClose)
	CalculatorsGui.SetFont("s8 cDefault Bold", "Tahoma")
	CalculatorsGui.Add("Button", "x10 y10 w120 h30", "Ticket Shop Calculator").OnEvent("Click", nm_TicketShopCalculatorButton)
	CalculatorsGui.Add("Button", "xp yp+35 wp hp", "SSA Calculator").OnEvent("Click", nm_SSACalculatorButton)
	CalculatorsGui.Add("Button", "xp yp+35 wp hp", "Bond Calculator").OnEvent("Click", nm_BondCalculatorButton)
	CalculatorsGui.Add("Button", "xp yp+35 wp hp", "Beequip Chances").OnEvent("Click", nm_BeequipChancesButton)
	CalculatorsGui.Add("Text", "x10 yp+35 wp cGray BackgroundTrans Wrap", "Credits to SP and gyhkijffk for these calculators!")

	CalculatorsGui.Show("Autosize Center")
}
nm_TicketShopCalculatorButton(*) => Run("https://docs.google.com/spreadsheets/d/1_5JP_9uZUv7PUqjL76T5orEA3MIHe4R8gLu27L8KJ-A/")
nm_SSACalculatorButton(*) => Run("https://docs.google.com/spreadsheets/d/1nupF_6g1TLJk1W5MpLBsfe1yk6C99-ooMMffuxdn580/")
nm_BondCalculatorButton(*) => Run("https://docs.google.com/spreadsheets/d/1TFTAahwsB4WRmRkX4YiM8mPQyk53CDmfAKOSOYv-Bow/")
nm_BeequipChancesButton(*) => Run("https://docs.google.com/spreadsheets/d/10_7oay1yHgykAccrhqYp5gr-P_0jpEKMbTJS9ty4JA8/")

nm_AutoClickerButton(*)
{
	global
	local GuiCtrl,GuiCtrlDuration, GuiCtrlDelay
	GuiClose(*){
		if (IsSet(AutoClickerGui) && IsObject(AutoClickerGui))
			AutoClickerGui.Destroy(), AutoClickerGui := ""
	}
	GuiClose()
	AutoClickerGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MainGui.Hwnd, "AutoClicker")
	AutoClickerGui.OnEvent("Close", GuiClose)
	AutoClickerGui.SetFont("s8 cDefault w700", "Tahoma")
	AutoClickerGui.Add("GroupBox", "x5 y2 w161 h80", "Settings")
	AutoClickerGui.SetFont("Norm")
	AutoClickerGui.Add("CheckBox", "x76 y2 vClickMode Checked" ClickMode, "Infinite").OnEvent("Click", nm_ClickMode)
	AutoClickerGui.Add("Text", "x13 y21", "Repeat")
	AutoClickerGui.Add("Edit", "x50 y19 w80 h18 vClickCountEdit Number Limit7 Disabled" ClickMode)
	(GuiCtrl := AutoClickerGui.Add("UpDown", "vClickCount Range0-9999999 Disabled" ClickMode, ClickCount)).Section := "Settings", GuiCtrl.OnEvent("Change", nm_saveConfig)
	AutoClickerGui.Add("Text", "x133 y21", "times")
	AutoClickerGui.Add("Text", "x10 y41", "Click Interval (ms):")
	AutoClickerGui.Add("Edit", "x100 y39 w61 h18 Number Limit5", ClickDelay).OnEvent("Change", (*) => nm_saveConfig(GuiCtrlDelay))
	(GuiCtrlDelay := AutoClickerGui.Add("UpDown", "vClickDelay Range0-99999", ClickDelay)).Section := "Settings", GuiCtrlDelay.OnEvent("Change", nm_saveConfig)
	AutoClickerGui.Add("Text", "x10 y61", "Click Duration (ms):")
	AutoClickerGui.Add("Edit", "x104 y59 w57 h18 Number Limit4", ClickDuration).OnEvent("Change", (*) => nm_saveConfig(GuiCtrlDuration))
	(GuiCtrlDuration := AutoClickerGui.Add("UpDown", "vClickDuration Range0-9999", ClickDuration)).Section := "Settings", GuiCtrlDuration.OnEvent("Change", nm_saveConfig)
	AutoClickerGui.Add("Button", "x45 y88 w80 h20", "Start (" AutoClickerHotkey ")").OnEvent("Click", nm_StartAutoClicker)
	AutoClickerGui.Show("w160 h104")
	nm_StartAutoClicker(*){
		GuiClose()
		MainGui.Minimize()
		autoclicker()
	}
}
nm_ClickMode(*){
	global
	IniWrite (ClickMode := AutoClickerGui["ClickMode"].Value), "settings\nm_config.ini", "Settings", "ClickMode"
	AutoClickerGui["ClickCount"].Enabled := AutoClickerGui["ClickCountEdit"].Enabled := ClickMode
}
nm_saveKeyDelay(*){
	global
	KeyDelay := MainGui["KeyDelay"].Value
	IniWrite KeyDelay, "settings\nm_config.ini", "Settings", "KeyDelay"
}
nm_HotkeyGUI(*){
	global
	local GuiCtrl
	GuiClose(*){
		if (IsSet(HotkeyGui) && IsObject(HotkeyGui))
			HotkeyGui.Destroy(), HotkeyGui := ""
	}
	GuiClose()
	HotkeyGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MainGui.Hwnd, "Hotkeys")
	HotkeyGui.OnEvent("Close", GuiClose)
	HotkeyGui.SetFont("s8 cDefault Bold", "Tahoma")
	HotkeyGui.Add("GroupBox", "x5 y2 w190 h144", "Change Hotkeys")
	HotkeyGui.SetFont("Norm")
	HotkeyGui.Add("Text", "x10 y23 w60 +BackgroundTrans", "Start:")
	HotkeyGui.Add("Text", "x10 yp+19 w60 +BackgroundTrans", "Pause:")
	HotkeyGui.Add("Text", "x10 yp+19 w60 +BackgroundTrans", "Stop:")
	HotkeyGui.Add("Text", "x10 yp+19 w60 +BackgroundTrans", "AutoClicker:")
	HotkeyGui.Add("Text", "x10 yp+19 w60 +BackgroundTrans", "Timers:")
	HotkeyGui.Add("Text", "x10 yp+19 w60 +BackgroundTrans", "Debug Report:")
	HotkeyGui.Add("Hotkey", "x70 y20 w120 h18 vStartHotkeyEdit", StartHotkey).OnEvent("Change", nm_saveHotkey)
	HotkeyGui.Add("Hotkey", "x70 yp+19 w120 h18 vPauseHotkeyEdit", PauseHotkey).OnEvent("Change", nm_saveHotkey)
	HotkeyGui.Add("Hotkey", "x70 yp+19 w120 h18 vStopHotkeyEdit", StopHotkey).OnEvent("Change", nm_saveHotkey)
	HotkeyGui.Add("Hotkey", "x70 yp+19 w120 h18 vAutoClickerHotkeyEdit", AutoClickerHotkey).OnEvent("Change", nm_saveHotkey)
	HotkeyGui.Add("Hotkey", "x70 yp+19 w120 h18 vTimersHotkeyEdit", TimersHotkey).OnEvent("Change", nm_saveHotkey)
	HotkeyGui.Add("Hotkey", "x70 yp+19 w120 h18 vDebugHotkeyEdit", DebugHotkey).OnEvent("Change", nm_saveHotkey)
	HotkeyGui.Add("Button", "x30 yp+20 w140 h20", "Restore Defaults").OnEvent("Click", nm_ResetHotkeys)

	HotkeyGui.SetFont("s8 cDefault Bold", "Tahoma")
	HotkeyGui.Add("GroupBox", "x5 yp+22 w190 h34", "Settings")
	HotkeyGui.SetFont("Norm")
	(GuiCtrl := HotkeyGui.Add("CheckBox", "x10 yp+16 vShowOnPause Checked" ShowOnPause, "Show Natro on Pause")).Section := "Settings", GuiCtrl.OnEvent("Click", nm_saveConfig)

	HotkeyGui.Show("w190 h190")
}
nm_ResetHotkeys(*){
	global
	try {
		Hotkey StartHotkey, start, "Off"
		Hotkey PauseHotkey, nm_pause, "Off"
		Hotkey StopHotkey, stop, "Off"
		Hotkey AutoClickerHotkey, autoclicker, "Off"
		Hotkey TimersHotkey, timers, "Off"
		Hotkey DebugHotkey, nm_copyDebugLog, "Off"
	}
	IniWrite (StartHotkey := "F1"), "settings\nm_config.ini", "Settings", "StartHotkey"
	IniWrite (PauseHotkey := "F2"), "settings\nm_config.ini", "Settings", "PauseHotkey"
	IniWrite (StopHotkey := "F3"), "settings\nm_config.ini", "Settings", "StopHotkey"
	IniWrite (AutoClickerHotkey := "F4"), "settings\nm_config.ini", "Settings", "AutoClickerHotkey"
	IniWrite (TimersHotkey := "F5"), "settings\nm_config.ini", "Settings", "TimersHotkey"
	IniWrite (DebugHotkey := "F6"), "settings\nm_config.ini", "Settings", "DebugHotkey"
	HotkeyGui["StartHotkeyEdit"].Value := "F1"
	HotkeyGui["PauseHotkeyEdit"].Value := "F2"
	HotkeyGui["StopHotkeyEdit"].Value := "F3"
	HotkeyGui["AutoClickerHotkeyEdit"].Value := "F4"
	HotkeyGui["TimersHotkeyEdit"].Value := "F5"
	HotkeyGui["DebugHotkeyEdit"].Value := "F6"
	MainGui["StartButton"].Text := " Start (F1)"
	MainGui["PauseButton"].Text := " Pause (F2)"
	MainGui["StopButton"].Text := " Stop (F3)"
	MainGui["AutoClickerButton"].Text := "AutoClicker (F4)"
	MainGui["TimersButton"].Text := " Show Timers (F5)"
	try {
		Hotkey StartHotkey, start, "On"
		Hotkey PauseHotkey, nm_pause, "On"
		Hotkey StopHotkey, stop, "On"
		Hotkey AutoClickerHotkey, autoclicker, "On T2"
		Hotkey TimersHotkey, timers, "On"
		Hotkey DebugHotkey, nm_copyDebugLog, "On"
	}
}
nm_saveHotkey(GuiCtrl, *){
	global
	local k, v, l, NewHotkey, StartHotkeyEdit, PauseHotkeyEdit, StopHotkeyEdit, TimersHotkeyEdit, AutoClickerHotkeyEdit, DebugHotkeyEdit
	k := GuiCtrl.Name, %k% := GuiCtrl.Value

	v := StrReplace(k, "Edit")
	if !(%k% ~= "^[!^+]+$")
	{
		; do not allow necessary keys
		switch Format("sc{:03X}", GetKeySC(%k%)), 0
		{
			case FwdKey,LeftKey,BackKey,RightKey,RotLeft,RotRight,RotUp,RotDown,ZoomIn,ZoomOut,SC_E,SC_R,SC_L,SC_Esc,SC_Enter,SC_LShift,SC_Space:
			GuiCtrl.Value := %v%
			MsgBox "That hotkey cannot be used!`nThe key is already used elsewhere in the macro.", "Unacceptable Hotkey!", 0x1030
			return

			case SC_1,"sc003","sc004","sc005","sc006","sc007","sc008":
			GuiCtrl.Value := %v%
			MsgBox "That hotkey cannot be used!`nIt will be required to use your hotbar slots.", "Unacceptable Hotkey!", 0x1030
			return
		}

		if ((StrLen(%k%) = 0) || (%k% = StartHotkey) || (%k% = PauseHotkey) || (%k% = StopHotkey) || (%k% = AutoClickerHotkey) || (%k% = TimersHotkey) || (%k% = DebugHotkey)) ; do not allow empty or already used hotkey (not necessary in most cases)
			GuiCtrl.Value := %v%
		else ; update the hotkey
		{
			l := StrReplace(v, "Hotkey")
			try Hotkey %v%, (l = "Pause") ? nm_Pause : (l = "Debug") ? nm_copyDebugLog : %l%, "Off"
			IniWrite (%v% := %k%), "settings\nm_config.ini", "Settings", v
			if l != "Debug"
				MainGui[l "Button"].Text := ((l = "Timers") ? " Show " : (l = "AutoClicker") ? "" : " ") l " (" %v% ")"
			try Hotkey %v%, (l = "Pause") ? nm_Pause : (l = "Debug") ? nm_copyDebugLog : %l%, (v = "AutoClickerHotkey") ? "On T2" : "On"
		}
	}
}
nm_DebugLogGUI(*){
	global
	GuiClose(*){
		if (IsSet(DebugLogGui) && IsObject(DebugLogGui))
			DebugLogGui.Destroy(), DebugLogGui := ""
	}
	GuiClose()
	DebugLogGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MainGui.Hwnd, "Debug Options")
	DebugLogGui.OnEvent("Close", GuiClose)
	DebugLogGui.SetFont("s8 cDefault Norm", "Tahoma")
	DebugLogGui.Add("CheckBox", "x10 y6 vDebugLogEnabled Checked" DebugLogEnabled, "Enable Debug Logging").OnEvent("Click", nm_DebugLogCheck)
	DebugLogGui.Add("Button", "xp+140 y5 h16", "Go To File").OnEvent("Click", (*) => Run('explorer.exe /e, /n, /select,"' A_WorkingDir '\settings\debug_log.txt"'))
	DebugLogGui.Add("Button", "x10 yp+20 hp w200", "Copy Logs (" DebugHotkey ")").OnEvent("Click", nm_copyDebugLog)
	DebugLogGui.Show("w210 h36")
}
nm_DebugLogCheck(*){
	global
	IniWrite (DebugLogEnabled := DebugLogGui["DebugLogEnabled"].Value), "settings\nm_config.ini", "Status", "DebugLogEnabled"
	PostSubmacroMessage("Status", 0x5552, 222, DebugLogEnabled)
}
nm_includePresets() {
	global presetList
	if !isSet(presetList)
		presetList := []
	if !DirExist(".\settings\presets")
		return
	Loop Files ".\settings\presets\*.ini", "R" {
		SplitPath(A_LoopFileFullPath,,,,&name )
		if !ObjHasValue(presetList, name) {
			presetList.push(name)
			if IsSet(presetGui) && IsObject(presetGui)
				for , v in ["SelectPreset", "PresetTimed1", "PresetTimed2"]
					presetGui[v].Add([name])
		}
	}
}
hideTimed(ctrl,*) {
	global
	For , v in ["PresetInterval", "PresetTimed2", "PresetRepeat", "PresetIntervalEdit"]
		PresetGui[v].enabled:=ctrl.Value
	if PresetRepeat
		PresetGui["PresetTimed1"].Enabled:=ctrl.Value
}
FileNameCleanup(*) {
	global PresetGui
    userInput := PresetGui["SetPresetName"].Value
   	if (RegExMatch(userInput, "[\\/:\*\?<>\|]|[\s.]|^\.+$")) {
    	cleanedFileName := RegExReplace(userInput, "[\\/:\*\?<>\|]|[\s.]|^\.+$", "")
        PresetGui["SetPresetName"].Value := cleanedFileName
        Send "{End}" ;otherwise it sets cursor to the beginning of the text
    }
}
ConfirmWebBot(*) {
    global PresetGui
    if (PresetGui["PresetWebBot"].Value = 1)
        if (MsgBox("Are you sure you would like to enable save Bot token and Webhook? This is very dangerous if shared and could allow people with it to control your computer.`nThis also includes all channel IDs and the user ID for discord.", "Webhook and Token Confirmation", 4)="no")
            PresetGui["PresetWebBot"].Value := 0
}
hideTimer(ctrl,*) =>
      PresetGui[ctrl.name "Timers"].Enabled := ctrl.Value
    . PresetGui[ctrl.name "Timers"].Value := 0
nm_CopyFileToClipboard(filePath) {
	static CF_HDROP := 15
	static GMEM_MOVEABLE := 0x0002
	static GMEM_ZEROINIT := 0x0040
	dropSize := 20
	fileLen := StrPut(filePath, "UTF-16")
	totalSize := dropSize + (fileLen * 2)
	hMem := DllCall("GlobalAlloc", "UInt", GMEM_MOVEABLE | GMEM_ZEROINIT, "UPtr", totalSize, "Ptr")
	if !hMem
		return 0
	pMem := DllCall("GlobalLock", "Ptr", hMem, "Ptr")
	if !pMem {
		DllCall("GlobalFree", "Ptr", hMem)
		return 0
	}
	NumPut("UInt", dropSize, pMem, 0)
	NumPut("Int", 0, pMem, 4)
	NumPut("Int", 0, pMem, 8)
	NumPut("Int", 0, pMem, 12)
	NumPut("Int", 1, pMem, 16)
	StrPut(filePath, pMem + dropSize, "UTF-16")
	DllCall("GlobalUnlock", "Ptr", hMem)
	if !DllCall("OpenClipboard", "Ptr", A_ScriptHwnd) {
		DllCall("GlobalFree", "Ptr", hMem)
		return 0
	}
	DllCall("EmptyClipboard")
	if !DllCall("SetClipboardData", "UInt", CF_HDROP, "Ptr", hMem) {
		DllCall("CloseClipboard")
		DllCall("GlobalFree", "Ptr", hMem)
		return 0
	}
	DllCall("CloseClipboard")
	return 1
}
nm_GetClipboardFilePath() {
	static CF_HDROP := 15
	if !DllCall("OpenClipboard", "Ptr", A_ScriptHwnd)
		return ""
	hDrop := DllCall("GetClipboardData", "UInt", CF_HDROP, "Ptr")
	if !hDrop {
		DllCall("CloseClipboard")
		return ""
	}
	fileCount := DllCall("shell32\DragQueryFileW", "Ptr", hDrop, "UInt", 0xFFFFFFFF, "Ptr", 0, "UInt", 0)
	if (fileCount < 1) {
		DllCall("CloseClipboard")
		return ""
	}
	len := DllCall("shell32\DragQueryFileW", "Ptr", hDrop, "UInt", 0, "Ptr", 0, "UInt", 0)
	buf := Buffer((len + 1) * 2, 0)
	DllCall("shell32\DragQueryFileW", "Ptr", hDrop, "UInt", 0, "Ptr", buf.Ptr, "UInt", len + 1)
	DllCall("CloseClipboard")
	return StrGet(buf, "UTF-16")
}
nm_createPresetFiles(presetName, targetDir := ".\settings\presets", *) {
	static KillSettings := [
		"TunnelBearCheck", "TunnelBearBabyCheck", "StumpSnailCheck",
		"StingerSpiderCheck", "StingerRoseCheck", "StingerPepperCheck",
		"StingerMountainTopCheck", "StingerDailyBonusCheck", "StingerCloverCheck",
		"StingerCheck", "StingerCactusCheck", "SnailTime", "ShellAmuletMode",
		"MonsterRespawnTime", "MondoLootDirection", "KingBeetleCheck",
		"KingBeetleBabyCheck", "KingBeetleAmuletMode", "InputSnailHealth",
		"InputChickHealth", "CommandoCheck", "CocoCrabCheck",
		"ChickTime", "ChickLevel", "BugrunWerewolfLoot", "BugrunWerewolfCheck",
		"BugrunSpiderLoot", "BugrunSpiderCheck", "BugrunScorpionsLoot",
		"BugrunScorpionsCheck", "BugrunRhinoBeetlesLoot", "BugrunRhinoBeetlesCheck",
		"BugrunMantisLoot", "BugrunMantisCheck", "BugrunLadybugsLoot",
		"BugrunLadybugsCheck", "BugrunInterruptCheck"
	]
	, KillTimers := [
		"VBLastKilled", "LastBugrunLadybugs", "LastBugrunMantis",
		"LastBugrunRhinoBeetles", "LastBugrunScorpions", "LastBugrunSpider",
		"LastBugrunWerewolf", "LastCommando", "LastKingBeetle",
		"LastStumpSnail", "LastTunnelBear", "NightLastDetected",
		"LastCocoCrab"
	]
	, MiscSettings := [
		"TimersHotkey", "StopHotkey", "StartHotkey",
		"PauseHotkey", "AutoClickerHotkey", "ClickCount",
		"ClickDelay", "ClickDuration", "ClickMode",
	]
	, PrivateServerSettings := [
		"FallbackServer1", "FallbackServer2", "FallbackServer3",
		"PrivServer"
	]
	, CollectTimers := [
		"LastAntPass", "LastBlueBoost",
		"LastBugrunLadybugs", "LastCandles", "LastCocoCrab",
		"LastCommando", "LastExtremeMemoryMatch", "LastFeast",
		"LastGingerbread", "LastGlueDis", "LastGummyBeacon",
		"LastHoneyDis", "LastHoneystorm", "LastKingBeetle",
		"LastLidArt", "LastMegaMemoryMatch", "LastMeteorShower",
		"LastMondoBuff", "LastMountainBoost", "LastNightMemoryMatch",
		"LastRBPDelevel", "LastRedBoost", "LastRoboPass",
		"LastRoyalJellyDis", "LastSamovar", "LastSnowMachine",
		"LastStickerPrinter", "LastStockings", "LastStrawberryDis",
		"LastTreatDis", "LastTunnelBear", "LastWreath"
	]
	, BoostTimers := ["AFBdiceUsed", "AFBglitterUsed", "FieldLastBoosted",
		"FieldLastBoostedBy", "FieldNextBoostedBy", "LastEnzymes",
		"LastGlitter", "LastGuid", "LastHotkey2",
		"LastHotkey3", "LastHotkey4", "LastHotkey5",
		"LastHotkey6", "LastHotkey7", "LastMicroConverter",
		"LastStickerStack", "LastWhirligig"
	]
	, WebBotSettings := [
		"BotToken", "Webhook", "MainChannelID",
		"ReportChannelID", "discordUID", "commandPrefix",
		"WebhookEasterEgg", "DiscordCheck", "DiscordMode",
		"NightAnnouncementCheck", "NightAnnouncementName",
		"NightAnnouncementPingID", "NightAnnouncementWebhook"
	]
	, GatherSettings := [
		"FieldName1", "FieldName2", "FieldName3",
		"FieldDriftCheck1", "FieldDriftCheck2", "FieldDriftCheck3",
		"FieldPattern1", "FieldPattern2", "FieldPattern3",
		"FieldPatternSize1", "FieldPatternSize2", "FieldPatternSize3",
		"FieldPatternReps1", "FieldPatternReps2", "FieldPatternReps3",
		"FieldPatternShift1", "FieldPatternShift2", "FieldPatternShift3",
		"FieldPatternInvertFB1", "FieldPatternInvertFB2", "FieldPatternInvertFB3",
		"FieldPatternInvertLR1", "FieldPatternInvertLR2", "FieldPatternInvertLR3",
		"FieldRotateDirection1", "FieldRotateDirection2", "FieldRotateDirection3",
		"FieldRotateTimes1", "FieldRotateTimes2", "FieldRotateTimes3",
		"FieldUntilMins1", "FieldUntilMins2", "FieldUntilMins3",
		"FieldUntilPack1", "FieldUntilPack2", "FieldUntilPack3",
		"FieldReturnType1", "FieldReturnType2", "FieldReturnType3",
		"FieldSprinklerLoc1", "FieldSprinklerLoc2", "FieldSprinklerLoc3",
		"FieldSprinklerDist1", "FieldSprinklerDist2", "FieldSprinklerDist3",
		"CurrentFieldNum"
	]
	, QuestSettings := [
		"BlackQuestCheck", "BlackQuestProgress", "BrownQuestCheck",
		"BrownQuestProgress", "BuckoQuestCheck", "BuckoQuestGatherInterruptCheck",
		"BuckoQuestProgress", "HoneyQuestCheck", "HoneyQuestProgress",
		"LastBlackQuest", "LastBrownQuest", "PolarQuestCheck",
		"PolarQuestGatherInterruptCheck", "PolarQuestProgress", "QuestBoostCheck",
		"QuestGatherMins", "QuestGatherReturnBy", "RileyQuestCheck",
		"RileyQuestGatherInterruptCheck", "RileyQuestProgress"
	]
	, SettingsSettings := [
		"AlwaysOnTop", "AnnounceGuidingStar",
		"BuffDetectReset", "ConvertBalloon",
		"ConvertDelay", "ConvertMins", "DisableToolUse",
		"FDCWarn", "GatherDoubleReset", "GuiTheme",
		"GuiTransparency", "GuiX", "GuiY",
		"HiveBees", "HiveSlot", "IgnoreUpdateVersion",
		"KeyDelay", "LastConvertBalloon", "MoveMethod",
		"MoveSpeedNum", "MultiReset", "NewWalk",
		"PublicFallback", "ReconnectHour", "ReconnectInterval",
		"ReconnectMessage", "ReconnectMethod", "ReconnectMin",
		"ShowOnPause", "SprinklerType", "PriorityListNumeric"
	]
	, ExtensionsSettings := [
		"FollowingLeader", "FollowingField", "FollowingStartTime",
		"LastAnnouncedField", "FieldFollowingCheck", "FieldFollowingFollowMode",
		"FieldFollowingMaxTime", "FieldFollowingChannelID", "PFieldBoosted",
		"EnzymesBoostedOnly", "PreGlitterCheck", "MondoInterruptCheck",
		"ReconnectSyncCheck", "ReconnectSyncMode", "ReconnectSyncChannelID"
	]
	, DiscordSettings := [
		"AmuletSSCheck", "BalloonSSCheck", "CriticalErrorPingCheck",
		"CriticalSSCheck", "DeathSSCheck", "DisconnectPingCheck",
		"DiscordCheck", "EmergencyBalloonPingCheck", "GameFrozenPingCheck",
		"HoneySSCheck", "HoneyUpdateSSCheck", "MachineSSCheck",
		"PhantomPingCheck", "PlanterSSCheck", "UnexpectedDeathPingCheck",
		"ViciousSSCheck", "criticalCheck", "ssCheck",
		"ssDebugging"
	]
	, BoostSettings := [
		"AFBDiceEnable", "AFBDiceHotbar", "AFBDiceLimit",
		"AFBDiceLimitEnable", "AFBFieldEnable", "AFBGlitterEnable",
		"AFBGlitterHotbar", "AFBGlitterLimit", "AFBGlitterLimitEnable",
		"AFBHoursLimit", "AFBHoursLimitEnable", "AFBdiceUsed",
		"AFBglitterUsed", "AutoFieldBoostActive", "AutoFieldBoostRefresh",
		"BambooBoosterCheck", "BlueFlowerBoosterCheck", "BoostChaserCheck",
		"CactusBoosterCheck", "CloverBoosterCheck", "CoconutBoosterCheck",
		"DandelionBoosterCheck", "FieldBoostStacks", "FieldBooster1",
		"FieldBooster2", "FieldBooster3", "FieldBoosterMins", "HotbarMax2",
		"HotbarMax3", "HotbarMax4", "HotbarMax5", "HotbarMax6",
		"HotbarMax7", "HotbarTime2", "HotbarTime3", "HotbarTime4",
		"HotbarTime5", "HotbarTime6", "HotbarTime7", "HotbarWhile2",
		"HotbarWhile3", "HotbarWhile4", "HotbarWhile5", "HotbarWhile6",
		"HotbarWhile7", "MushroomBoosterCheck", "PineTreeBoosterCheck",
		"PineappleBoosterCheck", "PumpkinBoosterCheck", "RoseBoosterCheck",
		"SpiderBoosterCheck", "StickerStackCheck", "StickerStackCub",
		"StickerStackHive", "StickerStackItem", "StickerStackMode",
		"StickerStackTimer", "StrawberryBoosterCheck", "SunflowerBoosterCheck"
	]
	, CollectSettings := [
		"AntPassAction", "AntPassBuyCheck", "BeesmasGatherInterruptCheck",
		"BlueExtractMatchIgnore", "BlueberryDisCheck", "CandlesCheck",
		"ClockCheck", "CloudVialMatchIgnore",
		"CoconutDisCheck", "CyanTrimMatchIgnore", "DiamondEggMatchIgnore",
		"EnzymeMatchIgnore", "ExtremeMemoryMatchCheck", "FeastCheck",
		"FieldDiceMatchIgnore", "GingerbreadCheck", "GlitterMatchIgnore",
		"GlueDisCheck", "GoldEggMatchIgnore", "GumdropMatchIgnore",
		"HardWaxMatchIgnore", "HoneyDisCheck", "HoneystormCheck",
		"JellyBeanMatchIgnore",
		"LidArtCheck", "MagicBeanMatchIgnore", "MegaMemoryMatchCheck",
		"MeteorShowerCheck", "MicroConverterMatchIgnore", "MondoAction",
		"MondoSecs", "MoonCharmMatchIgnore", "NeonberryMatchIgnore",
		"NightBellMatchIgnore", "NightLastDetected", "NightMemoryMatchCheck",
		"NormalMemoryMatchCheck", "OilMatchIgnore", "PineappleMatchIgnore",
		"RBPDelevelCheck", "RedExtractMatchIgnore", "RoboPassCheck",
		"RoyalJellyDisCheck", "RoyalJellyMatchIgnore", "SamovarCheck",
		"SilverEggMatchIgnore", "SmoothDiceMatchIgnore", "SoftWaxMatchIgnore",
		"StarJellyMatchIgnore",
		"StingerMatchIgnore", "StockingsCheck", "StrawberryDisCheck",
		"StrawberryMatchIgnore", "SunflowerSeedMatchIgnore",
		"SuperSmoothieMatchIgnore", "SwirledWaxMatchIgnore", "TicketMatchIgnore",
		"TreatDisCheck", "TreatMatchIgnore", "TropicalDrinkMatchIgnore",
		"WinterMemoryMatchCheck", "WreathCheck", "PrinterItem1", "PrinterItem2",
		"PrinterAmount1","PrinterAmount2", "PrinterTimer1", "PrinterTimer2"
	]
	, PresetSettingsCtrls := [
		"Gather", "Quest", "Settings",
		"Extensions", "Discord", "Misc", "PrivateServer",
		"WebBot", "Boost", "BoostTimers",
		"Collect", "CollectTimers", "Kill",
		"KillTimers", "Planters", "PlantersTimers"
	]
	, PlantersSettings := [
		"AutomaticHarvestInterval", "ConvertFullBagHarvest", "GatherFieldSipping",
		"GatherPlanterLoot", "HarvestFullGrown", "HarvestInterval",
		"MaxAllowedPlanters", "PlanterMode", "TimerGuiTransparency",
		"TimerX", "TimerY", "n1minPercent",
		"n1priority", "n2minPercent", "n2priority",
		"n3minPercent", "n3priority", "n4minPercent",
		"n4priority", "n5minPercent", "n5priority",
		"nPreset", "GotoPlanterField", "TimersOpen",
		"MConvertFullBagHarvest", "MPlanterGather1", "MPlanterGather2",
		"MPlanterGather3", "MPlanterGatherA", "MPuffMode1",
		"MPuffMode2", "MPuffMode3", "MPuffModeA",
		"PlanterGlitter1", "PlanterGlitter2", "PlanterGlitter3",
		"PlanterGlitterC1", "PlanterGlitterC2", "PlanterGlitterC3",
		"PlanterHarvestFull1", "PlanterHarvestFull2", "PlanterHarvestFull3",
		"PlanterManualCycle1", "PlanterManualCycle2", "PlanterManualCycle3",
		"BambooFieldCheck", "BlueFlowerFieldCheck", "CactusFieldCheck",
		"CloverFieldCheck", "CoconutFieldCheck", "DandelionFieldCheck",
		"MountainTopFieldCheck", "MushroomFieldCheck", "PepperFieldCheck",
		"PineTreeFieldCheck", "PineappleFieldCheck", "PumpkinFieldCheck",
		"RoseFieldCheck", "SpiderFieldCheck", "StrawberryFieldCheck",
		"StumpFieldCheck", "SunflowerFieldCheck",
		"BlueClayPlanterCheck", "CandyPlanterCheck", "HeatTreatedPlanterCheck",
		"HydroponicPlanterCheck", "PaperPlanterCheck", "PesticidePlanterCheck",
		"PetalPlanterCheck", "PlanterOfPlentyCheck", "PlasticPlanterCheck",
		"RedClayPlanterCheck", "TackyPlanterCheck", "TicketPlanterCheck"
	]
	, PlantersTimers := [
		"LastComfortingField", "LastInvigoratingField", "LastMotivatingField",
		"LastRefreshingField", "LastSatisfyingField", "LastPlanterGatherSlot",
		"MPlanterHold1", "MPlanterHold2", "MPlanterHold3",
		"MPlanterSmoking1", "MPlanterSmoking2", "MPlanterSmoking3",
		"PlanterEstPercent1", "PlanterEstPercent2", "PlanterEstPercent3",
		"PlanterField1", "PlanterField2", "PlanterField3",
		"PlanterHarvestFull1", "PlanterHarvestFull2", "PlanterHarvestFull3",
		"PlanterHarvestNow1", "PlanterHarvestNow2", "PlanterHarvestNow3",
		"PlanterHarvestTime1", "PlanterHarvestTime2", "PlanterHarvestTime3",
		"PlanterName1", "PlanterName2", "PlanterName3",
		"PlanterNectar1", "PlanterNectar2", "PlanterNectar3",
		"PlanterSS1", "PlanterSS2", "PlanterSS3",
		"dayOrNight"
	]
	f := FileOpen('./settings/nm_config.ini', 'r'), config := f.Read(), f.Close()
	configObj := configToObject(config)
	(presetObj := Map()).CaseSense := 0
	for k in PresetSettingsCtrls {
		if !PresetGui["Preset" k].value
			continue
		section := (k = "Gather" ? k
			: k = "Quest" ? "Quests"
			: k = "Settings" ? k
			: k = "Extensions" ? k
			: k = "Discord" ? "Status"
			: k = "Misc" ? "Settings"
			: k = "PrivateServer" ? "Settings"
			: k = "WebBot" ? "Status"
			: k = "Boost" ? k
			: k = "BoostTimers" ? "Boost"
			: k = "Collect" ? k
			: k = "CollectTimers" ? "Collect"
			: k = "Kill" ? "Collect"
			: k = "KillTimers" ? "Collect"
			: k = "Planters" ? k
			: k = "PlantersTimers" ? "Planters"
			: unset)
		if !configObj.Has(section)
			continue
		if !presetObj.Has(section)
		(presetObj[section] := Map()).CaseSense := 0
		if k = "KillTimers" or k = "PlantersTimers" or k = "BoostTimers" or k = "CollectTimers" {
			for v in %k% {
				if !configObj.Has(section) || !configObj[section].Has(v)
					continue
				presetObj[section][v] := configObj[section][v]
			}
		}
		else {
			for v in %k%Settings {
				if !configObj.Has(section) || !configObj[section].Has(v)
					continue
				presetObj[section][v] := configObj[section][v]
			}
		}
	}
	if presetGui["presetPlanters"].value {
		f := FileOpen("./settings/manual_planters.ini", "r"), planter := configToObject(f.Read()), f.Close()

		for k, v in planter
			presetObj.Set(k, v)
	}
	if presetGui["presetFDefaults"].value {
		f := FileOpen("./settings/Field_config.ini", "r"), fields := configToObject(f.Read()), f.Close()
		for k, v in fields
			presetObj.Set(k, v)

	}
	if !DirExist(targetDir)
		DirCreate(targetDir)
	f := FileOpen(targetDir "\" presetName ".ini", "w"), f.Write(objectToIni(presetObj)), f.Close()
	return targetDir "\" presetName ".ini"
}
configToObject(iniStr) {
	returnObj := Map()
	loop parse iniStr, "`n", "`r" {
		if !A_LoopField || SubStr(A_LoopField, 1, 1) = ";"
			continue
		if SubStr(A_LoopField, 1, 1) = "[" {
			section := SubStr(A_LoopField, 2, -1), (returnObj[section] := Map()).CaseSense := 0
			continue
		}
		eqPos := InStr(A_LoopField, "=")
		returnObj[section][SubStr(A_LoopField, 1, eqPos - 1)] := SubStr(A_LoopField, eqPos + 1)
	}
	return returnObj
}

objectToIni(object) {
	static crlf := "`r`n"
	for k,v in object {
		iniStr .= "[" k "]" crlf
		for i,j in v
			iniStr .= i "=" j crlf
	}
	return iniStr
}

nm_ShowPresetDialog(mode, initialDir, title, defaultName := "") {
	static OFN_EXPLORER := 0x00080000
	static OFN_FILEMUSTEXIST := 0x00001000
	static OFN_PATHMUSTEXIST := 0x00000800
	static OFN_OVERWRITEPROMPT := 0x00000002
	static OFN_NOCHANGEDIR := 0x00000008

	filter := "INI Files (*.ini)" Chr(0) "*.ini" Chr(0) "All Files (*.*)" Chr(0) "*.*" Chr(0) Chr(0)
	filterBuf := Buffer(StrPut(filter, "UTF-16") * 2, 0)
	StrPut(filter, filterBuf, "UTF-16")

	fileBuf := Buffer(4096 * 2, 0)
	if (mode = "save" && defaultName != "")
		StrPut(defaultName, fileBuf, "UTF-16")

	flags := OFN_EXPLORER | OFN_PATHMUSTEXIST | OFN_NOCHANGEDIR
	if (mode = "save")
		flags |= OFN_OVERWRITEPROMPT
	else
		flags |= OFN_FILEMUSTEXIST

	ownerHwnd := (IsSet(PresetGui) && IsObject(PresetGui)) ? PresetGui.Hwnd : 0
	ofnSize := (A_PtrSize = 8) ? 152 : 88
	ofn := Buffer(ofnSize, 0)

	if (A_PtrSize = 8) {
		NumPut("UInt", ofnSize, ofn, 0)
		NumPut("Ptr", ownerHwnd, ofn, 8)
		NumPut("Ptr", 0, ofn, 16)
		NumPut("Ptr", filterBuf.Ptr, ofn, 24)
		NumPut("Ptr", 0, ofn, 32)
		NumPut("UInt", 0, ofn, 40)
		NumPut("UInt", 1, ofn, 44)
		NumPut("Ptr", fileBuf.Ptr, ofn, 48)
		NumPut("UInt", fileBuf.Size // 2, ofn, 56)
		NumPut("Ptr", 0, ofn, 64)
		NumPut("UInt", 0, ofn, 72)
		NumPut("Ptr", StrPtr(initialDir), ofn, 80)
		NumPut("Ptr", StrPtr(title), ofn, 88)
		NumPut("UInt", flags, ofn, 96)
		NumPut("UShort", 0, ofn, 100)
		NumPut("UShort", 0, ofn, 102)
		NumPut("Ptr", 0, ofn, 104)
		NumPut("Ptr", 0, ofn, 112)
		NumPut("Ptr", 0, ofn, 120)
		NumPut("Ptr", 0, ofn, 128)
		NumPut("Ptr", 0, ofn, 136)
		NumPut("UInt", 0, ofn, 144)
		NumPut("UInt", 0, ofn, 148)
	} else {
		NumPut("UInt", ofnSize, ofn, 0)
		NumPut("Ptr", ownerHwnd, ofn, 4)
		NumPut("Ptr", 0, ofn, 8)
		NumPut("Ptr", filterBuf.Ptr, ofn, 12)
		NumPut("Ptr", 0, ofn, 16)
		NumPut("UInt", 0, ofn, 20)
		NumPut("UInt", 1, ofn, 24)
		NumPut("Ptr", fileBuf.Ptr, ofn, 28)
		NumPut("UInt", fileBuf.Size // 2, ofn, 32)
		NumPut("Ptr", 0, ofn, 36)
		NumPut("UInt", 0, ofn, 40)
		NumPut("Ptr", StrPtr(initialDir), ofn, 44)
		NumPut("Ptr", StrPtr(title), ofn, 48)
		NumPut("UInt", flags, ofn, 52)
		NumPut("UShort", 0, ofn, 56)
		NumPut("UShort", 0, ofn, 58)
		NumPut("Ptr", 0, ofn, 60)
		NumPut("Ptr", 0, ofn, 64)
		NumPut("Ptr", 0, ofn, 68)
		NumPut("Ptr", 0, ofn, 72)
		NumPut("Ptr", 0, ofn, 76)
		NumPut("UInt", 0, ofn, 80)
		NumPut("UInt", 0, ofn, 84)
	}

	ok := (mode = "save")
		? DllCall("comdlg32\GetSaveFileNameW", "ptr", ofn.Ptr, "int")
		: DllCall("comdlg32\GetOpenFileNameW", "ptr", ofn.Ptr, "int")
	return ok ? StrGet(fileBuf, "UTF-16") : ""
}

nm_CreatePreset(*) {
	global PresetGui, SelectPreset
	PresetName := PresetGui["SetPresetName"].Value
	PresetPath := '.\settings\presets\' PresetName '.ini'
	if (!PresetName)
		return MsgBox("No preset name given.",, "0x1010 T5")
	if (FileExist(".\settings\presets\" PresetName ".ini")) {
		if (MsgBox("Preset " PresetName " already exists. Do you want to overwrite " PresetName "?",, "0x1034") = "no")
			return
		FileDelete(PresetPath)
	}
	nm_createPresetFiles(PresetName)
	nm_includePresets()
	PresetGui["SetPresetName"].Value := ""
	if PresetGui["SelectPreset"].Enabled := !!presetList.length
		PresetGui["SelectPreset"].Text := PresetName
		, SelectPreset := PresetName
		, IniWrite(PresetName, ".\settings\nm_config.ini", "Settings", "SelectPreset")
		, PresetGui["OverwritePreset"].Enabled := 1
		, PresetGui["DeletePreset"].Enabled := 1
		, PresetGui["CopyPreset"].Enabled := 1
		, PresetGui["LoadPreset"].Enabled := 1
		, PresetGui["RenamePreset"].Enabled := 1
		, PresetGui["PresetTimedEnable"].Enabled := 1
	else
		PresetGui["OverwritePreset"].Enabled := 0
		, PresetGui["DeletePreset"].Enabled := 0
		, PresetGui["CopyPreset"].Enabled := 0
		, PresetGui["LoadPreset"].Enabled := 0
		, PresetGui["RenamePreset"].Enabled := 0
		, PresetGui["PresetTimed1"].Enabled := 0
		, PresetGui["PresetTimed2"].Enabled := 0
		, PresetGui["PresetInterval"].Enabled := 0
		, PresetGui["PresetIntervalEdit"].Enabled := 0
		, PresetGui["PresetRepeat"].Enabled := 0
		, PresetGui["PresetTimedEnable"].Enabled := 0
		, PresetGui["PresetTimedEnable"].Value := 0
}

nm_ManagePreset(ctrl,* ) {
	global PresetGui, SelectPreset, PresetTimed1, PresetTimed2
	PresetName := PresetGui["SelectPreset"].Text
	PresetPath := '.\settings\presets\' PresetName '.ini'
	if (!FileExist(PresetPath))
		return MsgBox("Preset '" PresetName "' does not exist.",, "0x1010 T5")
	Switch ctrl.name, 0 {
		case "CopyPreset":
			sourcePath := A_WorkingDir "\settings\presets\" PresetName ".ini"
			if !nm_CopyFileToClipboard(sourcePath)
				return MsgBox("Failed to copy preset file to clipboard.", "Preset", 0x1010)
			MsgBox("Preset " PresetName " copied to clipboard as a file.", "Preset", 0x1040)
		case "RenamePreset":
			NewName := PresetGui["SetPresetName"].Value
			if (!NewName)
				return MsgBox("No preset name given.",, "0x1010 T5")
			FileMove(PresetPath, '.\settings\presets\' NewName '.ini', 1)
			presetList[PresetGui["SelectPreset"].Value] := NewName
			for , v in ["PresetTimed1", "PresetTimed2", "SelectPreset"]
				PresetGui[v].delete(PresetGui["SelectPreset"].value), presetGui[v].Add([NewName])
			PresetGui["SelectPreset"].Text := NewName, SelectPreset := NewName
			IniWrite(NewName, ".\settings\nm_config.ini", "Settings", "SelectPreset")
		case "DeletePreset":
			if (MsgBox("Are you sure you want to delete " PresetName "?",, "0x1034") = "no")
				return
			FileDelete(PresetPath)
			presetList.RemoveAt(PresetGui["SelectPreset"].Value)
			for , v in ["PresetTimed1", "PresetTimed2", "SelectPreset"]
				PresetGui[v].delete(PresetGui["SelectPreset"].Value)
			if (PresetGui["SelectPreset"].enabled := presetList.length)
				PresetGui["SelectPreset"].Value := 1
			else PresetGui["OverwritePreset"].Enabled := 0, PresetGui["DeletePreset"].Enabled := 0, PresetGui["CopyPreset"].Enabled := 0, PresetGui["LoadPreset"].Enabled := 0, PresetGui["RenamePreset"].Enabled := 0, PresetGui["PresetTimed1"].Enabled := 0, PresetGui["PresetTimed2"].Enabled := 0, PresetGui["PresetInterval"].Enabled := 0, PresetGui["PresetIntervalEdit"].Enabled := 0, PresetGui["PresetRepeat"].Enabled := 0, PresetGui["PresetTimedEnable"].Enabled := 0, PresetGui["PresetTimedEnable"].Value := 0
			if PresetTimed1 = SelectPreset
				PresetTimed1 := "", IniWrite(PresetTimed1, ".\settings\nm_config.ini", "Settings", "PresetTimed1")
			if PresetTimed2 = SelectPreset
				PresetTimed2 := "", IniWrite(PresetTimed2, ".\settings\nm_config.ini", "Settings", "PresetTimed2")
			SelectPreset := PresetGui["SelectPreset"].Text
			IniWrite(SelectPreset, ".\settings\nm_config.ini", "Settings", "SelectPreset")
		case "OverwritePreset":
			if Msgbox(
				(
					'Are you sure you want to overwrite ' PresetName '?
					Current settings will be lost.'
				),,0x1034 ) = "no"
					return
			FileDelete(PresetPath)
			nm_createPresetFiles(PresetName)
		case "LoadPreset":
			if Msgbox(
			(
				'Are you sure you want to load ' PresetName '?
				Current settings will be lost.'
			),,0x1034 ) = "no"
				return
			nm_LockTabs()
			PresetGui.Destroy()
			nm_LoadPreset(PresetName)
			nm_LockTabs(0)
	}
}

nm_loadPreset(presetName, * ) {
	global
	local f, preset, config, planters, fields, k,v, i, j
	if !FileExist('.\settings\presets\' presetName '.ini')
		return !MsgBox("Preset appears to be missing: " presetName,"ERROR","0x1010 T10")
	hCursor := DllCall("LoadCursor", "ptr", 0, "int", 0x7F02, "Ptr")
	DllCall("SetCursor", "Ptr", hCursor)
	f := FileOpen('.\settings\presets\' presetName '.ini', "r"), preset := configToObject(f.Read()), f.Close()
	f := FileOpen('.\settings\nm_config.ini', "r"), config := configToObject(f.Read()), f.Close()
	preset.has('General') && (f := FileOpen('.\settings\manual_planters.ini', "r")) && (planters := configToObject(f.Read())) && f.Close()
	preset.Has('Bamboo') &&	(f := FileOpen('.\settings\Field_Config.ini', "r")) && (fields := configToObject(f.Read())) && f.Close()
	for k,v in preset {
		switch k,0 {
			case "Gather", "Boost", "Quests", "Collect", "Planters", "Status", "Settings":
				for i,j in v {
					config[k][i] := j
					%i% := j
					try nm_updateGuiVar(i)
				}
			case "Extensions":
				for i,j in v {
					config[k][i] := j
					%i% := j
					try nm_updateGuiVar(i)
				}
			case "general", "Slot 1", "Slot 2", "Slot 3":
				for i,j in v
					planters[k][i] := j
			default:
				for i,j in v
					fields[k][i] := j
		}
	}
	f := FileOpen('.\settings\nm_config.ini', "w"), f.Write(objectToIni(config)), f.Close()
	preset.Has('General') && (f := FileOpen('.\settings\manual_planters.ini', "w")) && f.Write(objectToIni(planters)) && f.Close()
	preset.Has('Bamboo') && (f := FileOpen('.\settings\Field_Config.ini', "w")) && f.Write(objectToIni(fields)) && f.Close()
	return 1
}

nm_ImportPreset(*) {
	presetFile := nm_GetClipboardFilePath()
	if (presetFile = "")
		return MsgBox("Clipboard does not contain a preset file.",,0x1010)
	SplitPath(presetFile, &fileName, , &ext, &fileNameNoExt)
	if (ext != "ini")
		return MsgBox("Clipboard does not contain a valid .ini preset file.",,0x1010)
	importDir := A_WorkingDir "\settings\presets"
	if !DirExist(importDir)
		DirCreate(importDir)
	destPath := importDir "\" fileName
	if FileExist(destPath) {
		if (MsgBox("Preset " fileNameNoExt " already exists. Overwrite it?",, "0x1034") = "no")
			return
	}
	FileCopy(presetFile, destPath, 1)
	nm_includePresets()
	nm_PresetGuiSyncLists()
	if PresetGui["SelectPreset"].Enabled := !!presetList.length
		PresetGui["SelectPreset"].Text := fileNameNoExt
		, SelectPreset := fileNameNoExt
		, IniWrite(fileNameNoExt, ".\settings\nm_config.ini", "Settings", "SelectPreset")
		, PresetGui["OverwritePreset"].Enabled := 1
		, PresetGui["DeletePreset"].Enabled := 1
		, PresetGui["CopyPreset"].Enabled := 1
		, PresetGui["LoadPreset"].Enabled := 1
		, PresetGui["RenamePreset"].Enabled := 1
		, PresetGui["PresetTimedEnable"].Enabled := 1
	else
		PresetGui["OverwritePreset"].Enabled := 0
		, PresetGui["DeletePreset"].Enabled := 0
		, PresetGui["CopyPreset"].Enabled := 0
		, PresetGui["LoadPreset"].Enabled := 0
		, PresetGui["RenamePreset"].Enabled := 0
		, PresetGui["PresetTimed1"].Enabled := 0
		, PresetGui["PresetTimed2"].Enabled := 0
		, PresetGui["PresetInterval"].Enabled := 0
		, PresetGui["PresetIntervalEdit"].Enabled := 0
		, PresetGui["PresetRepeat"].Enabled := 0
		, PresetGui["PresetTimedEnable"].Enabled := 0
		, PresetGui["PresetTimedEnable"].Value := 0
	MsgBox("Preset imported:`n" fileNameNoExt)
	return !!presetList.length
}

nm_PresetGuiSyncLists(*){
	global PresetGui, presetList
	if !(IsSet(PresetGui) && IsObject(PresetGui))
		return
	for , ctrlName in ["SelectPreset", "PresetTimed1", "PresetTimed2"] {
		ctrl := PresetGui[ctrlName]
		try count := ctrl.GetCount()
		catch
			count := 0
		while (count > 0) {
			try ctrl.Delete(1)
			count -= 1
		}
		for , name in presetList
			ctrl.Add([name])
	}
}
nm_PresetGUI(*){
	global
	local GuiCtrl
	nm_includePresets()
	if IsSet(PresetGui) && IsObject(PresetGui)
		PresetGui.Destroy()
	MainGui.GetPos(&gx, &gy, &gw, &gh)
	PresetGui:=Gui("-MinimizeBox +Owner" MainGui.Hwnd, "Preset Settings")
	PresetGui.Show("x" gx+80 " y" gy+35 " w306 h244")
	PresetGui.SetFont("s9", "Segoe UI")
	PresetGui.Add("GroupBox", "x4 y2 w100 h120", "Creation")
	(GuiCtrl := PresetGui.Add("Edit", "x9 y20 w90 h21 vSetPresetName Limit15")).OnEvent("Change", FileNameCleanup)
    SendMessage 0x1501, 1, StrPtr("Name"), GuiCtrl
	PresetGui.Add("Button", "x9 y45 w90 h21 vCreatePreset", "Create New").OnEvent("Click", nm_CreatePreset)
	PresetGui.Add("Button", "x9 y70 w90 h21 vImportPreset", "Import").OnEvent("Click", nm_ImportPreset)
	PresetGui.Add("Button", "x9 y95 w75 h21 vRenamePreset", "Rename").OnEvent("Click", nm_ManagePreset)
	PresetGui.Add("Button", "x88 y98 w10 h15", "?").OnEvent("Click", (*) => MsgBox("Select a preset under the Manage settings, and fill out a new name in the editbox under Creation settings, Then click Rename and your preset will be re-named.", "Help","0x1040"))
	PresetGui.Add("GroupBox", "x108 y2 w100 h120", "Manage")
	(GuiCtrl := PresetGui.Add("DropDownList", "x113 y20 w90 vSelectPreset", presetlist)).Section := "Settings", GuiCtrl.Text := SelectPreset, GuiCtrl.OnEvent("Change", nm_saveConfig)
	PresetGui.Add("Button", "x113 y45 w45 h20 vOverwritePreset", "Save").OnEvent("Click", nm_ManagePreset)
	PresetGui.Add("Button", "x158 yp w45 hp vDeletePreset", "Delete").OnEvent("Click", nm_ManagePreset)
	PresetGui.Add("Button", "x113 yp+25 w90 hp vCopyPreset", "Export").OnEvent("Click", nm_ManagePreset)
	PresetGui.Add("Button", "x113 yp+25 wp hp vLoadPreset", "Load Preset").OnEvent("Click", nm_ManagePreset)
	PresetGui.Add("GroupBox", "x212 y2 w100 h120", "Timed")
	(GuiCtrl := PresetGui.Add("CheckBox", "x217 y16 w55 h16 vPresetTimedEnable", "Enable")).Section := "Settings", GuiCtrl.Value := PresetTimedEnable, GuiCtrl.OnEvent("Click", nm_saveConfig), GuiCtrl.OnEvent("Click", hideTimed)
	(GuiCtrl := PresetGui.Add("DropDownList", "x217 y33 w90 vPresetTimed1", presetlist)).Section := "Settings", GuiCtrl.Text := PresetTimed1, GuiCtrl.OnEvent("Change", nm_saveConfig)
	PresetGui.Add("Text", "x219 y59", "Hours:")
	if !IsNumber(PresetInterval)
		IniWrite(12, ".\settings\nm_config.ini", "Settings", "PresetInterval")
	PresetGui.Add("Edit", "x258 y58 w49 h18 limit3 Number vPresetIntervalEdit").OnEvent("Change", (*)=>nm_saveConfig(PresetGui["PresetInterval"]))
	(GuiCtrl := PresetGui.Add("UpDown", "vPresetInterval range0-999", ValidateNumber(&PresetInterval, 12))).Section := "Settings", GuiCtrl.OnEvent("Change", nm_saveConfig)
	(GuiCtrl := PresetGui.Add("DropDownList", "x217 y79 w90 vPresetTimed2", presetlist)).Section := "Settings", GuiCtrl.Text := PresetTimed2, GuiCtrl.OnEvent("Change", nm_saveConfig)
	(GuiCtrl := PresetGui.Add("CheckBox", "x218 y103 w55 h16 vPresetRepeat", "Repeat")).Section := "Settings", GuiCtrl.Value := PresetRepeat, GuiCtrl.OnEvent("Click", nm_saveConfig), GuiCtrl.OnEvent("Click", (ctrl, *) => PresetGui["PresetTimed1"].Enabled := ctrl.Value)
	if (presetlist.Length=0) {
		For k, v in ["SelectPreset", "CopyPreset", "DeletePreset", "OverwritePreset", "LoadPreset", "RenamePreset", "PresetTimedEnable"]
			PresetGui[v].enabled:=0
		if PresetTimedEnable
			PresetGui["PresetTimedEnable"].Value := 0, IniWrite(0, ".\settings\nm_config.ini", "Settings", "PresetTimedEnable") PresetTimedEnable := 0
	}
	if (!PresetTimedEnable || presetlist.Length=0)
		For , v in ["PresetTimed1", "PresetInterval", "PresetTimed2", "PresetRepeat", "PresetIntervalEdit"]
			PresetGui[v].enabled:=0
	PresetGui.Add("GroupBox", "x4 y126 w308 h112", "Included Settings")
	PresetGui.Add("Button", "x107 y127 w10 h15", "?").OnEvent("Click", (*) => MsgBox("The Included Settings, each checkbox represents a different tab in natro macro to save.`n`nThere are a few exceptions:`nPS Link is your private server Link, Discord is the discord settings (screenshots, pings), Token/Webhook is your Bot Token and Webhook along with all your channel IDs and UserID, Extensions is the extension settings tab, and Field Defaults is your saved gather settings for each field.", "Help", "0x1040"))
	PresetGui.Add("CheckBox", "x9 yp+18 w60 h16 +Checked vPresetGather", "Gather")
	PresetGui.Add("CheckBox", "x9 yp+18 w55 h16 +Checked vPresetQuest", "Quest")
	PresetGui.Add("CheckBox", "x9 yp+18 w60 h16 +Checked vPresetSettings", "Settings")
	PresetGui.Add("CheckBox", "x9 yp+18 w58 h16 vPresetDiscord", "Discord")
	PresetGui.Add("Text", "x72 y144 w1 h67 0x7")
	PresetGui.Add("CheckBox", "x78 y144 w106 h16 +Checked vPresetFDefaults", "Field Defaults")
	PresetGui.Add("CheckBox", "x78 yp+18 w45 h16 +Checked vPresetMisc", "Misc")
	PresetGui.Add("CheckBox", "x78 yp+18 w110 h16 +Checked vPresetExtensions", "Extensions")
	PresetGui.Add("CheckBox", "x78 yp+18 w60 h16 vPresetPrivateServer", "PS Link")
	PresetGui.Add("CheckBox", "x78 yp+18 w106 h16 vPresetWebBot", "Token/Webhook").OnEvent("Click", ConfirmWebBot)
	PresetGui.Add("Text", "x185 y144 w1 h67 0x7")
	PresetGui.Add("CheckBox", "x192 y144 w48 h16 +Checked vPresetBoost", "Boost").OnEvent("Click", hideTimer)
	PresetGui.Add("CheckBox", "x255 yp w55 h16 vPresetBoostTimers", "Timers")
	PresetGui.Add("CheckBox", "x192 yp+18 w57 h16 +Checked vPresetCollect", "Collect").OnEvent("Click", hideTimer)
	PresetGui.Add("CheckBox", "x255 yp w55 h16 vPresetCollectTimers", "Timers")
	PresetGui.Add("CheckBox", "x192 yp+18 w40 h16 +Checked vPresetKill", "Kill").OnEvent("Click", hideTimer)
	PresetGui.Add("CheckBox", "x255 yp w55 h16 vPresetKillTimers", "Timers")
	PresetGui.Add("CheckBox", "x192 yp+18 w59 h16 +Checked vPresetPlanters", "Planters").OnEvent("Click", hideTimer)
	PresetGui.Add("CheckBox", "x255 yp w55 h16 vPresetPlantersTimers", "Timers")
}

nm_preset() {
	global
	local preset
	if (lastPresetChange=0)
		lastPresetChange:=nowUnix(),IniWrite(lastPresetChange, ".\settings\nm_config.ini", "Settings", "lastPresetChange")
	if !PresetTimedEnable || (!PresetRepeat && LastPreset = 1)
		return
	preset := (LastPreset) ? PresetTimed1 : PresetTimed2
	if (nowUnix() - lastPresetChange > (presetInterval || 12) * 3600000) {
		if (preset!="" && (PresetTimed1!=PresetTimed2 && LastPreset))
			nm_loadPreset(preset), nm_setStatus("Preset", "Loaded preset '" preset "'. Changed from preset '" (LastPreset ? PresetTimed2 : PresetTimed1) "'. " presetInterval " hours remaining.")
		else
			nm_setStatus("Preset", "Failed to change presets. " (PresetTimed1=PresetTimed2 ? "Both slots have the same preset." : "No preset given for slot " (LastPreset ? "1" : "2")) ". Skipping preset change." presetInterval " hours remaining.")
		lastPresetChange := nowUnix()
		LastPreset := PresetRepeat * !LastPreset || 1
		IniWrite(LastPreset, ".\settings\nm_config.ini", "Settings", "LastPreset")
		IniWrite(lastPresetChange, ".\settings\nm_config.ini", "Settings", "lastPresetChange")
	}
}



nm_PresetCycleEnsureDefaults() {
	global PresetCycleEnabled, PresetCycleSlotA, PresetCycleSlotB, PresetCycleIntervalHours, PresetCycleRepeat, PresetCycleActiveSlot, PresetCycleLastSwitch
	if !IsSet(PresetCycleEnabled)
		PresetCycleEnabled := 0
	if !IsSet(PresetCycleSlotA)
		PresetCycleSlotA := ""
	if !IsSet(PresetCycleSlotB)
		PresetCycleSlotB := ""
	if !IsSet(PresetCycleIntervalHours)
		PresetCycleIntervalHours := 1
	if !IsSet(PresetCycleRepeat)
		PresetCycleRepeat := 0
	if !IsSet(PresetCycleActiveSlot)
		PresetCycleActiveSlot := ""
	if !IsSet(PresetCycleLastSwitch)
		PresetCycleLastSwitch := 0
	PresetCycleIntervalHours := ValidateNumber(&PresetCycleIntervalHours, 1)
	if (PresetCycleIntervalHours < 1)
		PresetCycleIntervalHours := 1
	PresetCycleLastSwitch := ValidateNumber(&PresetCycleLastSwitch, 0)
}

nm_PresetCycleGUI(*) {
	global MainGui, PresetCycleGui, PresetCycleEnabled, PresetCycleSlotA, PresetCycleSlotB, PresetCycleIntervalHours, PresetCycleRepeat, PresetCycleActiveSlot, PresetCycleLastSwitch
	local GuiCtrl

	nm_PresetCycleEnsureDefaults()
	try {
		if (IsSet(PresetCycleGui) && IsObject(PresetCycleGui)) {
			try PresetCycleGui.Destroy()
			PresetCycleGui := ""
		}
		PresetCycleGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MainGui.Hwnd, "Preset Cycle")
		PresetCycleGui.OnEvent("Close", nm_PresetCycleGuiClose)
		PresetCycleGui.SetFont("s8 cDefault Norm", "Tahoma")
		PresetCycleGui.Add("GroupBox", "x8 y8 w370 h191", "Preset Cycle Scheduler")

		(GuiCtrl := PresetCycleGui.Add("CheckBox", "x18 y24 vPresetCycleEnabled Checked" PresetCycleEnabled, "Enable preset cycle")).Section := "Settings"
		GuiCtrl.OnEvent("Click", nm_PresetCycleSave)

		PresetCycleGui.Add("Text", "x18 y51 w45 +BackgroundTrans", "Slot A:")
		(GuiCtrl := PresetCycleGui.Add("Edit", "x70 y47 w205 h20 vPresetCycleSlotA", PresetCycleSlotA)).Section := "Settings"
		GuiCtrl.OnEvent("Change", nm_PresetCycleSave)
		PresetCycleGui.Add("Button", "x280 y47 w40 h20 vPresetCycleBrowseA", "Browse").OnEvent("Click", nm_PresetCycleBrowse)
		PresetCycleGui.Add("Button", "x325 y47 w45 h20 vPresetCycleClearA", "Clear").OnEvent("Click", nm_PresetCycleClear)

		PresetCycleGui.Add("Text", "x18 y78 w45 +BackgroundTrans", "Slot B:")
		(GuiCtrl := PresetCycleGui.Add("Edit", "x70 y74 w205 h20 vPresetCycleSlotB", PresetCycleSlotB)).Section := "Settings"
		GuiCtrl.OnEvent("Change", nm_PresetCycleSave)
		PresetCycleGui.Add("Button", "x280 y74 w40 h20 vPresetCycleBrowseB", "Browse").OnEvent("Click", nm_PresetCycleBrowse)
		PresetCycleGui.Add("Button", "x325 y74 w45 h20 vPresetCycleClearB", "Clear").OnEvent("Click", nm_PresetCycleClear)

		PresetCycleGui.Add("Text", "x18 y104 w96 +BackgroundTrans", "Interval (hours):")
		(GuiCtrl := PresetCycleGui.Add("Edit", "x120 y100 w50 h20 limit4 number vPresetCycleIntervalHours", ValidateNumber(&PresetCycleIntervalHours, 1))).Section := "Settings"
		GuiCtrl.OnEvent("Change", nm_PresetCycleSave)
		(GuiCtrl := PresetCycleGui.Add("CheckBox", "x190 y101 vPresetCycleRepeat Checked" PresetCycleRepeat, "Repeat")).Section := "Settings"
		GuiCtrl.OnEvent("Click", nm_PresetCycleSave)

		PresetCycleGui.Add("Text", "x18 y130 w334 h32 vPresetCycleState +BackgroundTrans", "")
		PresetCycleGui.Add("Button", "x18 y167 w95 h22 vPresetCycleSave", "Save / Apply").OnEvent("Click", nm_PresetCycleSave)
		PresetCycleGui.Add("Button", "x120 y167 w85 h22 vPresetCycleApplyNow", "Apply Now").OnEvent("Click", nm_PresetCycleApplyNow)

		PresetCycleGui.Show("w388 h198")
		nm_PresetCycleSyncGui()
	} catch as err {
		PresetCycleGui := ""
		nm_setStatus("Preset Cycle", "Open failed")
		MsgBox("Preset Cycle dialog failed to open.`n`n" err.Message, "Preset Cycle", 0x10)
	}
}
nm_PresetCycleLaunch(*) {
	MsgBox("Preset Cycle launcher clicked", "Preset Cycle", 0x40)
	nm_PresetCycleGUI()
}
nm_PresetCycleGuiClose(*) {
	global PresetCycleGui
	if (IsSet(PresetCycleGui) && IsObject(PresetCycleGui)) {
		try PresetCycleGui.Destroy()
		PresetCycleGui := ""
	}
}
nm_PresetCycleSyncGui(*) {
	global PresetCycleGui, PresetCycleEnabled, PresetCycleSlotA, PresetCycleSlotB, PresetCycleIntervalHours, PresetCycleRepeat, PresetCycleActiveSlot, PresetCycleLastSwitch
	nm_PresetCycleEnsureDefaults()
	if !(IsSet(PresetCycleGui) && IsObject(PresetCycleGui))
		return
	try {
		PresetCycleGui["PresetCycleEnabled"].Value := !!PresetCycleEnabled
		PresetCycleGui["PresetCycleSlotA"].Text := nm_PresetCycleNormalizePresetId(PresetCycleSlotA)
		PresetCycleGui["PresetCycleSlotB"].Text := nm_PresetCycleNormalizePresetId(PresetCycleSlotB)
		PresetCycleGui["PresetCycleIntervalHours"].Value := ValidateNumber(&PresetCycleIntervalHours, 1)
		PresetCycleGui["PresetCycleRepeat"].Value := !!PresetCycleRepeat
		nm_PresetCycleUpdateStateText()
	}
}
nm_PresetCycleUpdateStateText(*) {
	global PresetCycleGui, PresetCycleEnabled, PresetCycleSlotA, PresetCycleSlotB, PresetCycleIntervalHours, PresetCycleRepeat, PresetCycleActiveSlot, PresetCycleLastSwitch
		, MacroState
	nm_PresetCycleEnsureDefaults()
	if !(IsSet(PresetCycleGui) && IsObject(PresetCycleGui))
		return
	slotA := nm_PresetCycleNormalizePresetId(PresetCycleSlotA), slotB := nm_PresetCycleNormalizePresetId(PresetCycleSlotB)
	activeSlot := nm_PresetCycleNormalizeActiveSlot(PresetCycleActiveSlot)
	activeText := activeSlot ? activeSlot : "None"
	if (SubStr(Trim(PresetCycleActiveSlot), -1) = "!")
		activeText .= " (done)"
	interval := ValidateNumber(&PresetCycleIntervalHours, 1)
	stateText := (PresetCycleEnabled ? "Enabled" : "Disabled")
	stateText .= " | Interval: " interval "h"
	stateText .= " | Repeat: " (PresetCycleRepeat ? "On" : "Off")
	stateText .= " | Slot A: " (slotA ? slotA : "Empty")
	stateText .= " | Slot B: " (slotB ? slotB : "Empty")
	stateText .= " | Active: " activeText
	stateText .= " | Last: " (PresetCycleLastSwitch ? PresetCycleLastSwitch : "0")
	stateText .= " | Macro: " ((MacroState = 2) ? "Running" : (MacroState = 1) ? "Paused" : "Stopped")
	stateText .= " | Stop keeps slots/state"
	try PresetCycleGui["PresetCycleState"].Text := stateText
}
nm_PresetCycleSave(GuiCtrl?, *) {
	global PresetCycleGui, PresetCycleEnabled, PresetCycleSlotA, PresetCycleSlotB, PresetCycleIntervalHours, PresetCycleRepeat, PresetCycleActiveSlot, PresetCycleLastSwitch
	nm_PresetCycleEnsureDefaults()
	if !(IsSet(PresetCycleGui) && IsObject(PresetCycleGui))
		return
	PresetCycleEnabled := PresetCycleGui["PresetCycleEnabled"].Value ? 1 : 0
	PresetCycleSlotA := nm_PresetCycleNormalizePresetId(PresetCycleGui["PresetCycleSlotA"].Text)
	PresetCycleSlotB := nm_PresetCycleNormalizePresetId(PresetCycleGui["PresetCycleSlotB"].Text)
	PresetCycleIntervalHours := PresetCycleGui["PresetCycleIntervalHours"].Text
	ValidateNumber(&PresetCycleIntervalHours, 1)
	if (PresetCycleIntervalHours < 1)
		PresetCycleIntervalHours := 1
	PresetCycleRepeat := PresetCycleGui["PresetCycleRepeat"].Value ? 1 : 0
	PresetCycleActiveSlot := Trim(PresetCycleActiveSlot)
	PresetCycleLastSwitch := ValidateNumber(&PresetCycleLastSwitch, 0)
	try PresetCycleGui["PresetCycleIntervalHours"].Value := PresetCycleIntervalHours
	try PresetCycleGui["PresetCycleSlotA"].Text := PresetCycleSlotA
	try PresetCycleGui["PresetCycleSlotB"].Text := PresetCycleSlotB
	IniWrite PresetCycleEnabled, "settings\nm_config.ini", "Settings", "PresetCycleEnabled"
	IniWrite PresetCycleSlotA, "settings\nm_config.ini", "Settings", "PresetCycleSlotA"
	IniWrite PresetCycleSlotB, "settings\nm_config.ini", "Settings", "PresetCycleSlotB"
	IniWrite PresetCycleIntervalHours, "settings\nm_config.ini", "Settings", "PresetCycleIntervalHours"
	IniWrite PresetCycleRepeat, "settings\nm_config.ini", "Settings", "PresetCycleRepeat"
	IniWrite PresetCycleActiveSlot, "settings\nm_config.ini", "Settings", "PresetCycleActiveSlot"
	IniWrite PresetCycleLastSwitch, "settings\nm_config.ini", "Settings", "PresetCycleLastSwitch"
	nm_PresetCycleUpdateStateText()
}
nm_PresetCycleBrowse(GuiCtrl, *) {
	global PresetCycleGui
	if !(IsSet(PresetCycleGui) && IsObject(PresetCycleGui))
		return
	slot := (GuiCtrl.Name = "PresetCycleBrowseA") ? "A" : "B"
	try PresetCycleGui["PresetCycleSlot" slot].Text := nm_PresetCycleNormalizePresetId(FileSelect(1, A_WorkingDir "\patterns", "Select Pattern File", "AHK Files (*.ahk)"))
	nm_PresetCycleSave()
}
nm_PresetCycleClear(GuiCtrl, *) {
	global PresetCycleGui
	if !(IsSet(PresetCycleGui) && IsObject(PresetCycleGui))
		return
	slot := (GuiCtrl.Name = "PresetCycleClearA") ? "A" : "B"
	try PresetCycleGui["PresetCycleSlot" slot].Text := ""
	nm_PresetCycleSave()
}
nm_PresetCycleApplyNow(*) {
	nm_PresetCycleSave()
	nm_PresetCycleTick(1)
}
nm_PresetCycleNormalizePresetId(value) {
	value := Trim(value)
	if (value = "")
		return ""
	SplitPath value, , , , &nameNoExt
	return nameNoExt ? nameNoExt : value
}
nm_PresetCycleNormalizeActiveSlot(value) {
	value := Trim(value)
	if (value = "")
		return ""
	if (SubStr(value, -1) = "!")
		value := SubStr(value, 1, -1)
	value := StrUpper(value)
	return ((value = "A") || (value = "B")) ? value : ""
}
nm_PresetCycleApplyPreset(presetId) {
	global patterns, FieldDefault, FieldName, FieldPattern, CurrentField, CurrentFieldNum, MainGui
	if !patterns.Has(presetId)
		return 0
	FieldPattern := presetId
	if (FieldName && FieldDefault.Has(FieldName))
		FieldDefault[FieldName]["pattern"] := presetId
	if (CurrentField && FieldDefault.Has(CurrentField))
		FieldDefault[CurrentField]["pattern"] := presetId
	if (CurrentFieldNum >= 1 && CurrentFieldNum <= 3) {
		try MainGui["FieldPattern" CurrentFieldNum].Text := presetId
		try MainGui["FieldPattern" CurrentFieldNum].Redraw()
	}
	return 1
}
nm_PresetCycleTick(force := 0) {
	global patterns, MacroState, PresetCycleEnabled, PresetCycleSlotA, PresetCycleSlotB
		, PresetCycleIntervalHours, PresetCycleRepeat, PresetCycleActiveSlot, PresetCycleLastSwitch
	static lastNotice := ""

	nm_PresetCycleEnsureDefaults()
	if (!PresetCycleEnabled) {
		notice := "Scheduler disabled"
		if (notice != lastNotice) {
			nm_setStatus("Preset Cycle", notice)
			lastNotice := notice
		}
		return 0
	}
	if (!force && ((MacroState != 2) || A_IsPaused))
		return 0

	slotA := nm_PresetCycleNormalizePresetId(PresetCycleSlotA)
	slotB := nm_PresetCycleNormalizePresetId(PresetCycleSlotB)
	activeSlot := nm_PresetCycleNormalizeActiveSlot(PresetCycleActiveSlot)
	intervalHours := ValidateNumber(&PresetCycleIntervalHours, 1)
	if (intervalHours < 1)
		intervalHours := 1

	if (!slotA || !slotB) {
		notice := (!slotA && !slotB) ? "Slot A and B are empty" : (!slotA ? "Slot A is empty" : "Slot B is empty")
		if (notice != lastNotice) {
			nm_setStatus("Preset Cycle", notice)
			lastNotice := notice
		}
		return 0
	}

	if (slotA = slotB) {
		notice := "Slots use the same preset"
		if (notice != lastNotice) {
			nm_setStatus("Preset Cycle", notice)
			lastNotice := notice
		}
		return 0
	}

	if (activeSlot && !PresetCycleRepeat) {
		notice := "Repeat completed"
		if (notice != lastNotice) {
			nm_setStatus("Preset Cycle", notice)
			lastNotice := notice
		}
		return 0
	}

	now := nowUnix()
	if !PresetCycleLastSwitch {
		PresetCycleLastSwitch := now
		try IniWrite PresetCycleLastSwitch, "settings\nm_config.ini", "Settings", "PresetCycleLastSwitch"
		if (!force) {
			nm_PresetCycleUpdateStateText()
			return 0
		}
	} else {
		PresetCycleLastSwitch := ValidateNumber(&PresetCycleLastSwitch, now)
	}

	if (!force && ((now - PresetCycleLastSwitch) < (intervalHours * 3600)))
		return 0

	nextSlot := (activeSlot = "A") ? "B" : "A"
	presetId := (nextSlot = "A") ? slotA : slotB
	if !patterns.Has(presetId) {
		notice := "Invalid preset target"
		if (notice != lastNotice) {
			nm_setStatus("Preset Cycle", notice)
			lastNotice := notice
		}
		return 0
	}

	if !nm_PresetCycleApplyPreset(presetId) {
		notice := "Invalid preset target"
		if (notice != lastNotice) {
			nm_setStatus("Preset Cycle", notice)
			lastNotice := notice
		}
		return 0
	}

	PresetCycleLastSwitch := now
	PresetCycleActiveSlot := nextSlot
	if !PresetCycleRepeat
		PresetCycleActiveSlot .= "!"
	try IniWrite PresetCycleActiveSlot, "settings\nm_config.ini", "Settings", "PresetCycleActiveSlot"
	try IniWrite PresetCycleLastSwitch, "settings\nm_config.ini", "Settings", "PresetCycleLastSwitch"
	nm_PresetCycleUpdateStateText()
	nm_setStatus("Preset Cycle", "Switched to " presetId)
	lastNotice := ""
	return 1
}

nm_AutoStartManager(*){
	global ASMGui

	if A_IsAdmin
		MsgBox "
		(
		Natro Macro has been run as administrator!
		Auto-Start Manager can only launch Natro Macro on logon without admin privileges.

		If you need to run Natro Macro as admin, either:
		- fix the reason why admin is required (reinstall Roblox unelevated, move Natro Macro folder)
		- manually set up a Scheduled Task in Task Scheduler with 'Run with highest privileges' checked
		- disable UAC (not recommended at all!)
		)", "Auto-Start Manager", 0x40030 " T120 Owner" MainGui.Hwnd

	if !(task := RegRead("HKCU\Software\Microsoft\Windows\CurrentVersion\Run", "NatroMacro", ""))
		validScript := 0, autostart := 0, delay := "None", status := 1
	else
	{
		; modified from Args() By SKAN,  http://goo.gl/JfMNpN,  CD:23/Aug/2014 | MD:24/Aug/2014
		A := [], pArgs := DllCall("Shell32\CommandLineToArgvW", "Str",task, "PtrP",&nArgs:=0, "Ptr")
		Loop nArgs
			A.Push(StrGet(NumGet((A_Index - 1) * A_PtrSize + pArgs, "UPtr"), "UTF-16"))
		DllCall("LocalFree", "Ptr", pArgs)

		validScript := (A.Has(1) && (A[1] = A_WorkingDir "\START.bat"))
		autostart := (A.Has(2) && (A[2] = 1))
		delay := (A.Has(4) && IsNumber(A[4])) ? hmsFromSeconds(A[4]) : "None"
		status := validScript ? 0 : 2
	}

	w := 260, h := 200
	GuiClose(*){
		if (IsSet(ASMGui) && IsObject(ASMGui))
			ASMGui.Destroy(), ASMGui := ""
	}
	GuiClose()
	ASMGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MainGui.Hwnd, "Auto-Start Manager")
	ASMGui.OnEvent("Close", GuiClose)
	ASMGui.SetFont("s11 cDefault Bold", "Tahoma")
	ASMGui.Add("Text", "x0 y4 vStatusLabel", "Current Status: ")
	ASMGui.Add("Text", "x0 y4 vStatusVal c" ((status > 0) ? "Red" : "Green"), (status > 0) ? "Inactive" : "Active")
	CenterText(ASMGui["StatusLabel"], ASMGui["StatusVal"], ASMGui["StatusLabel"])
	ASMGui.SetFont("s9 cDefault Bold", "Tahoma")
	ASMGui.Add("Text", "x0 y24 w" w " h36 vStatusText +Center c" ((status > 0) ? "Red" : "Green")
		, ((status = 0) ? "Natro Macro will automatically start on user login using the settings below:"
		: (status = 1) ? "No Natro Macro auto-start found!`nUse the 'Add' button below."
		: "Your auto-start needs updating!`nUse 'Add' to create a new auto-start."))

	ASMGui.Add("Text", "x0 yp+34 vNTLabel", "Natro Macro Path: ")
	ASMGui.Add("Text", "x0 yp vNTVal c" ((validScript) ? "Green" : "Red"), (status = 1) ? "None" : (validScript) ? "Valid" : "Invalid")
	CenterText(ASMGui["NTLabel"], ASMGui["NTVal"], ASMGui["StatusText"])
	ASMGui.Add("Text", "x0 yp+16 vASLabel", "Start Macro On Run: ")
	ASMGui.Add("Text", "x0 yp vASVal c" ((autostart) ? "Green" : "Red"), (status = 1) ? "None" : (autostart) ? "Enabled" : "Disabled")
	CenterText(ASMGui["ASLabel"], ASMGui["ASVal"], ASMGui["StatusText"])
	ASMGui.Add("Text", "x0 yp+16 w" w " vDelay +Center", "Delay Duration: " delay)

	ASMGui.Add("Button", "x10 yp+22 w115 h24", "Remove").OnEvent("Click", RemoveButton)
	ASMGui.Add("Button", "x135 yp w115 h24", "Add").OnEvent("Click", AddButton)

	ASMGui.Add("GroupBox", "x5 yp+30 w250 h54 Section", "New Task Settings")
	ASMGui.SetFont("s8 cDefault Norm", "Tahoma")
	ASMGui.Add("CheckBox", "vAutoStartCheck x12 ys+18 Checked", "Start Macro on Run")
	ASMGui.Add("Text", "x13 yp+16", "Delay Before Run:")
	ASMGui.Add("Text", "vDelayText x+0 yp w50 +Center", "0s")
	ASMGui.Add("UpDown", "vDelayDuration x+0 yp-1 w10 h16 -16 Range0-3599", 0).OnEvent("Change", ChangeDelay)

	ASMGui.Show("w" w-10 " h" h-10)
}
ChangeDelay(*)
{
	ASMGui["DelayText"].Text := hmsFromSeconds(ASMGui["DelayDuration"].Value)
}
AddButton(*)
{
	global
	local task, autostart, secs

	if (task := RegRead("HKCU\Software\Microsoft\Windows\CurrentVersion\Run", "NatroMacro", ""))
		if (MsgBox("Are you sure?`nThis will overwrite the existing Natro Macro auto-start!", "Overwrite Existing Entry", 0x40024 " T30 Owner" ASMGui.Hwnd) != "Yes")
			return

	autostart := ASMGui["AutoStartCheck"].Value
	secs := ASMGui["DelayDuration"].Value

	RegWrite '"' A_WorkingDir '\START.bat"'
		. ((autostart = 1) ?  ' "1"' : ' ""')		; autostart parameter
		. ' ""'										; existing heartbeat PID
		. ((secs > 0) ?  ' "' secs '"' : ' ""')		; delay before run (.bat)
		, "REG_SZ", "HKCU\Software\Microsoft\Windows\CurrentVersion\Run", "NatroMacro"

	ASMGui["Delay"].Text := "Delay Duration: " ((secs > 0) ? hmsFromSeconds(secs) : "None")
	ASMGui["StatusVal"].SetFont("cGreen", "Tahoma"), ASMGui["StatusVal"].Text := "Active"
	CenterText(ASMGui["StatusLabel"], ASMGui["StatusVal"], ASMGui["StatusLabel"])
	ASMGui["StatusText"].SetFont("cGreen"), ASMGui["StatusText"].Text := "Natro Macro will automatically start on user login using the settings below:"
	ASMGui["NTVal"].SetFont("cGreen"), ASMGui["NTVal"].Text := "Valid"
	CenterText(ASMGui["NTLabel"], ASMGui["NTVal"], ASMGui["StatusText"])
	ASMGui["ASVal"].SetFont((autostart = 1) ? "cGreen" : "cRed"), ASMGui["ASVal"].Text := (autostart = 1) ? "Enabled" : "Disabled"
	CenterText(ASMGui["ASLabel"], ASMGui["ASVal"], ASMGui["StatusText"])
}
RemoveButton(*)
{
	global

	try RegDelete "HKCU\Software\Microsoft\Windows\CurrentVersion\Run", "NatroMacro"
	catch
	{
		; show msgbox
	}
	else
	{
		ASMGui["Delay"].Text := "Delay Duration: None"
		ASMGui["StatusVal"].SetFont("cRed", "Tahoma"), ASMGui["StatusVal"].Text := "Inactive"
		CenterText(ASMGui["StatusLabel"], ASMGui["StatusVal"], ASMGui["StatusLabel"])
		ASMGui["StatusText"].SetFont("cRed"), ASMGui["StatusText"].Text := "No Natro Macro auto-start found!`nUse the 'Add' button below."
		ASMGui["NTVal"].SetFont("cRed"), ASMGui["NTVal"].Text := "None"
		CenterText(ASMGui["NTLabel"], ASMGui["NTVal"], ASMGui["StatusText"])
		ASMGui["ASVal"].SetFont("cRed"), ASMGui["ASVal"].Text := "None"
		CenterText(ASMGui["ASLabel"], ASMGui["ASVal"], ASMGui["StatusText"])
	}
}
nm_NightAnnouncementGUI(*){
	global
	GuiClose(*){
		if (IsSet(NightGui) && IsObject(NightGui))
			NightGui.Destroy(), NightGui := ""
	}
	GuiClose()
	NightGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MainGui.Hwnd, "Announce Night Detection")
	NightGui.OnEvent("Close", GuiClose)
	NightGui.SetFont("s8 cDefault Bold", "Tahoma")
	NightGui.Add("GroupBox", "x5 y2 w290 h65", "Settings")
	NightGui.Add("CheckBox", "x73 y2 vNightAnnouncementCheck Checked" NightAnnouncementCheck, "Enabled").OnEvent("Click", nm_NightAnnouncementCheck)
	NightGui.SetFont("Norm")
	NightGui.Add("Button", "x150 y1 w135 h16", "What does this do?").OnEvent("Click", nm_NightAnnouncementHelp)
	NightGui.Add("Text", "x15 y23", "Name:")
	NightGui.Add("Edit", "x48 y21 w75 h18 vNightAnnouncementName Disabled" (NightAnnouncementCheck = 0), NightAnnouncementName).OnEvent("Change", nm_saveNightAnnouncementName)
	NightGui.Add("Text", "x130 y23", "Ping ID:")
	NightGui.Add("Edit", "x170 y21 w115 h18 vNightAnnouncementPingID Disabled" (NightAnnouncementCheck = 0), NightAnnouncementPingID).OnEvent("Change", nm_saveNightAnnouncementPingID)
	NightGui.Add("Text", "x15 y45", "Webhook:")
	NightGui.Add("Edit", "x67 y43 w218 h18 vNightAnnouncementWebhook Disabled" (NightAnnouncementCheck = 0), NightAnnouncementWebhook).OnEvent("Change", nm_saveNightAnnouncementWebhook)
	NightGui.Show("w290 h62")
}
nm_NightAnnouncementCheck(*){
	global NightAnnouncementCheck, NightGui
	NightAnnouncementCheck := NightGui["NightAnnouncementCheck"].Value
	PostSubmacroMessage("Status", 0x5552, 220, NightAnnouncementCheck)
	IniWrite NightAnnouncementCheck, "settings\nm_config.ini", "Status", "NightAnnouncementCheck"
	NightGui["NightAnnouncementName"].Enabled := NightGui["NightAnnouncementPingID"].Enabled := NightGui["NightAnnouncementWebhook"].Enabled := NightAnnouncementCheck
}
nm_saveNightAnnouncementName(GuiCtrl, *){
	global NightAnnouncementName
	p := EditGetCurrentCol(GuiCtrl)
	NewNightAnnouncementName := GuiCtrl.Value

	if InStr(NewNightAnnouncementName, "\")
	{
		GuiCtrl.Value := NightAnnouncementName
		SendMessage 0xB1, p-2, p-2, GuiCtrl
		nm_ShowErrorBalloonTip(GuiCtrl, "Unacceptable Character", "The name cannot include the following characters:`n'\'")
	}
	else
	{
		NightAnnouncementName := NewNightAnnouncementName
		IniWrite NightAnnouncementName, "settings\nm_config.ini", "Status", "NightAnnouncementName"
		PostSubmacroMessage("Status", 0x5553, 48, 7)
	}

	;enum
	IniWrite NightAnnouncementName, "settings\nm_config.ini", "Status", "NightAnnouncementName"
}
nm_saveNightAnnouncementPingID(GuiCtrl, *){
	global NightAnnouncementPingID
	p := EditGetCurrentCol(GuiCtrl)
	NewNightAnnouncementPingID := GuiCtrl.Value

	if (NewNightAnnouncementPingID ~= "i)^&?[0-9]*$")
	{
		NightAnnouncementPingID := NewNightAnnouncementPingID
		IniWrite NightAnnouncementPingID, "settings\nm_config.ini", "Status", "NightAnnouncementPingID"
		PostSubmacroMessage("Status", 0x5553, 49, 7)
	}
	else
	{
		GuiCtrl.Value := NightAnnouncementPingID
		SendMessage 0xB1, p-2, p-2, GuiCtrl
		nm_ShowErrorBalloonTip(GuiCtrl, "Invalid Discord Ping ID!", "Make sure it is a valid User ID or Role ID (starting with &).")
	}
}
nm_saveNightAnnouncementWebhook(GuiCtrl, *){
	global NightAnnouncementWebhook
	p := EditGetCurrentCol(GuiCtrl)
	str := GuiCtrl.Value
	RegexMatch(str, "i)https:\/\/(canary\.|ptb\.)?(discord|discordapp)\.com\/api\/webhooks\/([\d]+)\/([a-z0-9_-]+)", &NewNightAnnouncementWebhook)

	if ((StrLen(str) = 0) || IsObject(NewNightAnnouncementWebhook))
	{
		NightAnnouncementWebhook := IsObject(NewNightAnnouncementWebhook) ? NewNightAnnouncementWebhook[0] : ""
		IniWrite NightAnnouncementWebhook, "settings\nm_config.ini", "Status", "NightAnnouncementWebhook"
		PostSubmacroMessage("Status", 0x5553, 50, 7)
	}
	else
	{
		GuiCtrl.Value := NightAnnouncementWebhook
		SendMessage 0xB1, p-2, p-2, GuiCtrl
		nm_ShowErrorBalloonTip(GuiCtrl, "Invalid Discord Webhook Link!", "Make sure your link is copied directly from Discord.")
	}
}
nm_NightAnnouncementHelp(*){
	MsgBox "
	(
	DESCRIPTION:
	When this option is enabled, the macro will send a message to the specified webhook alerting others that night has been detected in your server, allowing them to join and help fight Vicious Bee.
	NOTE: 'Kill Vicious Bee' must be enabled in Collect/Kill tab for night detection to run!

	Name:
	This is just what your name will show as, i.e. ___'s Server.

	Ping ID:
	You can enter either a User ID or Role ID here. Make sure to start a Role ID with '&'. If this option is not empty, the macro will ping this user/role when it sends the Night Detection message.

	Webhook:
	Here, you must enter the destination webhook for Night Detection Announcements.
	This is the channel where messages will be sent and people with access to the channel will be informed that it is nighttime in your server.
	)", "Announce Night Detection", 0x40000
}
nm_ReportBugButton(*){
	Run "https://github.com/NatroTeam/NatroMacro/issues/new?assignees=&labels=bug%2Cneeds+triage&projects=&template=bug.yml"
}
nm_MakeSuggestionButton(*){
	Run "https://github.com/NatroTeam/NatroMacro/issues/new?assignees=&labels=suggestion%2Cneeds+triage&projects=&template=suggestion.yml"
}
blc_mutations(*) {
	global
	local script, exec
	try ProcessClose(MGUIPID)
	script :=
	(
	'
	/************************************************************************
	 * @description Auto-Jelly is a macro for the game Bee Swarm Simulator on Roblox. It automatically rolls bees for mutations and stops when a bee with the desired mutation is found. It also has the ability to stop on mythic and gifted bees.
	 * @file auto-jelly.ahk
	 * @author ninju | .ninju.
	 * @date 2024/07/24
	 * @version 0.0.1
	 ***********************************************************************/
	; Made by @definetlynotray on discord

	#SingleInstance Force
	#Requires AutoHotkey v2.0
	#Warn VarUnset, Off
	#Warn LocalSameAsGlobal, Off
	;=============INCLUDES=============
	#Include %A_ScriptDir%\lib\Gdip_All.ahk
	#include %A_ScriptDir%\lib\Roblox.ahk
	#include %A_ScriptDir%\lib\Gdip_ImageSearch.ahk
	#include %A_ScriptDir%\lib\ErrorHandling.ahk
	#include %A_ScriptDir%\lib\nm_OpenMenu.ahk
	#include %A_ScriptDir%\lib\nm_InventorySearch.ahk
	#include %A_ScriptDir%\lib\nowUnix.ahk
	;==================================
	SendMode("Event")
	CoordMode(`'Pixel`', `'Screen`')
	CoordMode(`'Mouse`', `'Screen`')
	;==================================
	pToken := Gdip_Startup()
	OnExit((*) => (closefunction()), -1)
	stopToggle(*) {
		global stopping := true
	}
	class __ArrEx extends Array {
		static __New() {
			Super.Prototype.includes := ObjBindMethod(this, `'includes`')
		}
		static includes(arr, val) {
			for i, j in arr {
				if j = val
					return i
			}
			return 0
		}
	}

	if A_ScreenDPI !== 96
		throw Error("This macro requires a display-scale of 100%")
	traySetIcon(".\nm_image_assets\birb.ico")
	getConfig() {
		global
		local k, v, p, c, i, section, key, value, inipath, config, f, ini, configKeyLookup, canonicalKey
		config := {
			mutations: {
				Mutations: 0,
				AbilityPct: 0,
				GatherPct: 0,
				GatherFlat: 0,
				ConvertPct: 0,
				ConvertFlat: 0,
				InstantPct: 0,
				CritPct: 0,
				AttackPct: 0,
				AttackFlat: 0,
				EnergyPct: 0,
				MovespeedFlat: 0
			},
			mutationThresholds: {
				AbilityPctMin: "",
				GatherPctMin: "",
				GatherFlatMin: "",
				ConvertPctMin: "",
				ConvertFlatMin: "",
				InstantPctMin: "",
				CritPctMin: "",
				AttackPctMin: "",
				AttackFlatMin: "",
				EnergyPctMin: "",
				MovespeedFlatMin: ""
			},
			bees: {
				Bomber: 0,
				Brave: 0,
				Bumble: 0,
				Cool: 0,
				Hasty: 0,
				Looker: 0,
				Rad: 0,
				Rascal: 0,
				Stubborn: 0,
				Bubble: 0,
				Bucko: 0,
				Commander: 0,
				Demo: 0,
				Exhausted: 0,
				Fire: 0,
				Frosty: 0,
				Honey: 0,
				Rage: 0,
				Riley: 0,
				Shocked: 0,
				Baby: 0,
				Carpenter: 0,
				Demon: 0,
				Diamond: 0,
				Lion: 0,
				Music: 0,
				Ninja: 0,
				Shy: 0,
				Buoyant: 0,
				Fuzzy: 0,
				Precise: 0,
				Spicy: 0,
				Tadpole: 0,
				Vector: 0,
				selectAll: 0
			},
			GUI : {
				xPos: A_ScreenWidth//2-w//2,
				yPos: A_ScreenHeight//2-h//2
			},
			extrasettings: {
				autoNeon: 0,
				mythicStop: 0,
				giftedStop: 0
			},
			neon: {
				beeX: "",
				beeY: "",
				lastFed: 0,
				expiresAt: 0
			}
		}
		configKeyLookup := Map()
		for _, section in config.OwnProps()
			for key in section.OwnProps()
				configKeyLookup[StrLower(key)] := key
		for i, section in config.OwnProps()
			for key, value in section.OwnProps()
				%key% := value
		if !FileExist(".\settings")
			DirCreate(".\settings")
		inipath := ".\settings\mutations.ini"
		iniText := FileExist(inipath) ? FileRead(inipath) : ""
		if (iniText != "") {
			skipSection := 0
			loop parse iniText, "``n", "``r" A_Space A_Tab {
				switch (c:=SubStr(A_LoopField,1,1)) {
					case "[":
						sectionName := Trim(SubStr(A_LoopField, 2, InStr(A_LoopField, "]") - 2))
						skipSection := (SubStr(sectionName, 1, 13) = "beeMutations_")
						continue
					case ";":
						continue
					default:
						if skipSection
							continue
						if (p := InStr(A_LoopField, "="))
							try {
								k := SubStr(A_LoopField, 1, p-1)
								canonicalKey := configKeyLookup.Has(StrLower(k)) ? configKeyLookup[StrLower(k)] : k
								v := SubStr(A_LoopField, p+1)
								%canonicalKey% := IsInteger(v) ? Integer(v) : v
							}
				}
			}
		}
		if !InStr(iniText, "AbilityPct=")
			try AbilityPct := Ability
		if !InStr(iniText, "GatherPct=")
			try GatherPct := Gather
		if !InStr(iniText, "GatherFlat=")
			try GatherFlat := Gather
		if !InStr(iniText, "ConvertPct=")
			try ConvertPct := Convert
		if !InStr(iniText, "ConvertFlat=")
			try ConvertFlat := Convert
		if !InStr(iniText, "InstantPct=")
			try InstantPct := Instant
		if !InStr(iniText, "CritPct=")
			try CritPct := Crit
		if !InStr(iniText, "AttackPct=")
			try AttackPct := Attack
		if !InStr(iniText, "AttackFlat=")
			try AttackFlat := Attack
		if !InStr(iniText, "EnergyPct=")
			try EnergyPct := Energy
		if !InStr(iniText, "MovespeedFlat=")
			try MovespeedFlat := Movespeed
		if !InStr(iniText, "AbilityPctMin=")
			try AbilityPctMin := AbilityMin
		if !InStr(iniText, "GatherPctMin=")
			try GatherPctMin := GatherMin
		if !InStr(iniText, "GatherFlatMin=")
			try GatherFlatMin := GatherMin
		if !InStr(iniText, "ConvertPctMin=")
			try ConvertPctMin := ConvertMin
		if !InStr(iniText, "ConvertFlatMin=")
			try ConvertFlatMin := ConvertMin
		if !InStr(iniText, "InstantPctMin=")
			try InstantPctMin := InstantMin
		if !InStr(iniText, "CritPctMin=")
			try CritPctMin := CritMin
		if !InStr(iniText, "AttackPctMin=")
			try AttackPctMin := AttackMin
		if !InStr(iniText, "AttackFlatMin=")
			try AttackFlatMin := AttackMin
		if !InStr(iniText, "EnergyPctMin=")
			try EnergyPctMin := EnergyMin
		if !InStr(iniText, "MovespeedFlatMin=")
			try MovespeedFlatMin := MovespeedMin
		for sectionName, sectionDefaults in config.OwnProps() {
			for keyName, _ in sectionDefaults.OwnProps() {
				if (IniRead(inipath, sectionName, keyName, "__missing__") = "__missing__")
					IniWrite(%keyName%, inipath, sectionName, keyName)
			}
		}
	}
	;===Dimensions===
	w:=640,h:=520
	beeCols := 7, beeStartX := 12, beeStartY := 50, beeStepX := 58, beeStepY := 38, beeControlW := 45, beeControlH := 36
	beeMutationBtnW := 12, beeMutationBtnH := 12, beeMutationBtnOffsetX := beeControlW - 13, beeMutationBtnOffsetY := 2
	switchY := 258, selectAllSwitchX := 216, mutationsSwitchX := 468
	mutationCols := 3, mutationStartX := 16, mutationStartY := 304, mutationStepX := 206, mutationStepY := 34
	mutationToggleW := 42, mutationLabelOffsetX := 52, mutationLabelW := 86, mutationBoxOffsetX := 138, mutationBoxW := 54
	separatorY := 432, extraSettingsY := 442
	neonPanelX := 430, neonPanelY := 54, neonPanelW := 190, neonPanelH := 196
	neonButtonX := 448, neonButtonY := 152, neonButtonW := 152, neonButtonH := 30
	neonToggleX := 448, neonToggleY := 188
	;===Bee Array===
	beeArr := ["Bomber", "Brave", "Bumble", "Cool", "Hasty", "Looker", "Rad", "Rascal", "Stubborn", "Bubble", "Bucko", "Commander", "Demo", "Exhausted", "Fire", "Frosty", "Honey", "Rage", "Riley", "Shocked", "Baby", "Carpenter", "Demon", "Diamond", "Lion", "Music", "Ninja", "Shy", "Buoyant", "Fuzzy", "Precise", "Spicy", "Tadpole", "Vector"]
	mutationsArr := [
		{name:"AbilityPct", uiText:"Ability %", promptName:"% Ability Rate", baseName:"Ability", triggers:["rate", "abil", "ity"], rangeMin:1, rangeMax:5, unit:"%"},
		{name:"GatherPct", uiText:"Gather %", promptName:"% Gather Amount", baseName:"Gather", triggers:["gath", "heram"], rangeMin:10, rangeMax:30, unit:"%"},
		{name:"GatherFlat", uiText:"Gather +", promptName:"+ Gather Amount", baseName:"Gather", triggers:["gath", "heram"], rangeMin:2, rangeMax:10, unit:""},
		{name:"ConvertPct", uiText:"Convert %", promptName:"% Convert Amount", baseName:"Convert", triggers:["convert", "vertam"], rangeMin:10, rangeMax:30, unit:"%"},
		{name:"ConvertFlat", uiText:"Convert +", promptName:"+ Convert Amount", baseName:"Convert", triggers:["convert", "vertam"], rangeMin:20, rangeMax:80, unit:""},
		{name:"InstantPct", uiText:"Instant %", promptName:"+ Instant Conversion", baseName:"Instant", triggers:["inst", "antconv"], rangeMin:8, rangeMax:20, unit:"%"},
		{name:"CritPct", uiText:"Critical %", promptName:"+ Critical Chance", baseName:"Crit", triggers:["crit", "chance"], rangeMin:1, rangeMax:3, unit:"%"},
		{name:"AttackPct", uiText:"Attack %", promptName:"% Attack", baseName:"Attack", triggers:["attack", "att", "ack"], rangeMin:5, rangeMax:20, unit:"%"},
		{name:"AttackFlat", uiText:"Attack +", promptName:"+ Attack", baseName:"Attack", triggers:["attack", "att", "ack"], rangeMin:1, rangeMax:2, unit:""},
		{name:"EnergyPct", uiText:"Energy %", promptName:"% Energy", baseName:"Energy", triggers:["energy", "rgy"], rangeMin:10, rangeMax:40, unit:"%"},
		{name:"MovespeedFlat", uiText:"Move +", promptName:"+ Movement Speed", baseName:"Movespeed", triggers:["movespeed", "speed", "move"], rangeMin:2, rangeMax:6, unit:""}
	]
	extrasettings:=[
		{name:"mythicStop", text: "Stop on mythics"},
		{name:"giftedStop", text: "Stop on gifteds"}
	]
	getConfig()
	mutationThresholdValues := Map()
	for _, mutation in mutationsArr
		mutationThresholdValues[mutation.name] := IniRead(".\settings\mutations.ini", "mutationThresholds", mutation.name "Min", "")
	LoadBeeMutationOverrides()
	mutationLogPath := ".\settings\mutation_ocr_log.csv"
	mutationSampleDir := ".\settings\mutation_ocr_samples"
	autojellyClickLogPath := ".\settings\autojelly_click_log.txt"
	autojellyDetectionLogPath := ".\settings\autojelly_detection_log.txt"
	autojellyDebugDumped := 0
	(bitmaps := Map()).CaseSense:=0
	bitmaps["itemmenu"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACcAAAAuAQAAAACD1z1QAAAAAnRSTlMAAHaTzTgAAAB4SURBVHjanc2hDcJQGAbAex9NQCCQyA6CqGMswiaM0lGACSoQDWn6I5A4zNnDiY32aCPbuoujA1rNUIsggqZRrgmGdJAd+qwN2YdDdEiPXUCgy3lGQJ6I8VK1ZoT4cQBjVa2tUAH/uTHwvZbcMWfClBduVK2i9/YB0wgl4MlLHxIAAAAASUVORK5CYII=")
	bitmaps["questlog"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACoAAAAnAQAAAABRJucoAAAAAnRSTlMAAHaTzTgAAACASURBVHjajczBCcJAEEbhl42wuSUVmFjJphRL2dLGEuxAxQIiePCw+MswBRgY+OANMxgUoJG1gZj1Bd0lWeIIkKCrgBqjxzcfjxs4/GcKhiBXVyL7M0WEIZiCJVgDoJPPJUGtcV5ksWMHB6jCWQv0dl46ToxqzJZePHnQw9W4/QAf0C04CGYsYgAAAABJRU5ErkJggg==")
	bitmaps["beemenu"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACsAAAAsAQAAAADUI3zVAAAAAnRSTlMAAHaTzTgAAACaSURBVHjadc5BDgIhDAXQT9U4y1m6G24inkyO4lGaOUm9AW7MzMY6HyQxJjaBFwotxdW3UAEjNhCc+/1z+mXGmgCH22Ti/S5bIRoXSMgtmTASBeOFsx6td/lDIgGIJ8Czl6kVRAguGL4mW9NcC8zJUjRvlCXXZH3kxiUYW+sBgewhRPq3exIwEOhYiZHl/nS3HdIBePQBlfvtDUnsNfflK46tAAAAAElFTkSuQmCC")
	#Include .\nm_image_assets\mutator\bitmaps.ahk
	#Include .\nm_image_assets\webhook_gui\bitmaps.ahk
	#include .\nm_image_assets\mutatorgui\bitmaps.ahk
	#include .\nm_image_assets\offset\bitmaps.ahk
	#include .\nm_image_assets\inventory\bitmaps.ahk
	bitmaps["feed"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAADwAAAAUAQMAAADrzcxqAAAABlBMVEUAAAD3//lCqWtQAAAAAXRSTlMAQObYZgAAAE1JREFUeNqNzbENwCAMRNHfpYxLSo/ACB4pG8SjMkImIAiwRIe46lX3+QtzAcE5wQ1cHeKQHhw10EwFwISK6YAvvCVg7LBamuM5fRGFBk/MFx8u1mbtAAAAAElFTkSuQmCC")
	beeGui := 0, beeOverlayControls := Map(), beeOverlayAssetDir := ".\settings\autojelly_bee_cache"
	beeMutationGui := 0, beeMutationPopupBee := "", beeMutationOverrides := Map(), beeMutationEditBrush := 0, beeMutationEditMap := Map()
	startGui() {
		global
		local i, j, hBM, x, row, col
		(mgui := Gui("+E" (0x00080000) " +OwnDialogs -Caption -DPIScale", "Auto-Jelly")).OnEvent("Close", ExitApp)
		mgui.Show()
		for i, j in [
			{name:"move", options:"x0 y0 w" w " h36"},
			{name:"selectall", options:"x" selectAllSwitchX " y" switchY " w40 h18"},
			{name:"mutations", options:"x" mutationsSwitchX " y" switchY " w40 h18"},
			{name:"setNeonBee", options:"x" neonButtonX " y" neonButtonY " w" neonButtonW " h" neonButtonH},
			{name:"autoNeon", options:"x" neonToggleX " y" neonToggleY " w170 h20"},
			{name:"close", options:"x" w-42 " y5 w30 h30"},
			{name:"roll", options:"x14 y" h-48 " w" w-68 " h32"},
			{name:"help", options:"x" w-44 " y" h-48 " w30 h30"}
		]
			mgui.AddText("BackgroundTrans v" j.name " " j.options)
		for _, beeName in beeArr {
			row := (A_Index-1)//beeCols
			x := beeStartX + Mod(A_Index-1, beeCols) * beeStepX
			y := beeStartY + row * beeStepY
			mgui.AddText("v" beeName " x" x " y" y " w" beeControlW " h" beeControlH)
			mgui.AddText("v" beeName "MutBtn x" x+beeMutationBtnOffsetX " y" y+beeMutationBtnOffsetY " w" beeMutationBtnW " h" beeMutationBtnH)
		}
		for i, j in mutationsArr {
			col := Mod(i-1, mutationCols), row := (i-1)//mutationCols
			x := mutationStartX + col*mutationStepX
			mgui.AddText("BackgroundTrans v" j.name " x" x " y" mutationStartY+row*mutationStepY " w" mutationToggleW " h20")
			mgui.AddText("BackgroundTrans v" j.name "MinBox x" x+mutationBoxOffsetX " y" mutationStartY-2+row*mutationStepY " w" mutationBoxW " h24")
		}
		for i, j in extrasettings {
			x := 16 + (w-32)/extrasettings.length * (i-1)
			mgui.AddText("BackgroundTrans v" j.name " x" x " y" extraSettingsY " w40 h18")
		}
		hBM := CreateDIBSection(w, h)
		hDC := CreateCompatibleDC()
		SelectObject(hDC, hBM)
		G := Gdip_GraphicsFromHDC(hDC)
		Gdip_SetSmoothingMode(G, 4)
		Gdip_SetInterpolationMode(G, 7)
		update := UpdateLayeredWindow.Bind(mgui.hwnd, hDC)
		update(xpos < 0 ? 0 : xpos > A_ScreenWidth ? 0 : xpos, ypos < 0 ? 0 : ypos > A_ScreenHeight ? 0 : ypos, w, h)
		hovercontrol := ""
		DrawGUI()
	}
	startGUI()
	OnMessage(0x201, WM_LBUTTONDOWN)
	OnMessage(0x200, WM_MOUSEMOVE)
	OnMessage(0x133, WM_CTLCOLOREDIT)
	DrawGUI() {
		global
		isSelectAll := IsSelectAllEnabled()
		Gdip_GraphicsClear(G)
		Gdip_FillRoundedRectanglePath(G, brush := Gdip_BrushCreateSolid(0xFF131416), 2, 2, w-4, h-4, 20), Gdip_DeleteBrush(brush)
		region := Gdip_GetClipRegion(G)
		Gdip_SetClipRect(G, 2, 21, w-2, 30, 4)
		Gdip_FillRoundedRectanglePath(G, brush := Gdip_BrushCreateSolid("0xFFFEC6DF"), 2, 2, w-4, 40, 20)
		Gdip_SetClipRegion(G, region)
		Gdip_FillRectangle(G, brush, 2, 20, w-4, 14)
		Gdip_DeleteBrush(brush), Gdip_DeleteRegion(region)
		Gdip_TextToGraphics(G, "Auto-Jelly", "s20 x20 y5 w460 Near vCenter c" (brush := Gdip_BrushCreateSolid("0xFF131416")), "Comic Sans MS", 460, 30), Gdip_DeleteBrush(brush)
		Gdip_DrawImage(G, bitmaps["close"], w-42, 5, 30, 30)
		Gdip_TextToGraphics(G, "Select Bees", "s12 x16 y236 c" (brush := Gdip_BrushCreateSolid("0xFFFEC6DF")), "Comic Sans MS", 140, 16), Gdip_DeleteBrush(brush)
		beeSelectionCount := CountSelectedBees()
		summaryText := GetBeeSelectionSummary(beeSelectionCount)
		summaryColor := beeSelectionCount ? "0xFF8ED18A" : "0xFFB7B9BD"
		Gdip_TextToGraphics(G, summaryText, "s11 x112 y236 c" (brush := Gdip_BrushCreateSolid(summaryColor)), "Comic Sans MS", 220, 16), Gdip_DeleteBrush(brush)
		neonStatusText := HasSavedNeonBeeTarget() ? "Slot: Set" : "Slot: Not Set"
		neonStatusColor := HasSavedNeonBeeTarget() ? "0xFF8ED18A" : "0xFFFFA0A0"
		Gdip_FillRoundedRectanglePath(G, brush := Gdip_BrushCreateSolid("0xFF1A1C22"), neonPanelX, neonPanelY, neonPanelW, neonPanelH, 14), Gdip_DeleteBrush(brush)
		Gdip_DrawRoundedRectanglePath(G, pen := Gdip_CreatePen("0x40FEC6DF", 2), neonPanelX, neonPanelY, neonPanelW, neonPanelH, 14), Gdip_DeletePen(pen)
		Gdip_TextToGraphics(G, "Neon Setup", "s13 x" neonPanelX+14 " y" neonPanelY+12 " c" (brush := Gdip_BrushCreateSolid("0xFFFEC6DF")), "Comic Sans MS", 140, 18), Gdip_DeleteBrush(brush)
		Gdip_TextToGraphics(G, neonStatusText, "s11 x" neonPanelX+14 " y" neonPanelY+46 " c" (brush := Gdip_BrushCreateSolid(neonStatusColor)), "Comic Sans MS", neonPanelW-28, 16), Gdip_DeleteBrush(brush)
		Gdip_TextToGraphics(G, "Feeds 1 Neonberry and refreshes on the timer.", "s9 x" neonPanelX+14 " y" neonPanelY+68 " c" (brush := Gdip_BrushCreateSolid("0xFFB7B9BD")), "Comic Sans MS", neonPanelW-28, 34), Gdip_DeleteBrush(brush)
		for _, beeName in beeArr {
			row := (A_Index-1)//beeCols
			x := beeStartX + Mod(A_Index-1, beeCols) * beeStepX
			y := beeStartY + row * beeStepY
			bm := hovercontrol = beeName && IsBeeSelected(beeName) ? beeName "bghover"
				: IsBeeSelected(beeName) ? beeName "bg"
				: hovercontrol = beeName ? beeName "hover"
				: beeName
			Gdip_DrawImage(G, bitmaps[bm], x, y, beeControlW, beeControlH)
			btnX := x + beeMutationBtnOffsetX
			btnY := y + beeMutationBtnOffsetY
			btnFill := !mutations ? "0xFF2A2D34"
				: hovercontrol = (beeName . "MutBtn") ? "0x40FEC6DF"
				: HasBeeMutationOverride(beeName) ? "0xFF8ED18A"
				: "0xFF262832"
			Gdip_FillRoundedRectanglePath(G, brush := Gdip_BrushCreateSolid(btnFill), btnX, btnY, beeMutationBtnW, beeMutationBtnH, 3), Gdip_DeleteBrush(brush)
			Gdip_DrawRoundedRectanglePath(G, pen:=Gdip_CreatePen("0xFFFEC6DF", 1), btnX, btnY, beeMutationBtnW, beeMutationBtnH, 3), Gdip_DeletePen(pen)
			Gdip_TextToGraphics(G, "M", "s8 x" btnX " y" btnY-1 " Center vCenter c" (brush := Gdip_BrushCreateSolid("0xFFFEC6DF")), "Comic Sans MS", beeMutationBtnW, beeMutationBtnH+2), Gdip_DeleteBrush(brush)
		}
		;===Switches===
		Gdip_FillRoundedRectanglePath(G, brush := Gdip_BrushCreateSolid("0xFF" . 13*2 . 14*2 . 16*2), selectAllSwitchX, switchY, 40, 18, 9), Gdip_DeleteBrush(brush)
		Gdip_FillEllipse(G, brush:=Gdip_BrushCreateSolid("0xFFFEC6DF"), isSelectAll ? selectAllSwitchX+20 : selectAllSwitchX-2, switchY-2, 22, 22)
		Gdip_TextToGraphics(G, "Select All Bees", "s14 x" selectAllSwitchX+46 " y" switchY " Near vCenter c" brush, "Comic Sans MS", 170, 20), Gdip_DeleteBrush(brush)
		if !isSelectAll {
			Gdip_FillEllipse(G, brush:=Gdip_BrushCreateSolid("0xFF" . 13*2 . 14*2 . 16*2), selectAllSwitchX, switchY, 18, 18), Gdip_DeleteBrush(brush)
			Gdip_DrawLines(G, Pen:=Gdip_CreatePen("0xFFCC0000", 2), [[selectAllSwitchX+5, switchY+5], [selectAllSwitchX+13, switchY+13]])
			Gdip_DrawLines(G, Pen								  , [[selectAllSwitchX+5, switchY+13], [selectAllSwitchX+13, switchY+5]]), Gdip_DeletePen(Pen)
		}
		else
			Gdip_DrawLines(G, Pen:=Gdip_CreatePen("0xFF006600", 2), [[selectAllSwitchX+27, switchY+9], [selectAllSwitchX+30, switchY+12], [selectAllSwitchX+35, switchY+5]]), Gdip_DeletePen(Pen)
		Gdip_FillRoundedRectanglePath(G, brush := Gdip_BrushCreateSolid("0xFF" . 13*2 . 14*2 . 16*2), mutationsSwitchX, switchY, 40, 18, 9), Gdip_DeleteBrush(brush)
		Gdip_FillEllipse(G, brush:=Gdip_BrushCreateSolid("0xFFFEC6DF"), mutations ? mutationsSwitchX+20 : mutationsSwitchX-2, switchY-2, 22, 22)
		Gdip_TextToGraphics(G, "Mutations", "s14 x" mutationsSwitchX+46 " y" switchY " Near vCenter c" (brush), "Comic Sans MS", 120, 20), Gdip_DeleteBrush(brush)
		if !mutations {
			Gdip_FillEllipse(G, brush:= Gdip_BrushCreateSolid("0xFF" . 13*2 . 14*2 . 16*2), mutationsSwitchX, switchY, 18, 18), Gdip_DeleteBrush(brush)
			Gdip_DrawLines(G, Pen:=Gdip_CreatePen("0xFFCC0000", 2), [[mutationsSwitchX+5, switchY+5], [mutationsSwitchX+13, switchY+13]])
			Gdip_DrawLines(G, Pen								  , [[mutationsSwitchX+5, switchY+13], [mutationsSwitchX+13, switchY+5]]), Gdip_DeletePen(Pen)
		}
		else
			Gdip_DrawLines(G, Pen:=Gdip_CreatePen("0xFF006600", 2), [[mutationsSwitchX+27, switchY+9], [mutationsSwitchX+30, switchY+12], [mutationsSwitchX+35, switchY+5]]), Gdip_DeletePen(Pen)
		Gdip_TextToGraphics(G, "Click the number boxes to set minimum values", "s11 x16 y278 c" (brush := Gdip_BrushCreateSolid("0xFFFEC6DF")), "Comic Sans MS", 320, 16), Gdip_DeleteBrush(brush)
		For i, j in mutationsArr {
			col := Mod(i-1, mutationCols), row := (i-1)//mutationCols
			x := mutationStartX + col*mutationStepX, y := mutationStartY + row*mutationStepY
			boxX := x+mutationBoxOffsetX, boxY := y-2
			thresholdValue := mutationThresholdValues.Get(j.name, "")
			Gdip_FillRoundedRectanglePath(G, brush := Gdip_BrushCreateSolid("0xFF" . 13*2 . 14*2 . 16*2), x, y, mutationToggleW, 20, 10), Gdip_DeleteBrush(brush)
			Gdip_FillEllipse(G, brush:=Gdip_BrushCreateSolid("0xFFFEC6DF"), (%j.name% ? x+22 : x-2), y-2, 24, 24), Gdip_DeleteBrush(brush)
			Gdip_TextToGraphics(G, j.uiText, "s13 x" x+mutationLabelOffsetX " y" y " vCenter c" (brush := Gdip_BrushCreateSolid("0xFFFEC6DF")), "Comic Sans MS", mutationLabelW, 22), Gdip_DeleteBrush(brush)
			Gdip_FillRoundedRectanglePath(G, brush := Gdip_BrushCreateSolid((hovercontrol = j.name "MinBox") ? "0x50FEC6DF" : "0xFF262832"), boxX, boxY, mutationBoxW, 24, 7), Gdip_DeleteBrush(brush)
			Gdip_DrawRoundedRectanglePath(G, pen := Gdip_CreatePen("0xFFFEC6DF", 1), boxX, boxY, mutationBoxW, 24, 7), Gdip_DeletePen(pen)
			Gdip_TextToGraphics(G, (thresholdValue != "" ? thresholdValue : "-"), "s12 x" boxX " y" boxY " Center vCenter c" (brush := Gdip_BrushCreateSolid("0xFFFEC6DF")), "Comic Sans MS", mutationBoxW, 24), Gdip_DeleteBrush(brush)
			if !%j.name% {
				Gdip_FillEllipse(G, brush:=Gdip_BrushCreateSolid("0xFF262832"), x, y, 20, 20), Gdip_DeleteBrush(brush)
				Gdip_DrawLines(G, Pen:=Gdip_CreatePen("0xFFCC0000", 2), [[x+6, y+6], [x+14, y+14]])
				Gdip_DrawLines(G, Pen								  , [[x+6, y+14], [x+14, y+6]]), Gdip_DeletePen(Pen)
			}
			else
				Gdip_DrawLines(G, Pen:=Gdip_CreatePen("0xFF006600", 2), [[x+30, y+9], [x+33, y+12], [x+38, y+5]]), Gdip_DeletePen(Pen)
		}
		if !mutations
			Gdip_FillRectangle(G, brush:=Gdip_BrushCreateSolid("0x70131416"), 12, mutationStartY-6, w-24, 132), Gdip_DeleteBrush(brush)
		if (hovercontrol = "setNeonBee")
			Gdip_FillRoundedRectanglePath(G, brush:=Gdip_BrushCreateSolid("0x30FEC6DF"), neonButtonX, neonButtonY, neonButtonW, neonButtonH, 10), Gdip_DeleteBrush(brush)
		Gdip_DrawRoundedRectanglePath(G, pen:=Gdip_CreatePen("0xFFFEC6DF", 3), neonButtonX, neonButtonY, neonButtonW, neonButtonH, 10), Gdip_DeletePen(pen)
		Gdip_TextToGraphics(G, "Set Slot", "x" neonButtonX " y" neonButtonY+1 " Center vCenter s13 c" (brush:=Gdip_BrushCreateSolid("0xFFFEC6DF")), "Comic Sans MS", neonButtonW, neonButtonH), Gdip_DeleteBrush(brush)
		Gdip_FillRoundedRectanglePath(G, brush:=Gdip_BrushCreateSolid("0xFF262832"), neonToggleX, neonToggleY, 40, 18, 9), Gdip_DeleteBrush(brush)
		Gdip_FillEllipse(G, brush:=Gdip_BrushCreateSolid("0xFFFEC6DF"), autoNeon ? neonToggleX+18 : neonToggleX-2, neonToggleY-2, 22, 22)
		Gdip_TextToGraphics(G, "Auto-Neon", "s14 x" neonToggleX+48 " y" neonToggleY " vCenter c" brush, "Comic Sans MS", 126, 20), Gdip_DeleteBrush(brush)
		if !autoNeon {
			Gdip_FillEllipse(G, brush:=Gdip_BrushCreateSolid("0xFF262832"), neonToggleX, neonToggleY, 18, 18), Gdip_DeleteBrush(brush)
			Gdip_DrawLines(G, Pen:=Gdip_CreatePen("0xFFCC0000", 2), [[neonToggleX+5, neonToggleY+5], [neonToggleX+13, neonToggleY+13]])
			Gdip_DrawLines(G, Pen, [[neonToggleX+5, neonToggleY+13], [neonToggleX+13, neonToggleY+5]]), Gdip_DeletePen(Pen)
		}
		else
			Gdip_DrawLines(G, Pen:=Gdip_CreatePen("0xFF006600", 2), [[neonToggleX+25, neonToggleY+9], [neonToggleX+28, neonToggleY+12], [neonToggleX+33, neonToggleY+5]]), Gdip_DeletePen(Pen)
		Gdip_TextToGraphics(G, "Made by: @definetlynotray", "s9 x438 y410 c" (brush := Gdip_BrushCreateSolid("0xFF8E939A")), "Comic Sans MS", 180, 16), Gdip_DeleteBrush(brush)
		Gdip_DrawLine(G, Pen:=Gdip_CreatePen("0xFFFEC6DF", 2), 14, separatorY, w-16, separatorY), Gdip_DeletePen(Pen)
		; two switches for "stop on mythic" and "stop on gifted"
		for i, j in extrasettings {
			x := 16 + (tw:=(w-32)/extrasettings.length) * (i-1), y:=extraSettingsY
			Gdip_FillRoundedRectanglePath(G, brush:=Gdip_BrushCreateSolid("0xFF262832"), x, y, 40, 18, 9), Gdip_DeleteBrush(brush), Gdip_DeleteBrush(brush)
			Gdip_FillEllipse(G, brush:=Gdip_BrushCreateSolid("0xFFFEC6DF"), %j.name% ? x+18 : x-2, y-2, 22, 22)
			Gdip_TextToGraphics(G, j.text, "s14 x" x+48 " y" y " vCenter c" brush, "Comic Sans MS", tw-12, 20), Gdip_DeleteBrush(brush)
			if !%j.name% {
				Gdip_FillEllipse(G, brush:=Gdip_BrushCreateSolid("0xFF262832"), x, y, 18, 18), Gdip_deleteBrush(brush)
				Gdip_DrawLines(G, Pen:=Gdip_CreatePen("0xFFCC0000", 2), [[x+5, y+5 ], [x+13, y+13]])
				Gdip_DrawLines(G, Pen								  , [[x+5, y+13], [x+13, y+5 ]]), Gdip_DeletePen(Pen)
			}
			else
				Gdip_DrawLines(G, Pen:=Gdip_CreatePen("0xFF006600", 2), [[x+25, y+9], [x+28, y+12], [x+33, y+5]]), Gdip_DeletePen(Pen)
		}
		if hovercontrol = "roll"
			Gdip_FillRoundedRectanglePath(G, brush:=Gdip_BrushCreateSolid("0x30FEC6DF"), 14, h-48, w-68, 32, 10), Gdip_DeleteBrush(brush)
		if hovercontrol = "help"
			Gdip_FillRoundedRectanglePath(G, brush:=Gdip_BrushCreateSolid("0x30FEC6DF"), w-44, h-48, 30, 30, 10), Gdip_DeleteBrush(brush)
		Gdip_TextToGraphics(G, "Roll!", "x14 y" h-46 " Center vCenter s15 c" (brush:=Gdip_BrushCreateSolid("0xFFFEC6DF")),"Comic Sans MS",w-68, 30)
		Gdip_TextToGraphics(G, "?", "x" w-43 " y" h-46 " Center vCenter s15 c" brush,"Comic Sans MS",30, 30), Gdip_DeleteBrush(brush)
		Gdip_DrawRoundedRectanglePath(G, pen:=Gdip_CreatePen("0xFFFEC6DF", 4), 14, h-48, w-68, 32, 10)
		Gdip_DrawRoundedRectanglePath(G, pen, w-44, h-48, 30, 30, 10), Gdip_DeletePen(pen)
		if !autojellyDebugDumped
			DumpAutoJellyUIDebug()
		update()
	}
	StartBeeOverlay() {
		return
	}
	LogAutoJellyClick(event, details := "") {
		global autojellyClickLogPath
		if !DirExist(".\settings")
			DirCreate(".\settings")
		line := "[" FormatTime(, "yyyy-MM-dd HH:mm:ss") "] " event
		if (details != "")
			line .= " | " details
		FileAppend(line . Chr(13) . Chr(10), autojellyClickLogPath, "UTF-8")
	}
	LogAutoJellyDetection(beeName, passNum := 1, ocrText := "", ocrTarget := "", ocrHit := 0, bitmapHit := 0, exactHit := 0, score := 0) {
		global autojellyDetectionLogPath
		if !DirExist(".\settings")
			DirCreate(".\settings")
		ts := FormatTime(, "yyyy-MM-dd HH:mm:ss")
		snippet := StrReplace(ocrText, Chr(13), " ")
		snippet := StrReplace(snippet, Chr(10), " ")
		snippet := Trim(snippet)
		if (StrLen(snippet) > 180)
			snippet := SubStr(snippet, 1, 180) "..."
		line := "[" ts "] pass=" passNum " bee=" beeName
		line .= " | score=" score
		line .= " | ocrHit=" ocrHit " ocrTarget=" Chr(34) ocrTarget Chr(34) " ocrText=" Chr(34) snippet Chr(34)
		line .= " | bitmapHit=" bitmapHit " | exactHit=" exactHit
		FileAppend(line . Chr(13) . Chr(10), autojellyDetectionLogPath, "UTF-8")
	}
	ParseAutoJellyBeeName(ocrText) {
		ocrText := StrLower(ocrText)
		if RegExMatch(ocrText, "i)into a[^a-z]*([a-z]+)\s+bee", &m)
			return m[1]
		return ""
	}
	HasSavedNeonBeeTarget() {
		try return (IniRead(".\settings\mutations.ini", "neon", "beeX", "") != "") && (IniRead(".\settings\mutations.ini", "neon", "beeY", "") != "")
		return 0
	}
	SaveNeonBeeTarget(screenX, screenY, hwndRoblox := 0) {
		global windowX, windowY
		if !hwndRoblox
			hwndRoblox := GetRobloxHWND()
		if !hwndRoblox
			return 0
		GetRobloxClientPos(hwndRoblox)
		relX := Round(screenX - windowX)
		relY := Round(screenY - windowY)
		IniWrite(relX, ".\settings\mutations.ini", "neon", "beeX")
		IniWrite(relY, ".\settings\mutations.ini", "neon", "beeY")
		IniWrite(0, ".\settings\mutations.ini", "neon", "lastFed")
		IniWrite(0, ".\settings\mutations.ini", "neon", "expiresAt")
		return 1
	}
	GetSavedNeonBeeScreenPos(&screenX, &screenY, hwndRoblox := 0) {
		global windowX, windowY, windowWidth, windowHeight
		if !hwndRoblox
			hwndRoblox := GetRobloxHWND()
		if !hwndRoblox
			return 0
		relX := IniRead(".\settings\mutations.ini", "neon", "beeX", "")
		relY := IniRead(".\settings\mutations.ini", "neon", "beeY", "")
		if (relX = "" || relY = "")
			return 0
		GetRobloxClientPos(hwndRoblox)
		screenX := windowX + (relX + 0)
		screenY := windowY + (relY + 0)
		return (screenX >= windowX && screenY >= windowY && screenX <= windowX + windowWidth && screenY <= windowY + windowHeight)
	}
	CaptureAutoNeonBeeTarget() {
		local hwndRoblox, screenX := 0, screenY := 0, StatusBar := 0, hbm := 0, hdc := 0, obm := 0, G := 0
		if !(hwndRoblox := GetRobloxHWND()) || !(GetRobloxClientPos(hwndRoblox), windowWidth)
			return MsgBox("You must have Bee Swarm Simulator open to set the Neon Bee target.", "Auto-Jelly", 0x40030)
		ActivateRoblox()
		if (MsgBox("After dismissing this message, left click the bee slot you want Auto-Neon to target.", "Set Slot", 0x40001) = "Cancel")
			return
		StatusBar := Gui("-Caption +E0x80000 +AlwaysOnTop +ToolWindow -DPIScale")
		StatusBar.Show("NA")
		hbm := CreateDIBSection(windowWidth, windowHeight), hdc := CreateCompatibleDC(), obm := SelectObject(hdc, hbm)
		G := Gdip_GraphicsFromHDC(hdc), Gdip_SetSmoothingMode(G, 2), Gdip_SetInterpolationMode(G, 2)
		Gdip_FillRectangle(G, pBrush := Gdip_BrushCreateSolid(0x60000000), -1, -1, windowWidth+1, windowHeight+1), Gdip_DeleteBrush(pBrush)
		UpdateLayeredWindow(StatusBar.Hwnd, hdc, windowX, windowY, windowWidth, windowHeight)
		KeyWait "LButton", "D"
		MouseGetPos(&screenX, &screenY)
		try StatusBar.Destroy()
		if G
			Gdip_DeleteGraphics(G)
		if hdc {
			if obm
				SelectObject(hdc, obm)
			DeleteDC(hdc)
		}
		if hbm
			DeleteObject(hbm)
		if !SaveNeonBeeTarget(screenX, screenY, hwndRoblox)
			return MsgBox("Failed to save the Neon Bee target.", "Auto-Jelly", 0x40030)
		MsgBox "Saved Neon Bee target.", "Auto-Jelly", 0x40040
	}
	AutoNeonBee(hwndRoblox, yOffset, force := 0) {
		static neonExpiresAt := 0
		global windowX, windowY, windowWidth, windowHeight
		if !force {
			expiresAt := Max(neonExpiresAt, IniRead(".\settings\mutations.ini", "neon", "expiresAt", 0) + 0)
			if (expiresAt && nowUnix() < expiresAt)
				return 1
		}
		if !GetSavedNeonBeeScreenPos(&beeX, &beeY, hwndRoblox) {
			AutoJellySetStatus("Error", "Auto-Neon target not set")
			MsgBox "Auto-Neon is enabled, but no Neon Bee target is set.``nUse the Set Neon Bee button first.", "Auto-Jelly", 0x40030
			return 0
		}
		if ((pos := nm_InventorySearch("neonberry", "down", , , , 40)) = 0) {
			AutoJellySetStatus("Error", "Auto-Neon ran out of Neonberries")
			MsgBox "You ran out of Neonberries!", "Auto-Jelly", 0x40010
			return 0
		}
		ActivateRoblox()
		GetRobloxClientPos(hwndRoblox)
		SendEvent "{Click " windowX+pos[1] " " windowY+pos[2] " 0}"
		Send "{Click Down}"
		Sleep 100
		SendEvent "{Click " beeX " " beeY " 0}"
		Sleep 100
		Send "{Click Up}"
		Loop 10 {
			Sleep 100
			pBMScreen := Gdip_BitmapFromScreen(windowX+(54*windowWidth)//100-300 "|" windowY+yOffset+(46*windowHeight)//100-59 "|250|100")
			if (nm_OCRFindWord(pBMScreen, "Feed", &feedPos) = 1) {
				Gdip_DisposeImage(pBMScreen)
				SendEvent "{Click " windowX+(54*windowWidth)//100-300+SubStr(feedPos, 1, InStr(feedPos, ",")-1)+140 " " windowY+yOffset+(46*windowHeight)//100-59+SubStr(feedPos, InStr(feedPos, ",")+1)+5 "}"
				Sleep 100
				Loop StrLen("1")
				{
					SendEvent "{Text}" SubStr("1", A_Index, 1)
					Sleep 100
				}
				Sleep 100
				SendEvent "{Click " windowX+(54*windowWidth)//100-300+SubStr(feedPos, 1, InStr(feedPos, ",")-1) " " windowY+yOffset+(46*windowHeight)//100-59+SubStr(feedPos, InStr(feedPos, ",")+1) "}"
				fedAt := nowUnix()
				neonExpiresAt := fedAt + 640
				IniWrite(fedAt, ".\settings\mutations.ini", "neon", "lastFed")
				IniWrite(neonExpiresAt, ".\settings\mutations.ini", "neon", "expiresAt")
				Sleep 750
				return 1
			}
			Gdip_DisposeImage(pBMScreen)
		}
		AutoJellySetStatus("Error", "Failed to feed a Neonberry to the saved bee slot")
		MsgBox "Failed to feed a Neonberry to the saved bee slot.", "Auto-Jelly", 0x40030
		return 0
	}
	GetSelectedBeesForLog() {
		global beeArr
		selected := ""
		for _, beeName in beeArr {
			if !IsBeeSelected(beeName)
				continue
			selected .= (selected = "" ? "" : ",") beeName
		}
		return selected = "" ? "<none>" : selected
	}
	EnsureBeeOverlayAsset(beeName, bm) {
		global bitmaps, beeOverlayAssetDir
		if !DirExist(".\settings")
			DirCreate(".\settings")
		if !DirExist(beeOverlayAssetDir)
			DirCreate(beeOverlayAssetDir)
		filePath := beeOverlayAssetDir "\" beeName "_" bm ".png"
		if !FileExist(filePath)
			Gdip_SaveBitmapToFile(bitmaps[bm], filePath)
		return filePath
	}
	EnsureBeeSelectedAsset(beeName) {
		global bitmaps, beeOverlayAssetDir, beeControlW, beeControlH
		if !DirExist(".\settings")
			DirCreate(".\settings")
		if !DirExist(beeOverlayAssetDir)
			DirCreate(beeOverlayAssetDir)
		filePath := beeOverlayAssetDir "\" beeName "_selected_v4.png"
		if !FileExist(filePath) {
			pBitmap := Gdip_CreateBitmap(beeControlW, beeControlH)
			G := Gdip_GraphicsFromImage(pBitmap)
			Gdip_SetSmoothingMode(G, 4)
			Gdip_DrawImage(G, bitmaps[beeName], 0, 0, beeControlW, beeControlH)
			Gdip_FillRoundedRectanglePath(G, brush := Gdip_BrushCreateSolid(0x18FEC6DF), 1, 1, beeControlW-2, beeControlH-2, 8), Gdip_DeleteBrush(brush)
			Gdip_DrawRoundedRectanglePath(G, pen := Gdip_CreatePen("0xFFFEC6DF", 3), 1, 1, beeControlW-3, beeControlH-3, 8), Gdip_DeletePen(pen)
			Gdip_FillRoundedRectanglePath(G, brush := Gdip_BrushCreateSolid(0xFF4BB543), beeControlW-16, beeControlH-16, 14, 14, 4), Gdip_DeleteBrush(brush)
			Gdip_DrawImage(G, bitmaps["check"], beeControlW-15, beeControlH-15, 12, 12)
			Gdip_SaveBitmapToFile(pBitmap, filePath)
			Gdip_DeleteGraphics(G)
			Gdip_DisposeImage(pBitmap)
		}
		return filePath
	}
	UpdateBeeOverlayPosition(forceShow := 0) {
		global mgui, beeGui, beeArr, beeCols, beeStartX, beeStartY, beeStepX, beeStepY, beeControlW, beeControlH
		if !IsObject(beeGui)
			return
		if !DllCall("IsWindowVisible", "ptr", mgui.Hwnd) {
			beeGui.Hide()
			return
		}
		rows := Ceil(beeArr.Length / beeCols)
		overlayW := (beeCols - 1) * beeStepX + beeControlW
		overlayH := (rows - 1) * beeStepY + beeControlH
		WinGetPos(&guiX, &guiY,,, "ahk_id " mgui.Hwnd)
		overlayX := guiX + beeStartX
		overlayY := guiY + beeStartY
		if forceShow || !DllCall("IsWindowVisible", "ptr", beeGui.Hwnd)
			beeGui.Show("NA x" overlayX " y" overlayY " w" overlayW " h" overlayH)
		else
			WinMove(overlayX, overlayY, overlayW, overlayH, "ahk_id " beeGui.Hwnd)
		UpdateBeeOverlaySelection()
	}
	UpdateBeeOverlaySelection() {
		return
	}
	IsSelectAllEnabled() {
		try return IniRead(".\settings\mutations.ini", "bees", "selectAll", 0) + 0
		return 0
	}
	IsBeeSelected(beeName) {
		if IsSelectAllEnabled()
			return 1
		try return IniRead(".\settings\mutations.ini", "bees", beeName, 0) + 0
		return 0
	}
	CountSelectedBees() {
		global beeArr
		if IsSelectAllEnabled()
			return beeArr.Length
		selectedCount := 0
		for _, beeName in beeArr
			selectedCount += IsBeeSelected(beeName)
		return selectedCount
	}
	GetBeeSelectionSummary(selectedCount := "") {
		global beeArr
		if (selectedCount = "")
			selectedCount := CountSelectedBees()
		if IsSelectAllEnabled()
			return "All " beeArr.Length " bees selected"
		if !selectedCount
			return "No bees selected"
		return selectedCount " bee" (selectedCount = 1 ? "" : "s") " selected"
	}
	BeeOverlayTick() {
		global beeGui, beeArr, hovercontrol
		static hoverStartTick := 0
		if !IsObject(beeGui)
			return
		UpdateBeeOverlayPosition()
		MouseGetPos(&mouseX, &mouseY)
		hoverBee := GetBeeAtMouse(mouseX, mouseY)
		if (hoverBee != "") {
			ReplaceSystemCursors("IDC_HAND")
			if (hovercontrol != hoverBee) {
				hovercontrol := hoverBee
				hoverStartTick := A_TickCount
				ToolTip()
			}
			if (A_TickCount - hoverStartTick > 700)
				ToolTip(hoverBee " Bee")
			return
		}
		if beeArr.Includes(hovercontrol) {
			hovercontrol := ""
			ToolTip()
			ReplaceSystemCursors()
		}
	}
	DumpAutoJellyUIDebug() {
		global autojellyDebugDumped, hBM, beeArr, bitmaps, beeCols, beeStartX, beeStartY, beeStepX, beeStepY, beeControlW, beeControlH
		, mutationStartX, mutationStartY, mutationCols, mutationStepX
		autojellyDebugDumped := 1
		if !DirExist(".\settings")
			DirCreate(".\settings")
		missingKeys := ""
		for _, beeName in beeArr {
			for _, suffix in ["", "bg", "hover", "bghover"] {
				key := beeName suffix
				if !bitmaps.Has(key)
					missingKeys .= (missingKeys = "" ? "" : ", ") key
			}
		}
		newline := Chr(13) . Chr(10)
		info := "beeCols=" beeCols newline
			. "beeStartX=" beeStartX newline
			. "beeStartY=" beeStartY newline
			. "beeStepX=" beeStepX newline
			. "beeStepY=" beeStepY newline
			. "beeControlW=" beeControlW newline
			. "beeControlH=" beeControlH newline
			. "mutationStartX=" mutationStartX newline
			. "mutationStartY=" mutationStartY newline
			. "mutationCols=" mutationCols newline
			. "mutationStepX=" mutationStepX newline
			. "hasBomber=" (bitmaps.Has("Bomber") ? 1 : 0) newline
			. "hasBomberbg=" (bitmaps.Has("Bomberbg") ? 1 : 0) newline
			. "hasBomberhover=" (bitmaps.Has("Bomberhover") ? 1 : 0) newline
			. "hasBomberbghover=" (bitmaps.Has("Bomberbghover") ? 1 : 0) newline
			. "missingBeeBitmapKeys=" (missingKeys = "" ? "<none>" : missingKeys) newline
		try FileDelete(".\settings\autojelly_ui_debug.txt")
		FileAppend(info, ".\settings\autojelly_ui_debug.txt", "UTF-8")
		if bitmaps.Has("Bomber")
			try Gdip_SaveBitmapToFile(bitmaps["Bomber"], ".\settings\autojelly_debug_bomber.png")
		if bitmaps.Has("Bomberbg")
			try Gdip_SaveBitmapToFile(bitmaps["Bomberbg"], ".\settings\autojelly_debug_bomberbg.png")
		try {
			debugBitmap := Gdip_CreateBitmapFromHBITMAP(hBM)
			Gdip_SaveBitmapToFile(debugBitmap, ".\settings\autojelly_ui_debug.png")
			Gdip_DisposeImage(debugBitmap)
		}
	}
	editMutationThreshold(mutationName) {
		global mutationThresholdValues, mutationsArr
		currentValue := mutationThresholdValues.Get(mutationName, "")
		mutationLabel := mutationName
		for _, mutation in mutationsArr
			if (mutation.name = mutationName) {
				mutationLabel := mutation.promptName
				break
			}
		result := InputBox("Enter the minimum value for " mutationLabel ".``nLeave blank to clear it.", mutationLabel " Minimum", "w320 h150", currentValue)
		if (result.Result = "Cancel")
			return
		value := Trim(result.Value)
		if (value != "" && !RegExMatch(value, "^\d+(?:\.\d+)?$")) {
			MsgBox "Enter a valid number or leave it blank to clear the minimum.", "Auto-Jelly", 0x40030
			return
		}
		mutationThresholdValues[mutationName] := value
		IniWrite value, ".\settings\mutations.ini", "mutationThresholds", mutationName "Min"
		DrawGUI()
	}
	LogMutationRead(source, rawText, normalizedText, parsedValue, decision, selectedMutations, candidateMutation := 0) {
		global mutationLogPath
		newline := Chr(13) . Chr(10)
		if !DirExist(".\settings")
			DirCreate(".\settings")
		if !FileExist(mutationLogPath) {
			header := "Timestamp,Source,RawOCR,NormalizedText,ParsedValue,Decision,"
				. "CandidateMutation,MinValue,SelectedFilters"
			FileAppend(header . newline, mutationLogPath, "UTF-8")
		}
		candidateName := ""
		minValue := ""
		if IsObject(candidateMutation) {
			try candidateName := candidateMutation.name
			try minValue := candidateMutation.minValue
		}
		line := LogSanitize(FormatTime(A_Now, "yyyy-MM-dd HH:mm:ss")) ","
			. LogSanitize(source) ","
			. LogSanitize(rawText) ","
			. LogSanitize(normalizedText) ","
			. LogSanitize(parsedValue) ","
			. LogSanitize(decision) ","
			. LogSanitize(candidateName) ","
			. LogSanitize(minValue) ","
			. LogSanitize(FormatMutationFilters(selectedMutations))
		FileAppend(line . newline, mutationLogPath, "UTF-8")
	}
	FormatMutationFilters(selectedMutations) {
		filterText := ""
		for _, mutation in selectedMutations {
			if (filterText != "")
				filterText .= "; "
			filterText .= mutation.name
			if (mutation.minValue != "")
				filterText .= ">=" mutation.minValue
		}
		return filterText
	}
	LogSanitize(value) {
		cr := Chr(13)
		lf := Chr(10)
		value := "" value
		value := StrReplace(value, cr . lf, " <NL> ")
		value := StrReplace(value, lf, " <NL> ")
		value := StrReplace(value, cr, " <NL> ")
		value := StrReplace(value, ",", ";")
		return value
	}
	NormalizeMutationText(rawText) {
		text := RegExReplace(rawText, "i)mutation", " ")
		text := RegExReplace(text, "[\r\n]+", " ")
		text := RegExReplace(text, "\s+", " ")
		return Trim(text)
	}
	BuildMutationMatchText(text) {
		return StrLower(RegExReplace(text, "[^A-Za-z]", ""))
	}
	ReadBestMutationValue(mutationLeft, mutationTop, ocr_language, fullText := "", panelBitmap := 0) {
		bestInfo := {raw: "", cleaned: "", value: "", display: "", hasPercent: 0, attempts: []}
		firstValueInfo := 0
		for _, rect in [[18, 6, 92, 26], [12, 4, 108, 28], [26, 8, 78, 24], [16, 10, 96, 24], [10, 12, 110, 26], [6, 8, 118, 30]] {
			if panelBitmap
				info := ReadMutationValueAt(rect[1], rect[2], rect[3], rect[4], ocr_language, fullText, panelBitmap)
			else
				info := ReadMutationValueAt(mutationLeft + rect[1], mutationTop + rect[2], rect[3], rect[4], ocr_language, fullText)
			info.rect := [rect[1], rect[2], rect[3], rect[4]]
			bestInfo.attempts.Push(info)
			if (bestInfo.raw = "" && (info.raw != "" || info.cleaned != "")) {
				bestInfo.raw := info.raw
				bestInfo.cleaned := info.cleaned
				bestInfo.value := info.value
				bestInfo.display := info.display
				bestInfo.hasPercent := info.hasPercent
			}
			if !IsObject(firstValueInfo) && (info.value != "")
				firstValueInfo := info
		}
		Sleep 120
		for _, rect in [[22, 6, 88, 24], [14, 6, 102, 26], [8, 10, 114, 28], [12, 14, 108, 24], [2, 24, 112, 28], [0, 20, 120, 34]] {
			if panelBitmap
				info := ReadMutationValueAt(rect[1], rect[2], rect[3], rect[4], ocr_language, fullText, panelBitmap)
			else
				info := ReadMutationValueAt(mutationLeft + rect[1], mutationTop + rect[2], rect[3], rect[4], ocr_language, fullText)
			info.rect := [rect[1], rect[2], rect[3], rect[4]]
			bestInfo.attempts.Push(info)
			if (bestInfo.raw = "" && (info.raw != "" || info.cleaned != "")) {
				bestInfo.raw := info.raw
				bestInfo.cleaned := info.cleaned
				bestInfo.value := info.value
				bestInfo.display := info.display
				bestInfo.hasPercent := info.hasPercent
			}
			if !IsObject(firstValueInfo) && (info.value != "")
				firstValueInfo := info
		}
		if (fullText != "") {
			info := ExtractMutationValue(fullText, fullText)
			info.source := "fullText"
			bestInfo.attempts.Push(info)
			if (bestInfo.raw = "" && (info.raw != "" || info.cleaned != "")) {
				bestInfo.raw := info.raw
				bestInfo.cleaned := info.cleaned
				bestInfo.value := info.value
				bestInfo.display := info.display
				bestInfo.hasPercent := info.hasPercent
			}
			if !IsObject(firstValueInfo) && (info.value != "")
				firstValueInfo := info
		}
		if IsObject(firstValueInfo) {
			firstValueInfo.attempts := bestInfo.attempts
			return firstValueInfo
		}
		return bestInfo
	}
	ReadMutationValueAt(left, top, width, height, ocr_language, fullText := "", panelBitmap := 0) {
		; Reuse the panel capture when available to avoid re-screenshotting the same roll.
		if panelBitmap
			sourceBitmap := Gdip_CloneBitmapArea(panelBitmap, left, top, width, height)
		else
			sourceBitmap := Gdip_BitmapFromScreen(left "|" top "|" width "|" height)
		bestInfo := {raw: "", cleaned: "", value: "", display: "", hasPercent: 0}
		for _, variant in [[-60, 30, 3], ["", "", 6], [-40, 20, 5], [-75, 45, 4]] {
			valueBitmap := PrepareMutationValueBitmap(sourceBitmap, variant[3], variant[1], variant[2])
			valueHBitmap := Gdip_CreateHBITMAPFromBitmap(valueBitmap)
			valueStream := HBitmapToRandomAccessStream(valueHBitmap)
			valueRawText := ocr(valueStream, ocr_language)
			Gdip_DisposeImage(valueBitmap)
			info := ExtractMutationValue(valueRawText)
			if (bestInfo.raw = "" && (info.raw != "" || info.cleaned != ""))
				bestInfo := info
			if (info.value != "") {
				Gdip_DisposeImage(sourceBitmap)
				return info
			}
		}
		Gdip_DisposeImage(sourceBitmap)
		return bestInfo
	}
	PrepareMutationValueBitmap(pBitmap, scale := 3, effectA := "", effectB := "") {
		workBitmap := Gdip_CloneBitmap(pBitmap)
		if (effectA != "") {
			valueEffect := Gdip_CreateEffect(5, effectA, effectB)
			Gdip_BitmapApplyEffect(workBitmap, valueEffect)
			Gdip_DisposeEffect(valueEffect)
		}
		scaledBitmap := ScaleMutationValueBitmap(workBitmap, scale)
		Gdip_DisposeImage(workBitmap)
		return scaledBitmap
	}
	ScaleMutationValueBitmap(pBitmap, scale := 3) {
		width := Gdip_GetImageWidth(pBitmap)
		height := Gdip_GetImageHeight(pBitmap)
		scaledBitmap := Gdip_CreateBitmap(width * scale, height * scale)
		G := Gdip_GraphicsFromImage(scaledBitmap)
		Gdip_SetInterpolationMode(G, 7)
		Gdip_SetSmoothingMode(G, 4)
		Gdip_DrawImage(G, pBitmap, 0, 0, width * scale, height * scale, 0, 0, width, height)
		Gdip_DeleteGraphics(G)
		return scaledBitmap
	}
	DumpMutationOCRSample(source, decision, mutationLeft, mutationTop, normalizedText, valueInfo, mutation := 0, note := "") {
		global mutationSampleDir
		if !DirExist(".\settings")
			DirCreate(".\settings")
		if !DirExist(mutationSampleDir)
			DirCreate(mutationSampleDir)
		fileStem := mutationSampleDir "\" RegExReplace(source, "[^\w]+", "_") "_" RegExReplace(decision, "[^\w]+", "_") "_" FormatTime(, "yyyyMMdd_HHmmss") "_" A_TickCount
		panelBitmap := Gdip_BitmapFromScreen(mutationLeft "|" mutationTop "|210|90")
		Gdip_SaveBitmapToFile(panelBitmap, fileStem "_panel.png")
		Gdip_DisposeImage(panelBitmap)
		newline := Chr(13) . Chr(10)
		infoText := "Timestamp=" FormatTime(, "yyyy-MM-dd HH:mm:ss") newline
			. "Source=" source newline
			. "Decision=" decision newline
		if (normalizedText != "")
			infoText .= "NormalizedText=" normalizedText newline
		if (note != "")
			infoText .= "Note=" note newline
		if IsObject(mutation) {
			try infoText .= "MutationName=" mutation.name newline
			try infoText .= "MutationLabel=" mutation.label newline
		}
		if IsObject(valueInfo) {
			try infoText .= "ValueRaw=" valueInfo.raw newline
			try infoText .= "ValueCleaned=" valueInfo.cleaned newline
			try infoText .= "ValueDisplay=" valueInfo.display newline
			try infoText .= "ValueHasPercent=" valueInfo.hasPercent newline
			try attempts := valueInfo.attempts
			if IsObject(attempts) {
				for index, attempt in attempts {
					infoText .= newline "[Attempt " index "]" newline
					try infoText .= "Raw=" attempt.raw newline
					try infoText .= "Cleaned=" attempt.cleaned newline
					try infoText .= "Display=" attempt.display newline
					try infoText .= "HasPercent=" attempt.hasPercent newline
					try rect := attempt.rect
					if IsObject(rect) {
						infoText .= "Rect=" rect[1] "," rect[2] "," rect[3] "," rect[4] newline
						valueBitmap := Gdip_BitmapFromScreen((mutationLeft + rect[1]) "|" (mutationTop + rect[2]) "|" rect[3] "|" rect[4])
						Gdip_SaveBitmapToFile(valueBitmap, fileStem "_value" index ".png")
						Gdip_DisposeImage(valueBitmap)
					}
				}
			}
		}
		FileAppend(infoText, fileStem ".txt", "UTF-8")
	}
	FindMutationValueToken(text) {
		text := NormalizeMutationValueOCRText(text)
		if RegExMatch(text, "[\+\-]\s*\d+(?:\.\d+)?\s*%?", &valueMatch)
			return RegExReplace(valueMatch[0], "\s+")
		if RegExMatch(text, "(?<![A-Za-z])\d+(?:\.\d+)?\s*%?(?![A-Za-z])", &valueMatch)
			return RegExReplace(valueMatch[0], "\s+")
		return ""
	}
	NormalizeMutationValueOCRText(text) {
		text := Trim(text)
		text := RegExReplace(text, "[\r\n]+", " ")
		text := RegExReplace(text, "\s+", " ")
		text := RegExReplace(text, "i)(\d)\s*(\d)0/0", "$1$2%")
		text := RegExReplace(text, "i)(\d)\s*(\d)[oO]/0", "$1$2%")
		text := RegExReplace(text, "i)(\d)\s*(\d)[oO]/[oO]", "$1$2%")
		text := RegExReplace(text, "i)(\d)\s*0/0", "$1%")
		text := RegExReplace(text, "i)(\d)\s*[oO]/0", "$1%")
		text := RegExReplace(text, "i)(\d)\s*[oO]/[oO]", "$1%")
		return text
	}
	ExtractMutationValue(rawText, fullText := "") {
		valueText := FindMutationValueToken(rawText)
		value := ""
		display := ""
		if (!RegExMatch(valueText, "[\+\-]?\d+(?:\.\d+)?", &valueMatch) && fullText != "") {
			fallbackText := FindMutationValueToken(fullText)
			if RegExMatch(fallbackText, "[\+\-]?\d+(?:\.\d+)?", &valueMatch)
				valueText := fallbackText
		}
		if RegExMatch(valueText, "[\+\-]?\d+(?:\.\d+)?", &valueMatch) {
			display := valueMatch[0]
			value := valueMatch[0] + 0
			if (SubStr(display, 1, 1) != "+" && SubStr(display, 1, 1) != "-")
				display := "+" display
			if (InStr(valueText, "%") || InStr(fullText, "%"))
				display .= "%"
		}
		return {
			raw: rawText,
			cleaned: valueText,
			value: value,
			display: display,
			hasPercent: (InStr(valueText, "%") || InStr(fullText, "%")) ? 1 : 0
		}
	}
	FormatMutationLogValue(mutation, valueInfo) {
		if !IsObject(mutation) {
			if IsObject(valueInfo)
				try return valueInfo.cleaned
			return ""
		}
		display := FormatMutationValueDisplay(mutation, valueInfo)
		if (display != "")
			return display
		if IsObject(valueInfo)
			try return valueInfo.cleaned
		return ""
	}
	FormatMutationValueDisplay(mutation, valueInfo) {
		resolvedValue := ResolveMutationValue(mutation, valueInfo)
		return resolvedValue.valid ? resolvedValue.display : ""
	}
	ResolveMutationValue(mutation, valueInfo) {
		attempts := []
		lastInvalid := {valid: 0, value: "", display: ""}
		bestResolved := 0
		bestCount := 0
		bestOrder := 0
		scoredValues := Map()
		if !IsObject(valueInfo)
			return lastInvalid
		try attempts := valueInfo.attempts
		if !IsObject(attempts) || !attempts.Length
			attempts := [valueInfo]
		for index, attempt in attempts {
			if !IsObject(attempt)
				continue
			resolved := ResolveMutationValueCandidate(mutation, attempt)
			if resolved.valid {
				key := resolved.display
				if !scoredValues.Has(key)
					scoredValues[key] := {count: 0, order: index, resolved: resolved}
				entry := scoredValues[key]
				entry.count += 1
				if (entry.order > index)
					entry.order := index
				scoredValues[key] := entry
				if (entry.count > bestCount || (entry.count = bestCount && (!bestOrder || entry.order < bestOrder))) {
					bestCount := entry.count
					bestOrder := entry.order
					bestResolved := entry.resolved
				}
				continue
			}
			if (lastInvalid.value = "" && resolved.value != "")
				lastInvalid := resolved
		}
		if IsObject(bestResolved)
			return bestResolved
		return lastInvalid
	}
	ResolveMutationValueCandidate(mutation, valueInfo) {
		value := ""
		display := ""
		hasPercent := 0
		if IsObject(valueInfo) {
			try value := valueInfo.value
			try display := valueInfo.display
			try hasPercent := valueInfo.hasPercent
		}
		if (value = "")
			return {valid: 0, value: "", display: ""}
		if (display = "")
			display := "" value
		if (SubStr(display, 1, 1) != "+" && SubStr(display, 1, 1) != "-")
			display := "+" display
		if !IsObject(mutation)
			return {valid: 1, value: value, display: display}
		if (value < mutation.rangeMin || value > mutation.rangeMax)
			return {valid: 0, value: value, display: ""}
		ambiguous := MutationValueAmbiguous(mutation, value)
		if (hasPercent && mutation.unit != "%")
			return {valid: 0, value: value, display: ""}
		if (!hasPercent && ambiguous)
			return {valid: 0, value: value, display: ""}
		if (mutation.unit = "%" && !InStr(display, "%"))
			display .= "%"
		if (mutation.unit = "" && InStr(display, "%"))
			display := StrReplace(display, "%")
		return {valid: 1, value: value, display: display}
	}
	MutationValueAmbiguous(mutation, value) {
		if !IsObject(mutation)
			return 0
		switch mutation.name {
			case "GatherPct", "GatherFlat":
				return (value = 10)
			case "ConvertPct", "ConvertFlat":
				return (value >= 20 && value <= 30)
		}
		return 0
	}
	DescribeMutationForPrompt(mutation) {
		if IsObject(mutation) {
			try return mutation.baseName
			try return mutation.label
		}
		return ""
	}
	AutoJellySetStatus(newState, details) {
		statusText := "[" A_MM "/" A_DD "][" A_Hour ":" A_Min ":" A_Sec "] " newState ": Auto-Jelly" . Chr(10) . details
		try {
			MainGui["state"].Text := newState ": Auto-Jelly"
		}
		DetectHiddenWindows 1
		if WinExist("Status.ahk ahk_class AutoHotkey")
			try SendMessage 0xC2, 0, StrPtr(statusText)
		DetectHiddenWindows 0
	}
	AutoJellyDescribeMatch(matchedMutation) {
		mutationText := ""
		if IsObject(matchedMutation) {
			try mutationText := matchedMutation.name
			if (mutationText != "") {
				displayValue := ""
				try displayValue := matchedMutation.display
				if (displayValue = "")
					try displayValue := matchedMutation.value
				if (displayValue != "")
					mutationText .= " (" displayValue ")"
			}
		}
		return mutationText
	}
	PromptUnreadableMutation(mutation, normalizedText, valueInfo, title) {
		mutationName := DescribeMutationForPrompt(mutation)
		valueRawText := ""
		if IsObject(valueInfo)
			try valueRawText := NormalizeMutationText(valueInfo.raw)
		notify := "Unreadable Mutation Value"
		if (mutationName != "")
			notify .= "``nMutation: " mutationName
		if (normalizedText != "")
			notify .= "``nMutation OCR: " normalizedText
		if (valueRawText != "")
			notify .= "``nValue OCR: " valueRawText
		AutoJellySetStatus("Warning", notify)
		msg := "Detected selected mutation type: " mutationName ".``nThe value could not be read after OCR retries.``nKeep this?"
		if (normalizedText != "")
			msg .= "``n``nMutation OCR: " normalizedText
		if (valueRawText != "")
			msg .= "``nValue OCR: " valueRawText
		return (MsgBox(msg, title, 0x40024) = "Yes")
	}
	GetBeeAtMouse(mouseX, mouseY) {
		global mgui, beeGui, beeArr, beeCols, beeStartX, beeStartY, beeStepX, beeStepY, beeControlW, beeControlH
		if (IsObject(beeGui) && DllCall("IsWindowVisible", "ptr", beeGui.Hwnd)) {
			WinGetPos(&guiX, &guiY,,, "ahk_id " beeGui.Hwnd)
			baseX := 0, baseY := 0
		}
		else {
			WinGetPos(&guiX, &guiY,,, "ahk_id " mgui.Hwnd)
			baseX := beeStartX, baseY := beeStartY
		}
		localX := mouseX - guiX
		localY := mouseY - guiY
		if (localX < baseX || localY < baseY)
			return ""
		col := Floor((localX - baseX) / beeStepX)
		row := Floor((localY - baseY) / beeStepY)
		if (col < 0 || col >= beeCols || row < 0)
			return ""
		tileX := baseX + col * beeStepX
		tileY := baseY + row * beeStepY
		if (localX > tileX + beeControlW || localY > tileY + beeControlH)
			return ""
		index := row * beeCols + col + 1
		return (index <= beeArr.Length) ? beeArr[index] : ""
	}
	GetBeeTileRect(beeName) {
		global beeArr, beeCols, beeStartX, beeStartY, beeStepX, beeStepY, beeControlW, beeControlH
		for _, currentBee in beeArr {
			if (currentBee != beeName)
				continue
			index := A_Index
			col := Mod(index-1, beeCols)
			row := (index-1)//beeCols
			return {x: beeStartX + col * beeStepX, y: beeStartY + row * beeStepY, w: beeControlW, h: beeControlH}
		}
		return {x: beeStartX, y: beeStartY, w: beeControlW, h: beeControlH}
	}
	BeeMutationSectionName(beeName) {
		return "beeMutations_" beeName
	}
	LoadBeeMutationOverrides() {
		global beeArr, mutationsArr, beeMutationOverrides
		beeMutationOverrides := Map()
		for _, beeName in beeArr {
			section := BeeMutationSectionName(beeName)
			state := {enabled: IniRead(".\settings\mutations.ini", section, "enabled", 0) + 0, selected: Map(), thresholds: Map()}
			for _, mutation in mutationsArr {
				checked := IniRead(".\settings\mutations.ini", section, mutation.name, 0) + 0
				threshold := IniRead(".\settings\mutations.ini", section, mutation.name "Min", "")
				state.selected[mutation.name] := checked
				state.thresholds[mutation.name] := threshold
			}
			if state.enabled
				beeMutationOverrides[beeName] := state
		}
	}
	BeeMutationOverrideEnabled(beeName) {
		return IniRead(".\settings\mutations.ini", BeeMutationSectionName(beeName), "enabled", 0) + 0
	}
	HasBeeMutationOverride(beeName) {
		return BeeMutationOverrideEnabled(beeName)
	}
	GetBeeSpecificMutations(beeName) {
		global mutationsArr
		selected := []
		if !BeeMutationOverrideEnabled(beeName)
			return selected
		section := BeeMutationSectionName(beeName)
		for _, mutation in mutationsArr {
			checked := IniRead(".\settings\mutations.ini", section, mutation.name, 0) + 0
			if !checked
				continue
			minValue := ""
			thresholdRaw := IniRead(".\settings\mutations.ini", section, mutation.name "Min", "")
			if RegExMatch(thresholdRaw, "[-+]?\d+(?:\.\d+)?", &thresholdMatch)
				minValue := thresholdMatch[0] + 0
			selected.Push({
				name: mutation.name,
				label: mutation.promptName,
				uiText: mutation.uiText,
				baseName: mutation.baseName,
				triggers: mutation.triggers,
				rangeMin: mutation.rangeMin,
				rangeMax: mutation.rangeMax,
				unit: mutation.unit,
				minValue: minValue
			})
		}
		return selected
	}
	GetActiveMutationsForBee(beeName, fallbackSelectedMutations) {
		beeSpecificEnabled := BeeMutationOverrideEnabled(beeName)
		beeSpecific := GetBeeSpecificMutations(beeName)
		return beeSpecificEnabled ? beeSpecific : fallbackSelectedMutations
	}
	GetControlName(ctrl) {
		global mgui, beeMutationGui
		try return mgui[ctrl].name
		catch {
			if IsObject(beeMutationGui) {
				try return beeMutationGui[ctrl].name
				catch
					return ""
			}
		}
		return ""
	}
	OpenBeeMutationPopup(beeName) {
		global beeMutationGui, beeMutationPopupBee, mutationsArr, mutationThresholdValues, mgui, mutations
		if !mutations
			return
		beeMutationPopupBee := beeName
		if IsObject(beeMutationGui) {
			try beeMutationGui.Destroy()
		}
		beeMutationGui := Gui("+AlwaysOnTop +OwnDialogs -Caption +ToolWindow +Border -DPIScale", "Bee Mutation - " beeName)
		beeMutationGui.BackColor := "131416"
		popupW := 372
		popupH := 305
		beeMutationGui.SetFont("s9 cFEC6DF", "Comic Sans MS")
		beeMutationGui.OnEvent("Close", BeeMutationPopupClose)
		beeMutationGui.SetFont("s9 c131416", "Comic Sans MS")
		beeMutationGui.AddText("vbeeMutMove x0 y0 w" popupW " h30 BackgroundFEC6DF")
		beeMutationGui.AddText("vbeeMutTitle x12 y6 w180 h17 BackgroundTrans", "Mutations for " beeName)
		beeMutationGui.SetFont("s8 cB7B9BD", "Comic Sans MS")
		beeMutationGui.AddText("x12 y34 w340 h14 BackgroundTrans", "Use this panel to override the universal mutation selectors for one bee.")
		beeMutationGui.AddText("x12 y50 w340 h14 BackgroundTrans", "Leave boxes blank to fall back to the main mutation thresholds.")
		enabledText := BeeMutationOverrideEnabled(beeName) ? "Override enabled" : "Override disabled"
		enabledColor := BeeMutationOverrideEnabled(beeName) ? "8ED18A" : "FF8E939A"
		beeMutationGui.SetFont("s7 c" enabledColor, "Comic Sans MS")
		beeMutationGui.AddText("vbeeMutStatus x242 y6 w110 h14 Right BackgroundTrans", enabledText)
		beeMutationGui.SetFont("s9 cFEC6DF", "Comic Sans MS")
		section := BeeMutationSectionName(beeName)
		for _, mutation in mutationsArr {
			col := Mod(A_Index-1, 2)
			row := (A_Index-1)//2
			x := 12 + col * 175
			y := 80 + row * 28
			ctrlBase := "beeMut_" mutation.name
			checked := IniRead(".\settings\mutations.ini", section, mutation.name, 0) + 0
			threshold := IniRead(".\settings\mutations.ini", section, mutation.name "Min", mutationThresholdValues.Get(mutation.name, ""))
			chk := beeMutationGui.AddCheckBox("v" ctrlBase " x" x " y" y " w16 h16")
			chk.Value := checked
			beeMutationGui.AddText("x" x+22 " y" y-1 " w100 h16 cFEC6DF BackgroundTrans", mutation.uiText)
			edit := beeMutationGui.AddEdit("v" ctrlBase "Min x" x+122 " y" y-5 " w44 h20 Center")
			edit.Text := threshold
			StyleBeeMutationEdit(edit)
		}
		btnY := 80 + 6 * 28 + 18
		beeMutationGui.AddText("x12 y" btnY-18 " w348 h16 c8E939A BackgroundTrans", "If enabled, this bee ignores the main mutation list.")
		saveBtn := beeMutationGui.AddButton("x12 y" btnY " w164 h24", "Save")
		saveBtn.OnEvent("Click", BeeMutationPopupSave)
		cancelBtn := beeMutationGui.AddButton("x196 y" btnY " w164 h24", "Cancel")
		cancelBtn.OnEvent("Click", BeeMutationPopupClose)
		WinGetPos(&guiX, &guiY,,, "ahk_id " mgui.Hwnd)
		tile := GetBeeTileRect(beeName)
		popupX := guiX + tile.x + beeControlW + 8
		popupY := guiY + tile.y - 8
		if (popupX < 0)
			popupX := 0
		if (popupY < 0)
			popupY := guiY + tile.y + beeControlH + 8
		if (popupX + popupW > A_ScreenWidth)
			popupX := Max(0, guiX + tile.x - popupW - 8)
		if (popupY + popupH > A_ScreenHeight)
			popupY := Max(0, A_ScreenHeight - popupH)
		beeMutationGui.Show("x" popupX " y" popupY " w" popupW " h" popupH)
	}
	BeeMutationPopupSave(*) {
		global beeMutationGui, beeMutationPopupBee, mutationsArr, beeMutationOverrides
		if !IsObject(beeMutationGui) || (beeMutationPopupBee = "")
			return
		section := BeeMutationSectionName(beeMutationPopupBee)
		state := {selected: Map(), thresholds: Map()}
		active := 0
		for _, mutation in mutationsArr {
			ctrlBase := "beeMut_" mutation.name
			checked := beeMutationGui[ctrlBase].Value ? 1 : 0
			threshold := Trim(beeMutationGui[ctrlBase "Min"].Value)
			IniWrite(checked, ".\settings\mutations.ini", section, mutation.name)
			IniWrite(threshold, ".\settings\mutations.ini", section, mutation.name "Min")
			state.selected[mutation.name] := checked
			state.thresholds[mutation.name] := threshold
			if checked
				active := 1
		}
		IniWrite(active ? 1 : 0, ".\settings\mutations.ini", section, "enabled")
		state.enabled := active ? 1 : 0
		if active
			beeMutationOverrides[beeMutationPopupBee] := state
		else if beeMutationOverrides.Has(beeMutationPopupBee)
			beeMutationOverrides.Delete(beeMutationPopupBee)
		BeeMutationPopupClose()
		DrawGUI()
	}
	BeeMutationPopupClose(*) {
		global beeMutationGui, beeMutationPopupBee, beeMutationEditBrush, beeMutationEditMap
		if IsObject(beeMutationGui) {
			try beeMutationGui.Destroy()
		}
		if beeMutationEditBrush {
			DllCall("gdi32\DeleteObject", "ptr", beeMutationEditBrush)
			beeMutationEditBrush := 0
		}
		beeMutationEditMap := Map()
		beeMutationGui := 0
		beeMutationPopupBee := ""
	}
	StyleBeeMutationEdit(editCtrl) {
		global beeMutationEditMap
		beeMutationEditMap[editCtrl.Hwnd] := 1
		return 1
	}
	WM_CTLCOLOREDIT(wParam, lParam, msg, hwnd) {
		global beeMutationGui, beeMutationEditBrush, beeMutationEditMap
		if !IsObject(beeMutationGui) || !beeMutationEditMap.Has(lParam)
			return 0
		if !beeMutationEditBrush
			beeMutationEditBrush := DllCall("gdi32\CreateSolidBrush", "uint", 0x00262332, "ptr")
		DllCall("SetTextColor", "ptr", wParam, "int", 0x00FEC6DF)
		DllCall("SetBkColor", "ptr", wParam, "int", 0x00262332)
		return beeMutationEditBrush
	}
	ToggleConfigValue(sectionName, keyName) {
		global
		currentValue := 0
		try currentValue := IniRead(".\settings\mutations.ini", sectionName, keyName, 0) + 0
		newValue := currentValue ? 0 : 1
		%keyName% := newValue
		IniWrite newValue, ".\settings\mutations.ini", sectionName, keyName
		return newValue
	}
	SetConfigValue(sectionName, keyName, newValue) {
		global
		%keyName% := newValue
		IniWrite newValue, ".\settings\mutations.ini", sectionName, keyName
		return newValue
	}
	SelectOnlyBee(targetBee) {
		global beeArr
		SetConfigValue("bees", "selectAll", 0)
		for _, beeName in beeArr
			SetConfigValue("bees", beeName, beeName = targetBee ? 1 : 0)
	}
	HandleBeeSelectionClick(beeName) {
		isSelectAll := IsSelectAllEnabled()
		LogAutoJellyClick("BeeClickBefore", "bee=" beeName " selectAll=" isSelectAll " selected=" GetSelectedBeesForLog())
		if isSelectAll
			SelectOnlyBee(beeName)
		else
			ToggleConfigValue("bees", beeName)
		LogAutoJellyClick("BeeClickAfter", "bee=" beeName " selectAll=" IsSelectAllEnabled() " selected=" GetSelectedBeesForLog() " count=" CountSelectedBees())
		DrawGUI()
		if IsObject(beeGui)
			UpdateBeeOverlaySelection()
	}
	BeeOverlayClick(beeName, *) {
		HandleBeeSelectionClick(beeName)
	}
	WM_LBUTTONDOWN(wParam, lParam, msg, hwnd) {
		global
		MouseGetPos(,, &mouseWin, &ctrl, 2)
		if !ctrl {
			LogAutoJellyClick("WM_LBUTTONDOWN", "ctrl=<none>")
			return
		}
		ctrlName := GetControlName(ctrl)
		if (ctrlName = "") {
			LogAutoJellyClick("WM_LBUTTONDOWN", "ctrl=" ctrl " name=<lookup failed>")
			return
		}
		if IsObject(beeMutationGui) && (mouseWin = beeMutationGui.Hwnd) {
			if (ctrlName = "beeMutMove" || ctrlName = "beeMutTitle" || ctrlName = "beeMutStatus") {
				PostMessage(0x00A1, 2)
			}
			return
		}
		LogAutoJellyClick("WM_LBUTTONDOWN", "ctrl=" ctrl " name=" ctrlName " hover=" hovercontrol " selected=" GetSelectedBeesForLog())
		if RegExMatch(ctrlName, "^(.*)MutBtn$", &mutBtnMatch) {
			if mutations
				OpenBeeMutationPopup(mutBtnMatch[1])
			return
		}
		if RegExMatch(ctrlName, "^(.*)MinBox$", &minBoxMatch) {
			if mutations
				editMutationThreshold(minBoxMatch[1])
			return
		}
		switch ctrlName, 0 {
			case "move":
				PostMessage(0x00A1,2)
			case "close":
				while GetKeyState("LButton", "P")
					sleep -1
				mousegetpos ,,, &ctrl2, 2
				if ctrl = ctrl2
					PostMessage(0x0112,0xF060)
			case "roll":
				ReplaceSystemCursors()
				blc_start()
			case "setNeonBee":
				ReplaceSystemCursors()
				CaptureAutoNeonBeeTarget()
			case "help":
				ReplaceSystemCursors()	
				Msgbox("This feature allows you to roll royal jellies until you obtain your specified bees and/or mutations!``n``nTo use:``n- Select the bees and exact mutation variants you want``n  such as Gath % vs Gath +``n- Click the M badge on a bee to set that bee mutation override``n- Click the number boxes to set minimum mutation values if needed``n- Make sure your in-game Auto-Jelly settings are right``n- Use Set Slot to save the bee slot this should target``n- If Auto-Neon is enabled, the macro will feed 1 neonberry at start and refresh it every 10 minutes 40 seconds``n- Use one royal jelly on the bee and click Yes``n- Click on Roll.``n``nIf the mutation type matches but the value cannot be read after OCR retries, the macro will stop and ask you instead of silently skipping it.``n``nThese number boxes write to settings\mutations.ini under [mutationThresholds], and Bitterberry uses the same values too.``n``nTo stop: ``n- Press the escape key``n``nAdditional options:``n- Auto-Neon automatically feeds 1 neonberry to the saved bee slot``n- Stop on Gifteds stops on any gifted bee, ``n  ignoring the mutation and your bee selection``n- Stop on Mythics stops on any mythic bee, ``n  ignoring the mutation and your bee selection", "Auto-Jelly Help", "0x40040")
			case "selectAll":
				ToggleConfigValue("bees", "selectAll")
			case "Bomber", "Brave", "Bumble", "Cool", "Hasty", "Looker", "Rad", "Rascal", "Stubborn", "Bubble", "Bucko", "Commander", "Demo", "Exhausted", "Fire", "Frosty", "Honey", "Rage", "Riley":
				HandleBeeSelectionClick(ctrlName)
			case "Shocked", "Baby", "Carpenter", "Demon", "Diamond", "Lion", "Music", "Ninja", "Shy", "Buoyant", "Fuzzy", "Precise", "Spicy", "Tadpole", "Vector":
				HandleBeeSelectionClick(ctrlName)
			case "autoNeon", "giftedStop", "mythicStop":
				ToggleConfigValue("extrasettings", ctrlName)
			case "mutations":
				ToggleConfigValue("mutations", ctrlName)
			default:
				if mutations
					ToggleConfigValue("mutations", ctrlName)
		}
		DrawGUI()
	}
	WM_MOUSEMOVE(wParam, lParam, msg, hwnd) {
		global
		local ctrl, hover_ctrl, tt := 0
		MouseGetPos(,, &mouseWin, &ctrl, 2)
		if !ctrl || mgui["move"].hwnd = ctrl || mgui["close"].hwnd = ctrl
			return
		ctrlName := GetControlName(ctrl)
		if (ctrlName = "")
			return
		ReplaceSystemCursors("IDC_HAND")
		hovercontrol := ctrlName
		hover_ctrl := ctrl
		DrawGUI()
		while ctrl = hover_ctrl {
			Sleep(20)
			MouseGetPos(,,,&ctrl,2)
			if A_Index > 35 && beeArr.includes(hovercontrol) && !tt
				tt := 1, ToolTip(hovercontrol . " Bee")
		}
		hovercontrol := ""
		ToolTip()
		ReplaceSystemCursors()
		DrawGUI()
	}
	ReplaceSystemCursors(IDC := "")
	{
		static IMAGE_CURSOR := 2, SPI_SETCURSORS := 0x57
			, SysCursors := Map(  "IDC_APPSTARTING", 32650
								, "IDC_ARROW"      , 32512
								, "IDC_CROSS"      , 32515
								, "IDC_HAND"       , 32649
								, "IDC_HELP"       , 32651
								, "IDC_IBEAM"      , 32513
								, "IDC_NO"         , 32648
								, "IDC_SIZEALL"    , 32646
								, "IDC_SIZENESW"   , 32643
								, "IDC_SIZENWSE"   , 32642
								, "IDC_SIZEWE"     , 32644
								, "IDC_SIZENS"     , 32645
								, "IDC_UPARROW"    , 32516
								, "IDC_WAIT"       , 32514 )
		if !IDC
			DllCall("SystemParametersInfo", "UInt", SPI_SETCURSORS, "UInt", 0, "UInt", 0, "UInt", 0)
		else
		{
			hCursor := DllCall("LoadCursor", "Ptr", 0, "UInt", SysCursors[IDC], "Ptr")
			for k, v in SysCursors
			{
				hCopy := DllCall("CopyImage", "Ptr", hCursor, "UInt", IMAGE_CURSOR, "Int", 0, "Int", 0, "UInt", 0, "Ptr")
				DllCall("SetSystemCursor", "Ptr", hCopy, "UInt", v)
			}
		}
	}
	blc_start() {
		global
		stopping:=false
		hotkey "~*esc", stopToggle, "On"
		AutoJellySetStatus("Starting", "Auto Jelly Started")
		selectedBees := [], selectedMutations := []
		for i in beeArr
			if IsBeeSelected(i)
				selectedBees.push(i)
		if mutations {
			selectedMutations := []
			for i in mutationsArr {
				if !%i.name%
					continue
				minValue := ""
				thresholdRaw := IniRead(".\settings\mutations.ini", "mutationThresholds", i.name "Min", "")
				if RegExMatch(thresholdRaw, "[-+]?\d+(?:\.\d+)?", &thresholdMatch)
					minValue := thresholdMatch[0] + 0
				selectedMutations.push({
					name: i.name,
					label: i.promptName,
					uiText: i.uiText,
					baseName: i.baseName,
					triggers: i.triggers,
					rangeMin: i.rangeMin,
					rangeMax: i.rangeMax,
					unit: i.unit,
					minValue: minValue
				})
			}
		}
		ocr_enabled := 1
		ocr_language := ""
		for k,v in Map("Windows.Globalization.Language","{9B0252AC-0C27-44F8-B792-9793FB66C63E}", "Windows.Graphics.Imaging.BitmapDecoder","{438CCB26-BCEF-4E95-BAD6-23A822E58D01}", "Windows.Media.Ocr.OcrEngine","{5BFFA85A-3384-3540-9940-699120D428A8}") {
			CreateHString(k, &hString)
			GUID := Buffer(16), DllCall("ole32\CLSIDFromString", "WStr", v, "Ptr", GUID)
			result := DllCall("Combase.dll\RoGetActivationFactory", "Ptr", hString, "Ptr", GUID, "PtrP", &pClass:=0)
			DeleteHString(hString)
			if (result != 0)
			{
				ocr_enabled := 0
				break
			}
		}
		if !(ocr_enabled) && mutations
			msgbox "OCR is disabled. This means that the macro will not be able to detect mutations.",, 0x40010
		list := ocr("ShowAvailableLanguages")
		lang:="en-"
		Loop Parse list, "``n", "``r" {
			if (InStr(A_LoopField, lang) = 1) {
				ocr_language := A_LoopField
				break
			}
		}
		if (ocr_language = "" && ocr_enabled) {
			if ((ocr_language := SubStr(list, 1, InStr(list, "``n")-1)) = "") {
				AutoJellySetStatus("Error", "No OCR language pack installed")
				return msgbox("No OCR supporting languages are installed on your system! Please follow the Knowledge Base guide to install a supported language as a secondary language on Windows.", "WARNING!!", 0x1030)
			}
		}
		if !(hwndRoblox:=GetRobloxHWND()) || !(GetRobloxClientPos(), windowWidth) {
			AutoJellySetStatus("Error", "Bee Swarm Simulator not found")
			return msgbox("You must have Bee Swarm Simulator open to use this!", "Auto-Jelly", 0x40030)
		}
		if !selectedBees.length {
			AutoJellySetStatus("Error", "No bees selected")
			return msgbox("You must select at least one bee to run this macro!", "Auto-Jelly", 0x40030)
		}
		yOffset := GetYOffset(hwndRoblox, &fail)
		if fail {
			AutoJellySetStatus("Warning", "Unable to detect in-game GUI offset")
			MsgBox("Unable to detect in-game GUI offset!``nThis means the macro will NOT work correctly!``n``nThere are a few reasons why this can happen:``n- Incorrect graphics settings (check Troubleshooting Guide!)``n- Your Experience Language is not set to English``n- Something is covering the top of your Roblox window``n``nJoin our Discord server for support!", "WARNING!!", 0x1030 " T60")
		}
		if mgui is Gui
			mgui.hide()
		if beeGui is Gui
			beeGui.Hide()
		if autoNeon
			if !AutoNeonBee(hwndRoblox, yOffset, 1) {
				hotkey "~*esc", stopToggle, "Off"
				if mgui is Gui
					mgui.show()
				return
			}
		While !stopping {
			if autoNeon && !AutoNeonBee(hwndRoblox, yOffset)
				break
			ActivateRoblox()
			click windowX + Round(0.5 * windowWidth + 10) " " windowY + yOffset + Round(0.4 * windowHeight + 230)
			sleep 800
			pBitmap := Gdip_BitmapFromScreen(windowX + 0.5*windowWidth - 155 "|" windowY + yOffset + 0.425*windowHeight - 200 "|" 320 "|" 140)
			if mythicStop
				for i, j in ["Buoyant", "Fuzzy", "Precise", "Spicy", "Tadpole", "Vector"]
					if Gdip_ImageSearch(pBitmap, bitmaps["-" j]) || Gdip_ImageSearch(pBitmap, bitmaps["+" j]) {
						Gdip_DisposeImage(pBitmap)
						AutoJellySetStatus("Keeping", "Found Mythic Bee")
						msgbox "Found a mythic bee!", "Auto-Jelly", 0x40040
						break 2
					}
			if giftedStop
				for i, j in beeArr {
					if Gdip_ImageSearch(pBitmap, bitmaps["+" j]) {
						Gdip_DisposeImage(pBitmap)
						AutoJellySetStatus("Keeping", "Found Gifted Bee")
						msgbox "Found a gifted bee!", "Auto-Jelly", 0x40040
						break 2	
					}	
				}
			found := 0
			bestBee := ""
			bestBeeScore := -1
			bestBeePriority := -1
			bestBeeMutations := []
			beeNameOcrText := ""
			Loop 2 {
				passNum := A_Index
				if (passNum = 2) {
					Gdip_DisposeImage(pBitmap)
					Sleep 120
					pBitmap := Gdip_BitmapFromScreen(windowX + 0.5*windowWidth - 155 "|" windowY + yOffset + 0.425*windowHeight - 200 "|" 320 "|" 140)
				}
				beeNameOcrText := ""
				if ocr_enabled {
					hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
					pIRandomAccessStream := HBitmapToRandomAccessStream(hBitmap)
					beeNameOcrText := NormalizeMutationText(ocr(pIRandomAccessStream, ocr_language))
					DllCall("DeleteObject", "ptr", hBitmap)
				}
				ocrBeeTarget := ParseAutoJellyBeeName(beeNameOcrText)
				for i, j in selectedBees {
					bitmapBeeMatch := Gdip_ImageSearch(pBitmap, bitmaps["-" j]) || Gdip_ImageSearch(pBitmap, bitmaps["+" j])
					ocrBeeMatch := ocr_enabled && (ocrBeeTarget = StrLower(j))
					; ImageSearch returns 1 when the image is found (v2); the script runs from the Natro folder, so Assets is directly under A_ScriptDir
					exactBeeMatch := 0
					try exactBeeMatch := ImageSearch(&FoundX, &FoundY, 806, 304, 1111, 357, "*25 " A_ScriptDir "\Assets\autojelly_6ms\" StrLower(j) ".png")
					matchScore := (ocrBeeMatch ? 1 : 0) + (bitmapBeeMatch ? 1 : 0) + (exactBeeMatch ? 1 : 0)
					matchPriority := (ocrBeeMatch ? 4 : 0) + (bitmapBeeMatch ? 2 : 0) + (exactBeeMatch ? 1 : 0)
					LogAutoJellyDetection(j, passNum, beeNameOcrText, ocrBeeTarget, ocrBeeMatch, bitmapBeeMatch, exactBeeMatch, matchScore)
					if (matchScore > bestBeeScore || (matchScore = bestBeeScore && matchPriority > bestBeePriority)) {
						bestBee := j
						bestBeeScore := matchScore
						bestBeePriority := matchPriority
						bestBeeMutations := mutations ? GetActiveMutationsForBee(j, selectedMutations) : []
					}
					if (matchScore = 3) {
						found := 1
						break 2
					}
				}
			}
			Gdip_DisposeImage(pBitmap)
			if !found {
				if (bestBee = "" || bestBeeScore <= 0)
					continue
				found := 1
			}
			if (bestBee = "")
				continue
			beeSelectedMutations := bestBeeMutations
			if !mutations {
				Gdip_DisposeImage(pBitmap)
				AutoJellySetStatus("Detected", "Matched Selected Bee")
				if msgbox("Found a match!``nDo you want to keep this?","Auto-Jelly!", 0x40044) = "Yes" {
					AutoJellySetStatus("Keeping", "Matched Selected Bee")
					return
				}
				else
					continue
			}
			mutationLeft := windowX + Round(0.5 * windowWidth - 320)
			mutationTop := windowY + yOffset + Round(0.4 * windowHeight + 17)
			pBitmap := Gdip_BitmapFromScreen(mutationLeft "|" mutationTop "|210|90")
			pEffect := Gdip_CreateEffect(5, -60,30)
			Gdip_BitmapApplyEffect(pBitmap, pEffect)
			Gdip_DisposeEffect(pEffect)
			hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
			pIRandomAccessStream := HBitmapToRandomAccessStream(hBitmap)
			rawText := ocr(pIRandomAccessStream, ocr_language)
			text := NormalizeMutationText(rawText)
			matchText := BuildMutationMatchText(text)
			matchedMutation := 0
			logDecision := "no_trigger_match"
			candidateMutation := 0
			valueInfo := {raw: "", cleaned: "", value: "", display: "", hasPercent: 0}
			triggerMatchFound := 0
			for i, j in beeSelectedMutations {
				for k, trigger in j.triggers
					if InStr(matchText, StrLower(trigger)) {
						triggerMatchFound := 1
						break 2
					}
			}
			if !triggerMatchFound {
				Gdip_DisposeImage(pBitmap)
				LogMutationRead("Auto-Jelly", rawText " | ValueOCR=" valueInfo.raw, text " | ValueText=" valueInfo.cleaned, "", logDecision, beeSelectedMutations, candidateMutation)
				continue
			}
			valueInfo := ReadBestMutationValue(mutationLeft, mutationTop, ocr_language, rawText, pBitmap)
			Gdip_DisposeImage(pBitmap)
			for i, j in beeSelectedMutations {
				triggerMatched := 0
				for k, trigger in j.triggers
					if InStr(matchText, StrLower(trigger)) {
						triggerMatched := 1
						break
					}
				if !triggerMatched
					continue
				candidateMutation := {
					name: j.label,
					minValue: j.minValue,
					mutationDef: j
				}
				if (valueInfo.value = "") {
					matchedMutation := {
						name: j.label,
						minValue: j.minValue,
						missingValue: 1,
						mutationDef: j,
						ocrText: text,
						valueInfo: valueInfo
					}
					candidateMutation := matchedMutation
					logDecision := "missing_value"
					DumpMutationOCRSample("Auto-Jelly", logDecision, mutationLeft, mutationTop, text, valueInfo, j)
					break
				}
				resolvedValue := ResolveMutationValue(j, valueInfo)
				if !resolvedValue.valid {
					logDecision := MutationValueAmbiguous(j, valueInfo.value) && !valueInfo.hasPercent ? "ambiguous_value" : "out_of_range"
					DumpMutationOCRSample("Auto-Jelly", logDecision, mutationLeft, mutationTop, text, valueInfo, j)
					continue
				}
				if ((j.minValue != "") && (resolvedValue.value < j.minValue)) {
					logDecision := "below_threshold"
					continue
				}
				matchedMutation := {
					name: j.label,
					value: resolvedValue.value,
					display: resolvedValue.display,
					minValue: j.minValue,
					mutationDef: j,
					ocrText: text,
					valueInfo: valueInfo
				}
				candidateMutation := matchedMutation
				logDecision := "matched"
				break
			}
			logMutation := 0
			if IsObject(candidateMutation)
				try logMutation := candidateMutation.mutationDef
			LogMutationRead("Auto-Jelly", rawText " | ValueOCR=" valueInfo.raw, text " | ValueText=" valueInfo.cleaned, FormatMutationLogValue(logMutation, valueInfo), logDecision, beeSelectedMutations, candidateMutation)
			if !matchedMutation
				continue
			missingValue := 0
			if IsObject(matchedMutation)
				try missingValue := matchedMutation.missingValue
			if missingValue {
				if PromptUnreadableMutation(matchedMutation.mutationDef, text, valueInfo, "Auto-Jelly!") {
					mutationText := AutoJellyDescribeMatch(matchedMutation)
					AutoJellySetStatus("Keeping", "Kept Unreadable Mutation" (mutationText != "" ? "``nMutation: " mutationText : ""))
					break
				}
				continue
			}
			keepMsg := "Found a match!"
			if matchedMutation.name {
				keepMsg .= "``nMutation: " matchedMutation.name
				displayValue := ""
				try displayValue := matchedMutation.display
				if (displayValue = "")
					try displayValue := matchedMutation.value
				if (displayValue != "")
					keepMsg .= " (" displayValue ")"
			}
			keepMsg .= "``nDo you want to keep this?"
			mutationText := AutoJellyDescribeMatch(matchedMutation)
			AutoJellySetStatus("Detected", "Matched Selected Mutation" (mutationText != "" ? "``nMutation: " mutationText : ""))
			if msgbox(keepMsg,"Auto-Jelly!", 0x40044) = "Yes" {
				AutoJellySetStatus("Keeping", "Matched Selected Mutation" (mutationText != "" ? "``nMutation: " mutationText : ""))
				break
			}
			DumpMutationOCRSample("Auto-Jelly", "user_rejected_match", mutationLeft, mutationTop, text, valueInfo, matchedMutation.mutationDef, "User clicked No on keep prompt")
		}
		hotkey "~*esc", stopToggle, "Off"
		mgui.show()
	}
	closeFunction(*) {
		global xPos, yPos
		Gdip_Shutdown(pToken)
		ReplaceSystemCursors()
		try {
			mgui.getPos(&xp, &yp)
			if !(xp < 0) && !(xp > A_ScreenWidth) && !(yp < 0) && !(yp > A_ScreenHeight)
				xPos := xp, yPos := yp
			IniWrite(xpos, ".\settings\mutations.ini", "GUI", "xpos")
			IniWrite(ypos, ".\settings\mutations.ini", "GUI", "ypos")
		}
	}
	HBitmapToRandomAccessStream(hBitmap) {
		static IID_IRandomAccessStream := "{905A0FE1-BC53-11DF-8C49-001E4FC686DA}"
				, IID_IPicture            := "{7BF80980-BF32-101A-8BBB-00AA00300CAB}"
				, PICTYPE_BITMAP := 1
				, BSOS_DEFAULT   := 0
				, sz := 8 + A_PtrSize * 2

		DllCall("Ole32\CreateStreamOnHGlobal", "Ptr", 0, "UInt", true, "PtrP", &pIStream:=0, "UInt")

		PICTDESC := Buffer(sz, 0)
		NumPut("uint", sz
			, "uint", PICTYPE_BITMAP
			, "ptr", hBitmap, PICTDESC)

		riid := CLSIDFromString(IID_IPicture)
		DllCall("OleAut32\OleCreatePictureIndirect", "Ptr", PICTDESC, "Ptr", riid, "UInt", false, "PtrP", &pIPicture:=0, "UInt")
		; IPicture::SaveAsFile
		ComCall(15, pIPicture, "Ptr", pIStream, "UInt", true, "UIntP", &size:=0, "UInt")
		riid := CLSIDFromString(IID_IRandomAccessStream)
		DllCall("ShCore\CreateRandomAccessStreamOverStream", "Ptr", pIStream, "UInt", BSOS_DEFAULT, "Ptr", riid, "PtrP", &pIRandomAccessStream:=0, "UInt")
		ObjRelease(pIPicture)
		ObjRelease(pIStream)
		Return pIRandomAccessStream
	}

	CLSIDFromString(IID, &CLSID?) {
		CLSID := Buffer(16)
		if res := DllCall("ole32\CLSIDFromString", "WStr", IID, "Ptr", CLSID, "UInt")
		throw Error("CLSIDFromString failed. Error: " . Format("{:#x}", res))
		Return CLSID
	}

	ocr(file, lang := "FirstFromAvailableLanguages")
	{
		static OcrEngineStatics, OcrEngine, MaxDimension, LanguageFactory, Language, CurrentLanguage:="", BitmapDecoderStatics, GlobalizationPreferencesStatics
		if !IsSet(OcrEngineStatics)
		{
			CreateClass("Windows.Globalization.Language", ILanguageFactory := "{9B0252AC-0C27-44F8-B792-9793FB66C63E}", &LanguageFactory)
			CreateClass("Windows.Graphics.Imaging.BitmapDecoder", IBitmapDecoderStatics := "{438CCB26-BCEF-4E95-BAD6-23A822E58D01}", &BitmapDecoderStatics)
			CreateClass("Windows.Media.Ocr.OcrEngine", IOcrEngineStatics := "{5BFFA85A-3384-3540-9940-699120D428A8}", &OcrEngineStatics)
			ComCall(6, OcrEngineStatics, "uint*", &MaxDimension:=0)
		}
		text := ""
		if (file = "ShowAvailableLanguages")
		{
			if !IsSet(GlobalizationPreferencesStatics)
				CreateClass("Windows.System.UserProfile.GlobalizationPreferences", IGlobalizationPreferencesStatics := "{01BF4326-ED37-4E96-B0E9-C1340D1EA158}", &GlobalizationPreferencesStatics)
			ComCall(9, GlobalizationPreferencesStatics, "ptr*", &LanguageList:=0)   ; get_Languages
			ComCall(7, LanguageList, "int*", &count:=0)   ; count
			loop count
			{
				ComCall(6, LanguageList, "int", A_Index-1, "ptr*", &hString:=0)   ; get_Item
				ComCall(6, LanguageFactory, "ptr", hString, "ptr*", &LanguageTest:=0)   ; CreateLanguage
				ComCall(8, OcrEngineStatics, "ptr", LanguageTest, "int*", &bool:=0)   ; IsLanguageSupported
				if (bool = 1)
				{
					ComCall(6, LanguageTest, "ptr*", &hText:=0)
					b := DllCall("Combase.dll\WindowsGetStringRawBuffer", "ptr", hText, "uint*", &length:=0, "ptr")
					text .= StrGet(b, "UTF-16") "``n"
				}
				ObjRelease(LanguageTest)
			}
			ObjRelease(LanguageList)
			return text
		}
		if (lang != CurrentLanguage) or (lang = "FirstFromAvailableLanguages")
		{
			if IsSet(OcrEngine)
			{
				ObjRelease(OcrEngine)
				if (CurrentLanguage != "FirstFromAvailableLanguages")
					ObjRelease(Language)
			}
			if (lang = "FirstFromAvailableLanguages")
				ComCall(10, OcrEngineStatics, "ptr*", &OcrEngine:=0)   ; TryCreateFromUserProfileLanguages
			else
			{
				CreateHString(lang, &hString)
				ComCall(6, LanguageFactory, "ptr", hString, "ptr*", &Language:=0)   ; CreateLanguage
				DeleteHString(hString)
				ComCall(9, OcrEngineStatics, "ptr", Language, "ptr*", &OcrEngine:=0)   ; TryCreateFromLanguage
			}
			if (OcrEngine = 0)
			{
				msgbox `'Can not use language "`' lang `'" for OCR, please install language pack.`'
				ExitApp
			}
			CurrentLanguage := lang
		}
		IRandomAccessStream := file
		ComCall(14, BitmapDecoderStatics, "ptr", IRandomAccessStream, "ptr*", &BitmapDecoder:=0)   ; CreateAsync
		WaitForAsync(&BitmapDecoder)
		BitmapFrame := ComObjQuery(BitmapDecoder, IBitmapFrame := "{72A49A1C-8081-438D-91BC-94ECFC8185C6}")
		ComCall(12, BitmapFrame, "uint*", &width:=0)   ; get_PixelWidth
		ComCall(13, BitmapFrame, "uint*", &height:=0)   ; get_PixelHeight
		if (width > MaxDimension) or (height > MaxDimension)
		{
			msgbox "Image is to big - " width "x" height ".``nIt should be maximum - " MaxDimension " pixels"
			ExitApp
		}
		BitmapFrameWithSoftwareBitmap := ComObjQuery(BitmapDecoder, IBitmapFrameWithSoftwareBitmap := "{FE287C9A-420C-4963-87AD-691436E08383}")
		ComCall(6, BitmapFrameWithSoftwareBitmap, "ptr*", &SoftwareBitmap:=0)   ; GetSoftwareBitmapAsync
		WaitForAsync(&SoftwareBitmap)
		ComCall(6, OcrEngine, "ptr", SoftwareBitmap, "ptr*", &OcrResult:=0)   ; RecognizeAsync
		WaitForAsync(&OcrResult)
		ComCall(6, OcrResult, "ptr*", &LinesList:=0)   ; get_Lines
		ComCall(7, LinesList, "int*", &count:=0)   ; count
		loop count
		{
			ComCall(6, LinesList, "int", A_Index-1, "ptr*", &OcrLine:=0)
			ComCall(7, OcrLine, "ptr*", &hText:=0)
			buf := DllCall("Combase.dll\WindowsGetStringRawBuffer", "ptr", hText, "uint*", &length:=0, "ptr")
			text .= StrGet(buf, "UTF-16") "``n"
			ObjRelease(OcrLine)
		}
		Close := ComObjQuery(IRandomAccessStream, IClosable := "{30D5A829-7FA4-4026-83BB-D75BAE4EA99E}")
		ComCall(6, Close)   ; Close
		Close := ComObjQuery(SoftwareBitmap, IClosable := "{30D5A829-7FA4-4026-83BB-D75BAE4EA99E}")
		ComCall(6, Close)   ; Close
		ObjRelease(IRandomAccessStream)
		ObjRelease(BitmapDecoder)
		ObjRelease(SoftwareBitmap)
		ObjRelease(OcrResult)
		ObjRelease(LinesList)
		return text
	}

	CreateClass(str, interface, &Class)
	{
		CreateHString(str, &hString)
		GUID := CLSIDFromString(interface)
		result := DllCall("Combase.dll\RoGetActivationFactory", "ptr", hString, "ptr", GUID, "ptr*", &Class:=0)
		if (result != 0)
		{
			if (result = 0x80004002)
				msgbox "No such interface supported"
			else if (result = 0x80040154)
				msgbox "Class not registered"
			else
				msgbox "error: " result
		}
		DeleteHString(hString)
	}

	CreateHString(str, &hString)
	{
		DllCall("Combase.dll\WindowsCreateString", "wstr", str, "uint", StrLen(str), "ptr*", &hString:=0)
	}

	DeleteHString(hString)
	{
		DllCall("Combase.dll\WindowsDeleteString", "ptr", hString)
	}

	WaitForAsync(&Object)
	{
		AsyncInfo := ComObjQuery(Object, IAsyncInfo := "{00000036-0000-0000-C000-000000000046}")
		loop
		{
			ComCall(7, AsyncInfo, "uint*", &status:=0)   ; IAsyncInfo.Status
			if (status != 0)
			{
				if (status != 1)
				{
					ComCall(8, AsyncInfo, "uint*", &ErrorCode:=0)   ; IAsyncInfo.ErrorCode
					msgbox "AsyncInfo status error: " ErrorCode
					ExitApp
				}
				break
			}
			sleep 10
		}
		ComCall(8, Object, "ptr*", &ObjectResult:=0)   ; GetResults
		ObjRelease(Object)
		Object := ObjectResult
	}
	'
	)
	exec := ComObject("WScript.shell").Exec('"' exe_path64 '" /script /force *')
	exec.StdIn.Write(script), exec.StdIn.Close()
	return (MGUIPID := exec.processID)
}

; CREDITS TAB
; ------------------------
nm_ContributorsHandler(req)
{
	if (req.readyState != 4)
		return

	nm_ContributorsImage(1, (req.status = 200) ? StrSplit(req.responseText || "Error while loading,red`ncontributors!,red`n`nMake sure you have,red`na working internet,red`nconnection and then,red`nreload the macro.,red", "`n", " `t")
		: ["Error while loading,red", "contributors!,red", "", "Make sure you have,red", "a working internet,red", "connection and then,red", "reload the macro.,red"])
}
nm_ContributorsImage(page:=1, contributors:=""){
	static hBM1, hBM2, hBM3, hBM4, hBM5, hBM6, hBM7, hBM8, hBM9, hBM10
		, hBM11, hBM12, hBM13, hBM14, hBM15, hBM16, hBM17, hBM18, hBM19, hBM20 ; 20 pages max
		, colorArr := Map("blue", [0xff83c6e2, 0xff2779d8, 0xff83c6e2]
			, "gold", [0xfff0ca8f, 0xffd48d22, 0xfff0ca8f]
			, "red", [0xffA82428, 0xffA82428, 0xffA82428]
			, "interrobang", [0xff9992FE, 0xff5246FD, 0xff9992FE])
	local pBM1, pBM2, pBM3, pBM4, pBM5, pBM6, pBM7, pBM8, pBM9, pBM10
	, pBM11, pBM12, pBM13, pBM14, pBM15, pBM16, pBM17, pBM18, pBM19, pBM20 ; 20 pages max

	if !IsSet(hBM1)
	{
		; display name, color (ARGB), discord ID or web link
		devs := [
			["bastianauryn",0xffa202c0,"779430642043191307"]
			, ["zez_",0xff7df9ff,"253742141124116481"]
			, ["ScriptingNoob",0xfffa01c5,"245481556355973121"]
			, ["zaappiix",0xffa2a4a3,"747945550888042537"]
			, ["xspx",0xfffc6600,"240431161191432193"]
			, ["SuperDadof6 ❤",0xff8780ff,"278608676296589313"]
			, ["baguetto",0xff3d85c6,"323507959957028874"]
			, ["raychal71",0xffb7c9e2,"259441167068954624"]
			, ["axetar",0xffec8fd0,"487989990937198602"]
			, ["mis.c",0xffa174fe,"https://github.com/misc-et"]
			, ["ninju",0xffe6a157,"727937385274540046"]
			, ["Dully176",0xff138718,"522940239904243712"]
			, ["nooby",0xff915dd5,"https://n-by.me"]
			, ["Myurius",0xff9900ff,"398221420330614796"]
			, ["prodbyichigo",0xffc5faf7,"715232319274745947"]
		]

		testers := [
			["thatcasualkiwi",0xffff00ff,"334634052361650177"]
			, ["ziz_jake",0xffa45ee9,"227604929806729217"]
			, ["nick9",0xffdfdfdf,"700353887512690759"]
			, ["heatsky",0xff3f8d4d,"725444258835726407"]
			, ["valibreaz",0xff7aa22c,"244504077579452417"]
			, ["randomuserhere",0xff2bc016,"744072472890179665"]
			, ["chaxe",0xff794044,"529089693749608468"]
			, ["_phucduc_",0xffffde48,"710486399744475136"]
			, ["anniespony",0xff0096ff,"217700684835979265"]
			, ["idote",0xfff47fff,"350433227380621322"]
			, ["mahirishere",0xffa3bded,"724740667158429747"]
			, ["Pinwheel",0xfff49fbc,"849962858774003712"]
			, ["symbol_101", 0xffa42d2d,"1210002709894266911"]
			, ["data ^-^", 0xfffcb1ff,"https://www.roblox.com/users/841425386/profile"]
			, ["Trystar001", 0xff15199e,""]
		]

		pBM := Gdip_CreateBitmap(244,212)
		G := Gdip_GraphicsFromImage(pBM)
		Gdip_SetSmoothingMode(G, 2)
		Gdip_SetInterpolationMode(G, 7)

		pBrush := Gdip_BrushCreateSolid(0xff202020)
		Gdip_FillRoundedRectangle(G, pBrush, 0, 0, 242, 210, 5)
		Gdip_DeleteBrush(pBrush)

		x := 5, y := 50
		pos := Gdip_TextToGraphics(G, "Developers", "s12 x" x + 1 " y" y " Bold cff000000", "Tahoma", , , 1)
		pBrush := Gdip_CreateLinearGrBrushFromRect(x + 1, y, SubStr(pos, InStr(pos, "|", , , 2)+1, InStr(pos, "|", , , 3)-InStr(pos, "|", , , 2)-1)+2, 14, 0x00000000, 0x00000000, 2)
		Gdip_SetLinearGrBrushPresetBlend(pBrush, [0.0, 0.5, 1], [0xfff0ca8f, 0xffd48d22, 0xfff0ca8f])
		Gdip_FillRoundedRectangle(G, pBrush, x + 1, y, SubStr(pos, InStr(pos, "|", , , 2)+1, InStr(pos, "|", , , 3)-InStr(pos, "|", , , 2)-1), 14, 4)
		Gdip_DeleteBrush(pBrush)
		Gdip_TextToGraphics(G, "Developers", "s12 x" x + 2 " y" y " r4 Bold cff000000", "Tahoma")

		y += 16
		for v in devs
		{
			pos := Gdip_TextToGraphics(G, v[1], "s11", "Tahoma", , , 1)
			if (x + (w := Number(SubStr(pos, InStr(pos, "|", , , 2)+1, InStr(pos, "|", , , 3)-InStr(pos, "|", , , 2)-1))) > 239)
				x := 5, y += 13
			pBrush := Gdip_CreateLinearGrBrushFromRect(0, y + 1, 242, 12, 0xff000000 + (Min(Round(Gdip_RFromARGB(v[2])*1.2), 255) << 16) + (Min(Round(Gdip_GFromARGB(v[2])*1.2), 255) << 8) + Min(Round(Gdip_BFromARGB(v[2])*1,2), 255)
				, 0xff000000 + (Min(Round(Gdip_RFromARGB(v[2])*0.9), 255) << 16) + (Min(Round(Gdip_GFromARGB(v[2])*0.9), 255) << 8) + Min(Round(Gdip_BFromARGB(v[2])*0.9), 255)), pPen := Gdip_CreatePenFromBrush(pBrush,1)
			Gdip_DrawOrientedString(G, v[1], "Tahoma", 11, 0, x, y, 130, 10, 0, pBrush, pPen)
			Gdip_DeletePen(pPen), Gdip_DeleteBrush(pBrush)
			v.Push([x, y, x + w, y + 12])
			x += w + 4
		}

		x := 5, y += 19
		pos := Gdip_TextToGraphics(G, "Testers", "s12 x" x + 1 " y" y " Bold cff000000", "Tahoma", , , 1)
		pBrush := Gdip_CreateLinearGrBrushFromRect(x + 1, y, SubStr(pos, InStr(pos, "|", , , 2)+1, InStr(pos, "|", , , 3)-InStr(pos, "|", , , 2)-1), 14, 0x00000000, 0x00000000, 2)
		Gdip_SetLinearGrBrushPresetBlend(pBrush, [0.0, 0.5, 1], [0xfff0ca8f, 0xffd48d22, 0xfff0ca8f])
		Gdip_FillRoundedRectangle(G, pBrush, x + 1, y, SubStr(pos, InStr(pos, "|", , , 2)+1, InStr(pos, "|", , , 3)-InStr(pos, "|", , , 2)-1)+1, 14, 4)
		Gdip_DeleteBrush(pBrush)
		Gdip_TextToGraphics(G, "Testers", "s12 x" x + 2 " y" y " r4 Bold cff000000", "Tahoma")

		y += 16
		for v in testers
		{
			pos := Gdip_TextToGraphics(G, v[1], "s11", "Tahoma", , , 1)
			if (x + (w := Number(SubStr(pos, InStr(pos, "|", , , 2)+1, InStr(pos, "|", , , 3)-InStr(pos, "|", , , 2)-1))) > 239)
				x := 5, y += 13
			pBrush := Gdip_CreateLinearGrBrushFromRect(0, y + 1, 242, 12, 0xff000000 + (Min(Round(Gdip_RFromARGB(v[2])*1.2), 255) << 16) + (Min(Round(Gdip_GFromARGB(v[2])*1.2), 255) << 8) + Min(Round(Gdip_BFromARGB(v[2])*1.2), 255)
				, 0xff000000 + (Min(Round(Gdip_RFromARGB(v[2])*0.9), 255) << 16) + (Min(Round(Gdip_GFromARGB(v[2])*0.9), 255) << 8) + Min(Round(Gdip_BFromARGB(v[2])*0.9), 255)), pPen := Gdip_CreatePenFromBrush(pBrush,1)
			Gdip_DrawOrientedString(G, v[1], "Tahoma", 11, 0, x, y, 130, 10, 0, pBrush, pPen)
			Gdip_DeletePen(pPen), Gdip_DeleteBrush(pBrush)
			v.Push([x, y, x + w, y + 12])
			x += w + 4
		}

		Gdip_DeleteGraphics(G)

		hBM := Gdip_CreateHBITMAPFromBitmap(pBM)
		Gdip_DisposeImage(pBM)
		MainGui["ContributorsDevImage"].Value := "HBITMAP:*" hBM
		MainGui["ContributorsDevImage"].OnEvent("Click", nm_ContributorsDiscordLink)
		nm_ContributorsDiscordLink(GuiCtrl, *){
			static users := (users := devs.Clone(), users.Push(testers*), users)
			MouseGetPos &mouse_x, &mouse_y
			try WinGetClientPos &ctrl_x, &ctrl_y, , , "ahk_id " GuiCtrl.Hwnd
			x := mouse_x - ctrl_x, y := mouse_y - ctrl_y
			for v in users
			{
				if ((x >= v[4][1]) && (x <= v[4][3]) && (y >= v[4][2]) && (y <= v[4][4]))
				{
					if v[3] {
						if InStr(v[3], "http")
							Run(v[3])
						else
							nm_RunDiscord("users/" v[3])
					}
					break
				}
			}
		}
		DllCall("DeleteObject", "ptr", hBM)

		i := 0
		for k,v in contributors
		{
			if (Mod(k, 24) = 1)
			{
				if (k > 1)
				{
					Gdip_DeleteGraphics(G)
					hBM%i% := Gdip_CreateHBITMAPFromBitmap(pBM%i%)
					Gdip_DisposeImage(pBM%i%)
				}

				i++
				pBM%i% := Gdip_CreateBitmap(244,212)
				G := Gdip_GraphicsFromImage(pBM%i%)
				Gdip_SetSmoothingMode(G, 2)
				Gdip_SetInterpolationMode(G, 7)

				pBrush := Gdip_BrushCreateSolid(0xff202020)
				Gdip_FillRoundedRectangle(G, pBrush, 0, 0, 242, 210, 5)
				Gdip_DeleteBrush(pBrush)
			}

			name := Trim(SubStr(v, 1, (pos := InStr(v, ",", , -1))-1)), color := Trim(SubStr(v, pos+1))
			x := (Mod(k-1, 24) > 11) ? 124 : 4, y := 48+Mod(k-1, 12)*13
			pos := Gdip_TextToGraphics(G, name, "s11 x" x " y0 cff000000", "Tahoma", , , 1)
			pBrush := Gdip_CreateLinearGrBrushFromRect(x, y+1, SubStr(pos, InStr(pos, "|", , , 2)+1, InStr(pos, "|", , , 3)-InStr(pos, "|", , , 2)-1), 12, 0x00000000, 0x00000000, 2)
			Gdip_SetLinearGrBrushPresetBlend(pBrush, [0.0, 0.5, 1], colorArr[colorArr.Has(color) ? color : "gold"].Clone())
			pPen := Gdip_CreatePenFromBrush(pBrush,1)
			Gdip_DrawOrientedString(G, name, "Tahoma", 11, 0, x, y, 130, 10, 0, pBrush, pPen)
			Gdip_DeletePen(pPen), Gdip_DeleteBrush(pBrush)
		}
		Gdip_DeleteGraphics(G)
		hBM%i% := Gdip_CreateHBITMAPFromBitmap(pBM%i%)
		Gdip_DisposeImage(pBM%i%)

		MainGui["ContributorsImage"].Value := "HBITMAP:*" hBM1
	}
	else
	{
		;GDI_SetImageX() by SKAN
		hdcSrc  := DllCall("CreateCompatibleDC", "UInt",0)
		hdcDst  := DllCall("GetDC", "UInt",MainGui["ContributorsImage"].Hwnd)
		bm := Buffer(24, 0) ; BITMAP Structure
		DllCall("GetObject", "UInt",hBM%page%, "UInt",24, "UPtr",bm.Ptr)
		w := NumGet(bm, 4, "Int"), h := NumGet(bm, 8, "Int")
		hbmOld  := DllCall("SelectObject", "UInt",hdcSrc, "UInt",hBM%page%)
		hbmNew  := DllCall("CreateBitmap", "Int",w-6, "Int",h-50, "UInt",NumGet(bm, 16, "UShort")
						, "UInt",NumGet(bm, 18,"UShort"), "Int",0)
		hbmOld2 := DllCall("SelectObject", "UInt",hdcDst, "UInt",hbmNew)
		DllCall("BitBlt", "UInt",hdcDst, "Int",3, "Int",48, "Int",w-6, "Int",h-50
						, "UInt",hdcSrc, "Int",3, "Int",48, "UInt",0x00CC0020)
		DllCall("SelectObject", "UInt",hdcSrc, "UInt",hbmOld)
		DllCall("DeleteDC", "UInt",hdcSrc), DllCall("ReleaseDC", "UInt",MainGui["ContributorsImage"].Hwnd, "UInt",hdcDst)
		DllCall("SendMessage", "UInt",MainGui["ContributorsImage"].Hwnd, "UInt",0x0B, "UInt",0, "UInt",0)        ; WM_SETREDRAW OFF
		oBM := DllCall("SendMessage", "UInt",MainGui["ContributorsImage"].Hwnd, "UInt",0x172, "UInt",0, "UInt",hBM%page%) ; STM_SETIMAGE
		DllCall("SendMessage", "UInt",MainGui["ContributorsImage"].Hwnd, "UInt",0x0B, "UInt",1, "UInt",0)        ; WM_SETREDRAW ON
		DllCall("DeleteObject", "UInt",oBM)
	}

	i := page + 1

	MainGui["ContributorsLeft"].Enabled := (page != 1)
	MainGui["ContributorsRight"].Enabled := IsSet(hBM%i%)
}
nm_ContributorsPageButton(GuiCtrl, *){
	static p := 1
	nm_ContributorsImage(p += (GuiCtrl.Name = "ContributorsLeft") ? -1 : 1)
}

; ADV. TAB
; ------------------------
nm_showAdvancedSettings(*){
	global BuffDetectReset
	static i := 0, t1, init := DllCall("GetSystemTimeAsFileTime", "int64p", &t1:=0)
	if (BuffDetectReset = 1)
		return
	DllCall("GetSystemTimeAsFileTime", "int64p", &t2:=0)
	if (t2 - t1 < 50000000)
	{
		if (++i >= 7)
		{
			TabCtrl.Add(["Advanced"])
			nm_AdvancedGUI(1), i := 0
		}
	}
	else
		i := 1, t1 := t2
}
nm_AdvancedGUI(init:=0){
	global
	local hBM, GuiCtrl
	TabCtrl.UseTab("Advanced")
	MainGui.SetFont("s8 cDefault Norm", "Tahoma")
	MainGui.SetFont("w700")
	MainGui.Add("GroupBox", "x5 y24 w240 h90", "Fallback Private Servers")
	MainGui.Add("GroupBox", "x5 y114 w240 h76", "Danger Zone")
	MainGui.Add("GroupBox", "x255 y24 w240 h38", "Debugging")
	MainGui.Add("GroupBox", "x255 y62 w240 h168", "Test Paths/Patterns")
	MainGui.SetFont("s8 cDefault Norm", "Tahoma")
	;reconnect
	MainGui.Add("Text", "x15 y44", "Backup 1:")
	MainGui.Add("Edit", "x65 y42 w170 h18 vFallbackServer1", FallbackServer1).OnEvent("Change", nm_ServerLink)
	MainGui.Add("Text", "x15 y66", "Backup 2:")
	MainGui.Add("Edit", "x65 y64 w170 h18 vFallbackServer2", FallbackServer2).OnEvent("Change", nm_ServerLink)
	MainGui.Add("Text", "x15 y88", "Backup 3:")
	MainGui.Add("Edit", "x65 y86 w170 h18 vFallbackServer3", FallbackServer3).OnEvent("Change", nm_ServerLink)
	;danger
	MainGui.Add("Button", "x90 y114 w12 h14","?").OnEvent("Click", DangerInfo)
	MainGui.Add("CheckBox", "x10 yp+15 vAnnounceGuidingStar Checked" AnnounceGuidingStar, "Announce Guiding Star").OnEvent("Click", nm_AnnounceGuidWarn)
	MainGui.Add("CheckBox", "xp yp+15 vHideErrors Checked" HideErrors, "Hide Errors").OnEvent("Click", nm_HideErrorsWarn)
	;debugging
	(GuiCtrl := MainGui.Add("CheckBox", "x265 y42 vssDebugging Checked" ssDebugging, "Enable Discord Debugging Screenshots")).Section := "Status", GuiCtrl.OnEvent("Click", nm_saveConfig)
	;test
	MainGui.Add("CheckBox", "x265 y89 w14 h14 Checked vTest1Check")
	MainGui.Add("CheckBox", "x265 y121 w14 h14 vTest2Check")
	MainGui.Add("Text", "x285 y88 w174 vTest1Text -Wrap", "<none>")
	MainGui.Add("Text", "x285 y120 w174 vTest2Text -Wrap", "<none>")
	hBM := LoadPicture("shell32.dll", "w20 h-1 Icon046")
	MainGui.Add("Picture", "x465 y86 w20 h20 vBrowse1", "HBITMAP:*" hBM).OnEvent("Click", nm_selectTestPath)
	MainGui.Add("Picture", "x465 y118 w20 h20 vBrowse2", "HBITMAP:*" hBM).OnEvent("Click", nm_selectTestPath)
	DllCall("DeleteObject", "ptr", hBM)
	MainGui.Add("Text", "x298 y149", "Repeat:")
	MainGui.Add("Text", "x342 y147 w54 h18 0x201")
	MainGui.Add("UpDown", "vTestCount Range1-99999", 1)
	MainGui.Add("CheckBox", "x404 y149 vTestInfinite", "Infinite").OnEvent("Click", nm_TestInfinite)
	MainGui.Add("Text", "x283 y174", "On Cycle Start:")
	MainGui.Add("CheckBox", "x362 y174 vTestReset Checked", "Reset")
	MainGui.Add("CheckBox", "x413 y174 vTestMsgBox", "MsgBox")
	MainGui.Add("Button", "x325 y197 w100 h24", "Start Test").OnEvent("Click", nm_testButton)
	MainGui.Add("Button", "x15 y164 w220 h22 vMainLoopPriorityButton", "Main Loop Priority List").OnEvent("Click", nm_priorityListGui)
	if (init = 1)
	{
		TabCtrl.Choose("Advanced")
		IniWrite (BuffDetectReset := 1), "settings\nm_config.ini", "Settings", "BuffDetectReset"
		MsgBox "
		(
		You have enabled Advanced Settings!
		Here you can find options that are not recommended to change.
		Remember that most of these settings are experimental and mainly intended for debugging and testing purposes!
		)", "Advanced Settings", 0x40040 " T20"
	}
}
DangerInfo(*) => MsgBox("
	(
	These settings could cause the macro to not function correctly, or for your roblox account to be at risk.

	Read each warning CAREFULLY. If you are unsure about any of these settings, it is recommended to leave them off.
	)")
nm_TestInfinite(*){
	global
	MainGui["TestCount"].Enabled := !(TestInfinite := MainGui["TestInfinite"].Value)
}
nm_selectTestPath(GuiCtrl, *){
	global Test1Path, Test2Path
	i := SubStr(GuiCtrl.Name, -1), nl := 0
	path := FileSelect(, A_WorkingDir "\paths", "Select Path/Pattern", "AHK Files (*.ahk)")
	if (SubStr(path, -4) = ".ahk")
	{
		Test%i%Path := path
		Loop Parse (str := StrReplace(path, A_WorkingDir "\")), "\"
		{
			if (TextExtent(line := ((p := InStr(str, "\", , , A_Index)-1) > 0) ? SubStr(str, 1, p) : str, MainGui["Test" i "Text"]) > 174)
			{
				str := SubStr(str, 1, InStr(str, "\", , , A_Index-1)-1) "`n" SubStr(str, InStr(str, "\", , , A_Index-1)), nl := 1
				break
			}
		}
		MainGui["Test" i "Text"].Text := str
		MainGui["Test" i "Text"].Move(, (((nl = 1) ? 50 : 56) + 32 * i), , ((nl = 1) ? 28 : 14))
	}
	else if path
		MsgBox "You must select an .ahk file!", "Select Path/Pattern", 0x40030 " T20 Owner" MainGui.Hwnd
}
nm_testButton(*){
	global
	local Test1:="", Test2:="", file
	Test1Check := MainGui["Test1Check"].Value
	Test2Check := MainGui["Test2Check"].Value
	TestCount := MainGui["TestCount"].Value
	TestInfinite := MainGui["TestInfinite"].Value
	TestReset := MainGui["TestReset"].Value
	TestMsgBox := MainGui["TestMsgBox"].Value

	if !GetRobloxHWND()
	{
		MsgBox "You must have Bee Swarm Simulator open to use this!", "Test Paths/Patterns", 0x40030 " T20 Owner" MainGui.Hwnd
		return 0
	}

	if ((Test1Check = 0) && (Test2Check = 0))
	{
		MsgBox "No paths were selected for testing!", "Test Paths/Patterns", 0x40030 " T20 Owner" MainGui.Hwnd
		return 0
	}

	Loop 2
	{
		if (Test%A_Index%Check = 1)
		{
			if (IsSet(Test%A_Index%Path) && (SubStr(Test%A_Index%Path, -4) = ".ahk"))
				file := FileOpen(Test%A_Index%Path, "r"), Test%A_Index% := file.Read(), file.Close()
			else
			{
				MsgBox "Test Path " A_Index " is enabled but not valid!", "Test Paths/Patterns", 0x40030 " T20 Owner" MainGui.Hwnd
				return 0
			}
		}
	}

	movement :=
	(
	'
	Loop' ((TestInfinite = 0) ? (" " TestCount) : "") '
	{
		ActivateRoblox()
		GetRobloxClientPos()
		SendEvent "{Click " windowX+350 " " windowY+offsetY+100 " 0}"
		' ((TestMsgBox = 1) ? 'if (MsgBox("Start Cycle: " A_Index "``r``nContinue?", "Test Paths/Patterns", 0x40044) != "Yes")`r`nExitApp' : 'tooltip "Testing``nCycle: " A_Index') '
		' ((TestReset = 1) ? "nm_reset()" : "") '
		' Test1 '
		' Test2 '
	}
	MsgBox "Test Complete!", "Test Paths/Patterns", 0x40040
	ExitApp
	'
	)

	nm_createWalk(movement, "test",
		(
		'
		size:=1, reps:=1, facingcorner:=0
		FieldName:=FieldPattern:=FieldPatternSize:=FieldReturnType:=FieldSprinklerLoc:=FieldRotateDirection:=""
		FieldUntilPack:=FieldPatternReps:=FieldPatternShift:=FieldSprinklerDist:=FieldRotateTimes:=FieldDriftCheck:=FieldPatternInvertFB:=FieldPatternInvertLR:=FieldUntilMins:=0

		' nm_PathVars()
		)
	)
}
nm_priorityListGui(*) {
	global
	local script, exec

	try ProcessClose(PGUIPID)

	script :=
	(
	'
	#NoTrayIcon
	#SingleInstance Force
	#MaxThreads 255
	#Include lib
	#Include Gdip_All.ahk
	pToken := Gdip_Startup()
	DetectHiddenWindows 1

	(bitmaps := Map()).CaseSense := 0
	#Include "%A_ScriptDir%\nm_image_assets\webhook_gui\bitmaps.ahk"

	;;config
	defaultList := ["Night", "Mondo", "Planter", "Bugrun", "Collect", "Quest", "Boost", "GoGather"]
	priorityList := []
	for i in StrSplit(' priorityListNumeric ')
		priorityList.push(defaultList[i])

	priorityGui := Gui("-Caption +E0x80000 +E0x8000000 +LastFound +AlwaysOnTop +ToolWindow +OwnDialogs -DPIScale")
	priorityGui.OnEvent("Close", (*) => ExitApp()), priorityGui.OnEvent("Escape", (*) => ExitApp())
	priorityGui.Show("NA")

	for i in ["moveRegion", "close", "p1", "p2", "p3", "p4", "p5", "p6", "p7", "p8", "p9", "Reset", "ToolTip"]
		priorityGui.AddText("v" i)
	priorityGui["Reset"].enabled := false
	w:=250, h:=priorityList.Length * 34 + 87
	hbm := CreateDIBSection(w, h)
	hdc := CreateCompatibleDC()
	obm := SelectObject(hdc, hbm)
	G := Gdip_GraphicsFromHDC(hdc)
	Gdip_SetSmoothingMode(G, 2)
	Gdip_SetInterpolationMode(G, 2)
	UpdateLayeredWindow(priorityGui.hwnd, hdc, A_ScreenWidth//2-w//2,A_ScreenHeight//2-h//2, w, h)

	;colors:
	backgroundColor := "0xff131416"
	textColor := "0xffffffff"
	itemsColor := "0xff323942"
	accentColors := [
		"0xFFF24646", "0xFFF34F4F", "0xFFF45858", "0xFFF56161",
		"0xFFF66A6A", "0xFFF77373", "0xFFF87C7C", "0xFFF98585",
		"0xFFFA8E8E", "0xFFFB9797", "0xFFF9B5B5"
	]

	nm_priorityGui()
	Msgbox("Warning:``n``nThis option will change the ORDER in which the macro attempts each task, but not necessarily the AMOUNT OF TIME spent on each task.``n``nIf you have enabled any Gather Interrupts, or options requiring interrupts, those will also override the order you specify here. For example:``n- if you enable Vicious Bee or Night Memory Match, it will interrupt gather to attempt these every night time even if you place these lower on the priority list.``n- if you enable Gather Interrupt for Quests or Bug Kills, it will interrupt gather to do these tasks every time they come off cool-down, even if you place them lower on the priority list.``n``nGenerally, the DEFAULT ORDER is recommended in most cases.","Priority list",0x40040)

	priorityGui["moveRegion"].move(0, 0, w-42, 30)
	priorityGui["close"].move(w-42, 4, 28, 28)
	for i,v in priorityList
		priorityGui["p" i].move(15, i*34+3, w-30, 30)
	priorityGui["Reset"].move(15, h-50, w-62, 30)
	priorityGui["ToolTip"].move(w-45, h-50, 30, 30)
	nm_priorityGui(movingItem?, mouseY?, drop?) {
		global priorityList
		local v,i
		;;Title Bar
		Gdip_GraphicsClear(G)
		Gdip_FillRoundedRectanglePath(G, pBrush := Gdip_CreateLineBrushFromRect(0, 0, w, h, 0x00000000, 0x78000000), 14, 6, w-16, h-16, 12), Gdip_DeleteBrush(pBrush)
		pBrush := Gdip_BrushCreateSolid(accentColors[1]), Gdip_FillRoundedRectanglePath(G, pBrush, 8, 0, w-16, 30, 12), Gdip_FillRectangle(G, pBrush, 8, 13, w-16, 20), Gdip_DeleteBrush(pBrush)
		Gdip_DrawImage(G, bitmaps["close"], w-42, 4)
		Gdip_TextToGraphics(G, "Priority List", "x23 y8 s17 cffffffff Bold","Arial", w-16, 30)

		;;Background
		Gdip_FillRectangle(G, pBrush := Gdip_BrushCreateSolid(backgroundColor), 8, 32, w-16, h-80), Gdip_FillRoundedRectanglePath(G, pBrush, 8, h-100, w-16, 84, 12),Gdip_DeleteBrush(pBrush)

		;;Check for update in priority list
		if IsSet(movingItem) && !IsSet(drop) {
			index := ((mouseY > priorityList.Length * 34+3) ? priorityList.Length*34+3 : mouseY < 44 ? 44 : mouseY) // 34
			Gdip_DrawLine(G , pPen:=Gdip_CreatePen(accentColors[1], 2), 15, (index*34+3), w-15,  (index*34+3)), Gdip_DeletePen(pPen)
		}
		if IsSet(drop) {
			index := ((mouseY > priorityList.Length * 34 + 3) ? priorityList.Length*34+3 : mouseY < 44 ? 44 : mouseY) // 34
			priorityList.InsertAt(index, priorityList.RemoveAt(ObjHasValue(priorityList, movingItem)))
		}
		lower := 0
		;;Priority List
		for i, v in priorityList {
			if IsSet(movingItem) && movingItem = v && !IsSet(drop) {
				lower := 1
				continue
			}
			groupx := 15, groupy := ((i-=lower)*34)+3, groupw := w-30, grouph := 30
			Gdip_FillRoundedRectangle(G, pBrush := Gdip_BrushCreateSolid(itemsColor), groupx, groupy, groupw, grouph, 8), Gdip_DeleteBrush(pBrush)
			Gdip_TextToGraphics(G, v, "x" groupx+8 " y" groupY + 7 " s15 cffffffff Bolder","Arial")
			Gdip_DrawLine(G, pPen := Gdip_CreatePen(accentColors[i+1], 3), groupw-20, groupy + 10, groupw-5, groupy + 10)
			Gdip_DrawLine(G, pPen, groupw-20, groupy + 15, groupw-5, groupy + 15)
			Gdip_DrawLine(G, pPen, groupw-20, groupy + 20, groupw-5, groupy + 20), Gdip_DeletePen(pPen)
		}
		if IsSet(movingItem) && !IsSet(drop) {
			groupy := (mouseY > priorityList.Length * 34+3) ? priorityList.Length * 34+3 : mouseY < 44 ? 44 : mouseY
			Gdip_FillRoundedRectangle(G, pBrush := Gdip_BrushCreateSolid("0x99323942"), groupx, groupy, groupw, grouph, 8), Gdip_DeleteBrush(pBrush)
			Gdip_TextToGraphics(G, movingItem, "x" groupx+8 " y" groupY + 7 " s15 c99ffffff Bolder","Arial")
			Gdip_DrawLine(G, pPen := Gdip_CreatePen(accentColors[10], 3), groupw-20, groupy + 10, groupw-5, groupy + 10)
			Gdip_DrawLine(G, pPen, groupw-20, groupy + 15, groupw-5, groupy + 15)
			Gdip_DrawLine(G, pPen, groupw-20, groupy + 20, groupw-5, groupy + 20), Gdip_DeletePen(pPen)
		}
		Gdip_FillRoundedRectangle(G, pBrush := Gdip_BrushCreateSolid(accentColors[5]), 15, h-50, w-62, 30, 8)
		Gdip_FillRoundedRectangle(G, pBrush, w-45, h-50, 30, 30, 8), Gdip_DeleteBrush(pBrush)
		if (default := (priorityList[1] == defaultList[1] && priorityList[2] == defaultList[2] && priorityList[3] == defaultList[3] && priorityList[4] == defaultList[4] && priorityList[5] == defaultList[5] && priorityList[6] == defaultList[6] && priorityList[7] == defaultList[7] && priorityList[8] == defaultList[8]))
			Gdip_FillRoundedRectangle(G, pBrush := Gdip_BrushCreateSolid("0x50000000"), 17, h-48, w-66, 26, 8), Gdip_DeleteBrush(pBrush), priorityGui["Reset"].enabled := false
		else
			priorityGui["Reset"].enabled := true
		Gdip_TextToGraphics(G, "Reset", "x15 y" h-43 " s15 c" (default ? "FFCCCCCC" : "FFFFFFFF") " Bold Center","Arial", w-62)
		Gdip_TextToGraphics(G, "?", "x" w-45 " y" h-43 " s15 cFFFFFFFF Bold Center","Arial", 30)
		UpdateLayeredWindow(priorityGui.hwnd, hdc)
		OnMessage(0x201, WM_LBUTTONDOWN)
		OnExit(ExitFunc)
	}
	ObjHasValue(obj,value) {
		for q,o in obj
			if o = value
				return q
		return false
	}

	WM_LBUTTONDOWN(*) {
		global priorityList
		MouseGetPos ,,,&hCtrl,2
		if !hCtrl
			return
		switch priorityGui[hCtrl].name, 0 {
			case "moveRegion":
				PostMessage(0xA1, 2)
			case "close":
				ExitApp()
			case "Reset":
				priorityList := ["Night", "Mondo", "Planter", "Bugrun", "Collect", "Quest", "Boost", "GoGather"]
				updateInt("priorityListNumeric", 12345678)
				nm_priorityGui()
			case "ToolTip":
				Msgbox("Priority List``r``n``r``nDrag and drop to reorder the priority list.``r``nPress Reset to reset the priority list back to default.``n``nNote:``n - The priority list will not override interrupts, e.g., for bug kills or vicious bee.``n - In one loop each task will be completed.``n - The DEFAULT priority is usually optimal for most players.","Priority List",0x40040)
			default:
				MouseGetPos(,&y)
				priorityGui.GetPos(,&wy)
				index := SubStr(priorityGui[hCtrl].name,2)
				offset := y - wy-(index*34+3)
				ReplaceSystemCursors("IDC_HAND")
				While GetKeyState("LButton", "P") {
					MouseGetPos(,&y)
					y-=offset + wy
					nm_priorityGui(priorityList[index], y)
				}
				ReplaceSystemCursors()
				nm_priorityGui(priorityList[index], y, 1)
				for k,v in priorityList
					out .= ObjHasValue(defaultList, v)
				updateInt("priorityListNumeric", out)
		}
	}
	ReplaceSystemCursors(IDC := "")
	{
		static IMAGE_CURSOR := 2, SPI_SETCURSORS := 0x57
			, SysCursors := Map(  "IDC_APPSTARTING", 32650
								, "IDC_ARROW"      , 32512
								, "IDC_CROSS"      , 32515
								, "IDC_HAND"       , 32649
								, "IDC_HELP"       , 32651
								, "IDC_IBEAM"      , 32513
								, "IDC_NO"         , 32648
								, "IDC_SIZEALL"    , 32646
								, "IDC_SIZENESW"   , 32643
								, "IDC_SIZENWSE"   , 32642
								, "IDC_SIZEWE"     , 32644
								, "IDC_SIZENS"     , 32645
								, "IDC_UPARROW"    , 32516
								, "IDC_WAIT"       , 32514 )
		if !IDC
			DllCall("SystemParametersInfo", "UInt", SPI_SETCURSORS, "UInt", 0, "UInt", 0, "UInt", 0)
		else
		{
			hCursor := DllCall("LoadCursor", "Ptr", 0, "UInt", SysCursors[IDC], "Ptr")
			for k, v in SysCursors
			{
				hCopy := DllCall("CopyImage", "Ptr", hCursor, "UInt", IMAGE_CURSOR, "Int", 0, "Int", 0, "UInt", 0, "Ptr")
				DllCall("SetSystemCursor", "Ptr", hCopy, "UInt", v)
			}
		}
	}
	UpdateInt(name, value)
	{
		IniWrite value, "settings\nm_config.ini", "settings", name
		if WinExist("natro_macro.ahk ahk_class AutoHotkey")
			PostMessage 0x5552, 366, value
		if WinExist("Status.ahk ahk_class AutoHotkey")
			PostMessage 0x5552, 366, value
	}

	ExitFunc(*)
	{
		PriorityGui.Destroy()
		try Gdip_Shutdown(pToken)
		ReplaceSystemCursors()
	}
	'
	)
	exec := ComObject("WScript.Shell")
			.exec('"' exe_path64 '" /script /force *')
	exec.StdIn.Write(script), exec.StdIn.Close()

	return (PGUIPID := exec.ProcessID)
}
nm_copyDebugLog(param:="", *) {
	static os_version := "", processorName := "", RAMAmount := 0
	, robloxtype:="", robloxpath:=""

	fromRC := (param is number && param = 1)
	hdrEnabled := nm_isHDREnabled()

	SetCursor("IDC_APPSTARTING")

	debugReport :=
	(
	'``````md
	<NM Debug>'
	header("PC Info", "`n")
	PcInfo()
	point("HDR", hdrEnabled ? "Enabled" : "Disabled")

	header("Macro Info")
	MacroInfo()

	header("Roblox Info")
	RobloxInfo()

	header("Detected Problems")
	DetectedProblems()

	header("Recent Issues")
	RecentIssues()
	'``````'
	)
	A_Clipboard := debugReport
	SetCursor("") ;reset back
	if !fromRC
		MsgBox("Copied Debug report to your clipboard.", "Copy Debug Logs", "T10 Iconi")

	return 1

	;formatters
	header(text, newlines:="`n`n") => newlines "# " text
	point(label, text) => "`n- " label ": " text
	path(text) => "``" text "``"

	PcInfo(){
		static DisplayScale := Map(
		96, 100,
		120, 125,
		144, 150,
		192, 200
		)
		if fromRC {
			return
			(
			'%OS%'
			point("Resolution", A_ScreenWidth 'x' A_ScreenHeight ' (' DisplayScale[A_ScreenDPI] '%)')
			'%CPU% %RAM%'
			)
		}
		winmgmts := ComObjGet("winmgmts:")
		if (!os_version) {
			for objItem in winmgmts.ExecQuery("SELECT * FROM Win32_OperatingSystem")
				os_version := Trim(StrReplace(StrReplace(StrReplace(StrReplace(objItem.Caption, "Microsoft"), "Майкрософт"), "مايكروسوفت"), "微软"))
		}
		if (!processorName){
			for objItem in winmgmts.ExecQuery("SELECT * FROM Win32_Processor")
				processorName := Trim(objItem.Name)
		}
		if (!RAMAmount) {
			MEMORYSTATUSEX := Buffer(64,0)
			NumPut("uint", 64, MEMORYSTATUSEX)
			DllCall("kernel32\GlobalMemoryStatusEx", "ptr", MEMORYSTATUSEX)
			RAMAmount := Round(NumGet(MEMORYSTATUSEX, 8, "int64") / 1073741824, 1)
		}

		return
		(
		point("OS", os_version ' (' (A_Is64bitOS ? '64-bit' : '32-bit') ')')
		point("Resolution", A_ScreenWidth 'x' A_ScreenHeight ' (' DisplayScale[A_ScreenDPI] '%)')
		. (processorName ? point("CPU", processorName) : '')
		. (RAMAmount ? point("RAM", RAMAmount ' GB') : '')
		)
	}
	MacroInfo(){
		return
		(
			point("AHK Version", A_AhkVersion (A_AhkPath = A_WorkingDir '\submacros\AutoHotkey32.exe' ? ' (built-in)' : ' (installed)'))
			point("Natro Version", VersionID)
			point("Baddie Mon Version", ForkVersion ((IsSet(LatestVer) && VerCompare(ForkVersion, LatestVer) < 0) ? ' (outdated)' : ''))	
			point("Installation Path", path(StrReplace(A_WorkingDir, EnvGet("USERPROFILE"), '%USERPROFILE%')))
		)
	}
	RobloxInfo(){
		robloxtype := nm_DetectRobloxType()
		robloxpath := ""
		if robloxtype = RobloxTypes.UWP
			robloxpath := nm_GetRobloxUWPPath()
		else
			robloxpath := nm_GetRobloxWebPath()
		if robloxpath
			robloxpath := Trim(StrReplace(StrReplace(StrReplace(robloxpath, EnvGet("USERPROFILE"), '%USERPROFILE%'), '%1', ''), '"', ''))
		return
		(
			(robloxpath ? point("Path", path(robloxpath)) : '')
			point("Default app", robloxtype)
		)
	}
	DetectedProblems(){
		try static remoteDesktopMinimize := RegRead("HKLM\Software\Microsoft\Terminal Server Client", "RemoteDesktop_SuppressWhenMinimized")
		problems := 0
		return (
			checkProblem((A_ScreenDPI != 96), 'Display scale is not set to 100%')
			checkProblem(hdrEnabled, 'HDR is enabled and may interfere with image detection')
			checkProblem((robloxtype = RobloxTypes.NotFound || robloxtype = RobloxTypes.Custom), 'Roblox not found or using a custom install')
			checkProblem((robloxtype = RobloxTypes.Bootstrapper), 'Using custom bootstrapper (e.g. Bloxstrap), check config')
			checkProblem((A_ScreenHeight <= 600) || (A_ScreenWidth <= 1300), 'Low screen resolution')
			checkProblem((offsetfail ?? 0), 'Recent y-offset fail')
			checkProblem((IsSet(LatestVer) && VerCompare(ForkVersion, LatestVer) < 0), 'Outdated Baddie Mon version')
			checkProblem((InStr(EnvGet("SESSIONNAME"), "RDP") && remoteDesktopMinimize != 2), 'Minimizing remote desktop connection will cause Natro Macro to break')
			checkProblem(((DllCall("GetSystemMetrics", "int", 94)) & 0x40 && DllCall("GetSystemMetrics", "int", 95) >= 2), 'Touchscreen is enabled')
			checkProblem((robloxtype = RobloxTypes.UWP), 'Using UWP Roblox, it is currently unsupported for this Natro Macro version')
			checkProblem((HideErrors = 0), 'Error hiding is disabled')

			(problems = 0 ? '`n<None>' : '`n`n> Total: ' problems)
		)
		checkProblem(condition, text) => ((condition) ? ('`r`n' (++problems) '. ' text) : '')
	}
	RecentIssues(){
		if (DebugLogEnabled = 0)
			return '`n<Debugging disabled>'
		latestDebuglog := FileRead('.\settings\debug_log.txt')
		latestLogs := SubStr(latestDebugLog, ((pos := InStr(latestDebuglog, '`n', 0, -1, -250)) ? pos : 1))
		issues := '', totalissues := 0

		loop parse latestLogs, '`r`n' {
			if InStr(A_LoopField, 'Error') || InStr(A_LoopField, 'Warning') || InStr(A_LoopField, 'Failed'){
				issues .= A_LoopField '`n'
				if ++totalissues > 10
					break
			}
		}
		if !issues
			return '`n<None>'

		return '`n' issues '`n> Total: ' totalissues
	}
}

robloxFPSGui(*) {
	global fpsUnlockerGui
	if isSet(fpsUnlockerGui) && fpsUnlockerGui is Gui
		fpsUnlockerGui.destroy()
	fpsUnlockerGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MainGui.Hwnd, "FPS Unlocker")
	fpsUnlockerGui.SetFont("s8 cDefault Norm", "Tahoma")
	fpsUnlockerGui.Show("w150 h60")
	fpsUnlockerGui.AddText("vWebFPSCountLabel w100 x5 Disabled", "Web Roblox FPS")
	fpsUnlockerGui.AddText("vWebFPSCountEdit yp xp+100 w50 Right Disabled")
	fpsUnlockerGui.AddUpDown("vWebFPSCount Range15-1000 Disabled", 60)
	fpsUnlockerGui.AddText("vUWPFPSCountLabel w100 x5 Disabled", "UWP Roblox FPS")
	fpsUnlockerGui.AddText("vUWPFPSCountEdit yp xp+100 w50 Right Disabled")
	fpsUnlockerGui.AddUpDown("vUWPFPSCount Range15-1000 Disabled", 60)
	fpsUnlockerGui.AddButton("vApply x5 yp+20 w140 Disabled","Apply").OnEvent("Click", (*) => WriteFPSCounts())
	fpsUnlockerGui.Add("Button", "xp+140 yp w12", "?").OnEvent("Click", nm_FPSUnlockerHelp)
	uwpxml := webxml := ""
	uwpfps := webfps := 60
	for robloxtype in [RobloxTypes.Web, RobloxTypes.UWP] {
		xmlpath := nm_LocateRobloxSettingsXML(robloxtype)
		if (!xmlpath || !RegExMatch(FileRead(xmlpath), "<int name=`"FramerateCap`">(-?\d+)</int>", &match))
			continue
		fps := match[1] = "-1" ? 60 : Integer(match[1])
		isweb := (robloxtype = RobloxTypes.Web)
		prefix := isweb ? "Web" : "UWP"
		fpsUnlockerGui[prefix "FPSCount"].Value := fps
		fpsUnlockerGui[prefix "FPSCountLabel"].Enabled := 1
		fpsUnlockerGui[prefix "FPSCountEdit"].Enabled := 1
		fpsUnlockerGui[prefix "FPSCount"].Enabled := 1
		fpsUnlockerGui["Apply"].Enabled := 1
		%prefix%xml := xmlpath, %prefix%fps := fps
	}
	WriteFPSCounts() {
		if fpsUnlockerGui["WebFPSCount"].Value < 25 && fpsUnlockerGui["WebFPSCount"].Value != webfps
			|| fpsUnlockerGui["UWPFPSCount"].Value < 25 && fpsUnlockerGui["UWPFPSCount"].Value != uwpfps
			if MsgBox('An FPS count of less than 25 is not recommended`nAre you sure you want to proceed?', , 0x40134) != "Yes"
				return
		for robloxtype, xmlpath in Map(RobloxTypes.Web, webxml, RobloxTypes.UWP, uwpxml) {
			if !xmlpath
				continue
			prefix := (robloxtype = RobloxTypes.Web) ? "Web" : "FPS"
			newfps := fpsUnlockerGui[prefix "FPSCount"].Value
			newfpsxml := (newfps = 60) ? "-1" : newfps
			oldfps := (robloxtype = RobloxTypes.Web) ? webfps : uwpfps
			if newfps = oldfps
				continue
			if robloxtype = RobloxTypes.Web {
				while WinExist("ahk_exe RobloxPlayerBeta.exe") || WinExist("ahk_exe ApplicationFrameHost.exe")
					if MsgBox("Please close Web Roblox before applying FPS changes.", , 0x40135) != "Retry"
						continue 2
			} else {
				while WinExist("ahk_exe ApplicationFrameHost.exe")
					if MsgBox("Please close UWP Roblox before applying FPS changes.", , 0x40135) != "Retry"
						continue 2
			}
			try {
				xml := FileRead(xmlpath)
				xml := RegExReplace(
					xml,
					"<int name=`"FramerateCap`">-?\d+</int>",
					"<int name=`"FramerateCap`">" newfpsxml "</int>"
				)
				FileDelete(xmlpath)
				FileAppend(xml, xmlpath)
			}
			catch {
				MsgBox(
					"Failed to write FPS settings to " robloxtype " Roblox settings file.`nSupposed path: "
					StrReplace(xmlpath, EnvGet("USERPROFILE"), "%USERPROFILE%")
					, , 0x40030
				)
				continue
			}
			MsgBox(robloxtype " Roblox FPS limit has been set to " ((newfps = "-1") ? "60" : newfps) "", , 0x40040)
			%prefix%fps = newfps
		}
	}
}
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; MAIN LOOP
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
nm_Start(){
	ActivateRoblox()
	global serverStart := nowUnix()
	Loop
		for i in priorityList
			(%"nm_" i%)()
}

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; FUNCTIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
#Include "%A_ScriptDir%\..\lib"
#Include "nm_OpenMenu.ahk"
#Include "nm_InventorySearch.ahk"
;interrupts
nm_MondoInterrupt() => (utc_min := FormatTime(A_NowUTC, "m"), now := nowUnix(),
	((MondoBuffCheck = 1) && ((utc_min<14 && (now-LastMondoBuff)>960 && MondoAction="Kill")
		|| (!nm_GatherBoostInterrupt()
			&& ((utc_min<14 && (now-LastMondoBuff)>960 && MondoAction="Buff")
			|| (utc_min<12 && (now-LastGuid)<60 && PMondoGuid && MondoAction="Guid")
			|| (utc_min<=8 && (now-LastMondoBuff)>960 && PMondoGuid && MondoAction="Tag")))
		)
	)
)
nm_MondoPlanterIgnore() => (
	utc_min := FormatTime(A_NowUTC, "m"),
	(utc_min>=55 || utc_min=0)
)

nm_MondoGatherInterruptCleanup() {
	global PMondoGuidComplete
	Click "Up"
	nm_endWalk()
	nm_setShiftLock(0)
	if (PMondoGuidComplete)
		PMondoGuidComplete := 0
}

nm_BeesmasInterrupt() {
	global BeesmasGatherInterruptCheck
	now := nowUnix()
	return ((beesmasActive = 1) && (BeesmasGatherInterruptCheck = 1)
		&& ((StockingsCheck && (now-LastStockings)>3600)
		|| (FeastCheck && (now-LastFeast)>5400)
		|| (RBPDelevelCheck && MoveMethod != "Walk" && now - LastRBPDelevel > 10800)
		|| (GingerbreadCheck && (now-LastGingerbread)>7200)
		|| (SnowMachineCheck && (now-LastSnowMachine)>7200)
		|| (CandlesCheck && (now-LastCandles)>14400)
		|| (SamovarCheck && (now-LastSamovar)>21600)
		|| (LidArtCheck && (now-LastLidArt)>28800)
		|| (GummyBeaconCheck && MoveMethod != "Walk" && now - LastGummyBeacon > 28800)
		|| (WinterMemoryMatchCheck && (now-LastWinterMemoryMatch)>14400))
	)
}
nm_BugrunInterrupt() {
	global BugrunInterruptCheck
	now := nowUnix()
	multiplier := 1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01
	return ((((BugrunInterruptCheck && BugrunLadybugsCheck)
			|| (PolarQuestCheck && PolarQuestGatherInterruptCheck && QuestLadybugs)
			|| (RileyQuestCheck && RileyQuestGatherInterruptCheck && (RileyLadybugs || RileyAll)))
			&& ((now-LastBugrunLadybugs)>floor(330*multiplier)))
		|| (((BugrunInterruptCheck && BugrunRhinoBeetlesCheck)
			|| (PolarQuestCheck && PolarQuestGatherInterruptCheck && QuestRhinoBeetles)
			|| (RileyQuestCheck && RileyQuestGatherInterruptCheck && RileyAll)
			|| (BuckoQuestCheck && BuckoQuestGatherInterruptCheck && BuckoRhinoBeetles))
			&& ((now-LastBugrunRhinoBeetles)>floor(330*multiplier)))
		|| (HiveBees >= 5 && ((BugrunInterruptCheck && BugrunSpiderCheck)
			|| (PolarQuestCheck && PolarQuestGatherInterruptCheck && QuestSpider)
			|| (RileyQuestCheck && RileyQuestGatherInterruptCheck && RileyAll))
			&& ((now-LastBugrunSpider)>floor(1830*multiplier)))
		|| (HiveBees >= 10 && ((BugrunInterruptCheck && BugrunMantisCheck)
			|| (PolarQuestCheck && PolarQuestGatherInterruptCheck && QuestMantis)
			|| (RileyQuestCheck && RileyQuestGatherInterruptCheck && RileyAll)
			|| (BuckoQuestCheck && BuckoQuestGatherInterruptCheck && BuckoMantis))
			&& ((now-LastBugrunMantis)>floor(1230*multiplier)))
		|| (HiveBees >= 15 && ((BugrunInterruptCheck && BugrunScorpionsCheck)
			|| (PolarQuestCheck && PolarQuestGatherInterruptCheck && QuestScorpions)
			|| (RileyQuestCheck && RileyQuestGatherInterruptCheck && (RileyScorpions || RileyAll)))
			&& ((now-LastBugrunScorpions)>floor(1230*multiplier)))
		|| (HiveBees >= 15 && ((BugrunInterruptCheck && BugrunWerewolfCheck)
			|| (PolarQuestCheck && PolarQuestGatherInterruptCheck && QuestWerewolf)
			|| (RileyQuestCheck && RileyQuestGatherInterruptCheck && RileyAll))
			&& ((now-LastBugrunWerewolf)>floor(3630*multiplier))))
}
nm_GetBoostChaseDeadline() {
	global GatherFieldBoostedStart, LastGlitter
	boostDeadline := GatherFieldBoostedStart + 900
	if (LastGlitter > GatherFieldBoostedStart)
		boostDeadline := LastGlitter + 900
	return boostDeadline
}

nm_GatherBoostInterrupt(ignoreGlitter := false) {
	global GatherFieldBoostedStart
	nm_ExpireBoostLeaseIfOver()
	now := nowUnix()
	if nm_IsPreGlitterWindowActive()
		return nm_boostBypassCheck()
	return (now < (ignoreGlitter ? GatherFieldBoostedStart + 900 : nm_GetBoostChaseDeadline())) || nm_boostBypassCheck()
}
nm_MemoryMatchInterrupt() {
	global MemoryMatchInterruptCheck
	now := nowUnix()
	return ((MemoryMatchInterruptCheck = 1)
		&& ((NormalMemoryMatchCheck && (now-LastNormalMemoryMatch)>7200)
		|| (MegaMemoryMatchCheck && (now-LastMegaMemoryMatch)>14400)
		|| (ExtremeMemoryMatchCheck && (now-LastExtremeMemoryMatch)>28800)
		|| ((beesmasActive = 1) && WinterMemoryMatchCheck && (now-LastWinterMemoryMatch)>14400))
	)
}

nm_StickerStackEnabled() {
	global MainGui, StickerStackCheck
	try return !!(StickerStackCheck && MainGui["StickerStackCheck"].Value)
	catch
		return !!StickerStackCheck
}
nm_StickerStackReady() {
	global LastStickerStack, LastStickerStackFail, LastStickerStackUse, StickerStackTimer, ForceStickerStackInterrupt, StickerStackFlowTestActive
	if IsSet(StickerStackFlowTestActive) && StickerStackFlowTestActive
		return 0
	if (ForceStickerStackInterrupt) {
		ToolTip "Sticker Stack: FORCED", 0, 0, 2
		if !nm_StickerStackEnabled()
			return 0
		return 1
	}
	if (LastStickerStack = 0) {
		ToolTip "Sticker Stack: READY", 0, 0, 2
	} else {
		stackTimeLeft := StickerStackTimer - (nowUnix() - LastStickerStack)
		if (stackTimeLeft > 0) {
			ToolTip "Sticker Stack: " Floor(stackTimeLeft/60) "m " Mod(stackTimeLeft,60) "s", 0, 0, 2
			return 0
		}
		ToolTip "Sticker Stack: READY", 0, 0, 2
	}
	if !nm_StickerStackEnabled()
		return 0
	if (IsSet(MainGui) && IsObject(MainGui) && !MainGui["StickerStackInterruptCheck"].Value)
		return 0
	if (LastStickerStackFail > 0) {
		stackFailTimeLeft := 900 - (nowUnix() - LastStickerStackFail)
		if (stackFailTimeLeft > 0) {
			ToolTip "Sticker Stack: Retry " Floor(stackFailTimeLeft/60) "m " Mod(stackFailTimeLeft,60) "s", 0, 0, 2
			return 0
		}
	}
	if ((nowUnix() - LastStickerStackUse) < 60)
		return 0
	return 1
}
nm_StickerStackInterrupt() => nm_StickerStackEnabled() && nm_StickerStackReady()

nm_BlueBoosterInterrupt() {
	global BlueBoosterInterruptCheck, LastBlueBoostUse, ForceBlueBoosterInterrupt
	if (ForceBlueBoosterInterrupt) {
		ToolTip "BFB: FORCED", 0, 15
		if (!BlueBoosterInterruptCheck)
			return 0
		return 1
	}
	if (!BlueBoosterInterruptCheck)
		return 0

	lastUse := (LastBlueBoostUse = "" ? 0 : LastBlueBoostUse)
	timeSince := nowUnix() - lastUse

	ToolTip "BFB: " timeSince " / 2700", 0, 15

	if (timeSince >= 2660)
		return 1

	return 0
}

nm_StickerStackInterruptEnabled() {
	global MainGui, LastStickerStack, LastStickerStackFail, LastStickerStackUse, StickerStackTimer, StickerStackCheck, ForceStickerStackInterrupt
	interruptEnabled := (IsSet(MainGui) && IsObject(MainGui)) ? MainGui["StickerStackInterruptCheck"].Value : "?"
	forceAllowed := ForceStickerStackInterrupt && (StickerStackCheck = 1) && (interruptEnabled = 1)
	if (ForceStickerStackInterrupt) {
		ToolTip "Sticker Stack: FORCED", 0, 0, 2
		if (!forceAllowed)
			return 0
		return 1
	}
	if (LastStickerStack = 0) {
		ToolTip "Sticker Stack: READY", 0, 0, 2
	} else {
		stackTimeLeft := StickerStackTimer - (nowUnix() - LastStickerStack)
		if (stackTimeLeft > 0) {
			ToolTip "Sticker Stack: " Floor(stackTimeLeft/60) "m " Mod(stackTimeLeft,60) "s", 0, 0, 2
			return 0
		}
		ToolTip "Sticker Stack: READY", 0, 0, 2
	}
	if (!StickerStackCheck || !MainGui["StickerStackInterruptCheck"].Value)
		return 0
	if (LastStickerStackFail > 0) {
		stackFailTimeLeft := 900 - (nowUnix() - LastStickerStackFail)
		if (stackFailTimeLeft > 0) {
			ToolTip "Sticker Stack: Retry " Floor(stackFailTimeLeft/60) "m " Mod(stackFailTimeLeft,60) "s", 0, 0, 2
			return 0
		}
	}
	if ((nowUnix() - LastStickerStackUse) < 60)
		return 0
	return 1
}

nm_HandleStickerStackInterrupt(convertAfter := 1, allowEmergencyGlitter := 0, resetBeforeStack := 1) {
	global LastStickerStackUse, LastStickerStackFail, LastGlitter, GatherFieldBoostedStart, GlitterKey, fieldOverrideReason, PFieldBoosted, ForceStickerStackInterrupt, HiveConfirmed, bitmaps, state, objective, ConvertGatherFlag, SkipBoostStickerStackUntil, AFBuseGlitter, PendingStickerStackAfterExtend
	static handling := 0
	if (handling || !nm_StickerStackInterrupt())
		return 0
	prevState := state
	prevObjective := objective
	resumeBalloonConvert := (prevState = "Converting") && InStr(prevObjective, "Balloon")
	handling := 1
	if (AFBuseGlitter) {
		nm_setStatus("Priority", "Boosting Field: Glitter")
		nm_fieldBoostGlitter()
	}
	PendingStickerStackAfterExtend := 0
	nm_setStatus("Emergency", "Sticker Stack Ready")
	stackSucceeded := nm_StickerStack(resetBeforeStack)
	ForceStickerStackInterrupt := 0
	if (stackSucceeded) {
		LastStickerStackUse := nowUnix()
		IniWrite LastStickerStackUse, "settings\nm_config.ini", "Boost", "LastStickerStackUse"
		SkipBoostStickerStackUntil := nowUnix() + 180
		if (convertAfter) {
			nm_setStatus("Priority", "Resetting to Hive for Convert after Stack")
			nm_Reset(2, 2000, 0, 1)
			if (resumeBalloonConvert)
				ConvertGatherFlag := 1
			if !nm_findHiveSlot(1, resumeBalloonConvert)
				nm_setStatus("Failed", resumeBalloonConvert ? "Could not resume Balloon Convert after Stack" : "Could not confirm hive after Stack")
		} else {
			nm_setStatus("Traveling", "Returning to Hive post-Stack")
			nm_Reset(2, 2000, 0, 1)
		}
	} else {
		nm_setStatus("Failed", "Sticker Stack Failed")
	}
	handling := 0
	return 1
}
nm_setStats(){
	global
	local rundelta:=0, gatherdelta:=0, convertdelta:=0, TotalStatsString, SessionStatsString

	if (MacroState=2) {
		rundelta:=(nowUnix()-MacroStartTime)
		if(GatherStartTime > 0)
			gatherdelta:=(nowUnix()-GatherStartTime)
		if(ConvertStartTime > 0)
			convertdelta:=(nowUnix()-ConvertStartTime)
	}

	TotalStatsString :=
	(
		"Runtime: " DurationFromSeconds(TotalRuntime+rundelta) "
		Gather: " DurationFromSeconds(TotalGatherTime+gatherdelta) "
		Convert: " DurationFromSeconds(TotalConvertTime+convertdelta) "
		ViciousKills=" TotalViciousKills "
		BossKills=" TotalBossKills "
		BugKills=" TotalBugKills "
		PlantersCollected=" TotalPlantersCollected "
		QuestsComplete=" TotalQuestsComplete "
		Disconnects=" TotalDisconnects "
		PineTree=" TotalPineTree "
		BlueFlower=" TotalBlueFlower "
		Bamboo=" TotalBamboo
	)

	SessionStatsString :=
	(
		"Runtime: " DurationFromSeconds(SessionRuntime+rundelta) "
		Gather: " DurationFromSeconds(SessionGatherTime+gatherdelta) "
		Convert: " DurationFromSeconds(SessionConvertTime+convertdelta) "
		ViciousKills=" SessionViciousKills "
		BossKills=" SessionBossKills "
		BugKills=" SessionBugKills "
		PlantersCollected=" SessionPlantersCollected "
		QuestsComplete=" SessionQuestsComplete "
		Disconnects=" SessionDisconnects "
		PineTree=" SessionPineTree "
		BlueFlower=" SessionBlueFlower "
		Bamboo=" SessionBamboo
	)

	MainGui["TotalStats"].Text := TotalStatsString
	MainGui["SessionStats"].Text := SessionStatsString
}
nm_setStatus(newState:=0, newObjective:=0){
	global state, objective, StatusLogReverse, DebugLogEnabled
	static statuslog:=[], status_number:=0

	if ((DebugLogEnabled = 1) && (statuslog.Length = 0) && FileExist("settings\debug_log.txt")) {
		txt := FileOpen("settings\debug_log.txt", "r"), c := f := 0
		while ((c < 15) && !f && (A_Index < 100))
			txt.Seek(- (((p := (A_Index * 128)) > txt.Length) ? (f := txt.Length) : p), 2), log := txt.Read(), StrReplace(log, "`n", , , &c)
		txt.Close()
		Loop Parse SubStr(RTrim(log, "`r`n"), f ? 1 : InStr(log, "`n", , , Max(c - 15, 1)) + 1), "`n", "`r"
			statuslog.Push(SubStr(A_LoopField, 8))
	}

	if (newState != "Detected") {
		if(newState)
			state:=newState
		if(newObjective)
			objective:=newObjective
	}
	stateString := ((newState ? newState : state) . ": " . (newObjective ? newObjective : objective))

	statuslog.Push("[" A_Hour ":" A_Min ":" A_Sec "] " (InStr(stateString, "`n") ? SubStr(stateString, 1, InStr(stateString, "`n")-1) : stateString))
	statuslog.RemoveAt(1,(statuslog.Length>15) ? statuslog.Length-15 : 0), len:=statuslog.Length
	statuslogtext:=""
	for k,v in statuslog
		i := ((StatusLogReverse) ? len+1-k : k), statuslogtext .= (((A_Index>1) ? "`r`n" : "") statuslog[i])

	try {
		MainGui["state"].Text := stateString
		MainGui["statuslog"].Text := statuslogtext
	}

	; update status
	DetectHiddenWindows 1
	if (newState != "Detected") {
		num := ((state = "Gathering") && !InStr(objective, "Ended")) ? 1 : ((state = "Converting") && !InStr(objective, "Refreshed") && !InStr(objective, "Emptied")) ? 2 : 0
		if (num != status_number) {
			status_number := num
			if WinExist("StatMonitor.ahk ahk_class AutoHotkey")
				try PostMessage 0x5554, status_number, 60 * A_Min + A_Sec
			if WinExist("Background.ahk ahk_class AutoHotkey")
				try PostMessage 0x5555, status_number, nowUnix()
		}
	}
	if WinExist("Status.ahk ahk_class AutoHotkey")
		try SendMessage 0xC2, 0, StrPtr("[" A_MM "/" A_DD "][" A_Hour ":" A_Min ":" A_Sec "] " stateString)
	DetectHiddenWindows 0
}
nm_updateAction(action){
	global CurrentAction, PreviousAction
	if(CurrentAction!=action){
		PreviousAction:=CurrentAction
		CurrentAction:=action
	}
}
;syspalk if you're reading this hi
;(+) Keep this in for the final
nm_HealthDetection(w:=0)
{
	static pBMHealth, pBMDamage
	HealthBars := []
	if !(IsSet(pBMHealth) && IsSet(pBMDamage))
	{
		pBMHealth := Gdip_CreateBitmap(1,4)
		pGraphics := Gdip_GraphicsFromImage(pBMHealth), Gdip_GraphicsClear(pGraphics, 0xff1fe744), Gdip_DeleteGraphics(pGraphics)
		pBMDamage := Gdip_CreateBitmap(1,4)
		pGraphics := Gdip_GraphicsFromImage(pBMDamage), Gdip_GraphicsClear(pGraphics, 0xff6b131a), Gdip_DeleteGraphics(pGraphics)
	}
	ActivateRoblox()
	GetRobloxClientPos()
	if w = 1 ; king beetle, right half search only to avoid false detections
		pBMScreen := Gdip_BitmapFromScreen((windowX + windowWidth//2) "|" windowY "|" windowWidth//2 "|" windowHeight)
	else
		pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" windowHeight)
	G := Gdip_GraphicsFromImage(pBMScreen)
	pBrush := Gdip_BrushCreateSolid(0xff000000)
	while ((Gdip_ImageSearch(pBMScreen, pBMHealth, &HPStart, , , , , , , 5) > 0) || (Gdip_ImageSearch(pBMScreen, pBMDamage, &HPStart, , , , , , , 5) > 0))
	{
		x := SubStr(HPStart, 1, InStr(HPStart, ",")-1), y := SubStr(HPStart, InStr(HPStart, ",")+1)
		x1 := x, y1 := y
		Loop (windowWidth - x)
		{
			i := x + A_Index - 1
			switch Gdip_GetPixel(pBMScreen, i, y)
			{
				case 4280280900:
				x1++

				case 4285207322:
				x2 := i

				default:
				Break
			}
		}
		Loop (windowHeight - y)
		{
			switch Gdip_GetPixel(pBMScreen, x, y1)
			{
				case 4280280900, 4285207322:
				y1++

				default:
				Break
			}
		}
		HealthBarPercent := (x1 > x) ? ((IsSet(x2) && (x2 > x)) ? Round((x1-x)/(x2-x)*100, 2) : 100.00) : 0.00
		Gdip_FillRectangle(G, pBrush, x, y, i-x, y1-y)
		HealthBars.Push(HealthBarPercent)
		if (A_Index > 100)
		{
			Break
		}
	}
	Gdip_DeleteBrush(pBrush), Gdip_DisposeImage(pBMScreen), Gdip_DeleteGraphics(G)
	Return HealthBars
}
;;Time interval in minutes
nm_KillTimeEstimation(bossName, bossTimer)
{
	global InputSnailHealth, SnailTime, InputChickHealth, ChickTime, intialHealthCheck
	static bosses := Map()
	confidenceArray := []
	confidenceTotal := 0
	if (!IsSet(intialHealthCheck) || (intialHealthCheck = 0) || !bosses.Has(bossName "Health"))
	{
		bosses[bossName "Health"] := (Input%bossName%Health > 0) ? Input%bossName%Health : 100
		intialHealthCheck := 1
	}
	bosses[bossName "TimeInterval"] := bossTimer
	loop 5
	{
		HealthBars := nm_HealthDetection()
		for i, v in HealthBars
		{
			if (v = 100.00) ;Not enough damage was dealt or there is a planter detected
			{
				continue
			}
			else if (!IsSet(healthDiff) || Abs(bosses[bossName "Health"] - v) < healthDiff)
			{
				healthDiff := Abs(bosses[bossName "Health"] - v)
				lastHealth := v
				confidenceArray.Push(v)
			}
		}
	}
	if (!IsSet(lastHealth) || (confidenceArray.Length = 0))
		return 0
	for index, value in confidenceArray
	{
		confidenceTotal += value
	}
	confidenceMean := confidenceTotal / confidenceArray.Length
	if ((confidenceMean >= lastHealth - 1) && (confidenceMean <= lastHealth + 1))
	{
		dmgDealt := round((bosses[bossName "Health"]-lastHealth)/(bosses[bossName "TimeInterval"]/60000), 4)
		if ((dmgDealt > 0) && ((abs(bosses[bossName "Health"]-lastHealth) >= 2.5) && lastHealth > 0))
		{
			timeEstimation := round(lastHealth/abs(dmgDealt), 2)
			elapsedMins := floor(bossTimer/60000)
			elapsedSecs := Mod(bossTimer, 60)
			if (timeEstimation > 60)
			{
				sHours := Floor(timeEstimation/60)
				sMinutes := Mod(timeEstimation, 60)
				nm_setStatus("Detected",
					(
					"Health
					Boss: " bossName "
					Est Previous Health: " round(bosses[bossName "Health"], 2) "%
					Est Current Health: " lastHealth "%
					Est Change of health: " round(abs(dmgDealt), 2) "% Per minute
					Est Time until dead: " round(sHours) " Hours " round(sMinutes) " Minutes
					Time Elasped: " elapsedMins " Minutes " elapsedSecs " Seconds"
					)
				)
			}
			else
			{
				sMinutes := Floor(timeEstimation)
				Sseconds := Round((timeEstimation - sMinutes) * 60)
				nm_setStatus("Detected",
					(
					"Health
					Boss: " bossName "
					Est Previous Health: " round(bosses[bossName "Health"], 2) "%
					Est Current Health: " lastHealth "%
					Est Change of health: " round(abs(dmgDealt), 2) "% Per minute
					Est Time until dead: " round(sMinutes) " Minutes " round(sSeconds) " Seconds
					Time Elasped: " elapsedMins " Minutes " elapsedSecs " Seconds"
					)
				)
			}
			IniWrite lastHealth, "settings\nm_config.ini", "Collect", "Input" bossName "Health"
			bosses[bossName "Health"] := lastHealth
		}
		else
		{
			Return 0
		}
	}
}
nm_imgSearch(fileName,v,aim := "full", trans:="none"){
	GetRobloxClientPos()
	;xi := 0
	;yi := 0
	;ww := windowWidth
	;wh := windowHeight
	xi:=(aim="actionbar") ? windowWidth//4 : (aim="highright") ? windowWidth//2 : (aim="right") ? windowWidth//2 : (aim="center") ? windowWidth//4 : (aim="lowright") ? windowWidth//2 : 0
	yi:=(aim="low") ? windowHeight//2 : (aim="actionbar") ? (windowHeight//4)*3 : (aim="center") ? windowHeight//4 : (aim="lowright") ? windowHeight//2 : (aim="quest") ? 150 : 0
	ww:=(aim="actionbar") ? xi*3 : (aim="highleft") ? windowWidth//2 : (aim="left") ? windowWidth//2 : (aim="center") ? xi*3 : (aim="quest" || aim="questbrown") ? 310 : windowWidth
	wh:=(aim="high") ? windowHeight//2 : (aim="highright") ? windowHeight//2 : (aim="highleft") ? windowHeight//2 : (aim="buff") ? 150 : (aim="abovebuff") ? 30 : (aim="center") ? yi*3 : (aim="quest") ? Max(560, windowHeight-100) : (aim="questbrown") ? windowHeight//2 : windowHeight
	if DirExist(A_WorkingDir "\nm_image_assets")
	{
		try result := ImageSearch(&FoundX, &FoundY, windowX + xi, windowY + yi, windowX + ww, windowY + wh, "*" v ((trans != "none") ? (" *Trans" trans) : "") " " A_WorkingDir "\nm_image_assets\" fileName)
		catch {
			nm_setStatus("Error", "Image file " filename " was not found in:`n" A_WorkingDir "\nm_image_assets\" fileName)
			Sleep 5000
			ProcessClose DllCall("GetCurrentProcessId")
		}
		if (result = 1)
			return [0,FoundX-windowX,FoundY-windowY]
		else
			return [1, 0, 0]
	} else {
		MsgBox "Folder location cannot be found:`n" A_WorkingDir "\nm_image_assets\"
		return [3, 0, 0]
	}
}
PostSubmacroMessage(submacro, args*){
	DetectHiddenWindows 1
	if WinExist(submacro ".ahk ahk_class AutoHotkey")
		try PostMessage(args*)
	DetectHiddenWindows 0
}
nm_Reset(checkAll := 1, wait := 2000, convert := 1, force := 0)
{
	global resetTime, youDied, KeyDelay, SC_E, SC_Esc, SC_R, SC_Enter, RotRight, RotLeft, RotUp, RotDown, ZoomOut, objective, AFBrollingDice, AFBuseGlitter, AFBuseBooster, currentField, HiveConfirmed, GameFrozenCounter, bitmaps
	static hivedown := 0

	; Game frozen conditions - 3 strikes
	if GameFrozenCounter >= 3
	{
		nm_setStatus("Detected", "Roblox Game Frozen, Restarting")
		CloseRoblox()
		GameFrozenCounter := 0
	}

	DisconnectCheck()
	nm_setShiftLock(0)
	nm_openMenu()
	ActivateRoblox()
	GetRobloxClientPos()
	offsetY := GetYOffset()

	; High prio interrupts + Field boost + Did i get killed by mondo or crab
	if youDied && (currentField = "Coconut" || currentField = "Mountain Top")
		nm_currentFieldDown(currentField)

	youDied := 0
	nm_AutoFieldBoost(currentField)

	; Will interrupt any reset not marked with the checkAll flag. Added to avoid infinite recursion
	if CheckAll = 1
	{
		nm_fieldBoostBooster()
		nm_Night()
	}

	if Force = 1
		HiveConfirmed := 0

	; Check if perfstats covering polar power here
	pBMBuffs := Gdip_BitmapFromScreen(windowX "|" windowY+offsetY+30 "|" windowWidth "|50")
	if (!Gdip_ImageSearch(pBMBuffs, bitmaps["Polar"]) && Gdip_ImageSearch(pBMBuffs, bitmaps["PolarVignette"]))
	{
		Gdip_DisposeImage(pBMBuffs)
		Send("^{F7}"), Sleep(500)
		pBMBuffs := Gdip_BitmapFromScreen(windowX "|" windowY+offsetY+30 "|" windowWidth "|50")  ;  retake screenshot
		if (!Gdip_ImageSearch(pBMBuffs, bitmaps["Polar"]) && Gdip_ImageSearch(pBMBuffs, bitmaps["PolarVignette"]))
			Send("^{F7}") ; revert changes, perf stats arent the issue
	}

	Gdip_DisposeImage(pBMBuffs)

	While !HiveConfirmed
	{
		if (Mod(A_Index, 10) = 0)
		{
			nm_setStatus("Closing", "and Re-Open Roblox")
			CloseRoblox()
			DisconnectCheck()
			continue
		}

		DisconnectCheck()
		ActivateRoblox()
		nm_setShiftLock(0)
		nm_OpenMenu()
		hwnd := GetRobloxHWND()
		offsetY := GetYOffset(hwnd)
		GetRobloxClientPos(hwnd)

		ClearResidualPrompts()

		nm_SolveMemoryMatch() ; if theres a mem match open solve it before continuing

		nm_setStatus("Resetting", "Character " A_Index)
		resetTime := nowUnix()
		PostSubmacroMessage("Background", 0x5554, 1, resetTime)

		PrevKeyDelay := A_KeyDelay
		SetKeyDelay(PrevKeyDelay+200)
		send "{" SC_Esc "}{" SC_R "}{" SC_Enter "}{" SC_Enter "}"
		SetKeyDelay(PrevKeyDelay)
		Sleep 3800 * (a_index) ; Any reset spamming caused by a break in nm_healthdetection will eventually fix itself

		; Temporarily removed
		; n := 0
		; loop 80
		; {
		; 	pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|50")
		; 	dead := nm_HealthBar()
		; 	;0=alive 8 ALIVE FRAMES
		; 	dead ? n++ : n := 0
		; 	Gdip_DisposeImage(pBMScreen)
		; 	if n >= 4
		; 		break
		; }

		if nm_HiveCameraDirection() > 0 || nm_ConfirmAtHive()
		{
			HiveConfirmed := 1
			break
		}

		; Dully's Hivecheck for if we spawn at baseplate

		if nm_DetectSpawn()
		{
			Sleep 500
			GetRobloxClientPos(hwnd)
			MouseMove windowX+350, windowY+offsetY+100
			send "{" ZoomOut " 8}"
			movement := nm_spawnMoveTo(slotMove[HiveSlot])
			nm_createWalk(movement)
			arrived := KeyWait("F14", "D T5 L") && KeyWait("F14", "T20 L")
			nm_endWalk()
			sleep 500
			if arrived
				break
		}
	}

	if convert = 1
		nm_convert()

	if (nowUnix() - resetTime) < wait
	{
		remaining := Floor((wait - (nowUnix() - resetTime)) / 1000)

		if remaining > 5
			nm_setStatus("Waiting", remaining " Seconds")

		Sleep remaining * 1000
	}

	return HiveConfirmed
}

ClearResidualPrompts()
{
	; Function to check for all UI elements which can still be here from other tasks/lag
	; when they can impede the regular macro operations.
	static UIElementBitmaps := [
		{checkBitmap: bitmaps["CloseGUI"], closeBitmap: bitmaps["CloseGUI"], spamClick: false},
		{checkBitmap: bitmaps["ShopArrowR"], closeBitmap: bitmaps["e_button"], spamClick: false},
		{checkBitmap: bitmaps["dialog"], closeBitmap: bitmaps["dialog"], spamClick: true},
	]
	static UIElementTexts := [
		{closeText: "No", spamClick: false},
		{closeText: "Cancel", spamClick: false},
		{closeText: "Close", spamClick: false}
	]


	pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" windowHeight)

	for k in UIElementBitmaps
	{
		if !Gdip_ImageSearch(pBMScreen, k.checkBitmap)
			continue

		if Gdip_ImageSearch(pBMScreen, k.closeBitmap, &Pos)
		{
			pos := StrSplit(Pos, ",")
			MouseMove(windowX + pos[1], windowY + pos[2])
			Sleep(30)

			if k.spamClick
			{
				loop 50
					Click()
			}
			else
				Click()
		}
	}
	for k in UIElementTexts
	{
		loop 5
		{
			if nm_textPrompt(pBMScreen, k.closeText, &posX, &posY, &ocr_lines)
			{
				MouseMove(windowX + posX, windowY + posY)
				Sleep(30)

				if k.spamClick
				{
					loop 50
						Click()
				}
				else
					Click()
			}
		}
	}

	Gdip_DisposeImage(pBMScreen)
}

isHoneycomb(h, s, v)
{
    ; h = 0-360
    ; s = 0-100
    ; v = 0-100

    return (
        h >= 20 && h <= 55    ; orange/yellowbrown hue
        && s >= 50            ;  saturated
        && v >= 20 && v <= 85 ; not too bright
    )
}
nm_HealthBar()
{
    GetRobloxClientPos()

    pBM := Gdip_BitmapFromScreen(windowX+windowWidth-100 "|" windowY+24 "|50|20")

    Gdip_LockBits(pBM, 0, 0, 50, 20, &Stride, &Scan0, &BitmapData, 1)

    grey := 0
    y := 15

    Loop 20
    {
        x := 2 + (A_Index-1)*2

        c := NumGet(Scan0 + y*Stride + x*4, "UInt")

        b := c & 255
        g := (c >> 8) & 255
        r := (c >> 16) & 255

        grey += Abs(r-g) < 20 && Abs(r-b) < 20 && Abs(g-b) < 20
    }

    Gdip_UnlockBits(pBM, BitmapData)
    Gdip_DisposeImage(pBM)

    return grey > 20
}
nm_ConfirmAtHive() {
	global OCREngine, bitmaps, windowX, windowY, windowWidth
	static prompt_width := 400, prompt_height := 125, variation := 2

	offsetY := GetYOffset()
	pBMScreen := Gdip_BitmapFromScreen(windowX + (windowWidth-prompt_width)//2 "|" (windowY+offsetY) "|" prompt_width "|" prompt_height)
	confirmed := false

	for key in ["makehoney", "colhey", "collectpollen"] {
		if Gdip_ImageSearch(pBMScreen, bitmaps[key], , , , , , variation, , 2) = 1 {
			confirmed := true
			break
		}
	}

	if !confirmed && OCREngine
		try confirmed := !!RegExMatch(OCREngine.ReadFromGpBitmap(pBMScreen).Text, "i)\b(?:make\s+honey|honey\W+collect|collect\s+pollen\s+from\s+flowers?)\b")

	Gdip_DisposeImage(pBMScreen)
	return confirmed || nm_ConfirmAtHiveBackup()
}
nm_ConfirmAtHiveBackup(tag := "hive_fail", tries := 1){
	GetRobloxClientPos(), offsetY := GetYOffset()
	Loop tries {
		pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY "|400|125")
		if ((Gdip_ImageSearch(pBMScreen, bitmaps["makehoney"], , , , , , 2, , 2) = 1) || (Gdip_ImageSearch(pBMScreen, bitmaps["colhey"], , , , , , 2, , 2) = 1)
			|| nm_PromptLearnedMatch(pBMScreen, "hive")){
			Gdip_DisposeImage(pBMScreen)
			return 1
		}
		if (box := nm_OCRFindPhraseBox(pBMScreen, ["makehoney", "collecthoney", "makinghoney", "collectpollen"], 2)){
			nm_PromptLearnSample(pBMScreen, "hive", box)
			Gdip_DisposeImage(pBMScreen)
			return 1
		}
		if (A_Index < tries)
			Gdip_DisposeImage(pBMScreen), Sleep(200)
	}
	static lastDump := Map()
	if (A_TickCount - (lastDump.Has(tag) ? lastDump[tag] : -60001) > 60000) {
		lastDump[tag] := A_TickCount, result := 0
		try result := nm_OCR_FromBitmap(pBMScreen, 2, 0)
		nm_OCR_SaveDebug(pBMScreen, result, tag)
		try {
			pBMFull := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" windowHeight)
			Gdip_SaveBitmapToFile(pBMFull, nm_OCR_RootDir() "\tools\OCR_debug\" tag "_full.png")
			Gdip_DisposeImage(pBMFull)
		}
	}
	Gdip_DisposeImage(pBMScreen)
	return 0
}

nm_DetectSpawn() { ; some of the code was from hive check, repurposing it here since it seems to reliably detect hive slots even when the stuff is really bad
    ActivateRoblox()
    GetRobloxClientPos()
    send "{" RotDown " 11}{" RotUp " 5}"
	loop 5
		send("{" ZoomIn "}"), Sleep(50)

	sconf := windowWidth**2//3200
	spawnConfirmed := 0

	loop 4 {
		sleep 250
		pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" windowHeight//4), s := 0
		for i, k in bitmaps["spawn"] {
			s := Max(s, Gdip_ImageSearch(pBMScreen, k, , , , , , 5, , , sconf))
			if (s >= sconf) {
				Gdip_DisposeImage(pBMScreen)
				spawnConfirmed := 1
				break 2
			}
		}
		Gdip_DisposeImage(pBMScreen)
		sendinput "{" RotRight " 4}"
	}
	;rotate back
	Send "{" RotUp " 2}"
	loop 5
		send("{" ZoomOut "}"), Sleep(50)
	return spawnConfirmed
}
nm_detectHiveSlots() {
	static isUnclaimed(c) => ; only for day/night (detects red tint)
		(((c>>16)&0xFF) > (((c>>8)&0xFF) + 7))
		&& (((c>>16)&0xFF) > ((c & 0xFF) + 7))
	hwnd := GetRobloxHWND()
	GetRobloxClientPos(hwnd)
	ActivateRoblox()
	offsetsX := [0.9013, 0.7007, 0.4954, 0.3046, 0.1021, 0.0561], offsetsY := [0, 0, 0, 0, 0, 0.6985], detected := 0
	w := windowHeight*0.4*2, h := windowHeight*0.1
	loop 5
		send "{" RotUp "}{" ZoomIn "}"
	loop 4 {
		sleep(100), unclaimed := []
		pBMScreen := Gdip_BitmapFromScreen(windowX + (windowWidth//2) - (windowHeight*0.4) "|" windowY + (windowHeight//2) - (windowHeight*0.25) "|" w "|" h)
		loop 6 {
			val := isUnclaimed(Gdip_GetPixel(pBMScreen, w*offsetsX[A_Index], h*offsetsY[A_Index]))
			unclaimed.Push({HiveSlot:A_Index,Claimed:val ? "Empty" : "Claimed"}), detected += val
		}
		Gdip_DisposeImage(pBMScreen)
		if detected > 0
			break
		send "{" RotRight " 4}"
	}
	send "{" RotDown " 4}"
	loop 5
		send "{" ZoomOut "}"
	return unclaimed
}
nm_spawnMoveTo(moves) {
    script := ""
    for k in moves {
        dirs := (Type(k.dir) = "Array") ? k.dir : [k.dir]
        for dir in dirs
            script .= 'Send "{' %dir "Key"% ' down}"`n'
        script .= "Walk(" k.dist ")" "`n"
        for dir in dirs
            script .= 'Send "{' %dir "Key"% ' up}"`n'
    }
    return script
}
nm_HiveCameraDirection(fromWhirligig := false) {
    global HiveConfirmed, RotRight, ZoomOut
    HiveConfirmed := 0

    ; current direction, expected direction, then 16 rotations
	; if whirligig, skip straight to thw 16.

    loop fromWhirligig ? 16 : 18
    {
        n := A_Index + (fromWhirligig ? 2 : 0)

        if n = 2
        {
            Send "{" RotRight " 4}"
            Sleep 150
        }
        else if n > 2
        {
            Send "{" RotRight "}"
            Sleep 125
        }

        if CheckHoneycomb() > 0
        {
            HiveConfirmed := 1
            break
        }
    }

    SendInput "{" RotRight " 4}"
    loop 8
		SendInput("{" ZoomOut "}"), Sleep(50)

    return HiveConfirmed
}
CheckHoneycomb()
{
	pBM := Gdip_BitmapFromScreen((windowX) "|" (windowY + windowHeight - 30) "|" (windowWidth) "|30")
	Avg := AverageColorFromImage(pBM)
	Gdip_DisposeImage(pBM)
	HSV := ARGBToHSV(Avg)
	return isHoneycomb(HSV.h, HSV.s, HSV.v)
}

nm_setShiftLock(state, *){
	global bitmaps, SC_LShift, ShiftLockEnabled

	if !(hwnd := WinExist("Roblox ahk_exe RobloxPlayerBeta.exe")) ; Shift Lock is not supported on UWP app at the moment
		return

	ActivateRoblox()
	GetRobloxClientPos(hwnd)

	pBMScreen := Gdip_BitmapFromScreen(windowX+5 "|" windowY+windowHeight-54 "|50|50")

	switch (v := Gdip_ImageSearch(pBMScreen, bitmaps["shiftlock"], , , , , , 2))
	{
		; shift lock enabled - disable if needed
		case 1:
		if (state = 0)
		{
			send "{" SC_LShift "}"
			result := 0
		}
		else
			result := 1

		; shift lock disabled - enable if needed
		case 0:
		if (state = 1)
		{
			send "{" SC_LShift "}"
			result := 1
		}
		else
			result := 0
	}

	Gdip_DisposeImage(pBMScreen)
	return (ShiftLockEnabled := result)
}
; decision: "keep", 1; "replace", 2; "obtained", 3 // returns 0 - no prompt, 1 - prompt exists, 2 - no roblox window
nm_AmuletPrompt(decision:=0, type:=0, *){
	global bitmaps, ShiftLockEnabled

	Prev_ShiftLock := ShiftLockEnabled
	nm_setShiftLock(0)

	GetRobloxClientPos(), offsetY := GetYOffset()
	if (windowWidth = 0)
		return 2
	else
		ActivateRoblox()

	pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-250 "|" windowY "|500|" windowHeight)

	if nm_textPrompt(pBMScreen, "Keep", &posX, &posY)
	{
		switch decision, 0
		{
			case "keep",1:
			if type = "Ant" || type = "King Beetle" || type = "Shell"
				nm_setStatus("Keeping", type " Amulet")
			Gdip_DisposeImage(pBMScreen)
			loop 10
			{
				MouseMove windowX+350, windowY+offsetY+100
				pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-250 "|" windowY "|500|" windowHeight)
				if nm_textPrompt(pBMScreen, "Keep", &posX, &posY)
				{
					MouseMove windowX+windowWidth//2-250+posX+10, windowY+posY+10, 5
					Sleep 200
					Click
				}
				Gdip_DisposeImage(pBMScreen)
			}
			nm_setShiftLock(Prev_ShiftLock)
			return 1

			case "replace",2:
			MouseMove windowX+windowWidth//2-250+posX+190, windowY+posY+10, 5
			Click
			Gdip_DisposeImage(pBMScreen)
			Loop 25
			{
				pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-250 "|" windowY "|500|" windowHeight)
				if nm_textPrompt(pBMScreen, "Yes", &outX, &outY)
				{
					MouseMove windowX+windowWidth//2-250+outX, windowY+outY, 5
					Click
					Gdip_DisposeImage(pBMScreen)
					break
				}
				Gdip_DisposeImage(pBMScreen)
				Sleep 100
			}
			nm_setShiftLock(Prev_ShiftLock)
			return 1

			case "obtained",3:
			nm_setStatus("Obtained", type " Amulet")
			Gdip_DisposeImage(pBMScreen)
			nm_setShiftLock(Prev_ShiftLock)
			return 1

			default:
			Gdip_DisposeImage(pBMScreen)
			nm_setShiftLock(Prev_ShiftLock)
			return 1
		}
	}
	else
	{
		Gdip_DisposeImage(pBMScreen)
		nm_setShiftLock(Prev_ShiftLock)
		return 0
	}
}
nm_FindItem(chosenItem, *) {
	global shiftLockEnabled, bitmaps
	#Include "%A_ScriptDir%\..\lib\data\ItemArray.ahk"
	GetRobloxClientPos()
	DetectHiddenWindows 1
	if windowWidth == 0 {
		if WinExist("Status.ahk ahk_class AutoHotkey")
			sendMessage 0x5559
		DetectHiddenWindows 0
		return 0
	}
	Prev_ShiftLock := ShiftLockEnabled
	yOffset := GetYOffset()
	nm_setShiftLock(0)
	ActivateRoblox()
	if (nm_OpenMenu("itemmenu") = 0) {
		if WinExist("Status.ahk ahk_class AutoHotkey")
			SendMessage 0x5559,, 2
		DetectHiddenWindows 0
		nm_setShiftLock(Prev_ShiftLock)
		return 0
	}
	MouseMove windowX+46, windowY+yOffset+219
	itemCoords := false
	Loop 60 {
		pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY+150 "|306|" windowHeight-300)
		try result := OCREngine.ReadFromGpBitmap(pBMScreen)
		catch {
			continue
		} else {
			for line in result.Lines {
				for query in InventoryQueries[items[chosenitem]] {
					if InStr(line.Text, query) > 0 {
						posY := line.Y
						itemCoords := true
						break 3
					}
				}
			}
			for i, item in items {
				for line in result.Lines {
					for query in InventoryQueries[item] {
						if InStr(line.Text, query) > 0 {
							Send "{Wheel" (i > chosenItem ? "Up" : "Down") " 1}"
							break 3
						}
					}
				}
				if A_Index = items.Length
					Send "{WheelUp 1}"
			}
		} finally {
			Gdip_DisposeImage(pBMScreen)
		}
		sleep 300
	}
	if (!itemCoords && (pos := nm_InventorySearch(items[chosenItem])))
		posY := pos[2] - 185, itemCoords := true
	DetectHiddenWindows 1
	if !itemCoords
		WinExist("Status.ahk ahk_class AutoHotkey") ? SendMessage(0x5559, 0, 1, , , , , , 2000) : ""
	else
		WinExist("Status.ahk ahk_class AutoHotkey") ? SendMessage(0x5559, Round(posY)+windowY+140, , , , , , , 2000) : ""
	sleep 1000
	DetectHiddenWindows 0
	nm_OpenMenu()
	nm_setShiftLock(Prev_ShiftLock)
}
nm_gotoRamp(){
	global FwdKey, RightKey, HiveSlot, state, objective, HiveConfirmed
	HiveConfirmed := 0

	movement :=
	(
	nm_Walk(5, FwdKey) "
	" nm_Walk(9.2*HiveSlot-4, RightKey)
	)

	nm_createWalk(movement)
	KeyWait "F14", "D T5 L"
	KeyWait "F14", "T60 L"
	nm_endWalk()
}
nm_CannonPromptSeen(pBM) {
	if (Gdip_ImageSearch(pBM, bitmaps["redcannon"], , , , , , 2, , 2) = 1)
		return 1
	if nm_PromptLearnedMatch(pBM, "cannon")
		return 1
	if (box := nm_OCRFindPhraseBox(pBM, ["cannon"], 1)) {
		nm_PromptLearnSample(pBM, "cannon", box)
		return 1
	}
	return 0
}

nm_gotoCannon(){
	global LeftKey, RightKey, FwdKey, BackKey, currentWalk, objective, SC_Space, bitmaps

	nm_setShiftLock(0)

	hwnd := GetRobloxHWND()
	offsetY := GetYOffset(hwnd)
	GetRobloxClientPos(hwnd)
	MouseMove windowX+350, windowY+offsetY+100

	success := 0
	Loop 10
	{
		movement :=
		(
		'Send "{' SC_Space ' down}{' RightKey ' down}"
		Sleep 100
		Send "{' SC_Space ' up}"
		Walk(2)
		Send "{' FwdKey ' down}"
		Walk(1.5)
		Send "{' FwdKey ' up}"'
		)
		nm_createWalk(movement)
		KeyWait "F14", "D T5 L"
		DllCall("GetSystemTimeAsFileTime","int64p",&s:=0)
		n := s, f := s+200000000
		while (n < f)
		{
			pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY "|400|125")
			if (nm_CannonPromptSeen(pBMScreen))
			{
				success := 1, Gdip_DisposeImage(pBMScreen)
				break
			}
			Gdip_DisposeImage(pBMScreen)
			Sleep 50
			DllCall("GetSystemTimeAsFileTime","int64p",&n)
		}
		nm_endWalk()

		if (success = 1) ; check that cannon was not overrun, at the expense of a small delay
		{
			Loop 10
			{
				if (A_Index = 10)
				{
					success := 0
					break
				}
				Sleep 500
				pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY "|400|125")
				if (nm_CannonPromptSeen(pBMScreen))
				{
					Gdip_DisposeImage(pBMScreen)
					break 2
				}
				else
				{
					movement := nm_Walk(1.5, LeftKey)
					nm_createWalk(movement)
					KeyWait "F14", "D T5 L"
					KeyWait "F14", "T5 L"
					nm_endWalk()
				}
				Gdip_DisposeImage(pBMScreen)
			}
		}

		if (success = 0)
		{
			obj := objective
			nm_Reset()
			nm_setStatus("Traveling", obj)
			nm_gotoRamp()
		}
	}
	if (success = 0) { ;game frozen close roblox
		nm_setStatus("Detected", "Roblox Game Frozen, Restarting")
		CloseRoblox()
	}
}
nm_findHiveSlot(convertAfter := 1, forceBalloonConvert := 0){
	global FwdKey, LeftKey, BackKey, RightKey, RotLeft, RotRight, ZoomIn, ZoomOut, KeyDelay, HiveConfirmed, bitmaps

	hwnd := GetRobloxHWND()
	offsetY := GetYOffset(hwnd)
	GetRobloxClientPos(hwnd)
	MouseMove windowX+350, windowY+offsetY+100


	if nm_ConfirmAtHive()
		HiveConfirmed := 1
	else
	{
		; find hive slot
		DllCall("GetSystemTimeAsFileTime","int64p",&s:=0)
		n := s, f := s+150000000
		SendInput "{" LeftKey " down}"
		while (n < f)
		{
			if nm_ConfirmAtHive() {
				HiveConfirmed := 1
				break
			}
			Sleep 100
			DllCall("GetSystemTimeAsFileTime","int64p",&n)
		}
		SendInput "{" LeftKey " up}"
	}

	if (HiveConfirmed = 1) ; check that hive slot was not overrun, at the expense of a small delay
	{
		Loop 10
		{
			if (A_Index = 10)
			{
				HiveConfirmed := 0
				break
			}
			Sleep 500
			if nm_ConfirmAtHive() {
				if (convertAfter)
					nm_convert(0, forceBalloonConvert)
				break
			}
			else
			{
				movement := nm_Walk(1.5, RightKey)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T5 L"
				nm_endWalk()
			}
		}
	}

	return HiveConfirmed
}

;//todo: add: 1. cooldown detection, set Last__ according to detected time, 2. remove double loop for going to collects unless cooldown could not be detected
nm_Collect(){
	global GatherFieldBoostedStart, LastGlitter, resetTime

	if (nm_NightInterrupt() || nm_MondoInterrupt() || nm_GatherBoostInterrupt() || nm_MondoPlanterIgnore())
		return

	;MACHINES
	nm_Clock()
	nm_Blender()
	nm_Ant()
	nm_RoboPass()

	;DISPENSERS
	nm_HoneyDis()
	nm_TreatDis()
	nm_BlueberryDis()
	nm_StrawberryDis()
	nm_CoconutDis()
	nm_GlueDis()
	nm_RoyalJellyDis()

	;BEESMAS
	if beesmasActive {
		nm_Stockings()
		nm_Feast()
		nm_GingerbreadHouse()
		nm_SnowMachine()
		nm_Candles()
		nm_Samovar()
		nm_LidArt()
		nm_GummyBeacon()
		nm_RBPDelevel()
		nm_MemoryMatch("Winter")
	}

	;MEMORY MATCH
	nm_MemoryMatch("Normal")
	nm_MemoryMatch("Mega")
	nm_MemoryMatch("Extreme")

	;OTHER
	nm_Honeystorm()
	nm_HoneyLB()
	nm_StickerPrinter()
}
nm_Clock(){
	global ClockCheck, LastClock
	if (ClockCheck && (nowUnix()-LastClock)>3600) { ;1 hour
		hwnd := GetRobloxHWND()
		offsetY := GetYOffset(hwnd)
		GetRobloxClientPos(hwnd)
		nm_updateAction("Collect")

		Loop 2 {
			nm_Reset()
			nm_setStatus("Traveling", "Wealth Clock" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("clock")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 500
				nm_setStatus("Collected", "Wealth Clock")
				break
			}
		}

		LastClock:=nowUnix()
		IniWrite LastClock, "settings\nm_config.ini", "Collect", "LastClock"
		if beesmasActive
			nm_Stockings(1)
	}
}
nm_Blender(){
	global OCREngine, BlenderCheck, BlenderRot, LastBlenderRot, BlenderEnd, TimerInterval
	, BlenderIndex1, BlenderIndex2, BlenderIndex3
	, BlenderItem1, BlenderItem2, BlenderItem3
	, BlenderTime1, BlenderTime2, BlenderTime3
	, BlenderAmount1, BlenderAmount2, BlenderAmount3
	, BlenderCount1, BlenderCount2, BlenderCount3

	nm_BlenderRotation()
	TimeForBlender := BlenderTime%LastBlenderRot% - TimerInterval ; due to BlenderTime being calcuted with TimerInterval integrated to fix that we simply subtract it before

	if (BlenderCheck && (nowUnix() - TimeForBlender) > TimerInterval) {
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			z := A_Index ;Set variable for fail safe
			nm_Reset()
			nm_setStatus("Traveling", "Blender" ((A_Index > 1) ? " (Attempt 2)" : ""))
			nm_gotoCollect("Blender")

			searchRet := nm_imgSearch("e_button.png", 30, "high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 500

				SearchX := windowX+windowWidth//2 - 275, SearchY := windowY+Floor(0.48*windowHeight) - 220, BlenderSS := Gdip_BitmapFromScreen(SearchX "|" SearchY "|550|400")

				if (Gdip_ImageSearch(BlenderSS, bitmaps["CancelCraft"], , , , , , 2, , 7) > 0) {
					MouseMove windowX+windowWidth//2 + 230, windowY+Floor(0.48*windowHeight) + 130 ; click cancel button
					Sleep 150
					Click
				}

				if (!BlenderEnd && Gdip_ImageSearch(BlenderSS, bitmaps["EndCraftR"], , , 300, 275, , 3, , 6) > 0)
				{
					nm_setStatus("Confirmed", "Blender is already in use")
					MouseMove windowX+windowwidth//2 - 250, windowY+Floor(0.48*windowHeight) - 200
					Gdip_disposeimage(BlenderSS) ;Close GUI and dispose of bitmap
					Sleep 150
					Click
					break
				} else if (BlenderEnd && Gdip_ImageSearch(BlenderSS, bitmaps["EndCraftR"], , , 300, 275, , 3, , 6) > 0) {
					IniWrite 0, "settings\nm_config.ini", "Blender", "BlenderEnd"
					BlenderEnd := 0
					MouseMove windowX+windowWidth//2 - 120, windowY+Floor(0.48*windowHeight) + 120 ; close red craft button
					Sleep 150
					Click
				}

				if (Gdip_ImageSearch(BlenderSS, bitmaps["EndCraftG"], , , 300, 275, , 4, , 6) > 0) {
					MouseMove windowX+WindowWidth//2 - 120, windowY+Floor(0.48*windowHeight) + 120 ; close green craft button
					Sleep 150
					Click
				}
				gdip_disposeimage(BlenderSS)
				Sleep 800
				loop
				{
					BlenderSS := Gdip_BitmapFromScreen(SearchX+100 "|" SearchY+70 "|350|56")

					Blender := %("BlenderItem" BlenderRot)%, BlenderText := ""
					try BlenderText := OCREngine.ReadFromGpBitmap(BlenderSS).Text
					gdip_disposeimage(BlenderSS)

					if InStr(RegExReplace(BlenderText, "[^A-Za-z]"), RTrim(Blender, "s"))
					{
						Sleep 200
						BlenderSS := Gdip_BitmapFromScreen(SearchX "|" SearchY "|553|400")
						if (Gdip_ImageSearch(BlenderSS, bitmaps["NoItems"], , , , , , 2) > 0) {
							BlenderItem%BlenderRot% := "None", BlenderAmount%BlenderRot% := 0, BlenderIndex%BlenderRot% := 1, BlenderTime%BlenderRot% := 0

							IniWrite "None", "settings\nm_config.ini", "Blender", "BlenderItem" BlenderRot
							IniWrite 0, "settings\nm_config.ini", "Blender", "BlenderAmount" BlenderRot
							IniWrite 1, "settings\nm_config.ini", "Blender", "BlenderIndex" BlenderRot
							IniWrite 0, "settings\nm_config.ini", "Blender", "BlenderTime" BlenderRot

							MainGui["BlenderAdd" BlenderRot].Text := ((BlenderItem%BlenderRot% = "None" || BlenderItem%BlenderRot% = "") ? "Add" : "Clear")
							MainGui["BlenderData" BlenderRot].Text := "(" BlenderAmount%BlenderRot% ") [" ((BlenderIndex%BlenderRot% = "Infinite") ? "∞" : BlenderIndex%BlenderRot%) "]"

							MainGui["BlenderItem" BlenderRot "Picture"].Value := ""
							gdip_disposeimage(BlenderSS)
							nm_BlenderRotation()
							if !(BlenderCheck)
								break 2
							break
						}
						gdip_disposeimage(BlenderSS)
						MouseMove windowX+windowWidth//2, windowY+Floor(0.48*windowHeight) + 130 ;Open item menu
						Sleep 150
						click
						Sleep 150
						MouseMove windowX+windowWidth//2 - 60, windowY+Floor(0.48*windowHeight) + 140 ;Add more of x item
						Sleep 150
						While (A_Index < BlenderAmount%BlenderRot%) {
							Click
							Sleep 30
						}
						Sleep 200
						IniWrite 0, "settings\nm_config.ini", "Blender", "BlenderCount" LastBlenderRot ; reset GUI counter

						nm_setStatus("Collected", "Blender")

						BlenderTime%BlenderRot% := BlenderAmount%BlenderRot% * 300 ;calculate first time variable
						BlenderTimeTemp := BlenderTime%BlenderRot% ;set up a temporary varible to hold time
						TempBlenderRot := BlenderRot ; save a temporary rotation holder

						BlenderTime%TempBlenderRot% := BlenderTime%TempBlenderRot% + nowUnix() ;add nowunix for time after temporoary varible has been created
						IniWrite BlenderTime%TempBlenderRot%, "settings\nm_config.ini", "Blender", "BlenderTime" TempBlenderRot ; save timer to config

						loop {
							TempBlenderRot := Mod(TempBlenderRot, 3) + 1
							if (TempBlenderRot = BlenderRot) ;makes sure it doesnt do the already calculated time again
								break

							if ((BlenderIndex%TempBlenderRot% = "Infinite" || BlenderIndex%TempBlenderRot% > 0) && (BlenderItem%TempBlenderRot% != "None" && BlenderItem%TempBlenderRot% != "")) { ;start time calculation process
								BlenderTime%TempBlenderRot% := (BlenderAmount%TempBlenderRot% * 300) + BlenderTimeTemp ;add previous time to this one after to show time until its done
								BlenderTimeTemp := BlenderTime%TempBlenderRot% ;create a new temp for next
								BlenderTime%TempBlenderRot% := BlenderTime%TempBlenderRot% + nowUnix() ;add now unix to it for the counter
								IniWrite BlenderTime%TempBlenderRot%, "settings\nm_config.ini", "Blender", "BlenderTime" TempBlenderRot ;save the value to the config for GUI use and Remote control
							}
						}
						TimerInterval := BlenderAmount%BlenderRot% * 300 ;set up time
						IniWrite BlenderRot, "settings\nm_config.ini", "Blender", "LastBlenderRot" ; define this for GUI and to reset counter as used above

						if (BlenderIndex%BlenderRot% != "Infinite") {
							BlenderIndex%BlenderRot%-- ;subtract from blenderindex for looping only if its a number
							MainGui["BlenderData" BlenderRot].Text := "(" BlenderAmount%BlenderRot% ") [" ((BlenderIndex%BlenderRot% = "Infinite") ? "∞" : BlenderIndex%BlenderRot%) "]"
							IniWrite BlenderIndex%BlenderRot%, "settings\nm_config.ini", "Blender", "BlenderIndex" BlenderRot
						}
						BlenderRot := Mod(BlenderRot, 3) + 1
						nm_BlenderRotation()
						Sleep 100
						MouseMove windowX+windowWidth//2 + 70, windowY+Floor(0.48*windowHeight) + 130 ;Click Confirm
						Sleep 150
						Click
						Sleep 100
						MouseMove windowX+windowWidth//2 - 250, windowY+Floor(0.48*windowHeight) - 200 ;Close GUI
						Sleep 150
						Click
						break 2
					} else {
						Sleep 50
						MouseMove windowX+windowWidth//2 + 230, windowY+Floor(0.48*windowHeight) + 110 ;not found go next item
						Sleep 150
						Click
						Sleep 100
						if (A_Index = 60) {
							MouseMove windowX+windowWidth//2 - 250, windowY+Floor(0.48*windowHeight) - 200 ;Close GUI
							Sleep 150
							Click
							if (z = 2) {
								nm_setStatus("Failed", "Blender")

								BlenderTime%BlenderRot% := BlenderAmount%BlenderRot% * 300 ;calculate first time variable
								BlenderTimeTemp := BlenderTime%BlenderRot% ;set up a temporary varible to hold time
								TempBlenderRot := BlenderRot ; save a temporary rotation holder

								BlenderTime%TempBlenderRot% := BlenderTime%TempBlenderRot% + nowUnix() ;add nowunix for time after temporoary varible has been created
								IniWrite BlenderTime%TempBlenderRot%, "settings\nm_config.ini", "Blender", "BlenderTime" TempBlenderRot ; save timer to config

								loop {
									TempBlenderRot := Mod(TempBlenderRot, 3) + 1
									if (TempBlenderRot = BlenderRot) ;makes sure it doesnt do the already calculated time again
										break

									if ((BlenderIndex%TempBlenderRot% = "Infinite" || BlenderIndex%TempBlenderRot% > 0) && (BlenderItem%TempBlenderRot% != "None" && BlenderItem%TempBlenderRot% != "")) { ;start time calculation process
										BlenderTime%TempBlenderRot% := (BlenderAmount%TempBlenderRot% * 300) + BlenderTimeTemp ;add previous time to this one after to show time until its done
										BlenderTimeTemp := BlenderTime%TempBlenderRot% ;create a new temp for next
										BlenderTime%TempBlenderRot% := BlenderTime%TempBlenderRot% + nowUnix() ;add now unix to it for the counter
										IniWrite BlenderTime%TempBlenderRot%, "settings\nm_config.ini", "Blender", "BlenderTime" TempBlenderRot ;save the value to the config for GUI use and Remote control
									}
								}
							}
							break
						}
					}
				}
			}
		}
		IniWrite TimerInterval, "settings\nm_config.ini", "Blender", "TimerInterval"
		IniWrite BlenderRot, "settings\nm_config.ini", "Blender", "BlenderRot"
		IniWrite BlenderIndex%BlenderRot%, "settings\nm_config.ini", "Blender", "BlenderIndex" BlenderRot
	}
}
nm_BlenderRotation() {
	global BlenderRot, BlenderItem1, BlenderItem2, BlenderItem3, BlenderIndex1, BlenderIndex2, BlenderIndex3, BlenderCheck
	loop {
		if ((BlenderIndex%BlenderRot% = "Infinite" || BlenderIndex%BlenderRot% > 0) && (BlenderItem%BlenderRot% != "None" && BlenderItem%BlenderRot% != "")) {
			BlenderCheck := 1
			IniWrite BlenderCheck, "settings\nm_config.ini", "Blender", "BlenderCheck"
			break
		} else {
			BlenderRot := Mod(BlenderRot, 3) + 1
			if (A_Index = 4) {
				if (BlenderCheck) {
					BlenderCheck := 0
					IniWrite BlenderCheck, "settings\nm_config.ini", "Blender", "BlenderCheck"
					nm_setStatus("Confirmed", "No more items to rotate through. Turning blender off")
				}
				break
			}
		}
	}
}
nm_PassPrompt(passType, offsetY) {
	global OCREngine
	w := Min(windowWidth, Max(400, windowWidth // 3))
	h := Min(windowHeight - offsetY, Max(125, windowHeight // 6))
	if !OCREngine || w <= 0 || h <= 0
		return ""

	pBMScreen := Gdip_BitmapFromScreen(windowX + (windowWidth - w) // 2 "|" windowY + offsetY "|" w "|" h)
	text := ""
	try text := OCREngine.ReadFromGpBitmap(pBMScreen).Text
	if (text = "")
		for line in nm_OCRBackupLines(pBMScreen, 2)
			text .= line.Text " "
	Gdip_DisposeImage(pBMScreen)

	if RegExMatch(text, "i)\bYou\s*Already\s*Have\s*[1Il][0O]\s*or\s*More\s*" passType "\s*Passes\b")
		return "full"
	if RegExMatch(text, "i)\bFree\s*" passType "\s*Pass\s*Dispenser\s*\(?\s*[\dIlO]{1,2}(?:\s*:\s*[\dIlO]{2}){1,2}\b")
		return "cooldown"

	return ""
}
nm_Ant() { ;collect Ant Pass then do Challenge
	global AntPassCheck, AntPassBuyCheck, AntPassAction, QuestAnt, LastAntPass
	static AntPassNum := 2
	started := false

	passReady := nowUnix()-LastAntPass > 7200
	regular := AntPassCheck && (AntPassNum < 10 || AntPassAction = "challenge") && passReady
	if regular || (QuestAnt && (AntPassNum > 0 || AntPassBuyCheck || passReady)) {
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset(1, (QuestAnt || (AntPassAction = "challenge")) ? 20000 : 2000)
			nm_setStatus("Traveling", (QuestAnt ? "Ant Challenge" : ("Ant " . AntPassAction)) ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("antpass")

			If (nm_imgSearch("e_button.png",30,"high")[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				updateConfig()
				Sleep 500
				nm_setStatus("Collected", "Ant Pass")
				++AntPassNum
				break
			}
			else {
				prompt := nm_PassPrompt("Ant", offsetY)
				if (prompt = "full") {
					(AntPassNum < 10) && nm_setStatus("Confirmed", "10/10 Ant Passes")
					AntPassNum:=10
					break
				}
				if (prompt = "cooldown") {
					updateConfig()
					break
				}
			}
		}

		;do ant challenge
		if(QuestAnt || AntPassAction="challenge"){
			QuestAnt:=0
			movement :=
			(
			nm_Walk(12, FwdKey, RightKey) '
			' nm_Walk(4, FwdKey)
			)
			nm_createWalk(movement)
			KeyWait "F14", "D T5 L"
			KeyWait "F14", "T30 L"
			nm_endWalk()
			Sleep 500
			Loop 2 {
				If (nm_imgSearch("e_button.png",30,"high")[1] = 0) {
					sendinput "{" SC_E " down}"
					Sleep 100
					sendinput "{" SC_E " up}"
					--AntPassNum
					started := true
					nm_setStatus("Attacking", "Ant Challenge")
					Sleep 500
					send "{" SC_1 "}"
					movement :=
					(
					nm_Walk(9, BackKey) "
					" nm_Walk(3, RightKey, FwdKey) "
					" nm_Walk(1, FwdKey)
					)
					nm_createWalk(movement)
					KeyWait "F14", "D T5 L"
					KeyWait "F14", "T30 L"
					nm_endWalk()
					click "down"
					loop 300 {
						if (Mod(A_Index, 10) = 1)
							PostSubmacroMessage("Background", 0x5554, 1, nowUnix())
						if nm_AmuletPrompt(1, "Ant") {
							MouseMove windowX+350, windowY+offsetY+100
							break 2
						}
						sleep 1000
					}
					click "up"
				}
				else {
					pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY "|400|125")
					if (Gdip_ImageSearch(pBMScreen, bitmaps["passnone"], , , , , , 2, , 2) = 1) {
						Gdip_DisposeImage(pBMScreen)
						AntPassNum:=0
						if ((AntPassBuyCheck = 1) && (A_Index = 1)) {
							movement :=
							(
							nm_Walk(6, LeftKey) "
							" nm_Walk(10, BackKey, LeftKey)
							)
							nm_createWalk(movement)
							KeyWait "F14", "D T5 L"
							KeyWait "F14", "T30 L"
							nm_endWalk()
							Sleep 200

							If (nm_imgSearch("e_button.png",30,"high")[1] = 0) {
								sendinput "{" SC_E " down}"
								Sleep 100
								sendinput "{" SC_E " up}"
								Sleep 500
								nm_setStatus("Bought", "Ant Pass")
								++AntPassNum
							} else {
								nm_setStatus("Aborting", "Cannot buy Ant Pass")
								break
							}

							movement :=
							(
							nm_Walk(10, FwdKey, RightKey) "
							" nm_Walk(6, RightKey)
							)
							nm_createWalk(movement)
							KeyWait "F14", "D T5 L"
							KeyWait "F14", "T30 L"
							nm_endWalk()
							Sleep 200
							continue
						} else {
							nm_setStatus("Aborting", "No Ant Pass in Inventory")
							break
						}
					}
					Gdip_DisposeImage(pBMScreen)
				}
			}
		}
	}

	return started

	updateConfig() {
		LastAntPass:=nowUnix()
		IniWrite LastAntPass, "settings\nm_config.ini", "Collect", "LastAntPass"
	}
}
nm_RoboPass(){
	global RoboPassCheck, LastRoboPass
	static RoboPassNum:=1

	if (RoboPassCheck && (RoboPassNum < 10) && (nowUnix()-LastRoboPass)>79200) { ;22 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Robo Pass" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("robopass")

			if (nm_imgSearch("e_button.png",30,"high")[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				updateConfig()
				Sleep 500
				nm_setStatus("Collected", "Robo Pass")
				++RoboPassNum
				break
			}
			else {
				prompt := nm_PassPrompt("Robo", offsetY)
				if (prompt = "full") {
					(RoboPassNum < 10) && nm_setStatus("Confirmed", "10/10 Robo Passes")
					RoboPassNum:=10
					break
				}
				if (prompt = "cooldown") {
					updateConfig()
					break
				}
			}
		}
	}

	updateConfig() {
		LastRoboPass:=nowUnix()
		IniWrite LastRoboPass, "settings\nm_config.ini", "Collect", "LastRoboPass"
	}
}
nm_HoneyDis(){
	global HoneyDisCheck, LastHoneyDis
	if (HoneyDisCheck && (nowUnix()-LastHoneyDis)>3600) { ;1 hour
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Honey Dispenser" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("honeydis")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 500
				nm_setStatus("Collected", "Honey Dispenser")
				break
			}
		}
		LastHoneyDis:=nowUnix()
		IniWrite LastHoneyDis, "settings\nm_config.ini", "Collect", "LastHoneyDis"
	}
}
nm_TreatDis(){
	global TreatDisCheck, LastTreatDis
	if (TreatDisCheck && (nowUnix()-LastTreatDis)>3600) { ;1 hour
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Treat Dispenser" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("treatdis")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 500
				nm_setStatus("Collected", "Treat Dispenser")
				break
			}
		}
		LastTreatDis:=nowUnix()
		IniWrite LastTreatDis, "settings\nm_config.ini", "Collect", "LastTreatDis"
	}
}
nm_BlueberryDis(){
	global BlueberryDisCheck, LastBlueberryDis
	if (BlueberryDisCheck && (nowUnix()-LastBlueberryDis)>14400) { ;4 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Blueberry Dispenser" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("blueberrydis")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				sleep 500
				nm_setStatus("Collected", "Blueberry Dispenser")
				break
			}
		}
		LastBlueberryDis:=nowUnix()
		IniWrite LastBlueberryDis, "settings\nm_config.ini", "Collect", "LastBlueberryDis"
	}
}
nm_StrawberryDis(){
	global StrawberryDisCheck, LastStrawberryDis
	if (StrawberryDisCheck && (nowUnix()-LastStrawberryDis)>14400) { ;4 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Strawberry Dispenser" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("strawberrydis")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				sleep 500
				nm_setStatus("Collected", "Strawberry Dispenser")
				break
			}
		}
		LastStrawberryDis:=nowUnix()
		IniWrite LastStrawberryDis, "settings\nm_config.ini", "Collect", "LastStrawberryDis"
	}
}
nm_CoconutDis(){
	global CoconutDisCheck, LastCoconutDis, CoconutBoosterCheck, BoostChaserCheck
	if (CoconutDisCheck && (nowUnix()-LastCoconutDis)>14400 && !(CoconutBoosterCheck && BoostChaserCheck)) { ;4 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Coconut Dispenser" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("coconutdis")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				sleep 500
				nm_setStatus("Collected", "Coconut Dispenser")
				break
			}
		}
		LastCoconutDis:=nowUnix()
		IniWrite LastCoconutDis, "settings\nm_config.ini", "Collect", "LastCoconutDis"
	}
}
nm_GlueDis(){
	global GlueDisCheck, LastGlueDis
	if (GlueDisCheck && (nowUnix()-LastGlueDis)>(79200)) { ;22 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_OpenMenu("itemmenu")

			nm_setStatus("Traveling", "Glue Dispenser" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("gluedis", 0) ; do not wait for end

			;locate gumdrops
			if ((gumdropPos := nm_InventorySearch("gumdrops")) = 0) { ;~ new function
				nm_OpenMenu()
				continue
			}
			MouseMove windowX+gumdropPos[1], windowY+gumdropPos[2]
			KeyWait "F14", "T120 L"
			nm_endWalk()

			MouseClickDrag "Left", windowX+gumdropPos[1], windowY+gumdropPos[2], windowX+(windowWidth//2), windowY+(windowHeight//2), 5
			;close inventory
			nm_OpenMenu()
			Sleep 500
			;inside gummy lair
			movement := nm_Walk(6, FwdKey)
			nm_createWalk(movement)
			KeyWait "F14", "D T5 L"
			KeyWait "F14", "T20 L"
			nm_endWalk()
			Sleep 500
			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 1000
				nm_setStatus("Collected", "Glue Dispenser")
				break
			}
		}
		LastGlueDis:=nowUnix()
		IniWrite LastGlueDis, "settings\nm_config.ini", "Collect", "LastGlueDis"
	}
}
nm_RoyalJellyDis(){
	global RoyalJellyDisCheck, LastRoyalJellyDis
	if (RoyalJellyDisCheck && (nowUnix()-LastRoyalJellyDis)>(79200) && (MoveMethod != "Walk")) { ;22 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Royal Jelly Dispenser" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("royaljellydis")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 500
				nm_setStatus("Collected", "Royal Jelly Dispenser")
				sleep 10000
				break
			}
		}
		LastRoyalJellyDis:=nowUnix()
		IniWrite LastRoyalJellyDis, "settings\nm_config.ini", "Collect", "LastRoyalJellyDis"
	}
}
nm_Wreath(){
	global LastWreath, WreathCheck
	if (WreathCheck && (nowUnix()-LastWreath)>1800) { ;0.5 hours
		nm_setStatus("Traveling", "Honey Wreath")
		nm_gotoCollect("wreath")

		searchRet := nm_imgSearch("e_button.png",30,"high")
		if (searchRet[1] = 0) {
			SendInput "{" SC_E " down}"
			Sleep 100
			SendInput "{" SC_E " up}"

			LastWreath:=nowUnix()
			IniWrite LastWreath, "settings\nm_config.ini", "Collect", "LastWreath"

			Sleep 4000

			;loot
			movement :=
			(
			nm_Walk(1, BackKey) "
			" nm_Walk(4.5, BackKey, LeftKey) "
			" nm_Walk(1, LeftKey) "
			Loop 3 {
				" nm_Walk(6, FwdKey) "
				" nm_Walk(1.25, RightKey) "
				" nm_Walk(6, BackKey) "
				" nm_Walk(1.25, RightKey) "
			}
			" nm_Walk(6, FwdKey)
			)
			nm_createWalk(movement)
			KeyWait "F14", "D T5 L"
			KeyWait "F14", "T60 L"
			nm_endWalk()

			nm_setStatus("Collected", "Honey Wreath")
		}

		;walk back
		movement :=
		(
		nm_Walk(4, BackKey) "
		" nm_Walk(12, FwdKey, RightKey) "
		" nm_Walk(24, LeftKey) "
		" nm_Walk(6, BackKey, LeftKey)
		)
		nm_createWalk(movement)
		KeyWait "F14", "D T5 L"
		KeyWait "F14", "T60 L"
		nm_endWalk()
	}
}
nm_Stockings(fromClock:=0){
	global StockingsCheck, LastStockings
	if (StockingsCheck && (nowUnix()-LastStockings)>(fromClock ? 3580 : 3600)) { ;1 hour
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			if (fromClock && (A_Index = 1)) {
				Sleep 500
				nm_setStatus("Traveling", "Stockings (Clock)")

				movement :=
				(
				'
				Send "{' FwdKey ' down}"
				Walk(6.5)
				Send "{' SC_Space ' down}"
				Sleep 100
				Send "{' SC_Space ' up}"
				Walk(6.5)
				Send "{' FwdKey ' up}"
				' nm_Walk(24.5, RightKey) '
				' nm_Walk(3, FwdKey)
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T60 L"
				nm_endWalk()
			} else {
				nm_Reset()
				nm_setStatus("Traveling", "Stockings" ((A_Index > 1) ? " (Attempt 2)" : ""))

				nm_gotoCollect("stockings")
			}

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 500

				movement :=
				(
				nm_Walk(8, FwdKey) '
				' nm_Walk(2.5, BackKey) '
				' nm_Walk(3, RightKey) '
				Send "{' SC_Space ' down}"
				HyperSleep(500)
				Send "{' SC_Space ' up}"
				DllCall("GetSystemTimeAsFileTime", "int64p", &s:=0)
				' nm_Walk(3, RightKey) '
				DllCall("GetSystemTimeAsFileTime", "int64p", &t:=0)
				Sleep 600-(t-s)//10000
				' nm_Walk(9, LeftKey) '
				Send "{' SC_Space ' down}"
				HyperSleep(500)
				Send "{' SC_Space ' up}"
				DllCall("GetSystemTimeAsFileTime", "int64p", &s:=0)
				' nm_Walk(3, LeftKey) '
				DllCall("GetSystemTimeAsFileTime", "int64p", &t:=0)
				Sleep 600-(t-s)//10000
				' nm_Walk(6, RightKey)
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T60 L"
				nm_endWalk()

				nm_setStatus("Collected", "Stockings")
				break
			}
		}
		LastStockings:=nowUnix()
		IniWrite LastStockings, "settings\nm_config.ini", "Collect", "LastStockings"
	}
}
nm_Feast(){ ; Beesmas Feast
	global FeastCheck, LastFeast
	if (FeastCheck && (nowUnix()-LastFeast)>5400) { ;1.5 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Beesmas Feast" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("feast")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 3000
				sendinput "{" RotLeft "}"

				movement :=
				(
				nm_Walk(3, FwdKey, RightKey) '
				' nm_Walk(1, RightKey) '
				Loop 2 {
					' nm_Walk(5, BackKey) '
					' nm_Walk(1.5, LeftKey) '
					' nm_Walk(5, FwdKey) '
					' nm_Walk(1.5, LeftKey) '
				}
				' nm_Walk(5, BackKey)
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T60 L"
				nm_endWalk()

				nm_setStatus("Collected", "Beesmas Feast")
				break
			}
		}
		LastFeast:=nowUnix()
		IniWrite LastFeast, "settings\nm_config.ini", "Collect", "LastFeast"
	}
}
nm_GingerbreadHouse(){
	global GingerbreadCheck, LastGingerbread
	if (GingerbreadCheck && (nowUnix()-LastGingerbread)>7200) { ;2 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Gingerbread House" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("gingerbread")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 3000
				nm_setStatus("Collected", "Gingerbread House")
				break
			}
		}
		LastGingerbread:=nowUnix()
		IniWrite LastGingerbread, "settings\nm_config.ini", "Collect", "LastGingerbread"
	}
}
nm_SnowMachine(){
	global SnowMachineCheck, LastSnowMachine
	if (SnowMachineCheck && (nowUnix()-LastSnowMachine)>7200) { ;2 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Snow Machine" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("snowmachine")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				nm_setStatus("Collected", "Snow Machine")
				updateConfig()
				nm_Honeystorm(1) ;collect Honeystorm on the way, then loot
				return
			}
		}
		updateConfig()
	}
	updateConfig() {
		LastSnowMachine:=nowUnix()
		IniWrite LastSnowMachine, "settings\nm_config.ini", "Collect", "LastSnowMachine"
	}
}
nm_Candles(){
	global CandlesCheck, LastCandles
	if (CandlesCheck && (nowUnix()-LastCandles)>14400) { ;4 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Candles" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("candles")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 4000

				movement :=
				(
				nm_Walk(4, FwdKey) "
				" nm_Walk(6, RightKey) "
				" nm_Walk(10, LeftKey)
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T60 L"
				nm_endWalk()

				nm_setStatus("Collected", "Candles")
				break
			}
		}
		LastCandles:=nowUnix()
		IniWrite LastCandles, "settings\nm_config.ini", "Collect", "LastCandles"
	}
}
nm_Samovar(){
	global SamovarCheck, LastSamovar
	if (SamovarCheck && (nowUnix()-LastSamovar)>21600) { ;6 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Samovar" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("samovar")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 5000

				movement :=
				(
				nm_Walk(4, FwdKey, RightKey) "
				" nm_Walk(1, RightKey) "
				Loop 3 {
					" nm_Walk(6, BackKey) "
					" nm_Walk(1.25, LeftKey) "
					" nm_Walk(6, FwdKey) "
					" nm_Walk(1.25, LeftKey) "
				}
				" nm_Walk(6, BackKey)
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T60 L"
				nm_endWalk()

				nm_setStatus("Collected", "Samovar")
				break
			}
		}
		LastSamovar:=nowUnix()
		IniWrite LastSamovar, "settings\nm_config.ini", "Collect", "LastSamovar"
	}
}
nm_LidArt(){
	global LidArtCheck, LastLidArt
	if (LidArtCheck && (nowUnix()-LastLidArt)>28800) { ;8 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Lid Art" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("lidart")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 5000

				movement :=
				(
				nm_Walk(3, FwdKey, RightKey) "
				Loop 2 {
					" nm_Walk(4.5, BackKey) "
					" nm_Walk(1.25, LeftKey) "
					" nm_Walk(4.5, FwdKey) "
					" nm_Walk(1.25, LeftKey) "
				}
				" nm_Walk(4.5, BackKey)
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T60 L"
				nm_endWalk()

				nm_setStatus("Collected", "Lid Art")
				break
			}
		}
		LastLidArt:=nowUnix()
		IniWrite LastLidArt, "settings\nm_config.ini", "Collect", "LastLidArt"
	}
}
nm_GummyBeacon(){
	global GummyBeaconCheck, LastGummyBeacon
	if (GummyBeaconCheck && (nowUnix()-LastGummyBeacon)>28800 && (MoveMethod != "Walk")) { ;8 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Gummy Beacon" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("gummybeacon")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 500
				nm_setStatus("Collected", "Gummy Beacon")
				break
			}
		}
		LastGummyBeacon:=nowUnix()
		IniWrite LastGummyBeacon, "settings\nm_config.ini", "Collect", "LastGummyBeacon"
	}
}
nm_RBPDelevel(){ ;Robo Bear Party De-level
	global RBPDelevelCheck, LastRBPDelevel
	if (RBPDelevelCheck && (nowUnix()-LastRBPDelevel)>10800 && (MoveMethod != "Walk")) { ;3 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "RBP De-Level" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("rbpdelevel")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 500
				nm_setStatus("Collected", "RBP De-Level")
				break
			}
		}
		LastRBPDelevel:=nowUnix()
		IniWrite LastRBPDelevel, "settings\nm_config.ini", "Collect", "LastRBPDelevel"
	}
}
; Memory Match code written by OfficerAC
nm_MemoryMatch(MemoryMatchGame) {

	global NormalMemoryMatchCheck, MegaMemoryMatchCheck, ExtremeMemoryMatchCheck, NightMemoryMatchCheck, WinterMemoryMatchCheck
		, LastNormalMemoryMatch, LastMegaMemoryMatch, LastExtremeMemoryMatch, LastNightMemoryMatch, LastWinterMemoryMatch

	if !(%MemoryMatchGame%MemoryMatchCheck && (nowUnix()-Last%MemoryMatchGame%MemoryMatch)>MemoryMatchGames[MemoryMatchGame].cooldown) || nm_AmuletPrompt()
		return

	success := deaths := 0
	loop 2 {
		nm_reset(MemoryMatchGame = "Night" ? 0 : 1, 0, 0)
		nm_SetStatus("Traveling", MemoryMatchGame " Memory Match" ((A_Index > 1) ? " (Attempt 2)" : "" ))
		nm_GoToCollect(MemoryMatchGame "mm", 0)
		loop 720 { ; 3 min timeout
			Sleep 250
			if ((!GetKeyState("F14") && success := 1) || (youDied && ++deaths))
				break
		}
		nm_endWalk()

		If ((success = 1) && nm_imgSearch("e_button.png",30,"high")[1] = 0) {
			nm_setStatus("Found", MemoryMatchGame " Memory Match")
			sendinput "{" SC_E " down}"
			Sleep 100
			sendinput "{" SC_E " up}"
			UpdateConfig()
			sleep 1500
			Break
		} else if (A_Index = 2) {
			(MemoryMatchGame != "Night") && UpdateConfig()
			return
		}
	} ;  close Try twice to find MM

	nm_SolveMemoryMatch(MemoryMatchGame)

	UpdateConfig() {
		IniWrite Last%MemoryMatchGame%MemoryMatch:=nowUnix(), "settings\nm_config.ini", "Collect", "Last" MemoryMatchGame "MemoryMatch"
	}
}
nm_SolveMemoryMatch(MemoryMatchGame:="") {

	; initialize variables
	GetRobloxClientPos()
	middleX := windowX+(windowWidth//2)
	middleY := windowY+(windowHeight//2)

	switch MemoryMatchGame {
		case "Extreme","Winter":
		Xoffset := 40, Tiles := 20

		case "Normal","Mega","Night":
		Xoffset := 0, Tiles := 16

		default:
		pBMScreen := Gdip_BitmapFromScreen(middleX-250 "|" middleY-210 "|500|50")
		if (Gdip_ImageSearch(pBMScreen, bitmaps["MMTitleWide"], , , , , , 8) = 1)
			Xoffset := 40, Tiles := 20
		else if (Gdip_ImageSearch(pBMScreen, bitmaps["MMTitle"], , , , , , 8) = 1)
			Xoffset := 0, Tiles := 16
		else {
			Gdip_DisposeImage(pBMScreen)
			return
		}
		Gdip_DisposeImage(pBMScreen)
	}

	StoreItemOAC := [], StoreItemOAC.Default := "", StoreItemOAC.Length := 20
	IgnoreItemOAC := [], IgnoreItemOAC.Default := 0, IgnoreItemOAC.Length := 20

	GridOAC:= [] ;Define MM Tile Coordinates
	Loop 5 {
		Xcord:=middleX-200+80*A_Index
		x:=A_index
		Loop 4 {
			row := []
			Ycord:=middleY-200+80*A_Index
			R:=A_index+(x-1)*4
			Row.push(Xcord)
			Row.push(Ycord)
			GridOAC.push(row)
		}
	}
	Tile:=0
	PriorityClaimedOAC:=0
	MMTempTile1OAC:=0
	MMTempTile2OAC:=0
	PairFoundOAC:=0
	MatchFoundOAC:=0
	ClickNum:=0
	Chances:=8
	LastChance:=0
	seenBoard := !MemoryMatchGame

	Loop 10 { ; Numer of available Chances.
		loop 2 {
			pBMScreen := Gdip_BitmapFromScreen(middleX-250 "|" middleY-210 "|500|50")
			visible := Gdip_ImageSearch(pBMScreen, bitmaps[Xoffset ? "MMTitleWide" : "MMTitle"], , , , , , 8) = 1
			Gdip_DisposeImage(pBMScreen)
			if visible {
				seenBoard := true
				break
			}
			if !seenBoard && (!ClickNum || MMItemOAC)
				break
			if A_Index = 2
				break 2
			Sleep 200
		}
		if(Chances=2) {
			Loop 20 {
				pBMScreen := Gdip_BitmapFromScreen(middleX-275-Xoffset "|" middleY-146 "|100|100") ; Detect Number of Chances
				if(Gdip_ImageSearch(pBMScreen, bitmaps["Chances1"], , , , , , 10, , 2) = 1)  {
					LastChance := 1
					Gdip_DisposeImage(pBMScreen)
					break
				}
				Gdip_DisposeImage(pBMScreen)
				sleep 10
			}
		}
		loop 2 { ;Click tile, store item and compare
			if(A_Index=1) {
				; Compare Tiles before Click 1
				loop Tiles {
					i:=A_index
					loop Tiles {
						j := A_index

						if (i = j)
							continue ; Skip self-comparison

						; Check if either variable is Null or Ignored
						if(StoreitemOAC[i] = 0 || StoreitemOAC[j] = 0 || IgnoreitemOAC[i] = 1 || IgnoreitemOAC[j] = 1 || StoreitemOAC[i] = "" || StoreitemOAC[j] = "")
							continue ; Skip the comparison if either Item is Null or Not Priority

						; Check if variables have the same value
						if (Gdip_ImageSearch(StoreitemOAC[i], StoreitemOAC[j], , , , , , 10, , 2)=1) {
							MMTempTile1OAC:=i
							MMTempTile2OAC:=j
							Gdip_DisposeImage(StoreitemOAC[i]), StoreitemOAC[i]:=0	;claimed
							Gdip_DisposeImage(StoreitemOAC[j]), StoreitemOAC[j]:=0	;claimed
							PairFoundOAC:=1
							Break 2
						} else {
							PairFoundOAC:=0
						}
					}
				}
				;end compare1
				if(PairFoundOAC) {
					LastTile:=Tile
					Tile:=MMTempTile1OAC ;-1
				}
			} else {
				if(PairFoundOAC=0 || LastChance=1) {
					; Compare all other tiles to click 1
					j:=Tile

					loop Tiles {
						i:=A_index

						if (i = Tile)
							continue ; Skip self-comparison

						; Check if either variable is Null or Ignored
						if(StoreitemOAC[i] = 0 || StoreitemOAC[j] = 0 || (IgnoreitemOAC[i] = 1 && LastChance!=1) || StoreitemOAC[i] = "" || StoreitemOAC[j] = "")
							continue ; Skip the comparison if either Item is Null or Not Priority

						; Check if Items are the same.
						if (Gdip_ImageSearch(StoreitemOAC[j], StoreitemOAC[i], , , , , , 10, , 2)=1) {
							MMTempTile2OAC:=i
							Gdip_DisposeImage(StoreitemOAC[i]), StoreitemOAC[i]:=0	;claimed
							Gdip_DisposeImage(StoreitemOAC[j]), StoreitemOAC[j]:=0	;claimed
							MatchFoundOAC:=1
							Break
						} else {
							MatchFoundOAC:=0
						}
					}
					;end compare2
					if(MatchFoundOAC) {
						LastTile:=Tile
						Tile:=MMTempTile2OAC
					}
				}
				if(PairFoundOAC)
					Tile:=MMTempTile2OAC
			}

			if(!MatchFoundOAC && !PairFoundOAC) {
				Loop 20 {
					Tile := Random(1, Tiles)
					If(StoreItemOAC[Tile]="")
						break
				}
			}
			;tile:=1
			TileXCordOAC:=GridOAC[Tile][1]-Xoffset ; Determine click coordinates
			TileYCordOAC:=GridOAC[Tile][2]
			ClickNum++
			MMItemOAC:=0

			MouseMove TileXCordOAC, TileYCordOAC
			sleep 400 ; I know this looks excessive, but it is to compensate for lag.
			sendinput "{click down}"
			sleep 100
			sendinput "{click up}"
			DllCall("GetSystemTimeAsFileTime", "int64p", &s:=0)
			sleep 100
			MouseMove middleX, middleY-190
			DllCall("GetSystemTimeAsFileTime", "int64p", &f:=s)
			Sleep Max(500 - (f - s)//10000, -1) ; match previous version's total sleep 500

			Loop 300 {
				pBMScreen := Gdip_BitmapFromScreen(TileXCordOAC-35 "|" TileYCordOAC-20 "|45|30") ; Detect Clicked Item
				;Gdip_SaveBitmapToFile(pBMScreen, "empty" A_index ".png")
				if (Gdip_ImageSearch(pBMScreen, bitmaps["MMBorder"], , , , 8, 20, 1, , 2) = 1) {
					if (Gdip_ImageSearch(pBMScreen, bitmaps["MMEmptyTile"], , 25, 10, , , 1, , 2) != 1) {
						MMItemOAC := 1
						Gdip_DisposeImage(pBMScreen)
						break
					}
				}
				Gdip_DisposeImage(pBMScreen)
				sleep 10
			}
			Sleep 300

			if(MMItemOAC=1 && PairFoundOAC!=1 && (A_Index=1 || (A_Index=2 && MatchFoundOAC!=1))) {
				StoreItemOAC[Tile] := Gdip_BitmapFromScreen(TileXCordOAC-25 "|" TileYCordOAC-25 "|50|50") ; Detect Clicked Item
				;nm_CreateFolder(path := A_WorkingDir "\MMScreenshots"), Gdip_SaveBitmapToFile(StoreItemOAC[Tile], path "\image" Tile ".png") ; comment out this line for public release
				for item, data in MemoryMatch {
  					if ((MemoryMatchGame && (%item%MatchIgnore & MemoryMatchGames[MemoryMatchGame].bit)) || (!MemoryMatchGame && (%item%MatchIgnore = data.games))) {
						loop 2 {
							bitmap:="MM" . item . A_index
							if (Gdip_ImageSearch(StoreItemOAC[Tile], bitmaps[bitmap], , , , , , 10, , 2) = 1 && LastChance!=1) {
								IgnoreitemOAC[Tile]:=1
								Break 2
							}
						}
					}
				}
			}

			if(A_index=1) {
				pBMScreen := Gdip_BitmapFromScreen(middleX-275-Xoffset "|" middleY-146 "|100|100") ; Detect Number of Chances
				if (Gdip_ImageSearch(pBMScreen, bitmaps["Chances2"], , , , , , 10, , 2) = 1)
				Chances:=2
				Gdip_DisposeImage(pBMScreen)
			}

			if(A_Index=1) {
				Click1Tile:=Tile
				if(PairFoundOAC) {
					Tile:=MMTempTile2OAC
				}
			} else {
				if((Gdip_ImageSearch(StoreitemOAC[Click1Tile], StoreitemOAC[Tile], , , , , , 10, , 2) = 1) && PairFoundOAC!=1 && MatchFoundOAC!=1) {
					Gdip_DisposeImage(StoreitemOAC[Click1Tile]), StoreitemOAC[Click1Tile]:=0 ;"claimed"
					Gdip_DisposeImage(StoreitemOAC[Tile]), StoreitemOAC[Tile]:=0 ;"claimed"
				}
				if(PairFoundOAC || MatchFoundOAC) {
					Tile:=LastTile
					if(PairFoundOAC)
						PairFoundOAC:=0
					if(MatchFoundOAC)
						MatchFoundOAC:=0
				}
			}

			if(A_Index=2 && LastChance=1)
				break 2
		} ;Close loop 2 Click tile, store item, and compare
	} ;close Chances Loop

	; dispose remnant bitmaps
	for pBM in StoreitemOAC
		IsSet(pBM) && IsInteger(pBM) && (pBM > 0) && Gdip_DisposeImage(pBM)

	MouseMove windowX+350, windowY+GetYOffset()+100
	Sleep 1200
	nm_setStatus("Collected", (MemoryMatchGame ? (MemoryMatchGame " ") : "") "Memory Match")

	; wait for window to close
	Loop 50 {
		pBMScreen := Gdip_BitmapFromScreen(middleX-250 "|" middleY-210 "|500|50")
		if (Gdip_ImageSearch(pBMScreen, bitmaps[Xoffset ? "MMTitleWide" : "MMTitle"], , , , , , 8) = 0) {
			Gdip_DisposeImage(pBMScreen)
			break
		}
		Gdip_DisposeImage(pBMScreen)
		Sleep 250
	}
}
nm_Honeystorm(fromSnowMachine:=0){
	global HoneystormCheck, LastHoneyStorm
	if (fromSnowMachine || (HoneystormCheck && (nowUnix()-LastHoneystorm)>14400)) { ;4 hours
		Loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			if (fromSnowMachine && (A_Index = 1)) {
				movement :=
				(
				nm_Walk(18, LeftKey) '
				' nm_Walk(7, RightKey) '
				' nm_Walk(11, FwdKey) '
				' nm_Walk(2, LeftKey) '
				Sleep 1000
				'
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T30 L"
				nm_endWalk()
			} else {
				nm_Reset()
				nm_setStatus("Traveling", "Honeystorm" ((A_Index > 1) ? " (Attempt 2)" : ""))

				nm_gotoCollect("honeystorm")
			}

			collected := 0
			If (HoneystormCheck && (nm_imgSearch("e_button.png",30,"high")[1] = 0)) {
				collected := 1
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				nm_setStatus("Collected", "Honeystorm")
				updateConfig()
			}

			if (fromSnowMachine || collected) {
				movement :=
				(
				nm_Walk(11, FwdKey) '
				loop 2 {
					loop 3 {
					' nm_Walk(20, LeftKey) '
					' nm_Walk(3, FwdKey) '
					' nm_Walk(20, RightKey) '
					' nm_Walk(3, FwdKey) '
					}
					' nm_Walk(1.5, FwdKey) '
					loop 3 {
					' nm_Walk(20, LeftKey) '
					' nm_Walk(3, BackKey) '
					' nm_Walk(20, RightKey) '
					' nm_Walk(3, BackKey) '
					}
				}'
				)

				if(!DisableToolUse)
					Click "Down"
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T35 L"
				nm_endWalk()
				Click "Up"

				if (!collected && HoneystormCheck) ;try again if Honeystorm collection failed but enabled
					continue
				else
					break
			}
		}
		(HoneystormCheck) && updateConfig()
	}
	updateConfig() {
		LastHoneystorm:=nowUnix()
		IniWrite LastHoneystorm, "settings\nm_config.ini", "Collect", "LastHoneystorm"
	}
}
nm_HoneyLB(){ ;Daily Honey LB
	global HoneySSCheck
	static LastHoneyLB:=1
	if (HoneySSCheck) {
		utc_hour := FormatTime(A_NowUTC, "H")
		if ((utc_hour = 4) && (nowUnix()-LastHoneyLB)>3600) {
			nm_Reset()
			nm_setStatus("Traveling", "Daily Honey LB")
			nm_gotoCollect("honeylb")
			FormatStr := Buffer(256), DllCall("GetLocaleInfoEx", "Ptr",0, "UInt",0x20, "Ptr",FormatStr.Ptr, "Int",256)
			DateStr := Buffer(512), DllCall("GetDateFormatEx", "Ptr",0, "UInt",0, "Ptr",0, "Ptr",FormatStr.Ptr, "Ptr",DateStr.Ptr, "Int",512, "Ptr",0)
			nm_setStatus("Reporting", "Daily Honey LB`nDate: " StrGet(DateStr))
			LastHoneyLB:=nowUnix()
		}
	}
}
nm_StickerPrinter(){
	global StickerPrinterCheck, LastStickerPrinter, StickerPrinterEgg

	If (StickerPrinterCheck && (nowUnix()-LastStickerPrinter)>3600) { ;1 hour
		loop 2 {
			hwnd := GetRobloxHWND()
			offsetY := GetYOffset(hwnd)
			GetRobloxClientPos(hwnd)
			nm_updateAction("Collect")

			nm_Reset()
			nm_setStatus("Traveling", "Sticker Printer" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("stickerprinter")
			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep 500 ;//todo: wait for GUI with timeout instead of fixed time
				GetRobloxClientPos()
				pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2+150 "|" windowY+4*windowHeight//10+160 "|100|60")
				if (Gdip_ImageSearch(pBMScreen, bitmaps["stickerprinterCD"], , , , , , 10) = 1) {
					Gdip_DisposeImage(pBMScreen)
					nm_setStatus("Detected", "Sticker Printer on Cooldown")
					Sleep 500
					sendinput "{" SC_E " down}"
					Sleep 100
					sendinput "{" SC_E " up}"
					break
				}
				Gdip_DisposeImage(pBMScreen)
				pos := Map("basic",-95, "silver",-40, "gold",15, "diamond",70, "mythic",125)
				MouseMove windowX+windowWidth//2+pos[StrLower(StickerPrinterEgg)], windowY+4*windowHeight//10-20
				Sleep 200
				Click
				Sleep 200
				pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2+150 "|" windowY+4*windowHeight//10+160 "|100|60")
				if (Gdip_ImageSearch(pBMScreen, bitmaps["stickerprinterConfirm"], , , , , , 10) != 1) {
					Gdip_DisposeImage(pBMScreen)
					nm_setStatus("Error", "No Eggs left in inventory!`nSticker Printer has been disabled.")
					StickerPrinterCheck := 0
					Sleep 500
					sendinput "{" SC_E " down}"
					Sleep 100
					sendinput "{" SC_E " up}"
					break
				}
				Gdip_DisposeImage(pBMScreen)
				MouseMove windowX+windowWidth//2+225, windowY+4*windowHeight//10+195
				Sleep 200
				Click
				i := 0
				loop 16 {
					sleep 250
					pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-250 "|" windowY+windowHeight//2-52 "|500|150")
					if nm_textPrompt(pBMScreen, "Yes", &outX, &outY) {
						MouseMove windowX+windowWidth//2-250+outX, windowY+windowHeight//2-52+outY
						sleep 150
						Click
						sleep 100
						i++
					} else if (i > 0) {
						Gdip_DisposeImage(pBMScreen)
						break
					}
					Gdip_DisposeImage(pBMScreen)
					if (A_Index = 16)
						break
				}
				Sleep 8000 ; wait for printer to print
				nm_setStatus("Collected", "Sticker Printer (" StickerPrinterEgg " Egg)")
				break
			}
		}
		if (StickerPrinterCheck = 1) {
			LastStickerPrinter:=nowUnix()
			IniWrite LastStickerPrinter, "settings\nm_config.ini", "Collect", "LastStickerPrinter"
		}
	}
}

;//todo: pending rewrite of detections?
nm_Boost(){
	global SkipBoostStickerStackUntil, StickerStackInterruptCheck, StickerStackCheck
	if(nm_NightInterrupt() || nm_MondoInterrupt())
		return

	if (StickerStackCheck && !StickerStackInterruptCheck)
		nm_StickerStack()

	if ((QuestBoostCheck = 0) && QuestGatherField && (QuestGatherField != "None"))
		return
	try
		if (nm_PBoost() = 1)
			return
	nm_shrine()
	nm_toAnyBooster()
}
nm_StickerStack(resetBeforeTravel := 1){
	global StickerStackCheck, LastStickerStack, LastStickerStackFail, StickerStackItem, StickerStackMode, StickerStackTimer, StickerStackHive, StickerStackCub, StickerStackVoucher, ForceStickerStackInterrupt, SC_E, bitmaps

	if !((ForceStickerStackInterrupt || StickerStackCheck) && (ForceStickerStackInterrupt || (nowUnix()-LastStickerStack)>StickerStackTimer))
		return 0
	if (!ForceStickerStackInterrupt && (nowUnix()-LastStickerStackFail)<900)
		return 0

	stackSucceeded := 0
	reportDuration := StickerStackTimer
	loop 2 {
		if (resetBeforeTravel || A_Index > 1)
			nm_Reset(2, 2000, 0, 1)
		nm_setStatus("Traveling", "Sticker Stack" ((A_Index > 1) ? " (Attempt " A_Index ")" : ""))

		nm_gotoCollect("stickerstack")
		GetRobloxClientPos()

		searchRet := nm_imgSearch("e_button.png",30,"high")
		If (searchRet[1] = 0) {
			sendinput "{" SC_E " down}"
			Sleep 100
			sendinput "{" SC_E " up}"
			sleep 500

			pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-275 "|" windowY+4*windowHeight//10 "|550|220")
			Loop 3 {
				if ((time := nm_StickerStackReadTime(pBMScreen)) != "") || ((time := nm_OCRReadTime(pBMScreen, 275, "stickerstack_fail")) != "") {
					nm_setStatus("Detected", "Stack Boost Time: " hmsFromSeconds(time))
					reportDuration := time
					if (StickerStackMode = 0)
						StickerStackTimer := time
					break
				}
				if (A_Index = 3) {
					nm_setStatus("Error", "Unable to detect Stack Boost time!")
					break
				}
				Sleep 400
				Gdip_DisposeImage(pBMScreen)
				pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-275 "|" windowY+4*windowHeight//10 "|550|220")
			}

			if (InStr(StickerStackItem, "Sticker") && (((Gdip_ImageSearch(pBMScreen, bitmaps["stickernormal"], &pos, , , 275, , 25) = 1) && (stack := "Sticker"))
				|| ((Gdip_ImageSearch(pBMScreen, bitmaps["stickernormalalt"], &pos, , , 275, , 25) = 1) && (stack := "Sticker"))
				|| ((StickerStackHive = 1) && (Gdip_ImageSearch(pBMScreen, bitmaps["stickerhive"], &pos, , , 275, , 25) = 1) && (stack := "Hive Skin"))
				|| ((StickerStackCub = 1) && (Gdip_ImageSearch(pBMScreen, bitmaps["stickercub"], &pos, , , 275, , 25) = 1) && (stack := "Cub Skin"))
				|| ((StickerStackVoucher = 1) && (Gdip_ImageSearch(pBMScreen, bitmaps["stickervoucher"], &pos, , , 275, , 25) = 1) && (stack := "Voucher")))) {
				nm_setStatus("Stacking", stack)
				MouseMove windowX+windowWidth//2-275+SubStr(pos, 1, InStr(pos, ",")-1)+26, windowY+4*windowHeight//10+SubStr(pos, InStr(pos, ",")+1)-10
				if (StickerStackMode = 0) {
					StickerStackTimer += 10
					reportDuration += 10
				}
			} else if InStr(StickerStackItem, "Tickets") {
				nm_setStatus("Stacking", stack := "Tickets")
				MouseMove windowX+windowWidth//2+105, windowY+4*windowHeight//10-78
			} else {
				Gdip_DisposeImage(pBMScreen)
				nm_setStatus("Error", "No Stickers left to stack!`nSticker Stack has been disabled.")
				StickerStackCheck := 0
				Sleep 500
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				break
			}
			Sleep 100
			Click
			Gdip_DisposeImage(pBMScreen)

			i := 0
			loop 16 {
				sleep 250
				pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-250 "|" windowY+windowHeight//2-52 "|500|150")
				if nm_textPrompt(pBMScreen, "Yes", &outX, &outY) {
					MouseMove windowX+windowWidth//2-250+outX, windowY+windowHeight//2-52+outY
					sleep 150
					Click
					sleep 100
					pBMNewScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-250 "|" windowY+windowHeight//2-52 "|500|150")
					foundYes := nm_textPrompt(pBMNewScreen, "Yes") = true
					Gdip_DisposeImage(pBMNewScreen)
					if foundYes {
						MouseMove(windowX + windowWidth // 2 - 50, windowY + windowHeight // 2 + 45)
						sleep 150
						Click
						sleep 100
					}
					if ((++i >= 4) && !InStr(stack, "Skin") && !(stack="Voucher")) {
						Gdip_DisposeImage(pBMScreen)
						nm_setStatus("Error", "Yes/No appeared too many times!")
						Sleep 500
						sendinput "{" SC_E " down}"
						Sleep 100
						sendinput "{" SC_E " up}"
						break 2
					}
				} else if (i > 0) {
					Gdip_DisposeImage(pBMScreen)
					break
				} else if (A_Index = 16) {
					Gdip_DisposeImage(pBMScreen)
					nm_setStatus("Error", "No Tickets left to use!`nSticker Stack has been disabled.")
					StickerStackCheck := 0
					Sleep 500
					sendinput "{" SC_E " down}"
					Sleep 100
					sendinput "{" SC_E " up}"
					break 2
				}
				Gdip_DisposeImage(pBMScreen)
			}
			Sleep 2000
			nm_SetStatus("Collected", "Sticker Stack")
			PostSubmacroMessage("StatMonitor", 0x5559, 17, Floor(reportDuration / 6))
			stackSucceeded := 1
			break
		}
	}
	if (stackSucceeded && StickerStackCheck = 1) {
		LastStickerStack:=nowUnix()
		IniWrite LastStickerStack, "settings\nm_config.ini", "Boost", "LastStickerStack"
		if (StickerStackMode = 0) {
			MainGui["StickerStackTimer"].Value := StickerStackTimer
			IniWrite StickerStackTimer, "settings\nm_config.ini", "Boost", "StickerStackTimer"
		}
	}
	if (!stackSucceeded) {
		LastStickerStackFail := nowUnix()
		IniWrite LastStickerStackFail, "settings\nm_config.ini", "Boost", "LastStickerStackFail"
	}
	return stackSucceeded
}
nm_StickerStackReadTime(pBMScreen) {
	global OCREngine
	static bitmapWidth := 275, bitmapHeight := 45, HighQuality := 2
	pBMTimer := Gdip_CloneBitmapArea(pBMScreen, bitmapWidth, 0, bitmapWidth, bitmapHeight)
	pBMNew := Gdip_ResizeBitmap(pBMTimer, bitmapWidth * 3, bitmapHeight * 3, HighQuality)
	text := ""
	try text := OCREngine.ReadFromGpBitmap(pBMNew,, true)
	Gdip_DisposeImage(pBMTimer), Gdip_DisposeImage(pBMNew)
	text := RegExReplace(StrReplace(text, " "), "[oOøØ]", "0")
	if !RegExMatch(text, "\((?:\d+:)?[0-5]?\d:[0-5]\d\)", &match)
		return ""
	hms := StrSplit(Trim(match[0], "()"), ":")
	time := 0
	for numbers in hms
		time += numbers * (60 ** (hms.Length - A_Index))
	return (time >= 900 && time <= 86400) ? time : ""
}
nm_shrine(){
	global GatherFieldBoostedStart, LastGlitter, LastShrine, ShrineCheck, ShrineItem1, ShrineItem2, ShrineAmount1, ShrineAmount2, ShrineIndex1, ShrineIndex2, ShrineRot

	nm_ShrineRotation() ; make sure ShrineRot hasnt changed
	if (ShrineCheck && (nowUnix()-LastShrine)>3600) { ;1 hour
		loop 2 {
			z := A_Index
			nm_Reset()
			nm_setStatus("Traveling", "Wind Shrine" ((A_Index > 1) ? " (Attempt 2)" : ""))

			nm_gotoCollect("WindShrine")

			searchRet := nm_imgSearch("e_button.png",30,"high")
			If (searchRet[1] = 0) {
				sendinput "{" SC_E " down}"
				Sleep 100
				sendinput "{" SC_E " up}"
				Sleep (2000+KeyDelay)

				GetRobloxClientPos(hwnd := GetRobloxHWND())
				MouseMove windowX+windowWidth//2, windowY+Floor(0.74*windowHeight) - 5 ;dialog
				sleep 150
				Click
				sleep 300
				Loop {
					sleep 150
					pBMScreen := Gdip_BitmapFromScreen(WindowX+Floor(0.515*windowWidth)-250 "|" windowY+Floor(0.535*windowHeight)-100 "|500|300")
					Donation := %("ShrineItem" ShrineRot)%

					if (Gdip_ImageSearch(pBMScreen, Shrine[Donation], , , , , , 2, , 4) > 0) {
						sleep 200
						MouseMove windowX+Floor(0.515*windowWidth)+157, windowY+Floor(0.535*windowHeight)+40 ; add more of x item
						sleep 150
						While (A_index < ShrineAmount%ShrineRot%) {
							Click
							sleep 35
						}
						sleep 300
						MouseMove windowX+Floor(0.515*windowWidth)-72, windowY+Floor(0.535*windowHeight)+116 ; donate button
						Gdip_DisposeImage(pBMScreen)
						sleep 150
						Click
						sleep 2000
						GetRobloxClientPos(hwnd)
						Loop 500 {
							pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-50 "|" windowY+2*windowHeight//3 "|100|" windowHeight//3)
							if (Gdip_ImageSearch(pBMScreen, bitmaps["dialog"], &pos, , , , , 10, , 3) != 1) {
								Gdip_DisposeImage(pBMScreen)
								break
							}
							Gdip_DisposeImage(pBMScreen)
							MouseMove windowX+windowWidth//2, windowY+2*windowHeight//3+SubStr(pos, InStr(pos, ",")+1)-15
							Click
							sleep 150
						}
						sleep 500
						gatherloot :=
						(
							nm_Walk(7, RightKey, FwdKey) "
							" nm_Walk(10, FwdKey) "
							" nm_Walk(10, FwdKey, RightKey) "
							" nm_Walk(7, BackKey) "
							" nm_Walk(2, RightKey) "
							" nm_Walk(3.75, BackKey) "
							" nm_Walk(3, LeftKey) "
							loop 4 {
							" nm_Walk(5, LeftKey) "
							" nm_Walk(1.5, BackKey) "
							" nm_Walk(5, RightKey) "
							" nm_Walk(1.5, BackKey) "
							}
							loop 2 {
							" nm_Walk(15, LeftKey) "
							" nm_Walk(1, FwdKey) "
							" nm_Walk(15, RightKey) "
							" nm_Walk(1, FwdKey) "
							}
							" nm_Walk(15, LeftKey) "
							loop 4 {
							" nm_Walk(1.5, FwdKey) "
							" nm_Walk(5, RightKey) "
							" nm_Walk(1.5, FwdKey) "
							" nm_Walk(5, LeftKey) "
							}"
						)
						nm_createWalk(gatherloot)
						KeyWait "F14", "D T5 L"
						KeyWait "F14", "T60 L"
						nm_endWalk()
						nm_SetStatus("Collected", "Wind Shrine")

						if (ShrineIndex%ShrineRot% != "Infinite")  {
							ShrineIndex%shrineRot%-- ;subtract from shrineindex for looping only if its a number
							MainGui["ShrineData" ShrineRot].Text := "(" ShrineAmount%ShrineRot% ") [" ((ShrineIndex%ShrineRot% = "Infinite") ? "∞" : ShrineIndex%ShrineRot%) "]"
							IniWrite ShrineIndex%ShrineRot%, "settings\nm_config.ini", "Shrine", "ShrineIndex" ShrineRot
						}
						ShrineRot := Mod(ShrineRot, 2) + 1 ; determine Shrinerot
						nm_ShrineRotation()

						break 2
					} else {
						MouseMove windowX+Floor(0.515*windowWidth)+157, WindowY+Floor(0.535*windowHeight)-45
						sleep 150
						click
						Gdip_DisposeImage(pBMScreen)
						if (A_Index = 60) {
							if (z = 2)
								nm_setStatus("Failed", "Wind shrine")
							break
						}
						sleep 100
					}
				}
			}
		}
		LastShrine := nowUnix()
		IniWrite LastShrine, "settings\nm_config.ini", "Shrine", "LastShrine"
		IniWrite ShrineRot, "settings\nm_config.ini", "Shrine", "ShrineRot"
	}
}
nm_ShrineRotation() {
	global ShrineRot, ShrineItem1, ShrineItem2, ShrineCheck, ShrineIndex1, ShrineIndex2
	loop {
		if ((ShrineItem%ShrineRot% != "None" && ShrineItem%ShrineRot% != "") && (ShrineIndex%ShrineRot% = "Infinite" || ShrineIndex%ShrineRot% > 0)) {
			ShrineCheck := 1
			IniWrite 1, "settings\nm_config.ini", "Shrine", "ShrineCheck"
			break
		} else {
			ShrineRot := Mod(ShrineRot, 2) + 1
			if (A_Index = 3) {
				if (ShrineCheck) {
					ShrineCheck := 0
					IniWrite 0, "settings\nm_config.ini", "Shrine", "ShrineCheck"
					nm_setStatus("Confirmed", "No more items to rotate through. Turning shrine off")
				}
				break
			}
		}
	}
}
nm_toAnyBooster(){
	global LastBooster

	; prioritise coconut every 4 hours if enabled
	if((BoostChaserCheck && CoconutBoosterCheck && CoconutDisCheck) && (BoosterCooldown("coconut") && LastBoosterCheck()))
		nm_updateAction("Booster"), nm_toBooster("coconut")

	; other
	eligible := [], available := 0
	while(A_Index < 4 && FieldBooster%A_Index%!="none")
	{
		i := A_Index
		for name in ["Red", "Blue", "Mountain"]
		{
			if (FieldBooster%i% = name)
			{
				loop 2
					if eligible.Length >= A_Index && eligible[A_Index][1] = name
						continue 2

				if BoosterCooldown(name) && LastBoosterCheck()
					eligible.Push([name, "available"]), available++
				else
					eligible.Push([name, "unavailable"])
			}
		}
	}
	; ensure rotation through all available boosters, even if earlier one comes off cool-down
	if available > 0
	{
		loop 1
		{
			if IsSet(LastBooster)
			{
				loop eligible.Length
				{
					i := A_Index
					if eligible[i][1] = LastBooster
					{
						loop eligible.Length
						{
							i := (i < eligible.Length) ? i+1 : 1
							if eligible[i][2] = "available"
							{
								next := eligible[i][1]
								break 3
							}
						}
						break
					}
				}
			}
			; otherwise default to first available, for session start and as failsafe
			loop eligible.Length
				if eligible[A_Index][2] = "available"
				{
					next := eligible[A_Index][1]
					break 2
				}
		}
		LastBooster := next
		nm_updateAction("Booster"), nm_toBooster(next)
	}
	LastBoosterCheck() => ((nowUnix()-max(LastBlueBoost, LastRedBoost, LastMountainBoost, (BoostChaserCheck && CoconutBoosterCheck && CoconutDisCheck) ? LastCoconutDis : 1))>(FieldBoosterMins*60))
	BoosterCooldown(booster) => (booster = "coconut" ? ((nowUnix()-LastCoconutDis)>14400) : (nowUnix()-Last%booster%Boost)>2700)
}
nm_ShouldUsePinePreGlitter(fieldName, field_type){
	global PreGlitterCheck, GlitterKey, LastGlitter, LastBlueBoostUse, BoostLeaseNearDiscordNotice, PendingStickerStackAfterExtend

	if (!PreGlitterCheck || GlitterKey = "none" || fieldName != "Pine Tree" || field_type != "Blue")
		return 0

	lastUse := (LastBlueBoostUse = "" ? 0 : LastBlueBoostUse)
	if (lastUse <= 0 || (nowUnix() - LastGlitter) <= 900)
		return 0

	timeUntilBlueReady := 2700 - (nowUnix() - lastUse)
	return (timeUntilBlueReady <= 660 && timeUntilBlueReady > 600)
}









nm_HandlePinePreGlitter(fieldName, field_type){
	global GlitterKey, LastGlitter, GatherFieldBoostedStart, PFieldBoostExtend, fieldOverrideReason, BoostLeaseNearDiscordNotice, PendingStickerStackAfterExtend, PreGlitterStart, PreGlitterField

	if !nm_ShouldUsePinePreGlitter(fieldName, field_type)
		return 0

	PFieldBoostExtend := 1
	LastGlitter := nowUnix()
	PreGlitterStart := LastGlitter
	PreGlitterField := fieldName
	IniWrite LastGlitter, "settings\nm_config.ini", "Boost", "LastGlitter"
	IniWrite PreGlitterStart, "settings\nm_config.ini", "Boost", "PreGlitterStart"
	IniWrite PreGlitterField, "settings\nm_config.ini", "Boost", "PreGlitterField"
	nm_SpamGlitterKey()
	nm_DebugGlitterPress("Pine pre-glitter", fieldName)
	fieldOverrideReason := "Boost"
	BoostLeaseNearDiscordNotice := 0
	IniWrite fieldName, "settings\nm_config.ini", "Boost", "LastBoostedField"
	nm_setStatus("Boosted", "Pre-Glitter: Pine Tree")
	if (PendingStickerStackAfterExtend)
		nm_RunPendingStickerStackAfterExtend()
	return 1
}

nm_ClearPreGlitterState(){
	global PreGlitterStart, PreGlitterField

	PreGlitterStart := 0
	PreGlitterField := "None"
	IniWrite PreGlitterStart, "settings\nm_config.ini", "Boost", "PreGlitterStart"
	IniWrite PreGlitterField, "settings\nm_config.ini", "Boost", "PreGlitterField"
	return 1
}

nm_IsPreGlitterWindowActive(){
	global PreGlitterStart, PreGlitterField

	if (PreGlitterStart <= 0 || PreGlitterField = "" || PreGlitterField = "None")
		return 0
	if ((nowUnix() - PreGlitterStart) < 660)
		return 1
	nm_ClearPreGlitterState()
	return 0
}

nm_DiscordEscapeContent(text){
	text := StrReplace(text, Chr(92), Chr(92) Chr(92))
	text := StrReplace(text, Chr(34), Chr(92) Chr(34))
	text := StrReplace(text, "``r``n", "\n")
	text := StrReplace(text, "``n", "\n")
	text := StrReplace(text, "``r", "\n")
	return text
}

nm_ResolveBoostLeaseDiscordChannel(){
	global discordMode, ReportChannelCheck, ReportChannelID, MainChannelCheck, MainChannelID

	if (discordMode = 0)
		return ""
	if (ReportChannelCheck && ReportChannelID)
		return ReportChannelID
	if (MainChannelCheck && MainChannelID)
		return MainChannelID
	return ""
}

nm_NotifyBoostLeaseDiscord(eventText, reason := "", fieldName := ""){
	global discordMode, webhook
	message := eventText
	if (reason != "")
		message .= " | Reason: " reason
	if (fieldName != "")
		message .= " | Field: " fieldName
	payload := '{"content":"' nm_DiscordEscapeContent(message) '"}'
	if (discordMode = 0) {
		if (webhook = "")
			return 0
		try discord.SendMessageAPI(payload)
		return 1
	}
	channel := nm_ResolveBoostLeaseDiscordChannel()
	if (channel = "")
		return 0
	try discord.SendMessageAPI(payload, "application/json", channel)
	return 1
}

nm_DebugGlitterPress(sourceLabel := "", fieldName := ""){
	return nm_NotifyBoostLeaseDiscord("Glitter Key Pressed", sourceLabel, fieldName)
}

nm_SpamGlitterKey(durationMs := 5000, intervalMs := 100){
	global GlitterKey

	if (GlitterKey = "none" || durationMs <= 0)
		return 0
	intervalMs := (intervalMs > 0 ? intervalMs : 1)
	startTick := A_TickCount
	SendInput "{" GlitterKey "}"
	Sleep intervalMs
	while ((A_TickCount - startTick) < durationMs) {
		SendInput "{" GlitterKey "}"
		Sleep intervalMs
	}
	return 1
}

nm_RunPendingStickerStackAfterExtend(){
	global PendingStickerStackAfterExtend

	if (!PendingStickerStackAfterExtend)
		return 0
	PendingStickerStackAfterExtend := 0
	return 0
}

nm_ClearBoostLeaseState(clearStoredBoost := 0){
	global PFieldBoostExtend, BoostLeaseGlitterUsed, BoostLeaseNearDiscordNotice

	PFieldBoostExtend := 0
	BoostLeaseGlitterUsed := 0
	BoostLeaseNearDiscordNotice := 0
	if (clearStoredBoost) {
		IniWrite "None", "settings\nm_config.ini", "Boost", "LastBoostedField"
		IniWrite 0, "settings\nm_config.ini", "Boost", "LastBoostedTime"
	}
	return 1
}

nm_ArmBoostLease(fieldName, allowExtend := 1, resetLeaseState := 1){
	global GatherFieldBoostedStart, GlitterKey, PFieldBoosted, BoostLeaseNearDiscordNotice, BoostLeaseGlitterUsed, PFieldBoostExtend

	if (!allowExtend || !PFieldBoosted || GlitterKey = "none" || fieldName = "" || fieldName = "None")
		return 0
	if (GatherFieldBoostedStart <= 0)
		GatherFieldBoostedStart := IniRead("settings\nm_config.ini", "Boost", "LastBoostedTime", 0)
	if (GatherFieldBoostedStart <= 0)
		GatherFieldBoostedStart := nowUnix()
	if (resetLeaseState) {
		BoostLeaseGlitterUsed := 0
		BoostLeaseNearDiscordNotice := 0
		PFieldBoostExtend := 0
	}
	return 1
}

nm_GetBoostTotalDuration(){
	global PFieldBoosted
	return PFieldBoosted ? 1800 : 900
}

nm_GetBoostRemainingSeconds(boostStart){
	if (boostStart <= 0)
		return 0
	return nm_GetBoostTotalDuration() - (nowUnix() - boostStart)
}

nm_GetBoostChaseStart(defaultStart){
	global GatherFieldBoostedStart, LastGlitter, PFieldBoosted

	if (defaultStart <= 0)
		return 0
	if (PFieldBoosted && (LastGlitter > GatherFieldBoostedStart) && ((nowUnix() - LastGlitter) < nm_GetBoostTotalDuration()))
		return LastGlitter
	return defaultStart
}

nm_GetBoostChaseRemainingSeconds(defaultStart){
	chaseStart := nm_GetBoostChaseStart(defaultStart)
	if (chaseStart <= 0)
		return 0
	return nm_GetBoostTotalDuration() - (nowUnix() - chaseStart)
}

nm_ExpireBoostLeaseIfOver(){
	global GatherFieldBoostedStart, GlitterKey, PFieldBoosted

	if (!PFieldBoosted || GlitterKey = "none" || GatherFieldBoostedStart <= 0)
		return 0
	if (nowUnix() < nm_GetBoostChaseDeadline())
		return 0
	nm_ClearBoostLeaseState(1)
	return 1
}

nm_IsBoostLeaseExtendWindow(){
	global GatherFieldBoostedStart, GlitterKey, PFieldBoosted, LastGlitter

	if (!PFieldBoosted || GlitterKey = "none" || GatherFieldBoostedStart <= 0 || (nowUnix() - LastGlitter) <= 900)
		return 0
	leaseAge := nowUnix() - GatherFieldBoostedStart
	return (leaseAge >= 840 && leaseAge < 900)
}

nm_IsBoostLeaseGatherWindow(){
	global GatherFieldBoostedStart, GlitterKey, PFieldBoosted, fieldOverrideReason

	if (!PFieldBoosted || GlitterKey = "none" || GatherFieldBoostedStart <= 0)
		return 0
	if !(fieldOverrideReason = "None" || fieldOverrideReason = "Boost")
		return 0
	leaseAge := nowUnix() - GatherFieldBoostedStart
	return (leaseAge >= 870 && leaseAge < 900)
}

nm_IsBoostLeaseNearWindow(sec := 60){
	global GatherFieldBoostedStart, GlitterKey, PFieldBoosted, BoostLeaseNearDiscordNotice, LastGlitter

	if (!PFieldBoosted || GlitterKey = "none" || GatherFieldBoostedStart <= 0 || (nowUnix() - LastGlitter) <= 900)
		return 0
	leaseAge := nowUnix() - GatherFieldBoostedStart
	triggerAge := 900 - sec
	if (leaseAge >= triggerAge && leaseAge < 900) {
		if (!BoostLeaseNearDiscordNotice) {
			BoostLeaseNearDiscordNotice := 1
			nm_NotifyBoostLeaseDiscord("Near Glitter Phase", "Entered the near-glitter warning window")
		}
		return 1
	}
	return 0
}
nm_CheckBoostLeaseWarning(){
	if nm_ExpireBoostLeaseIfOver()
		return 0
	if nm_IsBoostLeaseNearWindow()
		return 1
	return 0
}

nm_GetBoostLeaseAction(){
	global fieldOverrideReason

	if nm_ExpireBoostLeaseIfOver()
		return 0
	if !(fieldOverrideReason = "None" || fieldOverrideReason = "Boost")
		return 0
	return nm_IsBoostLeaseExtendWindow() ? 1 : 0
}

nm_GetBoostLeaseGatherAction(){
	global fieldOverrideReason

	if nm_ExpireBoostLeaseIfOver()
		return 0
	if !(fieldOverrideReason = "None" || fieldOverrideReason = "Boost")
		return 0
	return nm_IsBoostLeaseGatherWindow() ? 1 : 0
}

nm_ShouldUseBoostLeaseForMondo(){
	global GatherFieldBoostedStart, GlitterKey, PFieldBoosted, fieldOverrideReason

	if (!PFieldBoosted || GlitterKey = "none" || GatherFieldBoostedStart <= 0)
		return 0
	if !(fieldOverrideReason = "None" || fieldOverrideReason = "Boost")
		return 0
	leaseAge := nowUnix() - GatherFieldBoostedStart
	return (leaseAge >= 840 && leaseAge < 900)
}

nm_HandleBoostLeaseGlitter(fieldName, sourceLabel := ""){
	global GlitterKey, LastGlitter, GatherFieldBoostedStart, PFieldBoostExtend, fieldOverrideReason, BoostLeaseNearDiscordNotice, BoostLeaseGlitterUsed

	if (BoostLeaseGlitterUsed || !nm_ShouldUseBoostLeaseForMondo())
		return 0
	BoostLeaseGlitterUsed := 1
	PFieldBoostExtend := 1
	LastGlitter := nowUnix()
	IniWrite LastGlitter, "settings\nm_config.ini", "Boost", "LastGlitter"
	nm_SpamGlitterKey()
	nm_DebugGlitterPress((sourceLabel != "" ? sourceLabel : "Boost Lease"), fieldName)
	fieldOverrideReason := "Boost"
	BoostLeaseNearDiscordNotice := 0
	IniWrite fieldName, "settings\nm_config.ini", "Boost", "LastBoostedField"
	nm_ArmBoostLease(fieldName, 1, 0)
	nm_RunPendingStickerStackAfterExtend()
	if (sourceLabel != "")
		nm_setStatus("Boosted", sourceLabel)
	return 1
}

nm_toBooster(location){
	global LastBlueBoost, LastRedBoost, LastMountainBoost, LastCoconutDis, RecentFBoost, LastBlueBoostUse, ForceBlueBoosterInterrupt, GatherFieldBoostedStart, CurrentField, PreGlitterStart, PreGlitterField
	static blueBoosterFields:=["Pine Tree", "Bamboo", "Blue Flower", "Stump"], redBoosterFields:=["Rose", "Strawberry", "Mushroom", "Pepper"], mountainBoosterfields:=["Cactus", "Pumpkin", "Pineapple", "Spider", "Clover", "Dandelion", "Sunflower"], coconutBoosterfields:=["Coconut"]
	tadsync_RequestHiveStandby()
	if (location = "blue")
		ForceBlueBoosterInterrupt := 0

	Loop 2 {
		nm_Reset(0)
		nm_setStatus("Traveling", ((location="Mountain") ? "Mountain Top Booster" : StrTitle(location) " Field Booster") . ((A_Index=2) ? " (Attempt 2)" : ""))
		(location="coconut") ? (nm_gotoCollect("coconutdis")) : (nm_gotoBooster(location))
		if (nm_imgSearch("e_button.png",30,"high")[1] = 0) {
			sendinput "{" SC_E " down}"
			Sleep 100
			sendinput "{" SC_E " up}"
			Sleep 1000
			If (location = "coconut")
				LastCoconutDis:=nowUnix(), IniWrite(LastCoconutDis, "settings\nm_config.ini", "Collect", "LastCoconutDis")
			else
				Last%location%Boost:=nowUnix(), IniWrite(Last%location%Boost, "settings\nm_config.ini", "Collect", "Last" location "Boost")
			if (location = "blue") {
				LastBlueBoostUse := nowUnix()
				IniWrite LastBlueBoostUse, "settings\nm_config.ini", "Boost", "LastBlueBoostUse"
				nm_ClearPreGlitterState()
				nm_ClearBoostLeaseState()
				GatherFieldBoostedStart := LastBlueBoostUse
				IniWrite CurrentField, "settings\nm_config.ini", "Boost", "LastBoostedField"
				IniWrite GatherFieldBoostedStart, "settings\nm_config.ini", "Boost", "LastBoostedTime"
			}
			
			nm_createWalk((location = "mountain") ? nm_Walk(8, LeftKey) : (location = "red") ? nm_Walk(8, BackKey) : nm_Walk(8, RightKey))
			KeyWait "F14", "D T5 L"
			KeyWait "F14", "T10 L"
			nm_endWalk()
			if location = "red"
				nm_Move(2000*round(18/MoveSpeedNum, 3), FwdKey, RightKey) ; red needs additional steps to avoid the leaderboard area
			Loop 10 {
				for k,v in %location%BoosterFields {
									if nm_fieldBoostCheck(v, 0)
				{
					nm_setStatus("Boosted", v), RecentFBoost := v, tadsync_LogBoosterDetected(location, v)
					boostDetectedAt := nowUnix()
					nm_ClearBoostLeaseState()
					GatherFieldBoostedStart := boostDetectedAt
					IniWrite(v, "settings\nm_config.ini", "Boost", "LastBoostedField")
					IniWrite(boostDetectedAt, "settings\nm_config.ini", "Boost", "LastBoostedTime")
			if (location = "blue" && (v = "Pine Tree" || v = "Blue Flower" || v = "Bamboo"))
				nm_IncrementStat(StrReplace(v, " "))
					break 2
				}

				}
				
				sleep 200
				If A_Index = 10 {
					nm_setStatus("Failed", "Could not find field boost!")
					return 0
				}
			} 
			return 1
		}
		else if (A_Index = 2)
		{
			If (location = "coconut") {
				LastCoconutDis:=nowUnix()-7200
				IniWrite LastCoconutDis, "settings\nm_config.ini", "Collect", "LastCoconutDis"
			} else {
				Last%location%Boost := (location = "blue") ? nowUnix() - 900 : nowUnix() - 3600
				IniWrite Last%location%Boost, "settings\nm_config.ini", "Collect", "Last" location "Boost"
				if (location = "blue") {
					LastBlueBoostUse := nowUnix() - 2700
					IniWrite LastBlueBoostUse, "settings\nm_config.ini", "Boost", "LastBlueBoostUse"
				}
			}
		}
	}
	return 0
}

;;;;;;;;; START AFB
nm_AutoFieldBoost(fieldName){
	global FieldBooster, AFBrollingDice, AFBuseGlitter, AFBuseBooster, serverStart, AutoFieldBoostActive
		, FieldLastBoosted, FieldLastBoostedBy, FieldBoostStacks, AutoFieldBoostRefresh, AFBHoursLimitEnable
		, AFBHoursLimit, AFBFieldEnable, AFBDiceEnable, AFBGlitterEnable, MainGui, AFBGui
		, LastBlueBoost, LastRedBoost, LastMountainBoost

	if(not AutoFieldBoostActive)
		return
	if(AFBHoursLimitEnable && (nowUnix()-serverStart)>(AFBHoursLimit*60*60)){
		MainGui["AutoFieldBoostButton"].Text := "Auto Field Boost`n[OFF]"
		try AFBGui["AutoFieldBoostActive"].Value := 0
		IniWrite AutoFieldBoostActive := 0, "settings\nm_config.ini", "Boost", "AutoFieldBoostActive"
		return
	}

	if(not AFBrollingDice && ((nowUnix()-FieldLastBoosted)>(AutoFieldBoostRefresh*60) || (nowUnix()-FieldLastBoosted)<0)){ ;refresh period exceeded
		;check for field boost stack reset
		if((nowUnix()-FieldLastBoosted)>=(15*60)){ ;longer than 15 mins since last boost buff
			IniWrite FieldBoostStacks:=0, "settings\nm_config.ini", "Boost", "FieldBoostStacks"
			IniWrite FieldLastBoostedBy:="None", "settings\nm_config.ini", "Boost", "FieldLastBoostedBy"
		}
		;free booster first
		if(AFBFieldEnable){
			;determine which booster applies
			if((booster := FieldBooster[StrLower(fieldName)].booster)!="none") {
				boosterTimer := Last%booster%Boost
				if (nowUnix() - boosterTimer > 2700){
					AFBuseBooster:=1
				}
			}
		}
		;dice next
		if(AFBDiceEnable && not AFBrollingDice && (FieldLastBoostedBy="none" || FieldLastBoostedBy="glitter" || FieldLastBoostedBy="bbooster" || FieldLastBoostedBy="rbooster" || FieldLastBoostedBy="mbooster"
			|| (FieldLastBoostedBy="dice" && not AFBGlitterEnable))) {
			AFBrollingDice:=1
			nm_setStatus(0, "Boosting Field: Dice")
		}
		;glitter next
		if(AFBGlitterEnable && not AFBrollingDice && (FieldLastBoostedBy="none" || FieldLastBoostedBy="dice" || FieldLastBoostedBy="bbooster" || FieldLastBoostedBy="rbooster" || FieldLastBoostedBy="mbooster")) {
			nm_setStatus(0, "Boosting Field: Glitter")
			AFBuseGlitter:=1
		}

	} else { ;refresh period NOT exceeded
		return
	}
}
nm_fieldBoostCheck(fieldName, variant:=0, timeLeft?){
	global AutoFieldBoostActive
	static isWind(c) => ((((c) & 0x00FF0000 >= 0x00a60000) && ((c) & 0x00FF0000 <= 0x00cf0000))
				&& (((c) & 0x0000FF00 >= 0x0000b200) && ((c) & 0x0000FF00 <= 0x0000db00))
				&& (((c) & 0x000000FF >= 0x000000b8) && ((c) & 0x000000FF <= 0x000000e1)))
	static isBooster(c) => ((((c) & 0x00FF0000 >= 0x00b80000) && ((c) & 0x00FF0000 <= 0x00e10000))
				&& (((c) & 0x0000FF00 >= 0x0000a400) && ((c) & 0x0000FF00 <= 0x0000cd00))
				&& (((c) & 0x000000FF >= 0x0000003a) && ((c) & 0x000000FF <= 0x00000063)))

	GetRobloxClientPos(hwnd:=GetRobloxHWND())
	offsetY := GetYOffset(hwnd)
	retryAttempts := 20
	while (retryAttempts--) {
		pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY + offsetY + 36 "|" windowWidth "|" 38)
		loop Floor(windowWidth/38) {
			ico := (A_Index - 1) * 38
			if !(Gdip_ImageSearch(pBMScreen, bitmaps["boost"][StrReplace(fieldName, " ") variant],,ico,,ico+38,,(variant=1 || variant=0) ? 35 : 50) = 1)
				continue
			p := Gdip_GetPixel(pBMScreen, ico, 37)
			if isWind(p)
				continue
			else if !isBooster(p) {
				Gdip_DisposeImage(pBMScreen)
				return 0
			}
			if !IsSet(timeLeft) {
				stacks := 1
				if !variant {
					try {
						if !DigitDetection.dll
							DigitDetection.init(A_ScriptDir "\..\lib\digit_detection32.dll")
						stacks := DigitDetection.ReadMultiplier(pBMScreen, ico, 12, 38, 26)
					}
					if !(stacks ~= "^[2-5]$")
						stacks := nm_OCRReadStack(pBMScreen, ico, 9, ico+38, 38)
				}
				Gdip_DisposeImage(pBMScreen)
				return (stacks ~= "^[2-5]$") ? Integer(stacks) : 1
			}
			if !isBooster(Gdip_GetPixel(pBMScreen, ico, 37)) {
				Sleep 15
				break
			}
			bottomY := high := 37, low := 0
			while (low < high) {
				mid := Floor((low + high) / 2)
				if isBooster(Gdip_GetPixel(pBMScreen, ico, mid))
					high := mid
				else
					low := mid + 1
			}
			Gdip_DisposeImage(pBMScreen)
			return Round((bottomY - low) / 38, 2)
		}
		Gdip_DisposeImage(pBMScreen)
	}
	if (AutoFieldBoostActive && fieldName = "Pine Tree") {
		for _, pineFallbackName in ["pine trees 1.png", "pine trees 2.png", "pine trees 3.png"] {
			if FileExist(A_WorkingDir "\nm_image_assets\" pineFallbackName) && (nm_imgSearch(pineFallbackName, (variant=1) ? 30 : 50, "low")[1] = 0)
			return IsSet(timeLeft) ? 1 : 1
		}
	}
	return 0
}
nm_isBoostChaserFieldEnabled(fieldName){
	global PineTreeBoosterCheck, BambooBoosterCheck, BlueFlowerBoosterCheck, StumpBoosterCheck
	global RoseBoosterCheck, StrawberryBoosterCheck, MushroomBoosterCheck, PepperBoosterCheck
	global CactusBoosterCheck, PumpkinBoosterCheck, PineappleBoosterCheck, SpiderBoosterCheck, CloverBoosterCheck, DandelionBoosterCheck, SunflowerBoosterCheck
	global CoconutBoosterCheck

	return (fieldName = "Pine Tree") ? PineTreeBoosterCheck
		: (fieldName = "Bamboo") ? BambooBoosterCheck
		: (fieldName = "Blue Flower") ? BlueFlowerBoosterCheck
		: (fieldName = "Stump") ? StumpBoosterCheck
		: (fieldName = "Rose") ? RoseBoosterCheck
		: (fieldName = "Strawberry") ? StrawberryBoosterCheck
		: (fieldName = "Mushroom") ? MushroomBoosterCheck
		: (fieldName = "Pepper") ? PepperBoosterCheck
		: (fieldName = "Cactus") ? CactusBoosterCheck
		: (fieldName = "Pumpkin") ? PumpkinBoosterCheck
		: (fieldName = "Pineapple") ? PineappleBoosterCheck
		: (fieldName = "Spider") ? SpiderBoosterCheck
		: (fieldName = "Clover") ? CloverBoosterCheck
		: (fieldName = "Dandelion") ? DandelionBoosterCheck
		: (fieldName = "Sunflower") ? SunflowerBoosterCheck
		: (fieldName = "Coconut") ? CoconutBoosterCheck
		: (fieldName = "Mountain Top") ? 1
		: 0
}
nm_fieldBoostBooster(){
	global CurrentField, FieldBooster, AFBuseBooster, FieldLastBoosted, FieldBoostStacks, FieldLastBoostedBy, FieldNextBoostedBy, AFBFieldEnable, AFBDiceEnable, AFBGlitterEnable, FieldBoostStacks
	if (!AFBuseBooster)
		return
	AFBuseBooster:=0
	nm_setStatus(0, "Boosting Field: Booster")
	booster := FieldBooster[StrLower(CurrentField)].booster
	if(booster="blue") {
		boosterName:="bbooster"
		nm_toBooster("blue")
	}
	else if(booster="red") {
		boosterName:="rbooster"
		nm_toBooster("red")
	}
	else if(booster="mountain") {
		boosterName:="mbooster"
		nm_toBooster("mountain")
	}
	Sleep 5000
	;check if gathering field was boosted
	if (nm_fieldBoostCheck(CurrentField, 1, 1) > 0.8) {
		stacks := nm_fieldBoostCheck(CurrentField) || 1
		nm_setStatus(0, "Field was Boosted: Booster")
		FieldLastBoosted:=nowUnix()
		nm_ArmBoostLease(CurrentField)
		FieldLastBoostedBy:=boosterName
		IniWrite FieldLastBoosted, "settings\nm_config.ini", "Boost", "FieldLastBoosted"
		IniWrite FieldLastBoostedBy, "settings\nm_config.ini", "Boost", "FieldLastBoostedBy"
		FieldBoostStacks := stacks
		IniWrite FieldBoostStacks, "settings\nm_config.ini", "Boost", "FieldBoostStacks"
	}
	;determine next boost item
	;is it dice?
	if(AFBDiceEnable && (FieldLastBoostedBy="bbooster" || FieldLastBoostedBy="rbooster" || FieldLastBoostedBy="mbooster"|| FieldLastBoostedBy="glitter" || (FieldLastBoostedBy="dice" && not AFBGlitterEnable))) {
		FieldNextBoostedBy:="dice"
		IniWrite FieldNextBoostedBy, "settings\nm_config.ini", "Boost", "FieldNextBoostedBy"
	}
	;is it glitter?
	else if(AFBGlitterEnable && (FieldLastBoostedBy="dice" || ((FieldLastBoostedBy="bbooster" || FieldLastBoostedBy="rbooster" || FieldLastBoostedBy="mbooster")|| not AFBDiceEnable) || (FieldLastBoostedBy="glitter" && not AFBDiceEnable))) {
		FieldNextBoostedBy:="glitter"
		IniWrite FieldNextBoostedBy, "settings\nm_config.ini", "Boost", "FieldNextBoostedBy"
	}
	;is it booster?
	else if(AFBFieldEnable && not AFBDiceEnable && not AFBGlitterEnable) {
		FieldNextBoostedBy:=boosterName
		IniWrite FieldNextBoostedBy, "settings\nm_config.ini", "Boost", "FieldNextBoostedBy"
	}
}
nm_fieldBoostDice(){
	global AFBrollingDice, AFBdiceUsed, AFBDiceLimit, AFBDiceLimitEnable, CurrentField, FieldBooster, boostTimer
		, FieldLastBoosted, FieldLastBoostedBy, FieldNextBoostedBy, FieldBoostStacks, AutoFieldBoostRefresh
		, AFBFieldEnable, AFBDiceEnable, AFBGlitterEnable, AFBDiceHotbar, MainGui, AFBGui, AutoFieldBoostActive
	if (hwnd := GetRobloxHWND()) {
		offsetY := GetYOffset(hwnd)
		GetRobloxClientPos(hwnd)
		pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY+36 "|400|120")
		ePrompt := (Gdip_ImageSearch(pBMScreen, bitmaps["e_button"], , , , , , 2, , 6) = 1)
		Gdip_DisposeImage(pBMScreen)
		if ePrompt
			return
	}
	if (nm_fieldBoostCheck(CurrentField, 1, 1) < 0.8) {
		send "{sc00" AFBDiceHotbar+1 "}"
		AFBdiceUsed:=AFBdiceUsed+1
		IniWrite AFBdiceUsed, "settings\nm_config.ini", "Boost", "AFBdiceUsed"
		if(AFBDiceLimitEnable && AFBdiceUsed >= AFBDiceLimit) {
			AFBrollingDice:=0
			try AFBGui["AFBDiceEnable"].Value := 0
			IniWrite AFBDiceEnable := 0, "settings\nm_config.ini", "Boost", "AFBDiceEnable"
		}
		if(not AFBGlitterEnable and not AFBDiceEnable){
			try AFBGui["AutoFieldBoostActive"].Value := 0
			MainGui["AutoFieldBoostButton"].Text := "Auto Field Boost`n[OFF]"
			IniWrite AutoFieldBoostActive := 0, "settings\nm_config.ini", "Boost", "AutoFieldBoostActive"
		}
	} else {
		AFBrollingDice:=0
		nm_setStatus(0, "Field was Boosted: Dice")
		FieldBoostStacks := nm_fieldBoostCheck(CurrentField) || 1
		FieldLastBoostedBy := "dice"
		IniWrite FieldLastBoostedBy, "settings\nm_config.ini", "Boost", "FieldLastBoostedBy"
		IniWrite FieldBoostStacks, "settings\nm_config.ini", "Boost", "FieldBoostStacks"
		FieldLastBoosted:=nowUnix()
		nm_ArmBoostLease(CurrentField)
		IniWrite FieldLastBoosted, "settings\nm_config.ini", "Boost", "FieldLastBoosted"
		;determine next boost item
		;is it booster?
		booster := FieldBooster[StrLower(CurrentField)].booster
		if(booster="blue") {
			boosterName:="bbooster"
			boostTimer := LastBlueBoost
		}
		else if(booster="red") {
			boosterName:="rbooster"
			boostTimer := LastRedBoost
		}
		else if(booster="mountain") {
			boosterName:="mbooster"
			boostTimer := LastMountainBoost
		}
		if(AFBFieldEnable && (nowUnix()-boostTimer)>(3600-AutoFieldBoostRefresh*60)) {
			FieldNextBoostedBy:=boosterName
			IniWrite FieldNextBoostedBy, "settings\nm_config.ini", "Boost", "FieldNextBoostedBy"
		}
		;is it glitter?
		else if(AFBGlitterEnable) {
			FieldNextBoostedBy:="glitter"
			IniWrite FieldNextBoostedBy, "settings\nm_config.ini", "Boost", "FieldNextBoostedBy"
		}
		;is it dice?
		else if(not AFBGlitterEnable) {
			FieldNextBoostedBy:="dice"
			IniWrite FieldNextBoostedBy, "settings\nm_config.ini", "Boost", "FieldNextBoostedBy"
		}
	}
}
nm_fieldBoostGlitter(){
	global AFBuseGlitter, AFBglitterUsed, CurrentField, FieldBooster, boostTimer, FieldLastBoosted, FieldLastBoostedBy, FieldNextBoostedBy, FieldBoostStacks
		, AutoFieldBoostRefresh, AFBFieldEnable, AFBDiceEnable, AFBGlitterEnable, AFBdiceHotbar, AFBGlitterHotbar, AFBGlitterLimit, AFBGlitterLimitEnable, AutoFieldBoostActive
	if(not AFBuseGlitter)
		return
	send "{sc00" AFBGlitterHotbar+1 "}"
	Sleep 2000
	;check if gathering field was boosted
	if (nm_fieldBoostCheck(CurrentField, 1, 1) > 0.8) {
		stacks := nm_fieldBoostCheck(CurrentField) || 1
		nm_setStatus(0, "Field was Boosted: Glitter")
		AFBglitterUsed:=AFBglitterUsed+1
		IniWrite AFBglitterUsed, "settings\nm_config.ini", "Boost", "AFBglitterUsed"
		if(AFBGlitterLimitEnable && AFBglitterUsed >= AFBglitterLimit) {
			try AFBGui["AFBGlitterEnable"].Value := 0
			IniWrite AFBGlitterEnable := 0, "settings\nm_config.ini", "Boost", "AFBGlitterEnable"
		}
		if(not AFBGlitterEnable and not AFBDiceEnable){
			try AFBGui["AutoFieldBoostActive"].Value := 0
			MainGui["AutoFieldBoostButton"].Text := "Auto Field Boost`n[OFF]"
			IniWrite AutoFieldBoostActive := 0, "settings\nm_config.ini", "Boost", "AutoFieldBoostActive"
		}
		AFBuseGlitter:=0
		FieldLastBoosted:=nowUnix()
		nm_ArmBoostLease(CurrentField)
		FieldLastBoostedBy:="glitter"
		IniWrite FieldLastBoosted, "settings\nm_config.ini", "Boost", "FieldLastBoosted"
		IniWrite FieldLastBoostedBy, "settings\nm_config.ini", "Boost", "FieldLastBoostedBy"
		FieldBoostStacks := stacks
		IniWrite FieldBoostStacks, "settings\nm_config.ini", "Boost", "FieldBoostStacks"
		;determine next boost item
		;is it booster?
		booster := FieldBooster[StrLower(CurrentField)].booster
		if(booster="blue") {
			boosterName:="bbooster"
			boostTimer := LastBlueBoost
		}
		else if(booster="red") {
			boosterName:="rbooster"
			boostTimer := LastRedBoost
		}
		else if(booster="mountain") {
			boosterName:="mbooster"
			boostTimer := LastMountainBoost
		}
		if(AFBFieldEnable && (nowUnix()-boostTimer)>(3600-AutoFieldBoostRefresh*60)) {
			FieldNextBoostedBy:=boosterName
			IniWrite FieldNextBoostedBy, "settings\nm_config.ini", "Boost", "FieldNextBoostedBy"
		}
		;is it dice?
		else if(AFBDiceEnable) {
			FieldNextBoostedBy:="dice"
			IniWrite FieldNextBoostedBy, "settings\nm_config.ini", "Boost", "FieldNextBoostedBy"
		}
		;is it glitter?
		else if(not AFBDiceEnable) {
			FieldNextBoostedBy:="glitter"
			IniWrite FieldNextBoostedBy, "settings\nm_config.ini", "Boost", "FieldNextBoostedBy"
		}

	}
}
;;;;;;;;; END AFB

;//todo: pending rewrite! health detection bugs, generally inefficient
nm_Bugrun(){
	global youDied, MoveMethod, MoveSpeedNum, currentWalk, objective, HiveBees, MonsterRespawnTime, DisableToolUse
		, QuestLadybugs, QuestRhinoBeetles, QuestSpider, QuestMantis, QuestScorpions, QuestWerewolf
		, BuckoRhinoBeetles, BuckoMantis, RileyLadybugs, RileyScorpions, RileyAll
		, GatherFieldBoostedStart, LastGlitter
		, MondoBuffCheck, PMondoGuid, LastGuid, MondoAction, LastMondoBuff
		, BugrunSpiderCheck, BugrunSpiderLoot, LastBugrunSpider
		, BugrunLadybugsCheck, BugrunLadybugsLoot, LastBugrunLadybugs
		, BugrunRhinoBeetlesCheck, BugrunRhinoBeetlesLoot, LastBugrunRhinoBeetles
		, BugrunMantisCheck, BugrunMantisLoot, LastBugrunMantis
		, BugrunWerewolfCheck, BugrunWerewolfLoot, LastBugrunWerewolf
		, BugrunScorpionsCheck, BugrunScorpionsLoot, LastBugrunScorpions
		, intialHealthCheck
		, CocoCrabCheck, LastCocoCrab
		, StumpSnailCheck, LastStumpSnail
		, CommandoCheck, LastCommando
		, TunnelBearCheck, TunnelBearBabyCheck
		, KingBeetleCheck, KingBeetleBabyCheck
		, LastTunnelBear, LastKingBeetle
		, InputSnailHealth, SnailTime
		, InputChickHealth, ChickTime
		, SprinklerType
		, TotalBossKills, SessionBossKills, TotalBugKills, SessionBugKills
		, KingBeetleAmuletMode, ShellAmuletMode

	;interrupts
	if (nm_NightInterrupt() || nm_MondoInterrupt() || nm_GatherBoostInterrupt() || nm_BeesmasInterrupt() || nm_MemoryMatchInterrupt())
		return

	nm_setShiftLock(0)
	bypass:=0
	MoveSpeedFactor := round(18/MoveSpeedNum, 2)
	if(((BugrunSpiderCheck || QuestSpider || RileyAll) && (nowUnix()-LastBugrunSpider)>floor(1830*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))) && HiveBees>=5){ ;30 minutes
		nm_updateAction("Bugrun")
		loop 1 {
			if nm_NightInterrupt()
				return
			;spider
			BugRunField:="Spider"
			success:=0
			while (not success){
				if(A_Index>=3)
					break
				wait:=min(20000, (50-HiveBees)*1000)
				nm_Reset(1, wait)
				nm_setStatus("Traveling", "Spider")
				nm_gotoField(BugRunField)
				found:=0
				Loop 20
				{
					spiderBug:=nm_HealthDetection()
					if(spiderBug.Length > 0)
					{
						found:= 1
						break
					}
					Sleep 150
				}
				if (found)
				{
					nm_setStatus("Attacking", "Spider")
					;Send "{" SC_1 "}"
					SendInput "{" RotUp " 4}"
					if(!DisableToolUse)
						Click "Down"
					r := 0
					Loop 30
					{ ;wait to kill
						if(A_Index=30)
							success:=1
						Loop 20
						{
							spiderDead:=nm_HealthDetection()
							if(spiderDead.Length > 0)
								Break
							if (A_Index=10)
							{
								SendInput "{" RotLeft " 2}"
								r := 1
							}
							SendInput "{" ZoomOut "}"
							Sleep 100
							if (A_Index=20)
							{
								success:=1
								break 2
							}
						}
						if(youDied)
							break
					}
					sendinput "{" RotDown " 4}" ((r = 1) ? "{" RotRight " 2}" : "")
					Sleep 500
					Click "Up"
					if nm_NightInterrupt()
						return
				}
			}
			LastBugrunSpider:=nowUnix()
			IniWrite LastBugrunSpider, "settings\nm_config.ini", "Collect", "LastBugrunSpider"
			TotalBugKills:=TotalBugKills+1
			SessionBugKills:=SessionBugKills+1
			PostSubmacroMessage("StatMonitor", 0x5555, 3, 1)
			IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
			IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
			if(BugrunSpiderLoot){
				if(!DisableToolUse)
					Click "Down"
				nm_setStatus("Looting", "Spider")
				movement :=
				(
				nm_Walk(3, RightKey) "
				loop 3 {
					" nm_Walk(9, FwdKey) "
					" nm_Walk(1.5, LeftKey) "
					" nm_Walk(9, BackKey) "
					" nm_Walk(1.5, LeftKey) "
				}
				" nm_Walk(6, BackKey)
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T60 L"
				nm_endWalk()
				Click "Up"
			}
			if nm_NightInterrupt()
				return
			;head to ladybugs?
			if((BugrunLadybugsCheck || QuestLadybugs || RileyLadybugs || RileyAll) && (nowUnix()-LastBugrunLadybugs)>floor(330*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))) {
				bypass:=1
				nm_setStatus("Traveling", "Ladybugs (Strawberry)")
				movement :=
				(
				((BugrunSpiderLoot=0) ? (nm_Walk(4.5, BackKey) "`r`n" nm_Walk(4.5, LeftKey)) : "") "
				" nm_Walk(30, LeftKey)
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T60 L"
				nm_endWalk()
				SendInput "{" RotLeft " 2}"
			} else {
				bypass:=0
			}
		}
	}
	;Ladybugs
	if((BugrunLadybugsCheck || QuestLadybugs || RileyLadybugs || RileyAll)  && (nowUnix()-LastBugrunLadybugs)>floor(330*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))){ ;5 minutes
		loop 1 {
			if nm_NightInterrupt()
				return
			if(HiveBees>=5) {
				;strawberry
				BugRunField:="strawberry"
				success:=0
				while (not success){
					if(A_Index>=3)
						break
					if(not bypass){
						wait:=min(5000, (50-HiveBees)*1000)
						nm_Reset(1,wait)
						nm_setStatus("Traveling", "Ladybugs (Strawberry)")
						nm_gotoField(BugRunField)
						Sleep 1000
					}
					bypass:=0
					;(+) new detection
					found:=0
					loop 20
					{
						strawBug:=nm_HealthDetection()
						if(strawBug.Length > 0)
						{
							found:= 1
							break
						}
						Sleep 150
					}
					if (found)
					{
						nm_setStatus("Attacking", "Ladybugs (Strawberry)")
						SendInput "{" RotUp " 4}"
						;Send "{" SC_1 "}"
						if(!DisableToolUse)
							Click "Down"
						r := 0
						loop 10
						{ ;wait to kill
							if(A_Index=10)
								success:=1
							Loop 10
							{
								ladybugDead:=nm_HealthDetection()
								if(ladybugDead.Length > 0)
									Break
								if (A_Index=5)
								{
									SendInput "{" RotLeft " 2}"
									r := 1
								}
								Sleep 100
								SendInput "{" ZoomOut "}"
								if (A_Index=10)
								{
									success:=1
									break 2
								}
							}
							if(youDied)
								break
						}
						sendinput "{" RotDown " 4}" ((r = 1) ? "{" RotRight " 2}" : "")
						Sleep 500
						Click "Up"
						if nm_NightInterrupt()
							return
					}
				}
				TotalBugKills:=TotalBugKills+2
				SessionBugKills:=SessionBugKills+2
				PostSubmacroMessage("StatMonitor", 0x5555, 3, 2)
				IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
				IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
				if(BugrunLadybugsLoot){
					if(!DisableToolUse)
						Click "Down"
					nm_setStatus("Looting", "Ladybugs (Strawberry)")
					movement :=
					(
					nm_Walk(2, BackKey) "
					" nm_Walk(8, RightKey, BackKey) "
					loop 2 {
						" nm_Walk(14, FwdKey) "
						" nm_Walk(1.5, LeftKey) "
						" nm_Walk(14, BackKey) "
						" nm_Walk(1.5, LeftKey) "
					}
					" nm_Walk(14, FwdKey)
					)
					nm_createWalk(movement)
					KeyWait "F14", "D T5 L"
					KeyWait "F14", "T60 L"
					nm_endWalk()
					Click "Up"
				}
				if nm_NightInterrupt()
					return
				;mushroom
				BugRunField:="mushroom"
				success:=0
				bypass:=1
				nm_setStatus("Traveling", "Ladybugs (Mushroom)")
				movement :=
				(
				nm_Walk(12, LeftKey) "
				" nm_Walk(16, BackKey) "
				" nm_Walk(16, BackKey, LeftKey)
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T60 L"
				nm_endWalk()
			} else { ;HiveBees<5
				success:=0
				bypass:=0
			}
			BugRunField:="mushroom"
			while (not success){
				if(A_Index>=3)
					break
				if(not bypass){
					wait:=min(5000, (50-HiveBees)*1000)
					nm_Reset(1, wait)
					nm_setStatus("Traveling", "Ladybugs (Mushroom)")
					nm_gotoField(BugRunField)
					SendInput "{" RotLeft " 2}"
				}
				bypass:=0
				found:=0
				loop 20
				{
					mushBug:=nm_HealthDetection()
					if(mushBug.Length > 0)
					{
						found:= 1
						break
					}
					Sleep 150
				}
				if(found)
				{
					nm_setStatus("Attacking", "Ladybugs (Mushroom)")
					;Send "{" SC_1 "}"
					SendInput "{" RotUp " 4}"
					if(!DisableToolUse)
						Click "Down"
					r := 0
					loop 10 { ;wait to kill
						if(A_Index=10)
							success:=1
						Loop 20
						{
							ladybugDead:=nm_HealthDetection()
							if(ladybugDead.Length > 0)
								Break
							if (A_Index=10)
							{
								SendInput "{" RotLeft " 2}"
								r := 1
							}
							Sleep 100
							SendInput "{" ZoomOut "}"
							if (A_Index=20)
							{
								success:=1
								break 2
							}
						}
						if(youDied)
							break
					}
					sendinput "{" RotDown " 4}" ((r = 1) ? "{" RotRight " 2}" : "")
					Sleep 500
					Click "Up"
					if nm_NightInterrupt()
						return
				}
			}
			TotalBugKills:=TotalBugKills+1
			SessionBugKills:=SessionBugKills+1
			PostSubmacroMessage("StatMonitor", 0x5555, 3, 1)
			IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
			IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
			if(BugrunLadybugsLoot){
				if(!DisableToolUse)
					Click "Down"
				nm_setStatus("Looting", "Ladybugs (Mushroom)")
				movement :=
				(
				nm_Walk(5, RightKey, BackKey) "
				" nm_Walk(2, RightKey)
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T20 L"
				nm_endWalk()
				nm_loot(9, 4, "left", 1)
				Click "Up"
			}
		}
	}
	if nm_NightInterrupt()
		return
	nm_Mondo()
	;Ladybugs and/or Rhino Beetles
	if(((BugrunLadybugsCheck || QuestLadybugs || RileyLadybugs || RileyAll) && (nowUnix()-LastBugrunLadybugs)>floor(330*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01)))
		|| ((BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles || RileyAll)  && (nowUnix()-LastBugrunRhinoBeetles)>floor(330*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01)))){ ;5 minutes
		loop 1 {
			if nm_NightInterrupt()
				return
			;clover
			success:=0
			bypass:=0
			BugRunField:="clover"
			while (not success){
				if(A_Index>=3)
					break
				if(not bypass){
					wait:=min(10000, (50-HiveBees)*1000)
					nm_Reset(1, wait)
					if((BugrunLadybugsCheck || QuestLadybugs || RileyLadybugs || RileyAll) && not (BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles)){
						nm_setStatus("Traveling", "Ladybugs (Clover)")
					}
					else if(not (BugrunLadybugsCheck || QuestLadybugs || RileyLadybugs) && (BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles || RileyAll)){
						nm_setStatus("Traveling", "Rhino Beetles (Clover)")
					}
					else if((BugrunLadybugsCheck || QuestLadybugs || RileyLadybugs || RileyAll) && (BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles || RileyAll)){
						nm_setStatus("Traveling", "Ladybugs / Rhino Beetles (Clover)")
					}
					nm_gotoField(BugRunField)
				}
				bypass:=0
				found:=0
				loop 20
				{
					cloverBug:=nm_HealthDetection()
					if(cloverBug.Length > 0)
					{
						found:= 1
						break
					}
					Sleep 150
				}
				if (found)
				{
					nm_setStatus("Attacking")
					;Send "{" SC_1 "}"
					SendInput "{" RotUp " 4}"
					if(!DisableToolUse)
						Click "Down"
					loop 10 { ;wait to kill
						if(A_Index=10)
							success:=1
						Loop 10
						{
							cloverDead:=nm_HealthDetection()
							if(cloverDead.Length > 0)
								Break
							else if (A_Index=10)
							{
								success:=1
								break 2
							}
							Sleep 250
						}
						if(youDied)
							break
					}
					SendInput "{" RotDown " 4}"
					click "up"
					if nm_NightInterrupt()
						return
				}

			}
			;done with ladybugs
			LastBugrunLadybugs:=nowUnix()
			IniWrite LastBugrunLadybugs, "settings\nm_config.ini", "Collect", "LastBugrunLadybugs"
			TotalBugKills:=TotalBugKills+2
			SessionBugKills:=SessionBugKills+2
			PostSubmacroMessage("StatMonitor", 0x5555, 3, 2)
			IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
			IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
			;loot
			if(((BugrunLadybugsCheck || QuestLadybugs || RileyLadybugs || RileyAll) && BugrunLadybugsLoot) || ((BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles || RileyAll) && BugrunRhinoBeetlesLoot)){
				if(!DisableToolUse)
					Click "Down"
				nm_setStatus("Looting")
				movement :=
				(
				nm_Walk(4, RightKey) "
				" nm_Walk(8, FwdKey) "
				" nm_Walk(1.5, LeftKey) "
				" nm_Walk(8, BackKey) "
				" nm_Walk(1.5, LeftKey) "
				" nm_Walk(8, FwdKey) "
				" nm_Walk(1.5, LeftKey) "
				" nm_Walk(16, BackKey) "
				loop 2 {
					" nm_Walk(1.5, LeftKey) "
					" nm_Walk(8, FwdKey) "
					" nm_Walk(1.5, LeftKey) "
					" nm_Walk(8, BackKey) "
				}"
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T60 L"
				nm_endWalk()
				Click "Up"
			}
		}
	}
	if nm_NightInterrupt()
		Return
	;Rhino Beetles
	if((BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles || RileyAll) && (nowUnix()-LastBugrunRhinoBeetles)>floor(330*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))){ ;5 minutes
		loop 1 {
			if nm_NightInterrupt()
				return
			;blue flower
			success:=0
			if (BugRunField="clover") {
				Sleep 5000
				BugRunField:="blue flower"
				nm_setStatus("Traveling", "Rhino Beetles (Blue Flower)")
				movement :=
				(
				nm_Walk(22, BackKey) '
				send "{' RotLeft ' 2}"
				' nm_Walk(10, BackKey)
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T30 L"
				nm_endWalk()
			}
			else {
				BugRunField:="blue flower"
				wait:=min(5000, (50-HiveBees)*1000)
				nm_Reset(1,wait)
				nm_setStatus("Traveling", "Rhino Beetles (Blue Flower)")
				nm_gotoField(BugRunField)
			}
			while (not success){
				if(A_Index>=3)
					break
				found:=0
				loop 20
				{
					blufBug:=nm_HealthDetection()
					if(blufBug.Length > 0)
					{
						found:= 1
						break
					}
					Sleep 150
				}
				if (found)
				{
					nm_setStatus("Attacking")
					;Send "{" SC_1 "}"
					SendInput "{" RotUp " 4}"
					if(!DisableToolUse)
						Click "Down"
					r := 0
					loop 12 { ;wait to kill
						if(A_Index=12)
							success:=1
						Loop 20
						{
							blufDead:=nm_HealthDetection()
							if(blufDead.Length > 0)
								Break
							if (A_Index=10)
							{
								SendInput "{" RotLeft " 2}"
								r := 1
							}
							Sleep 100
							SendInput "{" ZoomOut "}"
							if (A_Index=20)
							{
								success:=1
								break 2
							}
						}
						if(youDied)
							break
					}
					sendinput "{" RotDown " 4}" ((r = 1) ? "{" RotRight " 2}" : "")
					Sleep 500
					Click "Up"
					if nm_NightInterrupt()
						return
				}
			}
			;done with Rhino Beetles if Hive has less than 5 bees
			if(HiveBees<5){
				LastBugrunRhinoBeetles:=nowUnix()
				IniWrite LastBugrunRhinoBeetles, "settings\nm_config.ini", "Collect", "LastBugrunRhinoBeetles"
			}
			TotalBugKills:=TotalBugKills+1
			SessionBugKills:=SessionBugKills+1
			PostSubmacroMessage("StatMonitor", 0x5555, 3, 1)
			IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
			IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
			;loot
			if(BugrunRhinoBeetlesLoot){
				if(!DisableToolUse)
					Click "Down"
				nm_setStatus("Looting")
				movement :=
				(
				nm_Walk(2, BackKey) "
				" nm_Walk(5, RightKey, BackKey)
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T30 L"
				nm_endWalk()
				nm_loot(8, 3, "left", 1)
				Click "Up"
			}
			if(HiveBees>=5) {
				;bamboo
				BugRunField:="bamboo"
				success:=0
				bypass:=0
				while (not success){
					if(A_Index>=3)
						break
					if(not bypass){
						wait:=min(10000, (50-HiveBees)*1000)
						nm_Reset(1, wait)
						nm_setStatus("Traveling", "Rhino Beetles (Bamboo)")
						nm_gotoField(BugRunField)
					}
					bypass:=0
					found:=0
					loop 20
					{
						bambBug:=nm_HealthDetection()
						if(bambBug.Length > 0)
						{
							found:= 1
							break
						}
						Sleep 150
					}
					if (found)
					{
						nm_setStatus("Attacking")
						;Send "{" SC_1 "}"
						SendInput "{" RotUp " 4}"
						if(!DisableToolUse)
							Click "Down"
						r := 0
						loop 15 { ;wait to kill
							if(A_Index=15)
								success:=1
							Loop 20
							{
								bambDead:=nm_HealthDetection()
								if(bambDead.Length > 0)
									Break
								if (A_Index=10)
								{
									SendInput "{" RotLeft " 2}"
									r := 1
								}
								Sleep 100
								SendInput "{" ZoomOut "}"
								if (A_Index=20)
								{
									success:=1
									break 2
								}
							}
							if(youDied)
								break
						}
						sendinput "{" RotDown " 4}" ((r = 1) ? "{" RotRight " 2}" : "")
						Sleep 500
						Click "Up"
						if nm_NightInterrupt()
							return
					}
				}
				;done with Rhino Beetles if Hive has less than 10 bees
				if(HiveBees<10){
					LastBugrunRhinoBeetles:=nowUnix()
					IniWrite LastBugrunRhinoBeetles, "settings\nm_config.ini", "Collect", "LastBugrunRhinoBeetles"
				}
				TotalBugKills:=TotalBugKills+2
				SessionBugKills:=SessionBugKills+2
				PostSubmacroMessage("StatMonitor", 0x5555, 3, 2)
				IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
				IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
				;loot
				if(BugrunRhinoBeetlesLoot){
					if(!DisableToolUse)
						Click "Down"
					nm_setStatus("Looting")
					movement :=
					(
					nm_Walk(9, BackKey) "
					" nm_Walk(1.5, RightKey) "
					loop 2 {
						" nm_Walk(18, FwdKey) "
						" nm_Walk(1.5, LeftKey) "
						" nm_Walk(18, BackKey) "
						" nm_Walk(1.5, LeftKey) "
					}
					" nm_Walk(18, FwdKey)
					)
					nm_createWalk(movement)
					KeyWait "F14", "D T5 L"
					KeyWait "F14", "T60 L"
					nm_endWalk()
					Click "Up"
				}
			}
		}
	}
	if nm_NightInterrupt()
		Return
	;Rhino Beetles and/or Mantis
	if(((BugrunMantisCheck || QuestMantis || BuckoMantis || RileyAll) && (nowUnix()-LastBugrunMantis)>floor(1230*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01)))
		|| ((BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles || RileyAll)  && (nowUnix()-LastBugrunRhinoBeetles)>floor(330*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01)))){ ;5 min Rhino 20min Mantis
		if(HiveBees>=10) {
			;pineapple
			BugRunField:="pineapple"
			if((BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles || RileyAll) && MoveMethod="walk") {
				success:=0
				bypass:=1
				;walk from bamboo to pineapple
				if((BugrunMantisCheck || QuestMantis || BuckoMantis || RileyAll) && not (BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles)){
					nm_setStatus("Traveling", "Mantis (Pineapple)")
				}
				else if(not (BugrunMantisCheck || QuestMantis || BuckoMantis) && (BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles || RileyAll)){
					nm_setStatus("Traveling", "Rhino Beetles (Pineapple)")
				}
				else if((BugrunMantisCheck || QuestMantis || BuckoMantis || RileyAll) && (BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles || RileyAll)){
					nm_setStatus("Traveling", "Rhino Beetles / Mantis (Pineapple)")
				}
				if(BugrunRhinoBeetlesLoot){
					nm_Move(1000*MoveSpeedFactor, FwdKey, RightKey)
					nm_Move(8500*MoveSpeedFactor, FwdKey)
					nm_Move(2500*MoveSpeedFactor, LeftKey)
					nm_Move(5500*MoveSpeedFactor, RightKey)
				} else {
					nm_Move(8000*MoveSpeedFactor, FwdKey)
					nm_Move(4000*MoveSpeedFactor, RightKey)
				}
				PrevKeyDelay := A_KeyDelay
				SetKeyDelay 5
				Send "{" FwdKey " down}"
				DllCall("Sleep","UInt",200)
				Send "{" SC_Space " down}"
				DllCall("Sleep","UInt",100)
				Send "{" SC_Space " up}"
				DllCall("Sleep","UInt",800)
				Send "{" FwdKey " up}"
				SendInput "{" RotLeft " 2}"
				SetKeyDelay PrevKeyDelay
				nm_Move(14000*MoveSpeedFactor, FwdKey)
			} else {
				success:=0
				bypass:=0
			}
			;start pineapple
			while (not success){
				if(A_Index>=3)
					break
				if(not bypass){
					wait:=min(20000, (50-HiveBees)*1000)
					nm_Reset(1, wait)
					if((BugrunMantisCheck || QuestMantis || BuckoMantis || RileyAll) && not (BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles)){
						nm_setStatus("Traveling", "Mantis (Pineapple)")
					}
					else if(not (BugrunMantisCheck || QuestMantis || BuckoMantis) && (BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles || RileyAll)){
						nm_setStatus("Traveling", "Rhino Beetles (Pineapple)")
					}
					else if((BugrunMantisCheck || QuestMantis || BuckoMantis || RileyAll) && (BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles || RileyAll)){
						nm_setStatus("Traveling", "Rhino Beetles / Mantis (Pineapple)")
					}
					nm_gotoField(BugRunField)
				}
				bypass:=0
				found:=0
				loop 20
				{
					pineappleBug:=nm_HealthDetection()
					if(pineappleBug.Length > 0)
					{
						found:= 1
						break
					}
					Sleep 150
				}
				if (found)
				{
					nm_setStatus("Attacking")
					;Send "{" SC_1 "}"
					SendInput "{" RotUp " 4}"
					if(!DisableToolUse)
						Click "Down"
					;disableDayOrNight:=1
					r := 0
					loop 20 { ;wait to kill
						if(A_Index=20)
							success:=1
						Loop 20
						{
							pineappleDead:=nm_HealthDetection()
							if(pineappleDead.Length > 0)
								Break
							if (A_Index=10)
							{
								SendInput "{" RotLeft " 2}"
								r := 1
							}
							Sleep 100
							SendInput "{" ZoomOut "}"
							if (A_Index=20)
							{
								success:=1
								break 2
							}
						}
						if(youDied)
							break
						Sleep 250
					}
					sendinput "{" RotDown " 4}" ((r = 1) ? "{" RotRight " 2}" : "")
					Sleep 500
					Click "Up"
					;disableDayOrNight:=0
					if nm_NightInterrupt()
						return
				}
			}
			;done with Rhino Beetles
			LastBugrunRhinoBeetles:=nowUnix()
			IniWrite LastBugrunRhinoBeetles, "settings\nm_config.ini", "Collect", "LastBugrunRhinoBeetles"
			;done with Mantis if Hive is smaller than 15 bees
			if((BugrunMantisCheck || QuestMantis || BuckoMantis || RileyAll) && HiveBees<15){
				LastBugrunMantis:=nowUnix()
				IniWrite LastBugrunMantis, "settings\nm_config.ini", "Collect", "LastBugrunMantis"
			}
			TotalBugKills:=TotalBugKills+2
			SessionBugKills:=SessionBugKills+2
			PostSubmacroMessage("StatMonitor", 0x5555, 3, 2)
			IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
			IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
			;loot
			if(((BugrunMantisCheck || QuestMantis || BuckoMantis || RileyAll) && BugrunMantisLoot) || ((BugrunRhinoBeetlesCheck || QuestRhinoBeetles || BuckoRhinoBeetles) && BugrunRhinoBeetlesLoot || RileyAll)){
				if(!DisableToolUse)
					Click "Down"
				nm_setStatus("Looting")
				nm_Move(1000*MoveSpeedFactor, BackKey, RightKey)
				nm_loot(13.5, 5, "left")
				Click "Up"
			}
		}
	}
	if nm_NightInterrupt()
		Return
	if(HiveBees>=15) {
		nm_Mondo()
		;werewolf
		if((BugrunWerewolfCheck || QuestWerewolf || RileyAll)  && (nowUnix()-LastBugrunWerewolf)>floor(3630*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))){ ;60 minutes
			loop 1 {
				if nm_NightInterrupt()
					return
				;pumpkin
				BugRunField:="pumpkin"
				success:=0
				bypass:=0
				i:=0
				while (not success){
					if(A_Index>=3)
						break
					wait:=min(20000, (50-HiveBees)*1000)
					nm_Reset(1, wait)
					nm_setStatus("Traveling", "Werewolf (Pumpkin)")
					nm_gotoField(BugRunField)
					found:=0
					loop 20
					{
						wereBug:=nm_HealthDetection()
						if(wereBug.Length > 0)
						{
							found:= 1
							break
						}
						Sleep 150
					}
					if (found)
					{
						nm_setStatus("Attacking", "Werewolf (Pumpkin)")
						;Send "{" SC_1 "}"
						SendInput "{" RotUp " 4}"
						if(!DisableToolUse)
							Click "Down"
						loop 25 { ;wait to kill
							i:=A_Index
							if(mod(A_Index,4)=1){
								nm_Move(1500*MoveSpeedFactor, FwdKey)
								loop 5
								{
									wereDead:=nm_HealthDetection()
									if(wereDead.Length > 0)
									{
										Break
									}
									if (A_Index=5)
									{
										Success:=1
										Break 2
									}
									SendInput "{" ZoomOut "}"
									Sleep 250
								}
							} else if(mod(A_Index,4)=2){
								nm_Move(1500*MoveSpeedFactor, LeftKey)
								loop 5
								{
									wereDead:=nm_HealthDetection()
									if(wereDead.Length > 0)
									{
										Break
									}
									if (A_Index=5)
									{
										Success:=1
										Break 2
									}
									SendInput "{" ZoomOut "}"
									Sleep 250
								}
							} else if(mod(A_Index,4)=3){
								nm_Move(1500*MoveSpeedFactor, BackKey)
								loop 5
								{
									wereDead:=nm_HealthDetection()
									if(wereDead.Length > 0)
									{
										Break
									}
									if (A_Index=5)
									{
										Success:=1
										Break 2
									}
									SendInput "{" ZoomOut "}"
									Sleep 250
								}
							} else if(mod(A_Index,4)=0){
								nm_Move(1500*MoveSpeedFactor, RightKey)
								loop 5
								{
									wereDead:=nm_HealthDetection()
									if(wereDead.Length > 0)
									{
										Break
									}
									if (A_Index=5)
									{
										Success:=1
										Break 2
									}
									SendInput "{" ZoomOut "}"
									Sleep 250
								}
							}
							if(A_Index=25)
								success:=1
							if(youDied)
								break
						}
						SendInput "{" RotDown " 4}"
						Sleep 500
						Click "Up"
						if nm_NightInterrupt()
							return
					}
				}
				LastBugrunWerewolf:=nowUnix()
				IniWrite LastBugrunWerewolf, "settings\nm_config.ini", "Collect", "LastBugrunWerewolf"
				TotalBugKills:=TotalBugKills+1
				SessionBugKills:=SessionBugKills+1
				PostSubmacroMessage("StatMonitor", 0x5555, 3, 1)
				IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
				IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
				if(BugrunWerewolfLoot){
					if(!DisableToolUse)
						Click "Down"
					nm_setStatus("Looting", "Werewolf (Pumpkin)")
					movement :=
					(
					(((Mod(i, 4) = 1) || (Mod(i, 4) = 2)) ? nm_Walk(4.5, BackKey) : nm_Walk(4.5, FwdKey)) "
					" (((Mod(i, 4) = 0) || (Mod(i, 4) = 1)) ? nm_Walk(4.5, LeftKey) : nm_Walk(4.5, RightKey)) "
					" nm_Walk(4, BackKey) "
					" nm_Walk(6, BackKey, LeftKey) "
					loop 4 {
						" nm_Walk(14, FwdKey) "
						" nm_Walk(1.5, RightKey) "
						" nm_Walk(14, BackKey) "
						" nm_Walk(1.5, RightKey) "
					}
					" nm_Walk(14, FwdKey)
					)
					nm_createWalk(movement)
					KeyWait "F14", "D T5 L"
					KeyWait "F14", "T60 L"
					nm_endWalk()
					Click "Up"
				}
			}
		}
		if nm_NightInterrupt()
			Return
		;mantis
		if((BugrunMantisCheck || QuestMantis || BuckoMantis || RileyAll) && (nowUnix()-LastBugrunMantis)>floor(1230*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))){ ;20 minutes
			loop 1 {
				if nm_NightInterrupt()
					return
				;pine tree
				BugRunField:="pine tree"
				;walk to pine tree from pumpkin if just killed werewolf
				if((BugrunWerewolfCheck || QuestWerewolf || RileyAll) && (nowUnix()-LastBugrunWerewolf)>floor(3630*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))){
					success:=0
					bypass:=1
					nm_setStatus("Traveling", "Mantis (Pine Tree)")
					nm_Move(1500*MoveSpeedFactor, FwdKey, LeftKey)
					nm_Move(6000*MoveSpeedFactor, LeftKey)
				} else {
					success:=0
					bypass:=0
				}
				while (not success){
					if(A_Index>=3)
						break
					if(not bypass){
						wait:=min(20000, (60-HiveBees)*1000)
						nm_Reset(1, wait)
						nm_setStatus("Traveling", "Mantis (Pine Tree)")
						nm_gotoField(BugRunField)
					}
					bypass:=0
					found:=0
					loop 20
					{
						pineBug:=nm_HealthDetection()
						if(pineBug.Length > 0)
						{
							found:= 1
							break
						}
						Sleep 200
					}
					if (found)
					{
						nm_setStatus("Attacking")
						;Send "{" SC_1 "}"
						SendInput "{" RotUp " 4}"
						if(!DisableToolUse)
							Click "Down"
						r := 0
						loop 20 { ;wait to kill
							if(A_Index=20)
								success:=1
							Loop 10
							{
								pineDead:=nm_HealthDetection()
								if(pineDead.Length > 0)
									Break
								if (A_Index=5)
								{
									SendInput "{" RotLeft " 2}"
									r := 1
								}
								Sleep 100
								SendInput "{" ZoomOut "}"
								if (A_Index=10)
								{
									success:=1
									break 2
								}
							}
							if(youDied)
								break
						}
						sendinput "{" RotDown " 4}" ((r = 1) ? "{" RotRight " 2}" : "")
						Sleep 500
						Click "Up"
						if nm_NightInterrupt()
							return
					}
				}
				;done with Mantis
				LastBugrunMantis:=nowUnix()
				IniWrite LastBugrunMantis, "settings\nm_config.ini", "Collect", "LastBugrunMantis"
				TotalBugKills:=TotalBugKills+2
				SessionBugKills:=SessionBugKills+2
				PostSubmacroMessage("StatMonitor", 0x5555, 3, 2)
				IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
				IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
				;loot
				if(BugrunMantisLoot){
					if(!DisableToolUse)
						Click "Down"
					nm_setStatus("Looting")
					movement :=
					(
					nm_Walk(10, BackKey) "
					" nm_Walk(1.5, LeftKey) "
					loop 3 {
						" nm_Walk(10, FwdKey) "
						" nm_Walk(1.5, LeftKey) "
						" nm_Walk(10, BackKey) "
						" nm_Walk(1.5, LeftKey) "
					}
					" nm_Walk(20, FwdKey) "
					" nm_Walk(1.5, RightKey) "
					" nm_Walk(10, BackKey) "
					loop 3 {
						" nm_Walk(1.5, RightKey) "
						" nm_Walk(10, FwdKey) "
						" nm_Walk(1.5, RightKey) "
						" nm_Walk(10, BackKey) "
					}"
					)
					nm_createWalk(movement)
					KeyWait "F14", "D T5 L"
					KeyWait "F14", "T90 L"
					nm_endWalk()
					Click "Up"
				}
			}
		}
		if nm_NightInterrupt()
			return
		;scorpions
		if((BugrunScorpionsCheck || QuestScorpions || RileyScorpions || RileyAll)  && (nowUnix()-LastBugrunScorpions)>floor(1230*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))){ ;20 minutes
			loop 1 {
				if nm_NightInterrupt()
					return
				;rose
				BugRunField:="rose"
				;walk to rose from pine tree if just killed mantis
				if((BugrunMantisCheck || QuestMantis || BuckoMantis || RileyAll) && (nowUnix()-LastBugrunMantis)>floor(1230*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01)) && MoveMethod="walk"){
					success:=0
					bypass:=1
					nm_setStatus("Traveling", "Scorpions (Rose)")
					loop 4 {
						Send "{" RotLeft "}"
					}
					nm_Move(4000*MoveSpeedFactor, RightKey)
					nm_Move(2000*MoveSpeedFactor, LeftKey)
					nm_Move(17500*MoveSpeedFactor, FwdKey)
					loop 2 {
						Send "{" RotRight "}"
					}
				} else {
					success:=0
					bypass:=0
				}
				i:=0
				while (not success){
					if(A_Index>=3)
						break
					if(not bypass){
						wait:=min(20000, (60-HiveBees)*1000)
						nm_Reset(1, wait)
						nm_setStatus("Traveling", "Scorpions (Rose)")
						nm_gotoField(BugRunField)
						nm_Move(1000*MoveSpeedFactor, BackKey)
						nm_Move(1500*MoveSpeedFactor, RightKey)
					}
					bypass:=0
					found:=0
					loop 20
					{
						roseBug:=nm_HealthDetection()
						if(roseBug.Length > 0)
						{
							found:= 1
							break
						}
						Sleep 150
					}
					if (found)
					{
						nm_setStatus("Attacking")
						SendInput "{" RotUp " 4}"
						SendInput "{" RotLeft " 4}"
						;Send "{" SC_1 "}"
						if(!DisableToolUse)
							Click "Down"
						loop 17 { ;wait to kill
							i:=A_Index
							if(mod(A_Index,4)=1){
								nm_Move(1500*MoveSpeedFactor, BackKey)
								loop 5
								{
									roseDead:=nm_HealthDetection()
									if(roseDead.Length > 0)
									{
										Break
									}
									SendInput "{" ZoomOut "}"
									if (A_Index=5)
									{
										Success:=1
										Break 2
									}
									Sleep 250
								}
							} else if(mod(A_Index,4)=2){
								nm_Move(1500*MoveSpeedFactor, RightKey)
								loop 5
								{
									roseDead:=nm_HealthDetection()
									if(roseDead.Length > 0)
									{
										Break
									}
									if (A_Index=5)
									{
										Success:=1
										Break 2
									}
									Sleep 250
								}
							} else if(mod(A_Index,4)=3){
								nm_Move(1500*MoveSpeedFactor, FwdKey)
								loop 5
								{
									roseDead:=nm_HealthDetection()
									if(roseDead.Length > 0)
									{
										Break
									}
									SendInput "{" ZoomOut "}"
									if (A_Index=5)
									{
										Success:=1
										Break 2
									}
									Sleep 250
								}
							} else if(mod(A_Index,4)=0){
								nm_Move(1500*MoveSpeedFactor, LeftKey)
								loop 5
								{
									roseDead:=nm_HealthDetection()
									if(roseDead.Length > 0)
									{
										Break
									}
									SendInput "{" ZoomOut "}"
									if (A_Index=5)
									{
										Success:=1
										Break 2
									}
									Sleep 250
								}
							}
							if(A_Index=17)
								success:=1
							if(youDied)
								break
						}
						SendInput "{" RotDown " 4}"
						Sleep 500
						Click "Up"
						if nm_NightInterrupt()
							return
					}
				}
				;done with Scorpions
				LastBugrunScorpions:=nowUnix()
				IniWrite LastBugrunScorpions, "settings\nm_config.ini", "Collect", "LastBugrunScorpions"
				TotalBugKills:=TotalBugKills+2
				SessionBugKills:=SessionBugKills+2
				PostSubmacroMessage("StatMonitor", 0x5555, 3, 2)
				IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
				IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
				;loot
				if(BugrunScorpionsLoot){
					if(!DisableToolUse)
						Click "Down"
					nm_setStatus("Looting")
					movement :=
					(
					(((Mod(i, 4) = 1) || (Mod(i, 4) = 2)) ? nm_Walk(4.5, FwdKey) : nm_Walk(4.5, BackKey)) "
					" (((Mod(i, 4) = 0) || (Mod(i, 4) = 1)) ? nm_Walk(4.5, RightKey) : nm_Walk(4.5, LeftKey)) "
					" nm_Walk(2, FwdKey) "
					" nm_Walk(10, FwdKey, LeftKey) "
					loop 4 {
						" nm_Walk(16, BackKey) "
						" nm_Walk(1.5, RightKey) "
						" nm_Walk(16, FwdKey) "
						" nm_Walk(1.5, RightKey) "
					}
					" nm_Walk(16, BackKey) "
					" nm_Walk(6, FwdKey, LeftKey)
					)
					nm_createWalk(movement)
					KeyWait "F14", "D T5 L"
					KeyWait "F14", "T90 L"
					nm_endWalk()
					Click "Up"
				} else {
					sleep 4000
				}
			}
		}
		if nm_NightInterrupt()
			return
		;tunnel bear
		if((TunnelBearCheck)  && (nowUnix()-LastTunnelBear)>floor(172800*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))){ ;48 hours
			loop 2 {
				wait:=min(20000, (50-HiveBees)*1000)
				nm_Reset(1, wait)
				nm_setStatus("Traveling", "Tunnel Bear")
				nm_gotoRamp()
				if (MoveMethod = "walk") {
					nm_gotoramp()

					movement :=
					(
					nm_Walk(67.5, BackKey, LeftKey) "
					send '{" RotRight " 4}'
					" nm_Walk(23.5, FwdKey) "
					" nm_Walk(31.5, FwdKey, RightKey) "
					" nm_Walk(10, RightKey) "
					send '{" RotRight " 2}'
					" nm_Walk(28, FwdKey) "
					" nm_Walk(13, LeftKey) "
					" nm_Walk(25, RightKey) "
					send '{" SC_Space " down}{" FwdKey " down}'
					Walk(12)
					send '{" SC_Space " up}{" FwdKey " up}{" RotLeft " 2}'
					" nm_Walk(35, FwdKey) "
					" nm_Walk(25, RightKey) "
					" nm_Walk(12, FwdKey) "
					" nm_Walk(3.5, RightKey) "
					send '{" RotRight " 4}'
					" nm_Walk(37, Fwdkey) "
					" nm_Walk(10, FwdKey, LeftKey) "
					" nm_Walk(5, Backkey) "
					" nm_Walk(15, RightKey) "
					" nm_Walk(10, BackKey) "
					Sleep(3000)
					send '{" RotRight " 4}{" RotUp " 3}' "
					)
				} else {
					nm_gotoramp()
					nm_gotocannon()

					movement :=
					(
					" send '{" SC_E " down}'
					sleep 100
					send '{" SC_E " up}'
					HyperSleep(1000)
					send '{" LeftKey " down}'
					HyperSleep(100)
					send '{" SC_space " 2}'
					HyperSleep(900)
					send '{" LeftKey " up}'
					HyperSleep(6000)
					" nm_Walk(10, FwdKey, LeftKey) "
					" nm_Walk(5, Backkey) "
					" nm_Walk(15, RightKey) "
					" nm_Walk(10, BackKey) "
					Sleep(3000)
					send '{" RotRight " 4}{" RotUp " 3}' "
					)
				}
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T90 L"
				nm_endWalk()
				;confirm tunnel
				GetRobloxClientPos()
				pBM := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" windowHeight//2)
				for , value in bitmaps["tunnelbearconfirm"] {
					if (Gdip_ImageSearch(pBM, value, , , , , , 15) = 1)
						break
					if A_Index = bitmaps["tunnelbearconfirm"].Count {
						Gdip_DisposeImage(pBM)
						continue 2 ;retry
					}
				}
				Gdip_DisposeImage(pBM)
				Send "{" RotLeft " 2}{" RotDown " 3}"
				;wait for baby love
				DllCall("Sleep","UInt",2000)
				if (TunnelBearBabyCheck){
					nm_setStatus("Waiting", "BabyLove Buff")
					DllCall("Sleep","UInt",1500)
					loop 30{
						if (nm_imgSearch("blove.png",25,"buff")[1] = 0){
							break
						}
						DllCall("Sleep","UInt",1000)
					}
				}
				;search for tunnel bear
				nm_setStatus("Searching", "Tunnel Bear")
				nm_Move(6000*MoveSpeedFactor, BackKey)
				nm_Move(550*MoveSpeedFactor, LeftKey)
				found:=0
				;(+) new detection here
				loop 20
				{
					tBear:= nm_HealthDetection()
					if(tBear.Length > 0)
					{
						found:=1
						break
					}
					DllCall("Sleep","UInt",250)
				}
				;attack tunnel bear
				TBdead:=0
				if(found) {
					SendInput "{" RotUp " 3}"
					nm_setStatus("Attacking", "Tunnel Bear")
					loop 120 {
						loop 15 {
							if (nm_imgSearch("tunnelbear.png",5,"high")[1] = 0)
								nm_Move(200*MoveSpeedFactor, BackKey)
							else
								break
						}
						if(nm_imgSearch("tunnelbeardead.png",25,"lowright")[1] = 0){
							TBdead:=1
							SendInput "{" RotDown " 3}"
							break
						}
						if(youDied)
							break
						Sleep 1000
					}
				} else { ;No TunnelBear here...try again in 2 hours
					LastTunnelBear:=nowUnix()-floor(172800*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))+7200
					IniWrite LastTunnelBear, "settings\nm_config.ini", "Collect", "LastTunnelBear"
				}
				;loot
				if(TBdead) {
					TotalBossKills:=TotalBossKills+1
					SessionBossKills:=SessionBossKills+1
					PostSubmacroMessage("StatMonitor", 0x5555, 1, 1)
					IniWrite TotalBossKills, "settings\nm_config.ini", "Status", "TotalBossKills"
					IniWrite SessionBossKills, "settings\nm_config.ini", "Status", "SessionBossKills"
					nm_setStatus("Looting")
					nm_Move(12000*MoveSpeedFactor, FwdKey)
					nm_Move(18000*MoveSpeedFactor, BackKey)
					LastTunnelBear:=nowUnix()
					IniWrite LastTunnelBear, "settings\nm_config.ini", "Collect", "LastTunnelBear"
					break
				}
			}
		}
		if nm_NightInterrupt()
			return
		;king beetle
		if((KingBeetleCheck) && (nowUnix()-LastKingBeetle)>floor(86400*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))){ ;24 hours
			loop 2 {
				wait:=min(20000, (50-HiveBees)*1000)
				nm_Reset(1, wait)
				nm_setStatus("Traveling", "King Beetle")
				nm_gotoField("Blue Flower")
				nm_Move(5000*MoveSpeedFactor, RightKey, FwdKey)
				nm_Move(4000*MoveSpeedFactor, FwdKey)
				Send "{" RotRight " 2}"
				;wait for baby love
				DllCall("Sleep","UInt",1000)
				if (KingBeetleBabyCheck){
					nm_setStatus("Waiting", "BabyLove Buff")
					nm_Move(2000*MoveSpeedFactor, BackKey)
					DllCall("Sleep","UInt",1500)
					loop 30{
						if (nm_imgSearch("blove.png",25,"buff")[1] = 0){
							break
						}
						DllCall("Sleep","UInt",1000)
					}
					nm_Move(1500*MoveSpeedFactor, FwdKey)
					nm_Move(1500*MoveSpeedFactor, LeftKey)
				}
				lairConfirmed:=0
				;Go inside
				movement :=
				(
				nm_Walk(5, RightKey) '
				Send "{' SC_Space ' down}"
				Sleep 200
				Send "{' SC_Space ' up}"
				' nm_Walk(3, RightKey) '
				' nm_Walk(5, RightKey, FwdKey)
				)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T30 L"
				nm_endWalk()
				loop 2 {
					Send "{" RotLeft "}"
				}
				loop 5 {
					if (nm_imgSearch("kingfloor.png",10,"low")[1] = 0){
						lairConfirmed:=1
						break
					}
					sleep 200
				}
				if(!lairConfirmed)
					continue
				;search for king beetle
				nm_setStatus("Searching", "King Beetle")
				found:=0
				;(+) new detection here
				;(+) Update health detection
				loop 20
				{
					kBeetle:= nm_HealthDetection(1)
					if(kBeetle.Length > 0)
					{
						found:=1
						break
					}
					Sleep 250
				}
				if(!found) { ;No King Beetle here...try again in 2 hours
					if(A_Index=2){
						LastKingBeetle:=nowUnix()-floor(79200*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))+7200
						IniWrite LastKingBeetle, "settings\nm_config.ini", "Collect", "LastKingBeetle"
					}
					continue
				}
				nm_setStatus("Attacking", "King Beetle")
				kingdead:=0
				Sleep 2000
				loop 1 {
					if(nm_imgSearch("king.png",25,"lowright")[1] = 0){
						kingdead:=1
						nm_Move(1000*MoveSpeedFactor, BackKey, RightKey)
						nm_Move(2500*MoveSpeedFactor, BackKey)
						nm_Move(500*MoveSpeedFactor, RightKey)
						break
					}
					nm_Move(2000*MoveSpeedFactor, BackKey)
					Sleep 1000
					if(nm_imgSearch("king.png",25,"lowright")[1] = 0){
						kingdead:=1
						nm_Move(1000*MoveSpeedFactor, BackKey, RightKey)
						nm_Move(1000*MoveSpeedFactor, BackKey)
						nm_Move(500*MoveSpeedFactor, RightKey)
						break
					}
					nm_Move(2000*MoveSpeedFactor, RightKey)
					Sleep 100
					if(nm_imgSearch("king.png",25,"lowright")[1] = 0){
						kingdead:=1
						nm_Move(1500*MoveSpeedFactor, BackKey)
						nm_Move(1000*MoveSpeedFactor, LeftKey)
						break
					}
					nm_Move(2000*MoveSpeedFactor, BackKey)
					Sleep 1000
					if(nm_imgSearch("king.png",25,"lowright")[1] = 0){
						kingdead:=1
						nm_Move(1250*MoveSpeedFactor, FwdKey)
						nm_Move(1000*MoveSpeedFactor, LeftKey)
						break
					}
					nm_Move(2000*MoveSpeedFactor, RightKey)
					Sleep 1000
					if(nm_imgSearch("king.png",25,"lowright")[1] = 0){
						kingdead:=1
						nm_Move(1250*MoveSpeedFactor, FwdKey)
						nm_Move(2000*MoveSpeedFactor, LeftKey)
						break
					}
					loop 2 {
						nm_Move(2000*MoveSpeedFactor, BackKey, RightKey)
						if(nm_imgSearch("king.png",25,"lowright")[1] = 0){
							kingdead:=1
							nm_Move(2500*MoveSpeedFactor, FwdKey, LeftKey)
							nm_Move(2500*MoveSpeedFactor, LeftKey)
							break
						}
					}
					if(kingdead)
						break
					Sleep 500
					Send "{" RotLeft "}"
					loop 300 {
						if(nm_imgSearch("king.png",25,"lowright")[1] = 0){
							kingdead:=1
							Send "{" RotRight "}"
							nm_Move(3500*MoveSpeedFactor, FwdKey, LeftKey)
							nm_Move(2500*MoveSpeedFactor, LeftKey)
							break
						}
						sleep 1000
					}
				}
				if(kingdead) {
					;check for amulet
					if !nm_AmuletPrompt(((KingBeetleAmuletMode = 1) ? 1 : 3), "King Beetle")
						nm_setStatus("Looting", "King Beetle"), nm_loot(13.5, 7, "right", 1)
					TotalBossKills:=TotalBossKills+1
					SessionBossKills:=SessionBossKills+1
					PostSubmacroMessage("StatMonitor", 0x5555, 1, 1)
					IniWrite TotalBossKills, "settings\nm_config.ini", "Status", "TotalBossKills"
					IniWrite SessionBossKills, "settings\nm_config.ini", "Status", "SessionBossKills"
					LastKingBeetle:=nowUnix()
					IniWrite LastKingBeetle, "settings\nm_config.ini", "Collect", "LastKingBeetle"
					break
				}
			}
		}
		if nm_NightInterrupt()
			return
		;Snail
		if((StumpSnailCheck) && (nowUnix()-LastStumpSnail)>floor(345600*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))){ ;4 days
			loop 2 {
				wait:=min(20000, (50-HiveBees)*1000)
				nm_Reset(1, wait)
				nm_setStatus("Traveling", "Stump Snail")
				nm_gotoField("stump")

				;search for Stump snail
				nm_setStatus("Searching", "Stump Snail")
				found:=0
				loop 20
				{
					sSnail:= nm_HealthDetection()
					if(sSnail.Length > 0)
					{
						found:=1
						break
					}
					Sleep 150
				}
				;attack Snail
				movement := nm_Walk(1, FwdKey)
				nm_createWalk(movement, "snailWalk")
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T60 L"
				nm_endWalk()

				movement :=
				(
				nm_Walk(2.5, RightKey) "
				" nm_Walk(2.5, FwdKey) "
				" nm_Walk(2.5, Leftkey) "
				" nm_Walk(5, BackKey) "
				" nm_Walk(2.5, Leftkey) "
				" nm_Walk(2.5, FwdKey) "
				" nm_Walk(5, RightKey) "
				" nm_Walk(2.5, BackKey) "
				" nm_Walk(2.5, Leftkey) "
				" nm_Walk(5, FwdKey) "
				" nm_Walk(2.5, Leftkey) "
				" nm_Walk(2.5, BackKey) "
				" nm_Walk(2.5, Rightkey)
				)

				Ssdead:=0
				if(found) {
					nm_setStatus("Attacking", "Stump Snail")
					DllCall("GetSystemTimeAsFileTime", "int64p", &SnailStartTime:=0)
					KillCheck := SnailStartTime
					UpdateTimer := SnailStartTime
					Send "{" SC_1 "}"
					loop 2
					{
						Send "{" RotUp "}"
					}
					inactiveHoney:=0
					loop ;Custom Stump timer to keep blessings, Will rehunt in an hour
					{
						if (SprinklerType = "Supreme")
						{
							if (currentWalk.name != "snail")
							{
								nm_createWalk(movement, "snail") ; create cycled walk script for this snail session
							}
							else
							{
								Send "{F13}" ; start new cycle
							}
							KeyWait "F14", "D T5 L" ; wait for pattern start
						}
						Click "Down"
						Loop 600
						{
							Sleep 50
							If ((nm_AmuletPrompt(((ShellAmuletMode = 1) ? 1 : 3), "Shell")) = 1)
							{
								Ssdead := 1
								Send "{" RotDown " 2}"
								break 2
							}
							if((Mod(A_Index, 10) = 0) && (not nm_activeHoney())){
								inactiveHoney++
								if (inactiveHoney>=10)
									break 2
							}
							if(Mod(A_Index, 20) = 0){
								if (disconnectCheck())
									break
								if nm_MondoInterrupt()
									break
							}
							if(youDied)
								break 2
							if nm_NightInterrupt() {
								nm_endWalk()
								Click "Up"
								return
							}
							if (SprinklerType = "Supreme")
							{
								if (!GetKeyState("F14") || A_Index = 600)
								{
									nm_fieldDriftCompensation()
									Break
								}
							}
						}
						Click "Up"
						;(+) New detection system for snail
						DllCall("GetSystemTimeAsFileTime", "int64p", &currentTime:=0)
						ElaspedSnailTime :=  (currentTime - SnailStartTime)//10000
						LastHealthCheck := (currentTime - KillCheck)//10000
						LastUpdate := (currentTime - UpdateTimer)//10000
						If(SnailTime != "Kill" && ElaspedSnailTime > SnailTime*60000)
						{
							nm_setStatus("Time Limit", "Stump Snail")
							LastStumpSnail:=nowUnix()-floor(345600*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))+1800
							break
						}
						if (LastUpdate > 60000)
						{
							if (nm_KillTimeEstimation("Snail", LastHealthCheck) != 0)
							{
								KillCheck := currentTime
							}
							UpdateTimer := currentTime
						}
					}
					nm_endWalk()
				}
				else { ;No Stump Snail try again in 2 hours
					LastStumpSnail:=nowUnix()-floor(345600*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))+7200
					IniWrite LastStumpSnail, "settings\nm_config.ini", "Collect", "LastStumpSnail"
					nm_setStatus("Missing", "Stump Snail")
				}

				;loot
				if(SSdead) {
					TotalBossKills:=TotalBossKills+1
					SessionBossKills:=SessionBossKills+1
					PostSubmacroMessage("StatMonitor", 0x5555, 1, 1)
					IniWrite TotalBossKills, "settings\nm_config.ini", "Status", "TotalBossKills"
					IniWrite SessionBossKills, "settings\nm_config.ini", "Status", "SessionBossKills"
					LastStumpSnail:=nowUnix()
					IniWrite LastStumpSnail, "settings\nm_config.ini", "Collect", "LastStumpSnail"
					InputSnailHealth := 100.00
					IniWrite InputSnailHealth, "settings\nm_config.ini", "Collect", "InputSnailHealth"
					intialHealthCheck:=0
					break
				}
				else if (A_Index = 2){ ;stump snail not dead, come again in 30 mins
					LastStumpSnail:=nowUnix()-floor(345600*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))+1800
					IniWrite LastStumpSnail, "settings\nm_config.ini", "Collect", "LastStumpSnail"
				}
			}
		}
		if nm_NightInterrupt()
			return

		;Commando
		if((CommandoCheck) && (nowUnix()-LastCommando)>floor(1800*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))){ ;30 minutes
			Loop 2 {
				nm_Reset()
				;Go to Commando tunnel
				nm_setStatus("Traveling", "Commando")
				nm_gotoRamp()
				if (MoveMethod = "Walk")
				{
					movement :=
					(
					nm_Walk(44.75, BackKey, LeftKey) '
					' nm_Walk(42.5, LeftKey) '
					' nm_Walk(8.5, BackKey) '
					' nm_Walk(22.5, LeftKey) '
					send "{' RotLeft ' 2}"
					' nm_Walk(27, FwdKey) '
					' nm_Walk(12, LeftKey, FwdKey) '
					' nm_Walk(11, FwdKey)
					)
				}
				else
				{
					nm_gotoCannon()
					movement :=
					(
					'
					send "{' SC_E ' down}"
					HyperSleep(100)
					send "{' SC_E ' up}"
					HyperSleep(400)
					send "{' LeftKey ' down}{' FwdKey ' down}"
					HyperSleep(1050)
					send "{' SC_Space ' 2}"
					HyperSleep(5850)
					send "{' FwdKey ' up}"
					HyperSleep(750)
					send "{' SC_Space '}{' RotLeft ' 2}"
					HyperSleep(1500)
					send "{' LeftKey ' up}"
					' nm_Walk(4, BackKey) '
					' nm_Walk(4.5, LeftKey)
					)
				}

				if (MoveSpeedNum < 34)
				{
					movement .=
					(
					'
					' nm_Walk(10, LeftKey) '
					HyperSleep(50)
					' nm_Walk(6, RightKey) '
					HyperSleep(50)
					' nm_Walk(2, LeftKey) '
					HyperSleep(50)
					' nm_Walk(7, FwdKey) '
					HyperSleep(750)
					send "{' SC_Space ' down}"
					HyperSleep(50)
					send "{' SC_Space ' up}"
					' nm_Walk(5.5, FwdKey) '
					HyperSleep(750)
					Loop 3
					{
						send "{' SC_Space ' down}"
						HyperSleep(50)
						send "{' SC_Space ' up}"
						' nm_Walk(6, FwdKey) '
						HyperSleep(750)
					}
					' nm_Walk(1, FwdKey) '
					send "{' SC_Space ' down}"
					HyperSleep(50)
					send "{' SC_Space ' up}"
					' nm_Walk(6, FwdKey) '
					HyperSleep(750)
					' nm_Walk(5, FwdKey) '
					HyperSleep(50)
					' nm_Walk(9, BackKey) '
					Sleep 4000
					send "{' SC_Space ' down}"
					HyperSleep(50)
					send "{' SC_Space ' up}"
					' nm_Walk(0.5, BackKey) '
					HyperSleep(1500)'
					)
				}
				else
				{
					movement .=
					(
					'
					' nm_Walk(10, LeftKey) '
					HyperSleep(50)
					' nm_Walk(6, RightKey) '
					HyperSleep(50)
					' nm_Walk(2, LeftKey) '
					HyperSleep(50)
					' nm_Walk(7, FwdKey) '
					HyperSleep(750)
					send "{' SC_Space ' down}"
					HyperSleep(50)
					send "{' SC_Space ' up}"
					' nm_Walk(4.5, FwdKey) '
					HyperSleep(750)
					Loop 3
					{
						send "{' SC_Space ' down}"
						HyperSleep(50)
						send "{' SC_Space ' up}"
						' nm_Walk(5, FwdKey) '
						HyperSleep(750)
					}
					' nm_Walk(1, FwdKey) '
					send "{' SC_Space ' down}"
					HyperSleep(50)
					send "{' SC_Space ' up}"
					' nm_Walk(6, FwdKey) '
					HyperSleep(750)
					' nm_Walk(5, FwdKey) '
					HyperSleep(50)
					' nm_Walk(9, BackKey) '
					Sleep 4000
					send "{' SC_Space ' down}"
					HyperSleep(50)
					send "{' SC_Space ' up}"
					' nm_Walk(0.5, BackKey) '
					HyperSleep(1500)'
					)
				}

				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T90 L"
				nm_endWalk()

				if (youDied)
					continue

				while (nm_imgSearch("ChickFled.png",50,"lowright")[1] = 0)
				{
					if (A_Index = 5)
					{
						nm_endWalk()
						continue 2
					}
					if ((A_Index = 1) || (currentWalk.name != "commando"))
					{
						movement :=
						(
						nm_Walk(5, FwdKey) '
						HyperSleep(50)
						' nm_Walk(9, BackKey) '
						Sleep 4000
						send "{' SC_Space ' down}"
						HyperSleep(50)
						send "{' SC_Space ' up}"
						' nm_Walk(0.5, BackKey) '
						HyperSleep(1500)'
						)
						nm_createWalk(movement, "commando")
					}
					else
						Send "{F13}"

					KeyWait "F14", "D T5 L"
					KeyWait "F14", "T20 L"
				}
				nm_endWalk()

				nm_setStatus("Searching", "Commando Chick")
				found:=0
				loop 4 {
					Send "{" ZoomIn "}"
				}
				;(+) Update health detection
				loop 20
				{
					cChick:= nm_HealthDetection()
					if(cChick.Length > 0)
					{
						found:=1
						break
					}
					Sleep 250
				}
				Global ChickStartTime
				Global ElaspedChickTime
				Ccdead:=0
				if(found) {
					nm_setStatus("Attacking", "Commando Chick")

					DllCall("GetSystemTimeAsFileTime", "int64p", &ChickStartTime:=0)
					KillCheck := ChickStartTime
					UpdateTimer := ChickStartTime
					chickStrikes := 0
					loop { ;10 minute chick timer to keep blessings, Will rehunt in an hour
						click
						sleep 100
						;do later
						if(nm_imgSearch("ChickDead.png",50,"lowright")[1] = 0){
							CCdead:=1
							break
						}
						if(youDied)
							break
						if (Mod(A_Index, 20) = 0){
							if (disconnectCheck())
								break
							if nm_MondoInterrupt()
								break
						}
						;(+) New detection system for Chick
						DllCall("GetSystemTimeAsFileTime", "int64p", &currentTime:=0)
						LastHealthCheck := (currentTime - KillCheck)//10000
						ElaspedChickTime := (currentTime-ChickStartTime)//10000
						LastUpdate := (currentTime - UpdateTimer)//10000
						If(ChickTime != "Kill" && ElaspedChickTime > ChickTime*60000)
						{
							nm_setStatus("Time Limit", "Commando Chick")
							LastCommando:=nowUnix()-floor(1800*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))+1800
							Break
						}
						if (LastUpdate > 60000)
						{
							if (nm_KillTimeEstimation("Chick", LastHealthCheck) != 0)
							{
								KillCheck := currentTime
							}
							UpdateTimer := currentTime
						}
						loop 20
						{
							comChick:= nm_HealthDetection()
							if(comChick.Length > 0)
								break
							if(A_Index=20)
							{
								if (chickStrikes <= 10)
								{
									chickStrikes += 1
								}
								else
								{
									CCdead:=1
									break 2
								}
							}
							if(nm_imgSearch("ChickDead.png",50,"lowright")[1] = 0){
								CCdead:=1
								break 2
							}
							Sleep 250
						}
					}
				}
				else { ;No Commando chick try again in 30 mins
					LastCommando:=nowUnix()
					IniWrite LastCommando, "settings\nm_config.ini", "Collect", "LastCommando"
					nm_setStatus("Missing", "Commando Chick")
				}

				;loot
				if(CCdead) {
					nm_setStatus("Defeated", "Commando Chick")
					TotalBossKills:=TotalBossKills+1
					SessionBossKills:=SessionBossKills+1
					PostSubmacroMessage("StatMonitor", 0x5555, 1, 1)
					IniWrite TotalBossKills, "settings\nm_config.ini", "Status", "TotalBossKills"
					IniWrite SessionBossKills, "settings\nm_config.ini", "Status", "SessionBossKills"
					LastCommando:=nowUnix()
					IniWrite LastCommando, "settings\nm_config.ini", "Collect", "LastCommando"
					InputChickHealth:=100.00
					IniWrite InputChickHealth, "settings\nm_config.ini", "Collect", "InputChickHealth"
					intialHealthCheck:=0
					break
				}
			}
		}
		if nm_NightInterrupt()
			return
		;crab
		if((CocoCrabCheck) && (nowUnix()-LastCocoCrab)>floor(129600*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))){ ;1.5 days
			loop 6 {
				wait:=min(20000, (50-HiveBees)*1000)
				nm_Reset(1, wait)
				nm_setStatus("Traveling", "Coco Crab")
				nm_gotoField("coconut")
				Send "{" SC_1 "}"
				nm_Move(1400, RightKey)
				nm_Move(1000, BackKey)

				;search for Crab
				nm_setStatus("Searching", "Coco Crab")
				found:=0

				;(+) new detection here
				loop 20
				{
					cCrab:= nm_HealthDetection()
					if(cCrab.Length > 0)
					{
						found:=1
						break
					}
					Sleep 250
				}
				;attack Crab

				Global CrabStartTime
				Global ElaspedCrabTime

				;CRAB TIMERS
				;timers in ms
				leftright_start := 500
				leftright_end := 19000
				cycle_end := 24000

				;left-right movement
				moves := 14
				move_delay := 310

				movement :=
				(
				'
				DllCall("GetSystemTimeAsFileTime", "int64p", &start_time:=0)
				' nm_Walk(4, FwdKey) '
				DllCall("GetSystemTimeAsFileTime", "int64p", &time:=0)
				Sleep ' leftright_start ' -(time-start_time)//10000
				loop 2 {
					i := A_Index
					' nm_Walk(1, FwdKey) '
					Loop ' moves ' {
						' nm_Walk(2, LeftKey) '
						DllCall("GetSystemTimeAsFileTime", "int64p", &time)
						Sleep i*' 2*move_delay*moves '-' 2*move_delay*moves-leftright_start '+A_Index*' move_delay '-(time-start_time)//10000
					}
					' nm_Walk(1, BackKey) '
					Loop ' moves ' {
						' nm_Walk(2, RightKey) '
						DllCall("GetSystemTimeAsFileTime", "int64p", &time)
						Sleep i*' 2*move_delay*moves '-' move_delay*moves-leftright_start '+A_Index*' move_delay '-(time-start_time)//10000
					}
				}
				DllCall("GetSystemTimeAsFileTime", "int64p", &time)
				Sleep ' leftright_end '-(time-start_time)//10000
				' nm_Walk(6.5, BackKey) '
				DllCall("GetSystemTimeAsFileTime", "int64p", &time)
				Sleep ' cycle_end '-(time-start_time)//10000
				'
				)

				Crdead:=0
				if(found) {

					nm_setStatus("Attacking", "Coco Crab")
					DllCall("GetSystemTimeAsFileTime", "int64p", &CrabStartTime:=0)
					inactiveHoney:=0
					loop { ;30 minute crab timer to keep blessings, Will rehunt in an hour
						DllCall("GetSystemTimeAsFileTime", "int64p", &PatternStartTime:=0)
						if (currentWalk.name != "crab")
							nm_createWalk(movement, "crab") ; create cycled walk script for this gather session
						else
							Send "{F13}" ; start new cycle

						KeyWait "F14", "D T5 L" ; wait for pattern start

						Loop 600
						{
							if(!DisableToolUse) {
								sendinput "{click down}"
								sleep 50
								sendinput "{click up}"
							}
							if(nm_imgSearch("crab.png",70,"lowright")[1] = 0){
								Crdead:=1
								Send "{" RotUp " 2}"
								break 2
							}
							if((Mod(A_Index, 10) = 0) && (not nm_activeHoney())){
								inactiveHoney++
								if (inactiveHoney>=10)
									break 2
							}
							if(youDied)
								break 2
							if((A_Index = 600) || !GetKeyState("F14"))
								break
							Sleep 50
						}
						DllCall("GetSystemTimeAsFileTime", "int64p", &time:=0)
						ElaspedCrabTime := (time-CrabStartTime)//10000
						If (ElaspedCrabTime > 900000){
							nm_setStatus("Time Limit", "Coco Crab")
							LastCocoCrab:=nowUnix()-floor(129600*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))+1800
							IniWrite LastCocoCrab, "settings\nm_config.ini", "Collect", "LastCocoCrab"
							nm_endWalk()
							Return
						}
					}
					nm_endWalk()
				}
				else { ;No Crab try again in 2 hours
					LastCocoCrab:=nowUnix()-floor(129600*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))+7200
					IniWrite LastCocoCrab, "settings\nm_config.ini", "Collect", "LastCocoCrab"
					nm_setStatus("Missing", "Coco Crab")
				}

				;loot
				if(Crdead) {
					DllCall("GetSystemTimeAsFileTime", "int64p", &time:=0)
					duration := DurationFromSeconds((time-CrabStartTime)//10000000, "mm:ss")
					nm_setStatus("Defeated", "Coco Crab`nTime: " duration)
					ElapsedPatternTime := (time-PatternStartTime)//10000
					movement :=
					(
					nm_Walk(((ElapsedPatternTime > leftright_start) && (ElapsedPatternTime < leftright_start+4*moves*move_delay)) ? Abs(Abs(Mod((ElapsedPatternTime-moves*move_delay-leftright_start)*2/move_delay, moves*4)-moves*2)-moves*3/2) : moves*3/2, (((ElapsedPatternTime > leftright_start+moves/2*move_delay) && (ElapsedPatternTime < leftright_start+3*moves/2*move_delay)) || ((ElapsedPatternTime > leftright_start+5*moves/2*move_delay) && (ElapsedPatternTime < leftright_start+7*moves/2*move_delay))) ? RightKey : LeftKey) "
					" (((ElapsedPatternTime < leftright_start) || (ElapsedPatternTime > leftright_end)) ? nm_Walk(4, FwdKey) : "")
					)
					nm_createWalk(movement)
					KeyWait "F14", "D T5 L"
					KeyWait "F14", "T20 L"
					nm_endWalk()
					TotalBossKills:=TotalBossKills+1
					SessionBossKills:=SessionBossKills+1
					PostSubmacroMessage("StatMonitor", 0x5555, 1, 1)
					IniWrite TotalBossKills, "settings\nm_config.ini", "Status", "TotalBossKills"
					IniWrite SessionBossKills, "settings\nm_config.ini", "Status", "SessionBossKills"
					nm_setStatus("Looting", "Coco Crab")
					nm_loot(9, 4, "right")
					nm_loot(9, 4, "left")
					nm_loot(9, 4, "right")
					nm_loot(9, 4, "left")
					nm_loot(9, 4, "right")
					nm_loot(9, 4, "left")
					LastCocoCrab:=nowUnix()
					IniWrite LastCocoCrab, "settings\nm_config.ini", "Collect", "LastCocoCrab"
					break
				}
				else if (A_Index = 2) { ;crab kill failed, try again in 30 mins
					LastCocoCrab:=nowUnix()-floor(129600*(1-(MonsterRespawnTime?MonsterRespawnTime:0)*0.01))+1800
					IniWrite LastCocoCrab, "settings\nm_config.ini", "Collect", "LastCocoCrab"
					nm_setStatus("Failed", "Coco Crab")
				}
			}
		}
	}
}
nm_Mondo(){
	global youDied
	;mondo buff
	global MondoBuffCheck, PMondoGuid, LastGuid, MondoAction, LastMondoBuff, PMondoGuidComplete, GatherFieldBoostedStart, LastGlitter
	if nm_NightInterrupt()
		return
	if mondointerrupt_Handle()
		return
	if (MondoInterruptCheck = 1 && MondoBuffCheck = 1 && MondoAction = "Buff")
		return
	if nm_MondoInterrupt(){
		mondobuff := nm_imgSearch("mondobuff.png",50,"buff")
		If (mondobuff[1] = 0) {
			LastMondoBuff:=nowUnix()
			IniWrite LastMondoBuff, "settings\nm_config.ini", "Collect", "LastMondoBuff"
			return
		}
		repeat:=1
		global FwdKey, LeftKey, BackKey, RightKey, RotLeft, RotRight, SC_E, DisableToolUse
		global KeyDelay
		global MoveMethod
		global MoveSpeedNum
		global AFBrollingDice
		global AFBuseGlitter
		global AFBuseBooster
		global CurrentField
		global MondoSecs, MondoLootDirection
		nm_updateAction("Mondo")
		MoveSpeedFactor:=round(18/MoveSpeedNum, 2)
		while(repeat){
			nm_Reset(0, 2000, 0)
			nm_setStatus("Traveling", ("Mondo (" . MondoAction . ")"))
			pl_gotoPlanter("mountain top")
			nm_createWalk(nm_Walk(14, RightKey) "`nsend '{" RotLeft "}'")
			KeyWait "F14", "D T5 L"
			KeyWait "F14", "T30 L"
			nm_endWalk()
			;;; (+) new conditions probably
			found := 0
			mondoChick := 0
			loop 20
			{
				mChick:= nm_HealthDetection()
				if(mChick.Length > 0)
				{
					found:=1
					break
				}
				Sleep 250
			}
			if (found)
			{
				nm_setStatus("Found", "Mondo")
				for index, value in mChick ;Mondo is already dmging itself before we get there
				{
					if (value = 100.00) ;Planter detected since mondo will already have taken dmg by the time you come up
					{
						continue
					}
					else
					{
						mondoChick:=1
					}
				}
				if (mondoChick)
				{
					nm_setStatus("Attacking", "Mondo")
					if(MondoAction="Buff"){
						repeat:=0
						loop MondoSecs { ;2 mins
							nm_autoFieldBoost(CurrentField)
							if(youDied || AFBrollingDice || AFBuseGlitter || AFBuseBooster)
								break
							Sleep 1000
						}
					}
					else if(MondoAction="Tag"){
						repeat:=0
						;zaappiix5
						nm_Move(2000*MoveSpeedFactor, LeftKey)
						nm_Move(2000*MoveSpeedFactor, BackKey)
						nm_Move(1000*MoveSpeedFactor, LeftKey)
						nm_Move(3500*MoveSpeedFactor, FwdKey)
						loop 25 { ;25 sec
							if(youDied)
								break
							Sleep 1000
						}
					}
					else if(MondoAction="Guid" && PMondoGuid=1 && PMondoGuidComplete=0){
						repeat:=0
						PMondoGuidComplete:=1
						while ((nowUnix()-LastGuid)<=210 && utc_min<15 && A_Index<210) { ;3.5 mins since guid
							if(youDied)
								break
							;check for mondo death here
							mondo := nm_imgSearch("mondo3.png",50,"lowright")
							If (mondo[1] = 0) {
								break
							}
							Sleep 1000
							utc_min := FormatTime(A_NowUTC, "m")
						}
					} else if(MondoAction="Kill"){
						repeat:=1
						success:=count:=0
						loop 3600 { ;15 mins
							mondoDead:=nm_HealthDetection()
							if ((mondoDead.Length = 0) || (mondoDead.Length = 1 && mondoDead[1] = 100.00)) {
								if (++count >= 60) { ; Changed from 5 seconds to 15 seconds for when mondo goes off screen
									success := 1
									break
								}
							}
							else ; one health bar < 100 or multiple health bars (assumed Mondo is one of them)
								count := 0
							if(Mod(A_Index, 4)=0) { ; 1 second
								nm_autoFieldBoost(CurrentField)
								if(nm_NightInterrupt() || AFBrollingDice || AFBuseGlitter || AFBuseBooster) {
									return
								}
								if(youDied)
									break
								if(FormatTime(A_NowUTC, "m")>14) {
									repeat:=0
									break
								}
								If (nm_imgSearch("mondo3.png",50,"lowright")[1] = 0) { ;check for mondo death here
									success := 1
									break
								}
							}
							if(Mod(A_Index, 40)=0) ; 10 seconds
								nm_OpenMenu()
							if(Mod(A_Index, 240)=0) ; 1 minute
								click
							if(A_Index=3600) {
								repeat:=0
								break
							}
							sleep 250
						}
						if (success = 1) {
							nm_setStatus("Defeated", "Mondo")
							repeat := 0
							if !(MondoLootDirection = "Ignore") {
								;loot mondo after death
								if (MondoLootDirection = "Random")
									dir := Random(0, 1)
								else
									dir := (MondoLootDirection = "Right")

								if (dir = 0)
									tc := "left", afc := "right"
								else
									tc := "right", afc := "left"

								nm_setStatus("Looting", "Mondo")
								movement :=
								(
								"send '{" RotLeft "}'
								" nm_Walk(7.5, FwdKey, RightKey) "
								" nm_Walk(7.5, %tc%Key)
								)
								nm_createWalk(movement)
								KeyWait "F14", "D T5 L"
								KeyWait "F14", "T30 L"
								nm_endWalk()

								if(!DisableToolUse)
									click "down"
								DllCall("GetSystemTimeAsFileTime","int64p",&s:=0)
								n := s, f := s+450000000 ; 45 seconds loot timeout
								while ((n < f) && (A_Index <= 12)) {
									nm_loot(16, 5, Mod(A_Index, 2) = 1 ? afc : tc)
									DllCall("GetSystemTimeAsFileTime","int64p",&n)
								}
								click "up"
							}
						}
					}
				}
			}
			else
			{
				Break
			}

		}
		LastMondoBuff:=nowUnix()
		IniWrite LastMondoBuff, "settings\nm_config.ini", "Collect", "LastMondoBuff"
	}
}
nm_getPetalPatternScript() {
	return
	(
	'
	static __petalInit := 0
		, __chromaDll := A_ScriptDir "/lib/ChromaAhk.dll"
		, __chroma := 0
		, __calibReady := 0
		, __viewW := 0
		, __viewH := 0
		, __vfX := 0.0
		, __vfY := 0.0
		, __vrX := 0.0
		, __vrY := 0.0
		, __vfSign := 1
		, __vrSign := 1
		, __calibTiles := 3
		, __postBloomWaitMs := 250
		, __diamondRadiusTiles := 5
		, __rejectedTargets := []

	if !__petalInit {
		if !FileExist(__chromaDll)
			throw Error("ChromaAhk.dll missing at expected path: " __chromaDll)
		__chroma := Chroma(__chromaDll)
		if (__chroma.GetApiVersion() < 2)
			throw Error("Bloom detection requires the updated ChromaAhk.dll.")
		cfgResult := __chroma.SetActiveConfig(pd_GetChromaConfigBase())
		if (cfgResult.status != 0)
			throw Error("Chroma SetActiveConfig failed: " cfgResult.statusText " - " cfgResult.error)
		Send "{" RotUp " 4}{" SC_1 "}"
		Sleep 100
		__petalInit := 1
	}
	if !__chroma {
		__chroma := Chroma(__chromaDll)
		if (__chroma.GetApiVersion() < 2)
			throw Error("Bloom detection requires the updated ChromaAhk.dll.")
		cfgResult := __chroma.SetActiveConfig(pd_GetChromaConfigBase())
		if (cfgResult.status != 0)
			throw Error("Chroma SetActiveConfig failed: " cfgResult.statusText " - " cfgResult.error)
	}

	if (!__calibReady && IsSet(__petalCalibReady) && (__petalCalibReady + 0)) {
		__vfX := IsSet(__petalCalibVfX) ? (__petalCalibVfX + 0.0) : 0.0
		__vfY := IsSet(__petalCalibVfY) ? (__petalCalibVfY + 0.0) : 0.0
		__vrX := IsSet(__petalCalibVrX) ? (__petalCalibVrX + 0.0) : 0.0
		__vrY := IsSet(__petalCalibVrY) ? (__petalCalibVrY + 0.0) : 0.0
		__vfSign := (IsSet(__petalCalibVfSign) && ((__petalCalibVfSign + 0) < 0)) ? -1 : 1
		__vrSign := (IsSet(__petalCalibVrSign) && ((__petalCalibVrSign + 0) < 0)) ? -1 : 1
		__calibReady := pd_IsCalibrationUsable(__vfX, __vfY, __vrX, __vrY)
	}
	pd_PublishCalibState(__calibReady, __vfX, __vfY, __vrX, __vrY, __vfSign, __vrSign)
	Loop {
		hwnd := GetRobloxHWND()
		if (hwnd && WinActive("ahk_id " hwnd)) {
			clientW := 0, clientH := 0
			try WinGetClientPos(&clientX, &clientY, &clientW, &clientH, "ahk_id " hwnd)
			if (clientW > 0 && clientH > 0) {
				if (__viewW != clientW || __viewH != clientH) {
					__rejectedTargets := []
					cfgResult := __chroma.SetActiveConfig(pd_GetChromaConfigBase(clientH))
					if (cfgResult.status != 0)
						throw Error("Bloom configuration failed: " cfgResult.error)
					if __viewW {
						__calibReady := 0
						pd_PublishCalibState(0, 0, 0, 0, 0, 1, 1)
					}
				}
				__viewW := clientW, __viewH := clientH
				originX := Round((clientW - 1) * 0.50)
				originY := Round((clientH - 1) * 0.50)
				loc := pd_LocatePointsFromClient(__chroma, clientX, clientY, clientW, clientH)
				if (pd_IsLocateStatusOk(loc.status) && (loc.written > 0)) {
					nearest := pd_FindNearestToOrigin(loc.points, originX, originY, __rejectedTargets)
					if (nearest.found) {
						targetX := nearest.x
						targetY := nearest.y
						Sleep 80
						loc := pd_LocatePointsFromClient(__chroma, clientX, clientY, clientW, clientH)
						match := pd_FindNearestToTarget(loc.points, targetX, targetY, Max(3, clientH * 0.006))
						if (!pd_IsLocateStatusOk(loc.status) || !match.found) {
							Sleep 250
							continue
						}
						targetX := match.x, targetY := match.y

						if !__calibReady {
							calib := pd_CalibrateVectors(
								__chroma,
								clientX, clientY, clientW, clientH,
								__calibTiles,
								targetX, targetY,
								originX, originY)
							if (calib.ready) {
								__calibReady := 1
								__vfX := calib.vfX
								__vfY := calib.vfY
								__vrX := calib.vrX
								__vrY := calib.vrY
								__vfSign := calib.vfSign
								__vrSign := calib.vrSign
								pd_PublishCalibState(__calibReady, __vfX, __vfY, __vrX, __vrY, __vfSign, __vrSign)
								loc := pd_LocatePointsFromClient(__chroma, clientX, clientY, clientW, clientH)
								if (!pd_IsLocateStatusOk(loc.status) || !loc.written)
									continue
								nearest := pd_FindNearestToTarget(loc.points, targetX, targetY, Max(3, clientH * 0.006))
								if !nearest.found
									continue
								targetX := nearest.x, targetY := nearest.y
							}
						}

						if __calibReady {
							trip := pd_ApproachBloom(__chroma, hwnd, clientX, clientY, clientW, clientH,
								targetX, targetY, originX, originY, __vfX, __vfY, __vrX, __vrY)
							if trip.arrived {
								Sleep __postBloomWaitMs
								for keys in [[FwdKey], [BackKey, RightKey], [BackKey, LeftKey], [FwdKey, LeftKey], [FwdKey, RightKey], [BackKey]] {
									if !pd_Walk(__diamondRadiusTiles, keys[1], keys.Length > 1 ? keys[2] : 0, hwnd, clientW, clientH) {
										trip.interrupted := true
										break
									}
								}
							}
							if !trip.interrupted {
								Loop trip.route.Length {
									step := trip.route[trip.route.Length - A_Index + 1]
									if !pd_Walk(step.tiles, step.undo, 0, hwnd, clientW, clientH) {
										trip.interrupted := true
										break
									}
								}
							}
							if (!trip.arrived || trip.interrupted) {
								__calibReady := 0
								pd_PublishCalibState(0, 0, 0, 0, 0, 1, 1)
							}
						}
						if !__calibReady
							__rejectedTargets.Push({x: targetX, y: targetY, radius: Max(6, clientH * 0.012), until: A_TickCount + 5000})
					}
				}
			}
		}
		Sleep 250
	}


	'
	)
}
nm_GoGather(){
	global youDied, QuestGatherField
		, FollowingField, FollowingLeader, FollowingStartTime, FieldFollowingMaxTime, FieldFollowingCheck, FieldFollowingFollowMode, LastAnnouncedField, AltHopMondoEnabled, AltHopMondoLeadTime, AltHopMondoState, AltHopMondoLastTime
		, TCFBKey, AFCFBKey, TCLRKey, AFCLRKey, FwdKey, LeftKey, BackKey, RightKey, RotLeft, RotRight, SC_E, KeyDelay
		, MoveMethod
		, CurrentFieldNum
		, objective
		, BackpackPercentFiltered
		, MicroConverterKey
		, WhirligigKey, PFieldBoosted, GlitterKey, GatherFieldBoosted, GatherFieldBoostedStart, LastGlitter, PMondoGuidComplete, LastGuid, PMondoGuid, PFieldGuidExtend, PFieldGuidExtendMins, PFieldBoostExtend, PPopStarExtend, HasPopStar, PopStarActive, FieldGuidDetected, ConvertGatherFlag
		, LastWhirligig
		, BoostChaserCheck, LastBlueBoost, LastRedBoost, LastMountainBoost, FieldBooster3, FieldBooster2, FieldBooster1, FieldDefault, BlueBoosterInterruptCheck, LastBlueBoostUse, LastStickerStackUse, StickerStackTimer, StickerStackCheck, StickerStackInterruptCheck, LastMicroConverter, HiveConfirmed
		, FieldName1, FieldPattern1, FieldPatternSize1, FieldPatternReps1, FieldPatternShift1, FieldPatternInvertFB1, FieldPatternInvertLR1, FieldUntilMins1, FieldUntilPack1, FieldReturnType1, FieldSprinklerLoc1, FieldSprinklerDist1, FieldRotateDirection1, FieldRotateTimes1, FieldDriftCheck1
		, FieldName2, FieldPattern2, FieldPatternSize2, FieldPatternReps2, FieldPatternShift2, FieldPatternInvertFB2, FieldPatternInvertLR2, FieldUntilMins2, FieldUntilPack2, FieldReturnType2, FieldSprinklerLoc2, FieldSprinklerDist2, FieldRotateDirection2, FieldRotateTimes2, FieldDriftCheck2
		, FieldName3, FieldPattern3, FieldPatternSize3, FieldPatternReps3, FieldPatternShift3, FieldPatternInvertFB3, FieldPatternInvertLR3, FieldUntilMins3, FieldUntilPack3, FieldReturnType3, FieldSprinklerLoc3, FieldSprinklerDist3, FieldRotateDirection3, FieldRotateTimes3, FieldDriftCheck3
		, FieldName, FieldPattern, FieldPatternSize, FieldPatternReps, FieldPatternShift, FieldPatternInvertFB, FieldPatternInvertLR, FieldUntilMins, FieldUntilPack, FieldReturnType, FieldSprinklerLoc, FieldSprinklerDist, FieldRotateDirection, FieldRotateTimes, FieldDriftCheck
		, MondoBuffCheck, MondoAction, LastMondoBuff
		, PlanterMode, gotoPlanterField, MPlanterGatherA, MPlanterGather1, MPlanterGather2, MPlanterGather3, LastPlanterGatherSlot, MPlanterHold1, MPlanterHold2, MPlanterHold3, PlanterField1, PlanterField2, PlanterField3, PlanterHarvestTime1, PlanterHarvestTime2, PlanterHarvestTime3
		, QuestLadybugs, QuestRhinoBeetles, QuestSpider, QuestMantis, QuestScorpions, QuestWerewolf
		, PetalPatternOverride
		, GatherStartTime, TotalGatherTime, SessionGatherTime, ConvertStartTime, TotalConvertTime, SessionConvertTime
		, GameFrozenCounter
		, BlackQuestCheck, BrownQuestCheck, BuckoQuestCheck, RileyQuestCheck, PolarQuestCheck

	;VICIOUS BEE
	if nm_NightInterrupt()
		return
	;MONDO
	if mondointerrupt_ShouldTrigger() {
		mondointerrupt_Handle()
		return
	}
	if nm_MondoInterrupt() && !(MondoInterruptCheck = 1 && MondoBuffCheck = 1 && MondoAction = "Buff")
		return
	if nm_HandleStickerStackInterrupt(1, 0, 1)
		return
	if nm_BlueBoosterInterrupt() {
		nm_toBooster("blue")
		return
	}
	if !(nm_GatherBoostInterrupt()){
		;BUGS GatherInterruptCheck
		if nm_BugrunInterrupt()
			return
		;BEESMAS GatherInterruptCheck
		if nm_BeesmasInterrupt()
			return
		;Memory Match
		if nm_MemoryMatchInterrupt()
			return
	}
	utc_min := FormatTime(A_NowUTC, "m")
	if(CurrentField="mountain top" && (utc_min>=0 && utc_min<15)) ;mondo dangerzone! skip over this field if possible
		nm_currentFieldDown()
	if tadsync_HandleHiveStandby()
		return
	;FIELD OVERRIDES
	global fieldOverrideReason:="None"
	loop 1 {
		if (tadsync_ApplyFollowingOverride(&FieldName, &FieldPattern, &FieldPatternSize, &FieldPatternReps, &FieldPatternShift, &FieldPatternInvertFB, &FieldPatternInvertLR, &FieldUntilMins, &FieldUntilPack, &FieldReturnType, &FieldSprinklerLoc, &FieldSprinklerDist, &FieldRotateDirection, &FieldRotateTimes, &FieldDriftCheck, &fieldOverrideReason))
			break
		;boosted field override
		if(BoostChaserCheck){
				tadsync_LogBoostScan("gather-scan-start", CurrentField, RecentFBoost)
	boostTraceStart := A_TickCount

			BoostChaserField:="None"
			StoredField := IniRead("settings\nm_config.ini", "Boost", "LastBoostedField", "None")
			StoredTime := IniRead("settings\nm_config.ini", "Boost", "LastBoostedTime", 0)
			StoredGlitter := IniRead("settings\nm_config.ini", "Boost", "LastGlitter", 0)
			boostChaseActive := (nowUnix() < nm_GetBoostChaseDeadline())
			storedBoostEnabled := nm_isBoostChaserFieldEnabled(StoredField)
			storedBoostStart := (StoredTime > 0) ? StoredTime : 0
			storedBoostRemaining := nm_GetBoostChaseRemainingSeconds(storedBoostStart)
			boostTotalDuration := nm_GetBoostTotalDuration()
			boostReturnStart := nm_GetBoostChaseStart(GatherFieldBoostedStart)
			boostReturnRemaining := nm_GetBoostChaseRemainingSeconds(GatherFieldBoostedStart)
			boostReturnAllowed := (boostReturnRemaining > 0)
			if (StoredField != "None" && storedBoostEnabled && boostChaseActive && (storedBoostRemaining > 0)) {
				BoostChaserField := StoredField
				GatherFieldBoostedStart := storedBoostStart
				fieldOverrideReason := "Boost"
				tadsync_LogBoostScan("gather-scan-stored-hit", CurrentField, RecentFBoost, StoredField)
			}

			blueBoosterFields		:=Map("Pine Tree", PineTreeBoosterCheck, "Bamboo", BambooBoosterCheck, "Blue Flower", BlueFlowerBoosterCheck, "Stump", StumpBoosterCheck)
			redBoosterFields		:=Map("Rose", RoseBoosterCheck, "Strawberry", StrawberryBoosterCheck, "Mushroom", MushroomBoosterCheck, "Pepper", PepperBoosterCheck)
			mountainBoosterFields	:=Map("Cactus", CactusBoosterCheck, "Pumpkin", PumpkinBoosterCheck, "Pineapple", PineappleBoosterCheck, "Spider", SpiderBoosterCheck, "Clover", CloverBoosterCheck, "Dandelion", DandelionBoosterCheck, "Sunflower", SunflowerBoosterCheck)
			coconutBoosterFields	:=Map("Coconut", CoconutBoosterCheck)
			otherFields				:=["Mountain Top"]
			boosterFieldGroups		:=Map("blue", blueBoosterFields, "mountain", mountainBoosterFields, "red", redBoosterFields, "coconut", coconutBoosterFields)

			recentBoostEnabled := 0
			if (RecentFBoost = "Pine Tree")
				recentBoostEnabled := PineTreeBoosterCheck
			else if (RecentFBoost = "Bamboo")
				recentBoostEnabled := BambooBoosterCheck
			else if (RecentFBoost = "Blue Flower")
				recentBoostEnabled := BlueFlowerBoosterCheck
			else if (RecentFBoost = "Stump")
				recentBoostEnabled := StumpBoosterCheck
			else if (RecentFBoost = "Rose")
				recentBoostEnabled := RoseBoosterCheck
			else if (RecentFBoost = "Strawberry")
				recentBoostEnabled := StrawberryBoosterCheck
			else if (RecentFBoost = "Mushroom")
				recentBoostEnabled := MushroomBoosterCheck
			else if (RecentFBoost = "Pepper")
				recentBoostEnabled := PepperBoosterCheck
			else if (RecentFBoost = "Cactus")
				recentBoostEnabled := CactusBoosterCheck
			else if (RecentFBoost = "Pumpkin")
				recentBoostEnabled := PumpkinBoosterCheck
			else if (RecentFBoost = "Pineapple")
				recentBoostEnabled := PineappleBoosterCheck
			else if (RecentFBoost = "Spider")
				recentBoostEnabled := SpiderBoosterCheck
			else if (RecentFBoost = "Clover")
				recentBoostEnabled := CloverBoosterCheck
			else if (RecentFBoost = "Dandelion")
				recentBoostEnabled := DandelionBoosterCheck
			else if (RecentFBoost = "Sunflower")
				recentBoostEnabled := SunflowerBoosterCheck
			else if (RecentFBoost = "Coconut")
				recentBoostEnabled := CoconutBoosterCheck
			else if (RecentFBoost = "Mountain Top")
				recentBoostEnabled := 1
			boostExtendActive := PFieldBoosted && ((nowUnix()-GatherFieldBoostedStart) < boostTotalDuration) && ((nowUnix()-LastGlitter) < 900)
			boostReturnStart := nm_GetBoostChaseStart(GatherFieldBoostedStart)
			boostReturnRemaining := nm_GetBoostChaseRemainingSeconds(GatherFieldBoostedStart)
			boostReturnAllowed := (boostReturnRemaining > 0)

			if (BoostChaserField == "None" && boostChaseActive && nm_GatherBoostInterrupt()) {
				loop 1 {
					if (RecentFBoost != "None" && recentBoostEnabled && boostChaseActive) {
						BoostChaserField:=RecentFBoost
                        tadsync_LogBoostScan("gather-scan-recent-hit", CurrentField, RecentFBoost, BoostChaserField)
						break
					}
                    tadsync_LogBoostScan("gather-scan-scan-fallback", CurrentField, RecentFBoost)
					for i, location in ["blue", "mountain", "red", "coconut"] {
						for v, enabled in boosterFieldGroups[location] {
							if(boostChaseActive && (nm_fieldBoostCheck(v, 1)) && enabled) {
								BoostDetectedAt := IniRead("settings\nm_config.ini", "Boost", "LastBoostedTime", 0)
								if (BoostDetectedAt <= 0 && location = "blue")
									BoostDetectedAt := IniRead("settings\nm_config.ini", "Boost", "LastBlueBoostUse", 0)
								if (BoostDetectedAt <= 0)
									BoostDetectedAt := nowUnix()
								if (nm_GetBoostChaseRemainingSeconds(BoostDetectedAt) <= 0)
									continue
								BoostChaserField:=v
								GatherFieldBoostedStart:=BoostDetectedAt
								IniWrite(v, "settings\nm_config.ini", "Boost", "LastBoostedField")
								IniWrite(GatherFieldBoostedStart, "settings\nm_config.ini", "Boost", "LastBoostedTime")
								break
							}
						}
					}
					if(BoostChaserField!="none")
						break
					for key, value in otherFields {
						if(boostChaseActive && nm_fieldBoostCheck(value, 1)) {
							BoostDetectedAt := IniRead("settings\nm_config.ini", "Boost", "LastBoostedTime", 0)
							if (BoostDetectedAt <= 0 && location = "blue")
								BoostDetectedAt := IniRead("settings\nm_config.ini", "Boost", "LastBlueBoostUse", 0)
							if (BoostDetectedAt <= 0)
								BoostDetectedAt := nowUnix()
							if (nm_GetBoostChaseRemainingSeconds(BoostDetectedAt) <= 0)
								continue
							BoostChaserField:=value
							GatherFieldBoostedStart:=BoostDetectedAt
							IniWrite(value, "settings\nm_config.ini", "Boost", "LastBoostedField")
							IniWrite(GatherFieldBoostedStart, "settings\nm_config.ini", "Boost", "LastBoostedTime")
							break
						}
					}
				}
			}
			if(BoostChaserField="none")
				tadsync_LogBoostScan("gather-scan-none", CurrentField, RecentFBoost)
			;set field override
			if(BoostChaserField!="none") {
				tadsync_LogBoostScan("gather-scan-picked", CurrentField, RecentFBoost, BoostChaserField)
	nm_ConvertTrace("Boost chase: picked " BoostChaserField, boostTraceStart)
				fieldOverrideReason:="Boost"
				FieldName:=BoostChaserField
				FieldPattern:=FieldDefault[BoostChaserField]["pattern"]
				FieldPatternSize:=FieldDefault[BoostChaserField]["size"]
				FieldPatternReps:=FieldDefault[BoostChaserField]["width"]
				FieldPatternShift:=FieldDefault[BoostChaserField]["shiftlock"]
				FieldPatternInvertFB:=FieldDefault[BoostChaserField]["invertFB"]
				FieldPatternInvertLR:=FieldDefault[BoostChaserField]["invertLR"]
				FieldUntilMins:=FieldDefault[BoostChaserField]["gathertime"]
				FieldUntilPack:=FieldDefault[BoostChaserField]["percent"]
				FieldReturnType:=FieldDefault[BoostChaserField]["convert"]
				FieldSprinklerLoc:=FieldDefault[BoostChaserField]["sprinkler"]
				FieldSprinklerDist:=FieldDefault[BoostChaserField]["distance"]
				FieldRotateDirection:=FieldDefault[BoostChaserField]["camera"]
				FieldRotateTimes:=FieldDefault[BoostChaserField]["turns"]
				FieldDriftCheck:=FieldDefault[BoostChaserField]["drift"]
				IniWrite(BoostChaserField, "settings\nm_config.ini", "Boost", "LastBoostedField")
				IniWrite(GatherFieldBoostedStart, "settings\nm_config.ini", "Boost", "LastBoostedTime")
				break
			}
		}
		;questing override
		if((BlackQuestCheck || BrownQuestCheck || BuckoQuestCheck || RileyQuestCheck || PolarQuestCheck) && (QuestGatherField && QuestGatherField!="None")){
			fieldOverrideReason:="Quest"
			thisfield:=QuestGatherField
			if (QuestGatherField = FieldName1 && !qs_questPetal()) {
				FieldName:=QuestGatherField
				FieldPattern:=FieldPattern1
				FieldPatternSize:=FieldPatternSize1
				FieldPatternReps:=FieldPatternReps1
				FieldPatternShift:=FieldPatternShift1
				FieldPatternInvertFB:=FieldPatternInvertFB1
				FieldPatternInvertLR:=FieldPatternInvertLR1
				FieldUntilMins:=FieldUntilMins1
				FieldUntilPack:=FieldUntilPack1
				FieldReturnType:=QuestGatherReturnBy
				FieldRotateDirection:=FieldRotateDirection1
				FieldRotateTimes:=FieldRotateTimes1
				FieldSprinklerLoc:=FieldSprinklerLoc1
				FieldSprinklerDist:=FieldSprinklerDist1
				FieldDriftCheck:=FieldDriftCheck1
			} else {
				FieldName:=QuestGatherField
				FieldPattern:=FieldDefault[QuestGatherField]["pattern"]
				FieldPatternSize:=FieldDefault[QuestGatherField]["size"]
				FieldPatternReps:=FieldDefault[QuestGatherField]["width"]
				FieldPatternShift:=FieldDefault[QuestGatherField]["shiftlock"]
				FieldPatternInvertFB:=FieldDefault[QuestGatherField]["invertFB"]
				FieldPatternInvertLR:=FieldDefault[QuestGatherField]["invertLR"]
				FieldUntilMins:=QuestGatherMins
				FieldUntilPack:=FieldDefault[QuestGatherField]["percent"]
				FieldReturnType:=QuestGatherReturnBy
				FieldSprinklerLoc:=FieldDefault[QuestGatherField]["sprinkler"]
				FieldSprinklerDist:=FieldDefault[QuestGatherField]["distance"]
				FieldRotateDirection:=FieldDefault[QuestGatherField]["camera"]
				FieldRotateTimes:=FieldDefault[QuestGatherField]["turns"]
				FieldDriftCheck:=FieldDefault[QuestGatherField]["drift"]
			}
			if (PetalPatternOverride := qs_questPetal()) {
				FieldPattern := "__PetalPattern__"
				FieldPatternSize := "M"
				FieldPatternReps := 1
				FieldPatternShift := 0
				FieldPatternInvertFB := 0
				FieldPatternInvertLR := 0
				FieldDriftCheck := 0
			}
			break
		}
		;Gather in manual planters field override

		if((MPlanterGatherA) && (PlanterMode = 1)) {

			; define available planter gather slots/fields: selected by user for planter gather, with planter in field, and not 'holding at full grown'
			(eligible := []).Length := 3
			Loop 3 {
				if((MPlanterGather%A_Index%) && (PlanterField%A_Index% != "None") && (!MPlanterHold%A_Index%))
					eligible[A_Index] := planterField%A_Index%
			}

			if !(LastPlanterGatherSlot ~= "^(1|2|3)$")
				LastPlanterGatherSlot := 3

			; if at least one slot is available for planter gather, proceed, else revert to gather tab
			if (eligible.Has(1) || eligible.Has(2) || eligible.Has(3)) {

				; find next eligible field and slot
				if 		((eligible.Has(1)) && (((LastPlanterGatherSlot=1) && (!eligible.Has(2)) && (!eligible.Has(3))) || ((LastPlanterGatherSlot=2) && (!eligible.Has(3))) || (LastPlanterGatherSlot=3)))
						{
						LastPlanterGatherSlot:= 1
						field := PlanterField1
						}
				else if ((eligible.Has(2)) && (((LastPlanterGatherSlot=2) && (!eligible.Has(3)) && (!eligible.Has(1))) || ((LastPlanterGatherSlot=3) && (!eligible.Has(1))) || (LastPlanterGatherSlot=1)))
						{
						LastPlanterGatherSlot:= 2
						field := PlanterField2
						}
				else if ((eligible.Has(3)) && (((LastPlanterGatherSlot=3) && (!eligible.Has(1)) && (!eligible.Has(2))) || ((LastPlanterGatherSlot=1) && (!eligible.Has(2))) || (LastPlanterGatherSlot=2)))
						{
						LastPlanterGatherSlot:= 3
						field := PlanterField3
						}

				; set gather field and settings
				fieldOverrideReason:="Manual Planter"
				FieldName:=field
				FieldPattern:=FieldDefault[FieldName]["pattern"]
				FieldPatternSize:=FieldDefault[FieldName]["size"]
				FieldPatternReps:=FieldDefault[FieldName]["width"]
				FieldPatternShift:=FieldDefault[FieldName]["shiftlock"]
				FieldPatternInvertFB:=FieldDefault[FieldName]["invertFB"]
				FieldPatternInvertLR:=FieldDefault[FieldName]["invertLR"]
				FieldUntilMins:=FieldDefault[FieldName]["gathertime"]
				FieldUntilPack:=FieldDefault[FieldName]["percent"]
				FieldReturnType:=FieldDefault[FieldName]["convert"]
				FieldSprinklerLoc:=FieldDefault[FieldName]["sprinkler"]
				FieldSprinklerDist:=FieldDefault[FieldName]["distance"]
				FieldRotateDirection:=FieldDefault[FieldName]["camera"]
				FieldRotateTimes:=FieldDefault[FieldName]["turns"]
				FieldDriftCheck:=FieldDefault[FieldName]["drift"]
				MPlanterGatherDetectionTime:=0

				; write currentfield to file as LastPlanterGatherSlot, to read on next loop
				IniWrite LastPlanterGatherSlot, "settings\nm_config.ini", "Planters", "LastPlanterGatherSlot"

				break
			}

		}

		;Gather in planters+ field override
		if((gotoPlanterField) && (PlanterMode = 2)){
			Loop 3{
				inverseIndex:=(4-A_Index)
				If(PlanterField%inverseIndex%="dandelion" || PlanterField%inverseIndex%="sunflower" || PlanterField%inverseIndex%="mushroom" || PlanterField%inverseIndex%="blue flower" || PlanterField%inverseIndex%="clover" || PlanterField%inverseIndex%="strawberry" || PlanterField%inverseIndex%="spider" || PlanterField%inverseIndex%="bamboo" || PlanterField%inverseIndex%="pineapple" || PlanterField%inverseIndex%="stump" || PlanterField%inverseIndex%="cactus" || PlanterField%inverseIndex%="pumpkin" || PlanterField%inverseIndex%="pine tree" || PlanterField%inverseIndex%="rose" || PlanterField%inverseIndex%="mountain top" || PlanterField%inverseIndex%="pepper" || PlanterField%inverseIndex%="coconut"){
					fieldOverrideReason:="Planter"
					FieldName:=PlanterField%inverseIndex%
					FieldPattern:=FieldDefault[FieldName]["pattern"]
					FieldPatternSize:=FieldDefault[FieldName]["size"]
					FieldPatternReps:=FieldDefault[FieldName]["width"]
					FieldPatternShift:=FieldDefault[FieldName]["shiftlock"]
					FieldPatternInvertFB:=FieldDefault[FieldName]["invertFB"]
					FieldPatternInvertLR:=FieldDefault[FieldName]["invertLR"]
					FieldUntilMins:=FieldDefault[FieldName]["gathertime"]
					FieldUntilPack:=FieldDefault[FieldName]["percent"]
					FieldReturnType:=FieldDefault[FieldName]["convert"]
					FieldSprinklerLoc:=FieldDefault[FieldName]["sprinkler"]
					FieldSprinklerDist:=FieldDefault[FieldName]["distance"]
					FieldRotateDirection:=FieldDefault[FieldName]["camera"]
					FieldRotateTimes:=FieldDefault[FieldName]["turns"]
					FieldDriftCheck:=FieldDefault[FieldName]["drift"]
					break 2
				}
			}
		}
		FieldName:=FieldName%CurrentFieldNum%
		FieldPattern:=FieldPattern%CurrentFieldNum%
		FieldPatternSize:=FieldPatternSize%CurrentFieldNum%
		FieldPatternReps:=FieldPatternReps%CurrentFieldNum%
		FieldPatternShift:=FieldPatternShift%CurrentFieldNum%
		FieldPatternInvertFB:=FieldPatternInvertFB%CurrentFieldNum%
		FieldPatternInvertLR:=FieldPatternInvertLR%CurrentFieldNum%
		FieldUntilMins:=FieldUntilMins%CurrentFieldNum%
		FieldUntilPack:=FieldUntilPack%CurrentFieldNum%
		FieldReturnType:=FieldReturnType%CurrentFieldNum%
		FieldSprinklerLoc:=FieldSprinklerLoc%CurrentFieldNum%
		FieldSprinklerDist:=FieldSprinklerDist%CurrentFieldNum%
		FieldRotateDirection:=FieldRotateDirection%CurrentFieldNum%
		FieldRotateTimes:=FieldRotateTimes%CurrentFieldNum%
		FieldDriftCheck:=FieldDriftCheck%CurrentFieldNum%
	}
		;announce field change if leader mode (TadSync)
	if (FieldFollowingCheck && FieldFollowingFollowMode="Leader" && LastAnnouncedField!=FieldName)
		tadsync_CheckAnnounceField(FieldName)

	nm_updateAction("Gather")
	;close all menus
	nm_OpenMenu()
	;reset
	if(fieldOverrideReason="None" || fieldOverrideReason="Boost") {
		boostResetStart := A_TickCount
		nm_ConvertTrace("Boost chase: nm_Reset(1) start", boostResetStart)
		nm_Reset(1)
		nm_ConvertTrace("Boost chase: nm_Reset(1) complete", boostResetStart)
		;check if gathering field is boosted
		blueBoosterFields:=Map("Pine Tree", PineTreeBoosterCheck, "Bamboo", BambooBoosterCheck, "Blue Flower", BlueFlowerBoosterCheck, "Stump", StumpBoosterCheck)
		redBoosterFields:=Map("Rose", RoseBoosterCheck, "Strawberry", StrawberryBoosterCheck, "Mushroom", MushroomBoosterCheck, "Pepper", PepperBoosterCheck)
		mountainBoosterfields:=Map("Cactus", CactusBoosterCheck, "Pumpkin", PumpkinBoosterCheck, "Pineapple", PineappleBoosterCheck, "Spider", SpiderBoosterCheck, "Clover", CloverBoosterCheck, "Dandelion", DandelionBoosterCheck, "Sunflower", SunflowerBoosterCheck)
		otherFields:=Map("Coconut", CoconutBoosterCheck, "Mountain Top", 1)
		loop 1 {
			GatherFieldBoosted:=0
			;blue
			for value, enabled in blueBoosterFields {
				if(enabled && nm_fieldBoostCheck(value, 3) && FieldName=value) {
					if((nowUnix()-GatherFieldBoostedStart)>2700 && nm_fieldBoostCheck(value, 0)) {
						GatherFieldBoostedStart:=nowUnix()
					}
					if((nowUnix()-GatherFieldBoostedStart)<1800) {
						GatherFieldBoosted:=1
						break
					}
				}
			}
			if(GatherFieldBoosted)
				break
			;mountain
			for value, enabled in mountainBoosterFields {
				if(enabled && nm_fieldBoostCheck(value, 3) && FieldName=value) {
					if((nowUnix()-GatherFieldBoostedStart)>2700  && nm_fieldBoostCheck(value, 0)) {
						GatherFieldBoostedStart:=nowUnix()
					}
					if((nowUnix()-GatherFieldBoostedStart)<1800) {
						GatherFieldBoosted:=1
						break
					}
				}
			}
			if(GatherFieldBoosted)
				break
			;red
			for value, enabled in redBoosterFields {
				if(enabled && nm_fieldBoostCheck(value, 3) && FieldName=value) {
					if((nowUnix()-GatherFieldBoostedStart)>2700  && nm_fieldBoostCheck(value, 0)) {
						GatherFieldBoostedStart:=nowUnix()
					}
					if((nowUnix()-GatherFieldBoostedStart)<1800) {
						GatherFieldBoosted:=1
						break
					}
				}
			}
			if(GatherFieldBoosted)
				break
			;other
			for value, enabled in otherFields {
				if(enabled && nm_fieldBoostCheck(value, 1) && FieldName=value) {
					if((nowUnix()-GatherFieldBoostedStart)>2700 && nm_fieldBoostCheck(value, 0)) {
						GatherFieldBoostedStart:=nowUnix()
					}
					if((nowUnix()-GatherFieldBoostedStart)<1800) {
						GatherFieldBoosted:=1
						break
					}
				}
			}
		}
	} else {
		nm_Reset()
	}
	nm_setStatus("Traveling", FieldName)
	;go to field
	nm_gotoField(FieldName)
	nm_autoFieldBoost(FieldName)
	nm_fieldBoostGlitter()
	pl_planterTimeUpdate(FieldName)
	field_limit := DurationFromSeconds(FieldUntilMins*60, "mm:ss")
	ConvertGatherFlag := 1
	if(fieldOverrideReason="None") {
		nm_setStatus("Gathering", FieldName (GatherFieldBoosted ? " - Boosted" : "") "`nLimit " field_limit " - " FieldPattern " - " FieldPatternSize " - " FieldSprinklerLoc " " FieldSprinklerDist)
	} else if(fieldOverrideReason="Quest") {
		if ((RotateQuest = "Polar") || (RotateQuest = "Black"))
			ConvertGatherFlag := 0
		if !qs_questGatherCheck(true) {
			QuestGatherField := "None"
			nm_OpenMenu()
			return
		}
		nm_setStatus("Gathering", RotateQuest . " " . fieldOverrideReason . " - " . FieldName "`nLimit " field_limit " - " FieldPattern " - " FieldPatternSize " - " FieldSprinklerLoc " " FieldSprinklerDist)
	} else {
		nm_setStatus("Gathering", fieldOverrideReason . " - " . FieldName "`nLimit " field_limit " - " FieldPattern " - " FieldPatternSize " - " FieldSprinklerLoc " " FieldSprinklerDist)
	}
	;set sprinkler
	nm_setSprinkler(FieldName, FieldSprinklerLoc, FieldSprinklerDist)
	;rotate
	if (FieldRotateDirection != "None") {
		direction:=FieldRotateDirection
		sendinput "{" Rot%direction% " " FieldRotateTimes "}"
	}
	;determine if facing corner
	FacingFieldCorner:=0
	if((FieldName="pine tree" && ((FieldSprinklerLoc="upper" || FieldSprinklerLoc="upper left") && FieldRotateDirection="left" && FieldRotateTimes=1)) || ((FieldName="pineapple" && (FieldSprinklerLoc="upper left" && FieldRotateDirection="left" && FieldRotateTimes=1))) || (FieldName="spider" && ((FieldSprinklerLoc="upper" || FieldSprinklerLoc="upper left") && FieldRotateDirection="left" && FieldRotateTimes=1))) {
		FacingFieldCorner:=1
	}
	;set direction keys
	;foward/back
	if(FieldPatternInvertFB){
		TCFBKey:=BackKey
		AFCFBKey:=FwdKey
	} else {
		TCFBKey:=FwdKey
		AFCFBKey:=BackKey
	}
	if(FieldPatternInvertLR){
		TCLRKey:=RightKey
		AFCLRKey:=LeftKey
	} else {
		TCLRKey:=LeftKey
		AFCLRKey:=RightKey
	}
		;set field colour (for per-booster glitter timing)
	field_type := "None"
	if (FieldName="Pine Tree" || FieldName="Bamboo" || FieldName="Blue Flower" || FieldName="Stump")
		field_type := "Blue"
	if (FieldName="Rose" || FieldName="Strawberry" || FieldName="Mushroom" || FieldName="Pepper")
		field_type := "Red"
	if (FieldName="Sunflower" || FieldName="Dandelion" || FieldName="Clover" || FieldName="Spider" || FieldName="Cactus" || FieldName="Pumpkin" || FieldName="Pineapple")
		field_type := "Mountain"

	;set FDC switch
	FDCEnabled := (FieldDriftCheck && (FieldPattern != "Stationary"))

	;gather loop
	hwnd := GetRobloxHWND()
	offsetY := GetYOffset(hwnd)
	GetRobloxClientPos(hwnd)
	MouseMove windowX+350, windowY+offsetY+100
	inactiveHoney:=0
	bypass:=0
	interruptReason := ""
	GatherStartTime:=gatherStart:=nowUnix()
	if(FieldPatternShift) {
		nm_setShiftLock(1)
	}
	boostTotalDuration := nm_GetBoostTotalDuration()
	while(((nowUnix()-gatherStart)<(FieldUntilMins*60)) || (PFieldGuidExtend && FieldGuidDetected && (nowUnix()-gatherStart)<(FieldUntilMins*60+PFieldGuidExtend*60) && (nowUnix()-GatherFieldBoostedStart)>boostTotalDuration && (nowUnix()-LastGlitter)>boostTotalDuration) || (PPopStarExtend && HasPopStar && PopStarActive)){
		if !fieldPatternShift
			MouseMove windowX+350, windowY+GetYOffset()+100
		if(!DisableToolUse)
			Click "Down"
		nm_gather(FieldPattern, A_Index, FieldPatternSize, FieldPatternReps, FacingFieldCorner)

		while ((GetKeyState("F14") && (A_Index <= 3600)) || (A_Index = 1)) { ; timeout 3m
			;use glitter
			if (Mod(A_Index, 20) = 1) { ; every 1s
				if (!nm_HandlePinePreGlitter(FieldName, field_type) && PFieldBoosted && (nowUnix()-GatherFieldBoostedStart)>870 && (nowUnix()-GatherFieldBoostedStart)<900 && (nowUnix()-LastGlitter)>900 && GlitterKey!="none" && fieldOverrideReason="None") { ;between 14.5 and 15 mins
					nm_SpamGlitterKey()
					LastGlitter:=nowUnix()
					IniWrite LastGlitter, "settings\nm_config.ini", "Boost", "LastGlitter"
					nm_DebugGlitterPress("Gather", FieldName)
					nm_setStatus("Boosted", "Glitter: Gather")
				}
				nm_autoFieldBoost(FieldName)
				nm_fieldBoostGlitter()
			}

			;high priority interrupts
			if (Mod(A_Index, 5) = 1) {
				nm_CheckBoostLeaseWarning()
				if tadsync_ShouldInterruptFollowing(FieldName) {
					interruptReason := "Following"
					break
				} ; every 250ms
				if mondointerrupt_ShouldTrigger() {
					nm_MondoGatherInterruptCleanup()
					mondointerrupt_Handle()
					return
				}
				; BOOST LEASE GATHER START
				if nm_GetBoostLeaseGatherAction() {
					nm_HandleBoostLeaseGlitter(FieldName, "Gather Lease")
				}
				; BOOST LEASE GATHER END
				; BOOST LEASE STICKER START
				if nm_StickerStackInterrupt() {
					if nm_IsBoostLeaseNearWindow() {
						PendingStickerStackAfterExtend := 1
					} else {
						Click "Up"
						nm_endWalk()
						nm_setShiftLock(0)
						nm_HandleStickerStackInterrupt(1, 1, 1)
						return
					}
				}
				; BOOST LEASE STICKER END
				if nm_BlueBoosterInterrupt() {
					interruptReason := "Blue Booster Ready"
					break
				}
				if DisconnectCheck() {
					interruptReason := "Disconnect"
					break
				}
				if youDied {
					interruptReason := "You Died!"
					break
				}
				if nm_NightInterrupt() {
					interruptReason := "Night"
					break
				}
			}
			if (Mod(A_Index, 20) = 1) { ; every 1s
				;full backpack
				if (BackpackPercentFiltered>=(FieldUntilPack-2)) {
					if((BackpackPercentFiltered>=(FieldUntilPack < 90 ? 98 : FieldUntilPack-2)) && ((nowUnix()-LastMicroConverter)>30) && ((MicroConverterKey!="none" && !PFieldBoosted) || (MicroConverterKey!="none" && PFieldBoosted && GatherFieldBoosted))) { ;30 seconds cooldown
						Send "{" MicroConverterKey "}"
						LastMicroConverter:=nowUnix()
						IniWrite LastMicroConverter, "settings\nm_config.ini", "Boost", "LastMicroConverter"
					} else if ((nowUnix()-LastMicroConverter)>10) {
						interruptReason := "Backpack exceeds " .  FieldUntilPack . " percent"
						;use glitter early if boosted and close to glitter time
						if(PFieldBoosted && (nowUnix()-GatherFieldBoostedStart)>830 && (nowUnix()-GatherFieldBoostedStart)<900 && (nowUnix()-LastGlitter)>900 && GlitterKey!="none" && (fieldOverrideReason="None" || fieldOverrideReason="Boost")){ ;between 13.8 and 15 mins
							nm_SpamGlitterKey()
							LastGlitter:=nowUnix()
							IniWrite LastGlitter, "settings\nm_config.ini", "Boost", "LastGlitter"
							nm_DebugGlitterPress("Backpack", FieldName)
							nm_setStatus("Boosted", "Glitter: Backpack")
						}
						break
					}
				}
				;inactive honey
				if (BackpackPercentFiltered<FieldUntilPack) {
					inactiveHoney := (nm_activeHoney() = 0) ? inactiveHoney + 1 : 0
					if (inactiveHoney>30) {
						interruptReason := "Inactive Honey"
						GameFrozenCounter++
						break
					}
				}
				;boost is over
				if (fieldOverrideReason="Boost" && (nowUnix() >= nm_GetBoostChaseDeadline())) {
					nm_ClearBoostLeaseState(1)
					interruptReason := "Boost Over"
					break
				}
				;mondo
				if nm_MondoInterrupt(){
					nm_MondoGatherInterruptCleanup()
					mondointerrupt_Handle()
					return
				}
			}
			if (Mod(A_Index, 100) = 1) { ; every 5s
				;quest interrupts
				if fieldOverrideReason = "Quest" && (!%RotateQuest%QuestCheck || !qs_questGatherCheck()) {
					QuestGatherField := "None"
					interruptReason := "Next Quest Step"
					break
				}
			}

			;low priority interrupts
			if (Mod(A_Index, 20) = 1) {
				;continue if boosted
				if nm_GatherBoostInterrupt()
					continue
				if nm_BlueBoosterInterrupt() {
					interruptReason := "Blue Booster Ready"
					break
				}
				;Manual planter gather interrupt
				if ((fieldOverrideReason="Manual Planter") && (PlanterMode = 1) && (MPlanterGatherA)) {
					;interrupt if
					if (((nowUnix() >= PlanterHarvestTime1) && (eligible.Has(1))) || ((nowUnix() >= PlanterHarvestTime2) && (eligible.Has(2))) || ((nowUnix() >= PlanterHarvestTime3) && (eligible.Has(3)))) {
						interruptReason := "Planter Harvest"
						break
					}
				}
				if nm_BugrunInterrupt() {
					interruptReason := "Kill Bugs"
					break
				}
				if nm_BeesmasInterrupt() {
					interruptReason := "Beesmas Machine"
					break
				}
				if nm_MemoryMatchInterrupt() {
					interruptReason := "Memory Match"
					break
				}
			}
			Sleep 50
		}

		Click "Up"
		if interruptReason {
			bypass := (interruptReason ~= "i)Disconnect|You Died!|Night|Inactive Honey")
			if (!bypass && InStr(patterns[FieldPattern], ";@NoInterrupt"))
				KeyWait "F14", "T180 L"
			break
		}
		(FDCEnabled) && nm_fieldDriftCompensation()
		;update current field planter progress every 2 minutes during planter gather
		if ((fieldOverrideReason="Manual Planter") && (PlanterMode = 1) && (MPlanterGatherA) && ((nowUnix()-MPlanterGatherDetectionTime)>120) && !nm_GatherBoostInterrupt()) {
			pl_planterTimeUpdate(FieldName, 0)
			MPlanterGatherDetectionTime := nowUnix()
		}
	}
	nm_endWalk()

	if (interruptReason = "Sticker Stack Ready") {
		if(GatherStartTime) {
			TotalGatherTime:=TotalGatherTime+(nowUnix()-GatherStartTime)
			SessionGatherTime:=SessionGatherTime+(nowUnix()-GatherStartTime)
		}
		GatherStartTime:=0
		nm_HandleStickerStackInterrupt(1, 1, 1)
		return
	}

	if (PFieldBoosted && !youDied && (interruptReason != "Disconnect") && (nowUnix()-GatherFieldBoostedStart)>780 && (nowUnix()-GatherFieldBoostedStart)<900 && (nowUnix()-LastGlitter)>900 && GlitterKey!="none" && (fieldOverrideReason="None" || fieldOverrideReason="Boost")) {
		nm_SpamGlitterKey()
		LastGlitter:=nowUnix()
		IniWrite LastGlitter, "settings\nm_config.ini", "Boost", "LastGlitter"
		nm_DebugGlitterPress("Leaving Field", FieldName)
		nm_setStatus("Boosted", "Glitter: Leaving Field")
	}

	; set gather ended status
	gatherDuration := DurationFromSeconds(nowUnix()-gatherStart, "mm:ss")
	nm_setStatus("Gathering", "Ended`nTime " gatherDuration " - " (interruptReason ? (InStr(interruptReason, "Backpack exceeds") ? "Bag Limit" : interruptReason) : "Time Limit") " - Return: " FieldReturnType)

	if(GatherStartTime) {
		TotalGatherTime:=TotalGatherTime+(nowUnix()-GatherStartTime)
		SessionGatherTime:=SessionGatherTime+(nowUnix()-GatherStartTime)
	}
	GatherStartTime:=0
	nm_setShiftLock(0)
	if(bypass = 0){
		;rotate back
		if (FieldRotateDirection != "None") {
			direction:=(FieldRotateDirection = "left") ? "right" : "left"
			sendinput "{" Rot%direction% " " FieldRotateTimes "}"
		}
		;close quest log if necessary
		nm_OpenMenu()
		;check any planter progress
		pl_planterTimeUpdate(FieldName)
		;whirligig
		if (WhirligigKey!="None" && (nowUnix()-LastWhirligig)>180
		&& (!PFieldBoosted || (PFieldBoosted && GatherFieldBoosted))){
			WhirligigReturn()
		} else if(FieldReturnType="walk") { ;walk back
			nm_walkFrom(FieldName)
			DisconnectCheck()
			;Honey Wreath
			if BeesmasActive && ((interruptReason = "") || InStr(interruptReason, "Backpack exceeds"))
				nm_Wreath()
			nm_findHiveSlot()
		} ;reset back otherwise
	}
	nm_currentFieldDown()
	utc_min := FormatTime(A_NowUTC, "m")
	if(CurrentField="mountain top" && (utc_min>=0 && utc_min<15)) ;mondo dangerzone! skip over this field if possible
		nm_currentFieldDown()

	WhirligigReturn(){
		pBMScreen := Gdip_BitmapFromScreen(WindowX+WindowWidth*0.5-260 "|" WindowY+WindowHeight-101 "|" 75*7 "|" 66) ;hotbar
		if (Gdip_ImageSearch(pBMScreen,bitmaps["whirligigslot"], , , , , , 10, ,3) = 1) {
			Gdip_DisposeImage(pBMScreen)
			Send "{" WhirligigKey "}"
			sleep(2000) ; make sure the player is on the ground

			Send "{ " RotDown " 10}{ " RotUp " 7}{" ZoomIn " 10}"

			if !nm_HiveCameraDirection(true) ; fromWhirligig flag
				nm_setStatus("Warning", "Unable to confirm hive!")

			LastWhirligig:=nowUnix()
			IniWrite LastWhirligig, "settings\nm_config.ini", "Boost", "LastWhirligig"
			nm_convert() ;convert all pollen, then reset if needed.
		} else {
			nm_setStatus("Warning", "No Whirligigs")
			Gdip_DisposeImage(pBMScreen)
		}
	}
}
nm_gather(pattern, index, patternsize:="M", reps:=1, facingcorner:=0){
	if !patterns.Has(pattern) {
		global FieldPattern
		nm_setStatus("Error", "Pattern '" pattern "' does not exist!`nChanged back to '" (FieldPattern := pattern := StandardFieldDefault[FieldName]["pattern"]) "'")
		IniWrite FieldDefault[FieldName]["pattern"] := pattern, "settings\field_config.ini", FieldName, "pattern"
	}

	size := (patternsize="XS") ? 0.25
		: (patternsize="S") ? 0.5
		: (patternsize="L") ? 1.5
		: (patternsize="XL") ? 2
		: 1 ; medium (default)

	petalCalibSeed := (pattern = "__PetalPattern__") ? nm_getPetalCalibSeedScript() : ""
	bloomSeed := (GatherBlooms && pattern != "__PetalPattern__") ? "MovementInterrupt := BloomGather(), MovementInterrupt.Start()" : ""

	DetectHiddenWindows 1
	if ((index = 1) || !WinExist("ahk_class AutoHotkey ahk_pid " currentWalk.pid))
	{
		nm_createWalk(bloomSeed ? nm_BloomPatternSource(patterns[pattern]) : patterns[pattern], "pattern",
			(
			'
			' nm_PathVars(true) '
			size:=' size '
			reps:=' reps '
			facingcorner:=' facingcorner '

			FieldName:="' FieldName '"
			FieldPattern:="' FieldPattern '"
			FieldPatternSize:="' FieldPatternSize '"
			FieldPatternReps:=' FieldPatternReps '
			FieldPatternShift:=' FieldPatternShift '
			FieldPatternInvertFB:=' FieldPatternInvertFB '
			FieldPatternInvertLR:=' FieldPatternInvertLR '
			FieldUntilMins:=' FieldUntilMins '
			FieldUntilPack:=' FieldUntilPack '
			FieldReturnType:="' FieldReturnType '"
			FieldSprinklerLoc:="' FieldSprinklerLoc '"
			FieldSprinklerDist:=' FieldSprinklerDist '
			FieldRotateDirection:="' FieldRotateDirection '"
			FieldRotateTimes:=' FieldRotateTimes '
			FieldDriftCheck:=' FieldDriftCheck '
			' petalCalibSeed '
			' bloomSeed '
			'
			)
		) ; create / replace cycled walk script for this gather session
	}
	else
		Send "{F13}" ; start new cycle
	DetectHiddenWindows 0

	if (KeyWait("F14", "D T5 L") = 0) ; wait for pattern start
		nm_endWalk()
}
nm_getPetalCalibSeedScript() {
	global PetalCalibCache, FieldName, FieldRotateDirection, FieldRotateTimes
	hwnd := GetRobloxHWND(), width := 0, height := 0
	if hwnd
		try WinGetClientPos(,, &width, &height, "ahk_id " hwnd)
	context := hwnd "|" FieldName "|" FieldRotateDirection "|" FieldRotateTimes "|" width "|" height
	if (width <= 0 || height <= 0 || context != PetalCalibCache.context)
		PetalCalibCache.ready := 0
	PetalCalibCache.context := context
	return
	(
	'
	__petalCalibParentHwnd:=' A_ScriptHwnd '
	__petalCalibReady:=' (PetalCalibCache.ready ? 1 : 0) '
	__petalCalibVfX:=' PetalCalibCache.vfX '
	__petalCalibVfY:=' PetalCalibCache.vfY '
	__petalCalibVrX:=' PetalCalibCache.vrX '
	__petalCalibVrY:=' PetalCalibCache.vrY '
	__petalCalibVfSign:=' PetalCalibCache.vfSign '
	__petalCalibVrSign:=' PetalCalibCache.vrSign '
	'
	)
}
nm_KeyVars() {
	return
	(
	'
	FwdKey:="' FwdKey '"
	LeftKey:="' LeftKey '"
	BackKey:="' BackKey '"
	RightKey:="' RightKey '"
	RotLeft:="' RotLeft '"
	RotRight:="' RotRight '"
	RotUp:="' RotUp '"
	RotDown:="' RotDown '"
	ZoomIn:="' ZoomIn '"
	ZoomOut:="' ZoomOut '"
	SC_E:="' SC_E '"
	SC_R:="' SC_R '"
	SC_L:="' SC_L '"
	SC_Esc:="' SC_Esc '"
	SC_Enter:="' SC_Enter '"
	SC_LShift:="' SC_LShift '"
	SC_Space:="' SC_Space '"
	SC_1:="' SC_1 '"
	TCFBKey:="' TCFBKey '"
	AFCFBKey:="' AFCFBKey '"
	TCLRKey:="' TCLRKey '"
	AFCLRKey:="' AFCLRKey '"
	'
	)
}
nm_Walk(tiles, MoveKey1, MoveKey2:=0){ ; string form of the function which holds MoveKey1 (and optionally MoveKey2) down for 'tiles' tiles, not to be confused with the pure form in nm_createWalk below
	return
	(
	'Send "{' MoveKey1 ' down}' (MoveKey2 ? '{' MoveKey2 ' down}"' : '"') '
	Walk(' tiles ')
	Send "{' MoveKey1 ' up}' (MoveKey2 ? '{' MoveKey2 ' up}"' : '"')
	)
}
nm_createWalk(movement, name:="", vars:="") ; this function generates the 'walk' code and runs it for a given 'movement' (AHK code string), using movespeed correction if 'NewWalk' is enabled and legacy movement otherwise
{
	global NewWalk
	; F13 is used by 'natro_macro.ahk' to tell 'walk' to complete a cycle
	; F14 is held down by 'walk' to indicate that the cycle is in progress, then released when the cycle is finished
	; F16 can be used by any script to pause / unpause the walk script, when unpaused it will resume from where it left off

	DetectHiddenWindows 1 ; allow communication with walk script

	if WinExist("ahk_pid " currentWalk.pid " ahk_class AutoHotkey")
		nm_endWalk()


	script :=
	(
	'
	#SingleInstance Off
	#NoTrayIcon
	ProcessSetPriority("AboveNormal")
	KeyHistory 0
	ListLines 0
	OnExit(ExitFunc)

	#Include "%A_ScriptDir%\lib"
	#Include "Gdip_All.ahk"
	#Include "Gdip_ImageSearch.ahk"
	#Include "HyperSleep.ahk"
	#Include "Roblox.ahk"
	#Include "Chroma.ahk"
	#Include "BloomGather.ahk"
	'
	)

	; #Include Walk.ahk performs most of the initialisation, i.e. creating bitmaps and storing the necessary functions
	; MoveSpeedNum must contain the exact in-game movespeed without buffs so the script can calculate the true base movespeed

	. (NewWalk ?
	(
	'
	#Include "Walk.ahk"

	movespeed := ' MoveSpeedNum '
	both            := (Mod(movespeed*1000, 1265) = 0) || (Mod(Round((movespeed+0.005)*1000), 1265) = 0)
	hasty_guard     := (both || Mod(movespeed*1000, 1100) < 0.00001)
	gifted_hasty    := (both || Mod(movespeed*1000, 1150) < 0.00001)
	base_movespeed  := round(movespeed / (both ? 1.265 : (hasty_guard ? 1.1 : (gifted_hasty ? 1.15 : 1))), 0)
	'
	) :
	(
	'
	#Include "nm_OCR.ahk" ; OCR for prompts in paths (Walk.ahk includes it for NewWalk)
	(bitmaps := Map()).CaseSense := 0
	pToken := Gdip_Startup()
	Walk(param, *) => HyperSleep(4000/' MoveSpeedNum '*param)
	'
	))

	. (
	(
	'
	offsetY := ' GetYOffset() '

	' nm_KeyVars() '
	' vars '

	start()
	return

	nm_Walk(tiles, MoveKey1, MoveKey2:=0)
	{
		Send "{" MoveKey1 " down}" (MoveKey2 ? "{" MoveKey2 " down}" : "")
		' (NewWalk ? 'Walk(tiles)' : ('HyperSleep(4000/' MoveSpeedNum '*tiles)')) '
		Send "{" MoveKey1 " up}" (MoveKey2 ? "{" MoveKey2 " up}" : "")
	}

	F13::
		start(hk?)
		{
			Send "{F14 down}"
			' movement '
			Send "{F14 up}"
		}

	F16::
	{
		global __bloomPauseElapsed
		static pausedAt := 0
		static key_states := Map(LeftKey,0, RightKey,0, FwdKey,0, BackKey,0, "LButton",0, "RButton",0, SC_E,0)
		if A_IsPaused
		{
			__bloomPauseElapsed := (IsSet(__bloomPauseElapsed) ? __bloomPauseElapsed : 0) + A_TickCount - pausedAt
			for k,v in key_states
				if (v = 1)
					Send "{" k " down}"
		}
		else
		{
			pausedAt := A_TickCount
			for k,v in key_states
			{
				key_states[k] := GetKeyState(k)
				Send "{" k " up}"
			}
		}
		Pause -1
	}

	ExitFunc(*)
	{
		Send "{' LeftKey ' up}{' RightKey ' up}{' FwdKey ' up}{' BackKey ' up}{' SC_Space ' up}{F14 up}{' SC_E ' up}"
		try Gdip_Shutdown(pToken)
	}
	'
	)) ; this is just ahk code, it will be executed as a new script

	shell := ComObject("WScript.Shell")
	exec := shell.Exec('"' exe_path64 '" /script /force *')
	exec.StdIn.Write(script), exec.StdIn.Close()

	if WinWait("ahk_class AutoHotkey ahk_pid " exec.ProcessID, , 20) {
		DetectHiddenWindows 0
		currentWalk.pid := exec.ProcessID, currentWalk.name := name
		return 1
	}
	else {
		DetectHiddenWindows 0
		return 0
	}
}
nm_endWalk() ; this function ends the walk script
{
	global currentWalk
	if ((DllCall("GetAsyncKeyState", "Int", 0x7D, "Short") & 0x8000) && !GetKeyState("F14"))
	{
		thisThread := DllCall("GetCurrentThreadId", "UInt")
		robloxThread := DllCall("GetWindowThreadProcessId", "Ptr", GetRobloxHWND(), "Ptr", 0, "UInt")
		if DllCall("AttachThreadInput", "UInt", thisThread, "UInt", robloxThread, "Int", 1)
			DllCall("AttachThreadInput", "UInt", thisThread, "UInt", robloxThread, "Int", 0)
	}
	DetectHiddenWindows 1
	try WinClose "ahk_class AutoHotkey ahk_pid " currentWalk.pid
	DetectHiddenWindows 0
	currentWalk.pid := currentWalk.name := ""
	; if issues, we can check if closed, else kill and force keys up
}
nm_loot(length, reps, direction, tokenlink:=0){ ; length in tiles instead of ms (old)
	global FwdKey, LeftKey, BackKey, RightKey, KeyDelay, bitmaps

	movement :=
	(
	'
	loop ' reps ' {
		' nm_Walk(length, FwdKey) '
		' nm_Walk(1.5, %direction%Key) '
		' nm_Walk(length, BackKey) '
		' nm_Walk(1.5, %direction%Key) '
	}
	'
	)

	nm_createWalk(movement)
	KeyWait "F14", "D T5 L"

	if (tokenlink = 0) ; wait for pattern finish
		KeyWait "F14", "T" length*reps " L"
	else ; wait for token link or pattern finish
	{
		GetRobloxClientPos()
		Sleep 1000 ; primary delay, only accept token links after this
		DllCall("GetSystemTimeAsFileTime","int64p",&s:=0)
		n := s, f := s+length*reps*10000000 ; timeout at length * reps
		while ((n < f) && GetKeyState("F14"))
		{
			pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth-400 "|" windowY+windowHeight-400 "|400|400")
			if (Gdip_ImageSearch(pBMScreen, bitmaps["tokenlink"], , , , , , 50, , 7) = 1)
			{
				Gdip_DisposeImage(pBMScreen)
				break
			}
			Gdip_DisposeImage(pBMScreen)
			Sleep 50
			DllCall("GetSystemTimeAsFileTime","int64p",&n)
		}
	}
	nm_endWalk()
}
nm_ConvertRenewGlitter(fieldName) {
	global GlitterKey, LastGlitter, GatherFieldBoostedStart, PFieldBoostExtend, fieldOverrideReason, BoostLeaseNearDiscordNotice
	if (GlitterKey = "none" || fieldName = "None")
		return 0
	nm_setStatus("Traveling", "Glitter Renewal -> " fieldName)
	nm_gotoField(fieldName)
	Sleep 1000
	PFieldBoostExtend := 1
	LastGlitter := nowUnix()
	IniWrite LastGlitter, "settings\nm_config.ini", "Boost", "LastGlitter"
	nm_SpamGlitterKey()
	nm_DebugGlitterPress("Convert Renewal", fieldName)
	nm_RunPendingStickerStackAfterExtend()
	Sleep 500
	fieldOverrideReason := "Boost"
	BoostLeaseNearDiscordNotice := 0
	IniWrite fieldName, "settings\nm_config.ini", "Boost", "LastBoostedField"
	nm_setStatus("Boosted", "Glitter Renewed - Returning to Convert")
	nm_walkFrom(fieldName)
	nm_findHiveSlot()
	return 1
}

nm_convert(ignoreActiveConvertState := 0, forceBalloonConvert := 0){
	global AFBrollingDice, AFBuseGlitter, AFBuseBooster, CurrentField, HiveConfirmed, EnzymesKey, LastEnzymes
		, ConvertStartTime, TotalConvertTime, SessionConvertTime
		, BackpackPercent, BackpackPercentFiltered
		, PFieldBoosted, PFieldBoostExtend, GatherFieldBoosted, GatherFieldBoostedStart, LastGlitter, GlitterKey
		, GameFrozenCounter, LastConvertBalloon, ConvertBalloon, ConvertMins, HiveBees, ConvertGatherFlag, LastStickerStackUse, LastStickerStack, StickerStackCheck, StickerStackTimer, DailyReconnectPending, ReconnectSyncBroadcastPending, EnzymesBoostedOnly

	if (nm_NightInterrupt() || nm_MondoInterrupt())
		return
	if mondointerrupt_ShouldTrigger() {
		mondointerrupt_Handle()
		return
	}
	if nm_HandleStickerStackInterrupt(1, 0, 0)
		return
	if mondointerrupt_ShouldTrigger() {
		mondointerrupt_Handle()
		return
	}
	if nm_HandleStickerStackInterrupt(1, 0, 0)
		return
	if mondointerrupt_ShouldTrigger() {
		mondointerrupt_Handle()
		return
	}
	if nm_HandleStickerStackInterrupt(1, 0, 0)
		return

	hwnd := GetRobloxHWND()
	offsetY := GetYOffset(hwnd)
	GetRobloxClientPos(hwnd)
	pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY+36 "|400|120")
	if ((HiveConfirmed = 0) || (!ignoreActiveConvertState && state = "Converting") || (Gdip_ImageSearch(pBMScreen, bitmaps["e_button"], , , , , , 2, , 6) = 0)) {
		Gdip_DisposeImage(pBMScreen)
		return
	}
	if ((Gdip_ImageSearch(pBMScreen, bitmaps["makehoney"], , , , , , 2, , 2) = 1) || nm_OCRMakeHoney(pBMScreen)) {
		SendInput "{" SC_E " down}"
		Sleep 100
		SendInput "{" SC_E " up}"
	}
	Gdip_DisposeImage(pBMScreen)
	ConvertStartTime:=nowUnix()
	ConvertTraceStart:=A_TickCount
	nm_ConvertTrace("Convert: start")
	inactiveHoney:=0
	ballooncomplete:=0
	;empty pack
	if (BackpackPercentFiltered > 0) {
		nm_setStatus("Converting", "Backpack")
		while (((BackpackConvertTime := nowUnix()-ConvertStartTime)<300) && (BackpackPercentFiltered>0)) { ;5 mins
			loopTick := A_TickCount
			nm_ConvertTrace("Backpack: loop tick start", loopTick)
			Sleep 1000
			nm_AutoFieldBoost(currentField)
			nm_ConvertTrace("Backpack: AFB check done", loopTick)
			if(AFBuseGlitter || AFBuseBooster) {
				nm_setStatus("Interrupted", "AFB")
				return
			}
			if (disconnectcheck()) {
				return
			}
			nm_ConvertTrace("Backpack: disconnectcheck", loopTick)
			if nm_HandleStickerStackInterrupt(1, 0, 0)
				return
			nm_ConvertTrace("Backpack: sticker stack check", loopTick)
			nm_CheckBoostLeaseWarning()
			if nm_GetBoostLeaseAction() {
				nm_ConvertRenewGlitter(FieldName)
			}
			if mondointerrupt_ShouldTrigger() {
				mondointerrupt_Handle()
				return
			}
			nm_ConvertTrace("Backpack: checks complete", loopTick)
			inactiveHoney := (nm_activeHoney() = 0) ? inactiveHoney + 1 : 0
			if (BackpackConvertTime>60 && inactiveHoney>30) {
				nm_setStatus("Interrupted", "Inactive Honey")
				GameFrozenCounter++
				return
			}
			GetRobloxClientPos(hwnd)
			pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY+36 "|" windowWidth//2+200 "|" windowHeight-offsetY-36)
			if ((Gdip_ImageSearch(pBMScreen, bitmaps["makehoney"], , , , 400, 120, 2, , 2) = 1) || nm_OCRMakeHoney(pBMScreen)) {
				SendInput "{" SC_E " down}"
				Sleep 100
				SendInput "{" SC_E " up}"
			}
			if (Gdip_ImageSearch(pBMScreen, bitmaps["e_button"], , , , 400, 120, 2, , 6) = 0) {
				Gdip_DisposeImage(pBMScreen)
				nm_ConvertTrace("Backpack: screen/image caused break", loopTick)
				break
			}
			Gdip_DisposeImage(pBMScreen)
			nm_ConvertTrace("Backpack: screen/image complete", loopTick)
		}
		duration := DurationFromSeconds(BackpackConvertTime, "mm:ss")
		nm_setStatus("Converting", "Backpack Emptied`nTime: " duration)
	}
	;empty balloon
	if(forceBalloonConvert || (ConvertBalloon="always") || (ConvertBalloon="Every" && (nowUnix() - LastConvertBalloon)>(ConvertMins*60)) || (ConvertBalloon="Gather" && (ConvertGatherFlag=1 || (nowUnix() - LastConvertBalloon)>2700))) {
		ConvertGatherFlag := 0
		;balloon check
		strikes:=0, blessingSeen:=0
		while ((strikes <= 15) && (A_Index <= 50)) {
			loopTick := A_TickCount
			nm_ConvertTrace("Balloon: refresh scan start", loopTick)
			GetRobloxClientPos(hwnd)
			pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY+36 "|" windowWidth//2+200 "|" windowHeight-offsetY-36)
			if nm_BalloonBlessingSeen(pBMScreen)
				blessingSeen := 1
			strikes := (Gdip_ImageSearch(pBMScreen, bitmaps["e_button"], , , , 400, 120, 2, , 6) = 1) ? 0 : strikes + 1
			Gdip_DisposeImage(pBMScreen)
			Sleep 100
			nm_ConvertTrace("Balloon: refresh scan loop", loopTick)
		}
		if (strikes > 15 && blessingSeen) {
			nm_setStatus("Converting", "Balloon Refreshed")
			IniWrite LastConvertBalloon:=nowUnix(), "settings\nm_config.ini", "Settings", "LastConvertBalloon"
			PostSubmacroMessage("Background", 0x5554, 6, LastConvertBalloon)
			nm_ConvertTrace("Balloon: refresh detected", loopTick)
			if nm_HandleStickerStackInterrupt(1, 0, 0)
				return
			nm_ConvertTrace("Balloon: sticker stack after refresh", loopTick)
		}
		if (strikes <= 15) {
			BalloonStartTime:=nowUnix()
			inactiveHoney:=0
			nm_setStatus("Converting", "Balloon")
			doneCount := 0
			while((BalloonConvertTime := nowUnix()-BalloonStartTime)<600) { ;10 mins
				loopTick := A_TickCount
				nm_ConvertTrace("Balloon: loop tick start", loopTick)
				nm_AutoFieldBoost(currentField)
				nm_CheckBoostLeaseWarning()
				nm_ConvertTrace("Balloon: AFB/boost checks complete", loopTick)
				if(AFBuseGlitter || AFBuseBooster) {
					nm_setStatus("Interrupted", "AFB")
					return
				}
				if mondointerrupt_ShouldTrigger() {
					mondointerrupt_Handle()
					return
				}
				nm_ConvertTrace("Balloon: AFB/mondo checks complete", loopTick)
				if nm_HandleStickerStackInterrupt(1, 0, 0)
					return
				nm_ConvertTrace("Balloon: sticker stack check", loopTick)
				inactiveHoney := (nm_activeHoney() = 0) ? inactiveHoney + 1 : 0
				if ((EnzymesKey != "none")
					&& (!EnzymesBoostedOnly || nm_GatherBoostInterrupt())
					&& (nowUnix() - LastEnzymes) > 600
					&& (inactiveHoney = 0)) {
					nm_setStatus("Converting", "Balloon`nUsed Enzyme")
					Send "{" EnzymesKey "}"
					LastEnzymes:=nowUnix()
					IniWrite LastEnzymes, "settings\nm_config.ini", "Boost", "LastEnzymes"
				}
				nm_ConvertTrace("Balloon: enzyme/inactive checks complete", loopTick)
				if (BalloonConvertTime>60 && inactiveHoney>30) {
					nm_setStatus("Interrupted", "Inactive Honey")
					GameFrozenCounter++
					return
				}
				if (disconnectcheck()) {
					return
				}
				nm_ConvertTrace("Balloon: disconnectcheck", loopTick)
				if nm_HandleStickerStackInterrupt(1, 0, 0)
					return
				nm_ConvertTrace("Balloon: sticker stack check 2", loopTick)
			nm_CheckBoostLeaseWarning()
			if nm_GetBoostLeaseAction() {
				nm_ConvertRenewGlitter(FieldName)
			}
				if mondointerrupt_ShouldTrigger() {
					mondointerrupt_Handle()
					return
				}
				nm_ConvertTrace("Balloon: boost lease check/renew", loopTick)
				GetRobloxClientPos(hwnd)
				nm_ConvertTrace("Balloon: client position", loopTick)
				if (Mod(A_Index, 30) = 0) {
					MouseMove windowX+windowWidth-30, windowY+offsetY+16
					click
				}
				pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY+36 "|" windowWidth//2+200 "|" windowHeight-offsetY-36)
				nm_ConvertTrace("Balloon: screenshot", loopTick)
				if ((Gdip_ImageSearch(pBMScreen, bitmaps["makehoney"], , , , 400, 120, 2, , 2) = 1) || nm_OCRMakeHoney(pBMScreen)) {
					SendInput "{" SC_E " down}"
					Sleep 100
					SendInput "{" SC_E " up}"
				}
				nm_ConvertTrace("Balloon: makehoney check", loopTick)
				blessing := nm_BalloonBlessingSeen(pBMScreen)
				noE := (Gdip_ImageSearch(pBMScreen, bitmaps["e_button"], , , , 400, 120, 2, , 6) = 0)
				Gdip_DisposeImage(pBMScreen)
				doneCount := (noE || (blessing && inactiveHoney)) ? doneCount + 1 : 0
				if (doneCount >= 3) {
					ballooncomplete:=1
					nm_ConvertTrace("Balloon: complete detected", loopTick)
					if nm_HandleStickerStackInterrupt(1, 0, 0)
						return
					break
				}
				nm_ConvertTrace("Balloon: image checks complete", loopTick)
				Loop 10 {
					Sleep 100
					if nm_HandleStickerStackInterrupt(1, 0, 0)
						return
				}
				nm_ConvertTrace("Balloon: post-image sleep block", loopTick)
			}
			if(ballooncomplete){
				duration := DurationFromSeconds(BalloonConvertTime, "mm:ss")
				nm_setStatus("Converting", "Balloon Refreshed`nTime: " duration)
				IniWrite LastConvertBalloon:=nowUnix(), "settings\nm_config.ini", "Settings", "LastConvertBalloon"
				PostSubmacroMessage("Background", 0x5554, 6, LastConvertBalloon)
				nm_ConvertTrace("Balloon: refreshed bookkeeping", loopTick)
			}
		}
	}
	nm_ConvertTrace("Convert: end bookkeeping start", convertTraceStart)
	TotalConvertTime:=TotalConvertTime+(nowUnix()-ConvertStartTime)
	SessionConvertTime:=SessionConvertTime+(nowUnix()-ConvertStartTime)
	ConvertStartTime:=0
	nm_ConvertTrace("Convert: end bookkeeping complete", convertTraceStart)
	if (DailyReconnectPending) {
		nm_ConvertTrace("Convert: reconnect handoff entered", convertTraceStart)
		FileAppend(A_Now " - DailyReconnect convert handoff entered`r`n", "settings\debug_log.txt", "UTF-8")
		if (nm_GatherBoostInterrupt()) {
			nm_ConvertTrace("Convert: reconnect waiting on boost", convertTraceStart)
			FileAppend(A_Now " - DailyReconnect waiting on boost window`r`n", "settings\debug_log.txt", "UTF-8")
			nm_setStatus("Waiting", "Boost before Reconnect")
			return
		}
		DailyReconnectPending := 0
		if (ReconnectSyncBroadcastPending) {
			nm_ConvertTrace("Convert: reconnect sync broadcast", convertTraceStart)
			ReconnectSyncBroadcastPending := 0
			recon_NotifyReconnectSyncDisconnect()
		}
		nm_ConvertTrace("Convert: reconnect leaving now", convertTraceStart)
		FileAppend(A_Now " - DailyReconnect leaving after convert`r`n", "settings\debug_log.txt", "UTF-8")
		nm_setStatus("Closing", "Roblox, Daily Reconnect")
		CloseRoblox()
		nm_ConvertTrace("Convert: reconnect close requested", convertTraceStart)
		FileAppend(A_Now " - DailyReconnect close requested`r`n", "settings\debug_log.txt", "UTF-8")
		DisconnectCheck()
	}
}


nm_ConvertTrace(label, startTick := 0){
	if (startTick > 0)
		FileAppend(A_Now " [" (A_TickCount - startTick) "ms] " label "`r`n", "settings\debug_log.txt", "UTF-8")
	else
		FileAppend(A_Now " [" A_TickCount "ms] " label "`r`n", "settings\debug_log.txt", "UTF-8")
}
nm_setSprinkler(field, loc, dist){
	global FwdKey, LeftKey, BackKey, RightKey, SC_1, SC_Space, KeyDelay, SprinklerType, MoveSpeedNum

	if (SprinklerType = "None")
		return

	;field dimensions
	switch field, 0
	{
		case "sunflower":
		flen:=1250*dist/10
		fwid:=2000*dist/10

		case "dandelion":
		flen:=2500*dist/10
		fwid:=1000*dist/10

		case "mushroom":
		flen:=1250*dist/10
		fwid:=1750*dist/10

		case "blue flower":
		flen:=2750*dist/10
		fwid:=750*dist/10

		case "clover":
		flen:=2000*dist/10
		fwid:=1500*dist/10

		case "spider":
		flen:=2000*dist/10
		fwid:=2000*dist/10

		case "strawberry":
		flen:=1500*dist/10
		fwid:=2000*dist/10

		case "bamboo":
		flen:=3000*dist/10
		fwid:=1250*dist/10

		case "pineapple":
		flen:=1750*dist/10
		fwid:=3000*dist/10

		case "stump":
		flen:=1500*dist/10
		fwid:=1500*dist/10

		case "cactus","pumpkin":
		flen:=1500*dist/10
		fwid:=2500*dist/10

		case "pine tree":
		flen:=2500*dist/10
		fwid:=1750*dist/10

		case "rose":
		flen:=2500*dist/10
		fwid:=1500*dist/10

		case "mountain top":
		flen:=2250*dist/10
		fwid:=1500*dist/10

		case "pepper","coconut":
		flen:=1500*dist/10
		fwid:=2250*dist/10
	}

	MoveSpeedFactor:=round(18/MoveSpeedNum, 2)

	;move to start position
	if(InStr(loc, "Upper")){
		nm_Move(flen*MoveSpeedFactor, FwdKey)
	} else if(InStr(loc, "Lower")){
		nm_Move(flen*MoveSpeedFactor, BackKey)
	}
	if(InStr(loc, "Left")){
		nm_Move(fwid*MoveSpeedFactor, LeftKey)
	} else if(InStr(loc, "Right")){
		nm_Move(fwid*MoveSpeedFactor, RightKey)
	}
	if(loc="center")
		Sleep 1000
	;set sprinkler(s)
	if(SprinklerType="Supreme" || SprinklerType="Basic") {
		Send "{" SC_1 "}"
		return
	} else {
		nm_JumpSprinkler(1)
	}
	if(SprinklerType="Silver" || SprinklerType="Golden" || SprinklerType="Diamond") {
		if(InStr(loc, "Upper")){
			nm_Move(1000*MoveSpeedFactor, BackKey)
		} else {
			nm_Move(1000*MoveSpeedFactor, FwdKey)
		}
		DllCall("Sleep","UInt",500)
		nm_JumpSprinkler()
	}
	if(SprinklerType="Silver") {
		if(InStr(loc, "Upper")){
			nm_Move(1000*MoveSpeedFactor, FwdKey)
		} else {
			nm_Move(1000*MoveSpeedFactor, BackKey)
		}
	}
	if(SprinklerType="Golden" || SprinklerType="Diamond") {
		if(InStr(loc, "Left")){
			nm_Move(1000*MoveSpeedFactor, RightKey)
		} else {
			nm_Move(1000*MoveSpeedFactor, LeftKey)
		}
		DllCall("Sleep","UInt",500)
		nm_JumpSprinkler()
	}
	if(SprinklerType="Golden") {
		if(InStr(loc, "Upper")){
			if(InStr(loc, "Left")){
				nm_Move(1400*MoveSpeedFactor, FwdKey, LeftKey)
			} else {
				nm_Move(1400*MoveSpeedFactor, FwdKey, RightKey)
			}
		} else {
			if(InStr(loc, "Left")){
				nm_Move(1400*MoveSpeedFactor, BackKey, LeftKey)
			} else {
				nm_Move(1400*MoveSpeedFactor, BackKey, RightKey)
			}
		}
	}
	if(SprinklerType="Diamond") {
		if(InStr(loc, "Upper")){
			nm_Move(1000*MoveSpeedFactor, FwdKey)
		} else {
			nm_Move(1000*MoveSpeedFactor, BackKey)
		}
		DllCall("Sleep","UInt",500)
		nm_JumpSprinkler()
		if(InStr(loc, "Left")){
			nm_Move(1000*MoveSpeedFactor, LeftKey)
		} else {
			nm_Move(1000*MoveSpeedFactor, RightKey)
		}
	}
}
nm_JumpSprinkler(resetDelay := 0){
	static JumpDelay := 200
	if resetDelay
		JumpDelay := 200

	GetRobloxClientPos()
	success := 0
	Loop 3 {
		Send "{" SC_Space " down}"
		Sleep JumpDelay
		Send "{" SC_1 "}{" SC_Space " up}"
		Sleep 500
		pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth-356 "|" windowY+windowHeight-326 "|340|300")
		if (Gdip_ImageSearch(pBMScreen, bitmaps["standing"], , , , , , 20) = 1) { ; jumped too high
			JumpDelay := Max(JumpDelay - 50, 100)
		} else if (Gdip_ImageSearch(pBMScreen, bitmaps["thisclose"], , , , , , 20) = 1) { ; not high enough
			JumpDelay := Min(JumpDelay + 50, 500)
		} else {
			success := 1
		}
		Gdip_DisposeImage(pBMScreen)
		Sleep 600 - JumpDelay
		if (success = 1)
			break
	}

	return success
}
nm_fieldDriftCompensation(){
	global FwdKey, LeftKey, BackKey, RightKey, DisableToolUse

	GetRobloxClientPos()
	winUp := Floor(windowHeight / 2.14), winDown := Floor(windowHeight / 1.88)
	winLeft := Floor(windowWidth / 2.14), winRight := Floor(windowWidth / 1.88)

	hmove := vmove := 0
	if ((nm_LocateSprinkler(&x, &y) = 1) && !(x >= winLeft && x <= winRight && y >= winUp && y <= winDown)) {
		if (!DisableToolUse)
			click "down"
		if ((x < winleft) && (hmove := LeftKey))
			sendinput "{" LeftKey " down}"
		else if ((x > winRight) && (hmove := RightKey))
			sendinput "{" RightKey " down}"
		if ((y < winUp) && (vmove := FwdKey))
			sendinput "{" FwdKey " down}"
		else if ((y > winDown) && (vmove := BackKey))
			sendinput "{" BackKey " down}"
		while (hmove || vmove) {
			if (((hmove = LeftKey) && (x >= winLeft)) || ((hmove = RightKey) && (x <= winRight))) {
				sendinput "{" hmove " up}"
				hmove := ""
			}
			if (((vmove = FwdKey) && (y >= winUp)) || ((vmove = BackKey) && (y <= winDown))) {
				sendinput "{" vmove " up}"
				vmove := ""
			}
			Sleep 20
			if ((A_Index >= 300)) {
				sendinput "{" LeftKey " up}{" RightKey " up}{" FwdKey " up}{" BackKey " up}"
				break
			}
			if (nm_LocateSprinkler(&x, &y) = 0) {
				sendinput "{" LeftKey " up}{" RightKey " up}{" FwdKey " up}{" BackKey " up}"
				Loop 25 {
					Sleep 20
					if (nm_LocateSprinkler(&x, &y) = 1) {
						sendinput (hmove ? "{" hmove " down} " : "") (vmove ? "{" vmove " down} " : "")
						continue 2
					}
				}
				break
			}
		}
		click "up"
	}
}
nm_LocateSprinkler(&x := "", &y := "") {
	global windowX, windowY, windowWidth, windowHeight
	static cyan := Buffer(16, 0)
	x := y := ""

	if !(hwnd := GetRobloxHWND()) || !GetRobloxClientPos(hwnd)
		return 0

	if !NumGet(cyan, "UInt")
		loop 4
			NumPut("UInt", 0xFF12D6F5, cyan, (A_Index-1)*4)

	crop_y := GetYOffset(hwnd) + 75
	width := windowWidth, height := windowHeight - crop_y
	if width < 4 || height <= 0
		return 0
	screen := Gdip_BitmapFromScreen(windowX "|" (windowY+crop_y) "|" width "|" height)
	if screen <= 1
		return 0

	locked := false
	try {
		if Gdip_LockBits(screen, 0, 0, width, height, &stride, &scan, &data, 1)
			return 0
		locked := true
		groups := []
		loop (height+4)//5 {
			row := (A_Index-1)*5
			start := 0
			while start < width-3 && !Gdip_LockedBitsSearch(stride, scan, width, height,
				16, cyan.Ptr, 4, 1, &col, &hit_y, start, row, width-3, row+1, 38) {
				start := col+6
				group := {left: col, right: col+3, top: row, bottom: row, hits: 1}
				i := groups.Length+1
				loop groups.Length {
					i--
					other := groups[i]
					if row-other.bottom > 15
						break
					if col > other.right+12 || col+3 < other.left-12
						continue
					group.left := Min(group.left, other.left)
					group.right := Max(group.right, other.right)
					group.top := Min(group.top, other.top)
					group.hits += other.hits
					groups.RemoveAt(i)
				}
				groups.Push(group)
			}
		}

		best := width*width + windowHeight*windowHeight
		for body in groups {
			w := body.right-body.left+1, h := body.bottom-body.top+5
			if body.hits < 8 || h < 15 || w < 8 || w > 2*h || h > 4*w || body.hits*120 < w*h
				continue
			cx := (body.left+body.right)//2, cy := (body.top+body.bottom)//2
			distance := (cx-width//2)**2 + (cy+crop_y-windowHeight//2)**2
			if distance >= best || !has_cap(body, cx, w, h)
				continue
			best := distance, x := cx, y := cy+crop_y
		}
		return x != ""
	} finally {
		if locked
			Gdip_UnlockBits(screen, &data)
		Gdip_DisposeImage(screen)
	}

	; top cap of sprinkler actual black magic fuckery.
	has_cap(body, cx, w, h)
	{
		radius := Max(5, w//3)
		left := Max(0, cx-radius), right := Min(width-1, cx+radius)
		top := Max(0, body.top-h//2)
		step := Max(2, h//16)
		hits := 0
		loop (body.bottom-top)//step+1 {
			ptr := scan+(top+(A_Index-1)*step)*stride
			loop (right-left)//step+1 {
				rgb := NumGet(ptr+(left+(A_Index-1)*step)*4, "UInt")
				r := (rgb>>16)&255, g := (rgb>>8)&255, b := rgb&255
				if r >= 60 && r-g <= 35 && g-r <= 60 && r-b >= 16 && g-b >= 42 && ++hits >= 5
					return true
			}
		}
		return false
	}
}

;move function //todo: deprecated! replace throughout script with nm_Walk
nm_Move(MoveTime, MoveKey1, MoveKey2:="None"){
	PrevKeyDelay:=A_KeyDelay
	SetKeyDelay 5
	Send "{" MoveKey1 " down}"
	if(MoveKey2!="None")
		Send "{" MoveKey2 " down}"
	DllCall("Sleep","UInt",MoveTime)
	Send "{" MoveKey1 " up}"
	if(MoveKey2!="None")
		Send "{" MoveKey2 " up}"
	SetKeyDelay PrevKeyDelay
}
CloseRoblox()
{
	; if roblox exists, activate it and send Esc+L+Enter
	if (hwnd := GetRobloxHWND())
	{
		GetRobloxClientPos(hwnd)
		if (windowHeight >= 500) ; requirement for L to activate "Leave"
		{
			ActivateRoblox()
			PrevKeyDelay := A_KeyDelay
			SetKeyDelay 250+KeyDelay
			send "{" SC_Esc "}{" SC_L "}{" SC_Enter "}"
			SetKeyDelay PrevKeyDelay
		}
		try WinClose "Roblox"
		Sleep 500
		try WinClose "Roblox"
		Sleep 4500 ;Delay to prevent Roblox Error Code 264
	}
	; kill any remnant processes
	for p in ComObjGet("winmgmts:").ExecQuery("SELECT * FROM Win32_Process WHERE Name LIKE '%Roblox%' OR CommandLine LIKE '%ROBLOXCORPORATION%'")
		ProcessClose p.ProcessID
}
DisconnectCheck(testCheck := 0)
{
	global LastClock, LastGingerbread, HiveSlot, PrivServer, TotalDisconnects, SessionDisconnects, ReconnectMethod, PublicFallback, resetTime
		, PlanterName1, PlanterName2, PlanterName3, PlanterHarvestTime1, PlanterHarvestTime2, PlanterHarvestTime3
		, MacroState, ReconnectDelay
		, FallbackServer1, FallbackServer2, FallbackServer3, beesmasActive
	static ServerLabels := Map(0,"Public Server", 1,"Private Server", 2,"Fallback Server 1", 3,"Fallback Server 2", 4,"Fallback Server 3")

	; return if not disconnected or crashed
	ActivateRoblox()
	GetRobloxClientPos()
	if ((windowWidth > 0) && !WinExist("Roblox Crash")) {
		pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2 "|" windowY+windowHeight//2 "|200|80")
		if (Gdip_ImageSearch(pBMScreen, bitmaps["disconnected"], , , , , , 2) != 1) {
			Gdip_DisposeImage(pBMScreen)
			return 0
		}
		Gdip_DisposeImage(pBMScreen)
	}

	; end any residual movement and set reconnect start time
	Click "Up"
	nm_endWalk()
	ReconnectStart := nowUnix()
	nm_updateAction("Reconnect")

	; wait for any requested delay time (e.g. from remote control or daily reconnect)
	Critical 0
	if (ReconnectDelay) {
		waitReconnectUntil := nowUnix() + ReconnectDelay
		nm_setStatus("Waiting", ReconnectDelay " seconds before Reconnect")
		while (nowUnix() < waitReconnectUntil) {
			if (MacroState = 0) {
				ReconnectDelay := 0
				return 0
			}
			Sleep 250
		}
		ReconnectDelay := 0
	}
	else if (MacroState = 2) {
		TotalDisconnects:=TotalDisconnects+1
		SessionDisconnects:=SessionDisconnects+1
		PostSubmacroMessage("StatMonitor", 0x5555, 6, 1)
		IniWrite TotalDisconnects, "settings\nm_config.ini", "Status", "TotalDisconnects"
		IniWrite SessionDisconnects, "settings\nm_config.ini", "Status", "SessionDisconnects"
		nm_setStatus("Disconnected", "Reconnecting")
	}

	; obtain link codes from Private Server and Fallback Server links
	PossibleServers := Map()
	for index,server in ["PrivServer", "FallbackServer1", "FallbackServer2", "FallbackServer3"] {
		if (%server% && (StrLen(%server%) > 0)) {
			(PossibleServers[index] := Map()).CaseSense := 0, PossibleServers[index]["link"] := %server% ;httplink used for browser reconnect
			if RegexMatch(%server%, "i)(?<=privateServerLinkCode=)(.{32})", &linkCode)
				PossibleServers[index]["code"] := linkCode[0], PossibleServers[index]["type"] := "LinkCode"
			else if RegexMatch(%server%, "i)(?<=share\?code=)(.{32})(?=&type=Server)", &ShareCode)
				PossibleServers[index]["code"] :=  ShareCode[0], PossibleServers[index]["type"] := "ShareCode"
			else
				nm_setStatus("Error", ServerLabels[index] " Invalid")
		}
	}
	; public server
	PossibleServers[0] := Map("type", "None", "code", "")

	; main reconnect loop
	usingBrowser := false
	Loop {
		;Decide Server
		server := ((A_Index <= 20) && PossibleServers.Has(n := (A_Index-1)//5 + 1)) ? n : ((PublicFallback = 0) && (n := ObjMinIndex(PossibleServers))) ? n : 0
		;tooltip(reconnect_debug := "server: " server "(" ServerLabels[server] " : " PossibleServers[server]["type"] "): [" A_Index "]`n" PossibleServers[server]["code"])
		;Wait For Success
		i := A_Index, success := 0
		Loop 5 {
			;Close browser tabs if browser was used
			if usingBrowser
				CloseBrowserTabs()
			usingBrowser := false
			;START
			switch (ReconnectMethod = "Browser") ? 0 : Mod(i, 5) {
				case 1,2:
				;Close Roblox
				CloseRoblox()
				;Run Server Deeplink
				nm_setStatus("Attempting", ServerLabels[server])
				RunDeeplink(PossibleServers[server]["type"], PossibleServers[server]["code"])

				case 3,4:
				;Run Server Deeplink (without closing)
				nm_setStatus("Attempting", ServerLabels[server])
				RunDeeplink(PossibleServers[server]["type"], PossibleServers[server]["code"])

				default:
				if server {
					;Close Roblox
					CloseRoblox()
					;Run Server Link (legacy method w/ browser)
					nm_setStatus("Attempting", ServerLabels[server] " (Browser)")
					RunBrowser(PossibleServers[server]["link"])
					usingBrowser := true
				} else {
					;Close Roblox
					(i = 1) && CloseRoblox()
					;Run Server Link (spam deeplink method)
					RunDeeplink()
				}
			}
			;STAGE 1 - wait for Roblox window
			Loop 240 {
				if GetRobloxHWND() {
					ActivateRoblox()
					nm_setStatus("Detected", "Roblox Open")
					break
				}
				if (A_Index = 240) {
					nm_setStatus("Error", "No Roblox Found`nRetry: " i)
					break 2
				}
				Sleep 1000 ; timeout 4 mins, wait for any Roblox update to finish
			}
			;STAGE 2 - wait for loading screen (or loaded game)
			Loop 180 {
				ActivateRoblox()
				if !GetRobloxClientPos() {
					nm_setStatus("Warning", "Disconnected during Reconnect")
					continue 2
				}
				pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY+30 "|" windowWidth "|" windowHeight-30)
				if (Gdip_ImageSearch(pBMScreen, bitmaps["loading"], , , , , 150, 4) = 1) {
					Gdip_DisposeImage(pBMScreen)
					nm_setStatus("Detected", "Game Open")
					break
				}
				; game loaded = the "Honey"/"Pollen" counters are on screen (OCR), or the old menu-button picture still
				; matches. OCR survives Roblox menu recolours; the picture covers PCs without Windows OCR.
				if (nm_OCRGameLoaded(pBMScreen) || (Gdip_ImageSearch(pBMScreen, bitmaps["science"], , , , , 150, 2) = 1)) {
					Gdip_DisposeImage(pBMScreen)
					nm_setStatus("Detected", "Game Loaded")
					success := 1
					break 2
				}
				if (Gdip_ImageSearch(pBMScreen, bitmaps["disconnected"], , , , , , 2) = 1) {
					Gdip_DisposeImage(pBMScreen)
					nm_setStatus("Warning", "Disconnected during Reconnect")
					continue 2
				}
				Gdip_DisposeImage(pBMScreen)
				if (A_Index = 180) {
					nm_setStatus("Error", "No BSS Found`nRetry: " i)
					break 2
				}
				Sleep 1000 ; timeout 3 mins, slow loading
			}
			;STAGE 3 - wait for loaded game
			Loop 180 {
				ActivateRoblox()
				if !GetRobloxClientPos() {
					nm_setStatus("Warning", "Disconnected during Reconnect")
					continue 2
				}
				pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY+30 "|" windowWidth "|" windowHeight-30)
				if (nm_OCRGameLoaded(pBMScreen) || (Gdip_ImageSearch(pBMScreen, bitmaps["loading"], , , , , 150, 4) = 0) || (Gdip_ImageSearch(pBMScreen, bitmaps["science"], , , , , 150, 2) = 1)) {
					Gdip_DisposeImage(pBMScreen)
					nm_setStatus("Detected", "Game Loaded")
					success := 1
					break 2
				}
				if (Gdip_ImageSearch(pBMScreen, bitmaps["disconnected"], , , , , , 2) = 1) {
					Gdip_DisposeImage(pBMScreen)
					nm_setStatus("Warning", "Disconnected during Reconnect")
					continue 2
				}
				Gdip_DisposeImage(pBMScreen)
				if (A_Index = 180) {
					nm_setStatus("Error", "BSS Load Timeout`nRetry: " i)
					break 2
				}
				Sleep 1000 ; timeout 3 mins, slow loading
			}
		}

		;Successful Reconnect
		if (success = 1)
		{
			if usingBrowser
				CloseBrowserTabs(), Sleep(1000) ;addition sleep, prevent not tabbing back to roblox
			ActivateRoblox()
			GetRobloxClientPos()
			MouseMove windowX + windowWidth//2, windowY + windowHeight//2
			duration := DurationFromSeconds(ReconnectDuration := (nowUnix() - ReconnectStart), "mm:ss")
			nm_setStatus("Completed", "Reconnect`nTime: " duration " - Attempts: " i)
			Sleep 500

			LastClock:=nowUnix()
			IniWrite LastClock, "settings\nm_config.ini", "Collect", "LastClock"
			if (beesmasActive)
			{
				LastGingerbread += ReconnectDuration ? ReconnectDuration : 300
				IniWrite LastGingerbread, "settings\nm_config.ini", "Collect", "LastGingerbread"
			}
			Loop 3 {
				PlanterHarvestTime%A_Index% += PlanterName%A_Index% ? (ReconnectDuration ? ReconnectDuration : 300) : 0
				IniWrite PlanterHarvestTime%A_Index%, "settings\nm_config.ini", "Planters", "PlanterHarvestTime" A_Index
			}

			if (server > 1) ; swap PrivServer and FallbackServer - original PrivServer probably has an issue
			{
				n := server - 1
				temp := PrivServer, PrivServer := FallbackServer%n%, FallbackServer%n% := temp
				MainGui["PrivServer"].Value := PrivServer
				MainGui["FallbackServer" n].Value := FallbackServer%n%
				IniWrite PrivServer, "settings\nm_config.ini", "Settings", "PrivServer"
				IniWrite FallbackServer%n%, "settings\nm_config.ini", "Settings", "FallbackServer" n
				PostSubmacroMessage("Status", 0x5553, 10, 6)
			}
			PostSubmacroMessage("Status", 0x5552, 221, (server = 0))

			if (testCheck || (nm_claimHiveSlot() = 1))
				return 1
		}

		RunDeeplink(type:="", code:=""){
			switch type {
				case "LinkCode":
					try Run '"roblox://placeID=1537690962&linkcode=' code '"'
				case "ShareCode":
					try Run '"roblox://navigation/share_links?code=' code '&type=Server"'
				default:
					try Run '"roblox://placeID=1537690962"'
			}
		}

		RunBrowser(url){
			static cmd := Buffer(512), init := (DllCall("shlwapi\AssocQueryString", "Int",0, "Int",1, "Str","http", "Str","open", "Ptr",cmd.Ptr, "IntP",512),
			DllCall("Shell32\SHEvaluateSystemCommandTemplate", "Ptr",cmd.Ptr, "PtrP",&pEXE:=0,"Ptr",0,"PtrP",&pPARAMS:=0))
			, exe := (pEXE > 0) ? StrGet(pEXE) : ""
			, params := (pPARAMS > 0) ? StrGet(pPARAMS) : ""

			;seems like ShellRun is less consistent
			if ((StrLen(exe) > 0) && (StrLen(params) > 0)) {
				ShellRun(exe, StrReplace(params, "%1", url))
				;tooltip(reconnect_debug . "`nShellRun")
			}
			else {
				Run('"' url '"')
				;tooltip(reconnect_debug . "`nRun")
			}
		}

		CloseBrowserTabs(){
			for hwnd in WinGetList(,, "Program Manager")
			{
				p := WinGetProcessName("ahk_id " hwnd)
				if (InStr(p, "Roblox") || InStr(p, "AutoHotkey"))
					continue ; skip roblox and AHK windows
				title := WinGetTitle("ahk_id " hwnd)
				if (title = "")
					continue ; skip empty title windows
				s := WinGetStyle("ahk_id " hwnd)
				if ((s & 0x8000000) || !(s & 0x10000000))
					continue ; skip NoActivate and invisible windows
				s := WinGetExStyle("ahk_id " hwnd)
				if ((s & 0x80) || (s & 0x40000) || (s & 0x8))
					continue ; skip ToolWindow and AlwaysOnTop windows
				try
				{
					WinActivate "ahk_id " hwnd
					Sleep 500
					Send "^{w}"
				}
				break
			}
		}
	}
}
/*
ShellRun by Lexikos
	requires: AutoHotkey v1.1
	license: http://creativecommons.org/publicdomain/zero/1.0/
Credit for explaining this method goes to BrandonLive:
http://brandonlive.com/2008/04/27/getting-the-shell-to-run-an-application-for-you-part-2-how/

Shell.ShellExecute(File [, Arguments, Directory, Operation, Show])
http://msdn.microsoft.com/en-us/library/windows/desktop/gg537745
*/
;Note might have to use for deeplinking if we have roblox admin issues
ShellRun(prms*)
{
	shellWindows := ComObject("Shell.Application").Windows
	desktop := shellWindows.FindWindowSW(0, 0, 8, 0, 1) ; SWC_DESKTOP, SWFO_NEEDDISPATCH

	; Retrieve top-level browser object.
	tlb := ComObjQuery(desktop,
		"{4C96BE40-915C-11CF-99D3-00AA004AE837}", ; SID_STopLevelBrowser
		"{000214E2-0000-0000-C000-000000000046}") ; IID_IShellBrowser

	; IShellBrowser.QueryActiveShellView -> IShellView
	ComCall(15, tlb, "ptr*", sv := ComValue(13, 0)) ; VT_UNKNOWN

	; Define IID_IDispatch.
	NumPut("int64", 0x20400, "int64", 0x46000000000000C0, IID_IDispatch := Buffer(16))

	; IShellView.GetItemObject -> IDispatch (object which implements IShellFolderViewDual)
	ComCall(15, sv, "uint", 0, "ptr", IID_IDispatch, "ptr*", sfvd := ComValue(9, 0)) ; VT_DISPATCH

	; Get Shell object.
	shell := sfvd.Application

	; IShellDispatch2.ShellExecute
	shell.ShellExecute(prms*)
}
; "Blessing!" notification when the balloon is converted (bottom right). OCR at most every 1.5 s
; (pBMScreen runs from 200 px left of the window centre to the right edge, and from below the top bar to the
; bottom, so the notification area is its right 200 px and bottom 400 px)
nm_BalloonBlessingSeen(pBMScreen) {
	x1 := Gdip_GetImageWidth(pBMScreen) - 200, y1 := Gdip_GetImageHeight(pBMScreen) - 400
	return (Gdip_ImageSearch(pBMScreen, bitmaps["hiveballoon"], , x1, y1, , , 40, , 3) = 1)
}
; "Keep" button of the amulet prompt; pos = "x,y" of the button in pBMScreen
nm_KeepButtonSeen(pBMScreen, &pos) {
	if (Gdip_ImageSearch(pBMScreen, bitmaps["keep"], &pos, , , , , 2, , 2) = 1)
		return 1
	return nm_OCRFindWord(pBMScreen, "Keep", &pos)
}
; "Claim Hive" prompt (pBMScreen = the 400x125 prompt area at the top)
nm_ClaimHiveSeen(pBMScreen) => (Gdip_ImageSearch(pBMScreen, bitmaps["claimhive"], , , , , , 2, , 6) = 1) || nm_OCRFindPhrase(pBMScreen, ["claimhive", "claimthishive"], 1)

nm_claimHiveSlot(){
	global KeyDelay, FwdKey, RightKey, LeftKey, BackKey, ZoomOut, HiveSlot, HiveConfirmed, SC_E, SC_Esc, SC_R, SC_Enter, bitmaps
	GetBitmap() {
		pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY "|400|125")
		loop 20 {
			for , bitmap in bitmaps["FriendJoin"] {
				if (Gdip_ImageSearch(pBMScreen, bitmap, , , , , , 6) = 1) {
					Gdip_DisposeImage(pBMScreen)
					MouseMove windowX+windowWidth//2-3, windowY+24
					Click
					MouseMove windowX+350, windowY+offsetY+100
					Sleep 500
					pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY "|400|125")
				}
			}
		}
		return pBMScreen
	}

	DetectHiveslots := 1
	Loop 5
	{
		ActivateRoblox()
		hwnd := GetRobloxHWND()
		offsetY := GetYOffset(hwnd)
		GetRobloxClientPos(hwnd)
		MouseMove windowX+350, windowY+offsetY+100

		;reset
		if (A_Index > 1)
		{
			resetTime:=nowUnix()
			PostSubmacroMessage("Background", 0x5554, 1, resetTime)
			ActivateRoblox()
			PrevKeyDelay := A_KeyDelay
			SetKeyDelay 250+KeyDelay
			send "{" SC_Esc "}{" SC_R "}{" SC_Enter "}{" SC_Enter "}"
			SetKeyDelay PrevKeyDelay
			n := 0
			while ((n < 2) && (A_Index <= 80))
			{
				Sleep 100
				GetRobloxClientPos(hwnd)
				pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|50")
				n += (Gdip_ImageSearch(pBMScreen, bitmaps["emptyhealth"], , , , , , 10) = (n = 0))
				Gdip_DisposeImage(pBMScreen)
			}
			Sleep 1000
		}

		; detect unclaimed hive slots.
		if DetectHiveslots {
			preferred := (ClaimMethod = "Detect") ? 0 : HiveSlot
			if ClaimMethod = "Detect" {
				slots := nm_detectHiveSlots()
				for i, slot in slots {
					if (HiveSlot = slot.HiveSlot && slot.Claimed = "Empty") {
						preferred := HiveSlot
						break
					}
				}

				if (!preferred) {
					for i, slot in slots {
						if (slot.Claimed = "Empty") {
							preferred := slot.HiveSlot
							break
						}
					}
				}
			}
			if (preferred) {
				movement := nm_spawnMoveTo(slotMove[preferred])
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T20 L"
				nm_endWalk()
				sleep 500
				pBMScreen := GetBitmap()
				if (nm_ClaimHiveSeen(pBMScreen)) {
					Gdip_DisposeImage(pBMScreen)
					Send "{" SC_E " down}"
					sleep 100
					Send "{" SC_E " up}"
					HiveConfirmed := 1
					HiveSlot := preferred
					MainGui["HiveSlot"].Text := HiveSlot
					IniWrite HiveSlot, "settings\nm_config.ini", "Settings", "HiveSlot"
					nm_setStatus("Claimed", "Hive Slot " HiveSlot)
					MouseMove windowX+350, windowY+offsetY+100
					return 1
				}
				Gdip_DisposeImage(pBMScreen)
			}
			DetectHiveslots := 0
			continue
		}

		; old system

		;go to slot 1
		Sleep 500
		GetRobloxClientPos(hwnd)
		MouseMove windowX+350, windowY+offsetY+100
		send "{" ZoomOut " 8}"

		movement :=
		(
		'Send "{' RightKey ' down}"
		Walk(4)
		Send "{' FwdKey ' down}"
		Walk(20)
		Send "{' RightKey ' up}{' FwdKey ' up}"'
		)
		nm_createWalk(movement)
		KeyWait "F14", "D T5 L"
		KeyWait "F14", "T20 L"
		nm_endWalk()

		;check slots 1 to old HiveSlot
		slots := Map()
		movement := nm_Walk(9.2, LeftKey)
		Loop HiveSlot
		{
			if (A_Index > 1)
			{
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T20 L"
				nm_endWalk()
			}

			Sleep 500
			pBMScreen := GetBitmap()
			if (nm_ClaimHiveSeen(pBMScreen))
				slots[A_Index] := 1
			Gdip_DisposeImage(pBMScreen)
		}

		if (slots.Has(HiveSlot) && (slots[HiveSlot] = 1))
			break
		else
		{
			if ((slot := ObjMinIndex(slots)) > 0)
			{
				movement := nm_Walk((HiveSlot - slot) * 9.2, RightKey)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T20 L"
				nm_endWalk()

				Sleep 500
				pBMScreen := GetBitmap()
				if (nm_ClaimHiveSeen(pBMScreen)) {
					Gdip_DisposeImage(pBMScreen)
					HiveSlot := slot
					break
				}
				Gdip_DisposeImage(pBMScreen)
			}
			else {
				Loop (6 - HiveSlot)
				{
					nm_createWalk(movement)
					KeyWait "F14", "D T5 L"
					KeyWait "F14", "T20 L"
					nm_endWalk()

					Sleep 500
					pBMScreen := GetBitmap()
					if (nm_ClaimHiveSeen(pBMScreen)) {
						Gdip_DisposeImage(pBMScreen)
						HiveSlot += A_Index
						break 2
					}
					Gdip_DisposeImage(pBMScreen)
				}
			}
		}

		nm_setStatus("Failed", "Claim Hive Slot" ((A_Index > 1) ? (" (Attempt " A_Index ")") : ""))
		if (A_Index = 5)
			return 0
	}

	SendInput "{" SC_E " down}"
	Sleep 100
	SendInput "{" SC_E " up}"
	HiveConfirmed := 1
	;update hive slot
	MainGui["HiveSlot"].Text := HiveSlot
	IniWrite HiveSlot, "settings\nm_config.ini", "Settings", "HiveSlot"
	nm_setStatus("Claimed", "Hive Slot " HiveSlot)
	MouseMove windowX+350, windowY+offsetY+100

	return 1
}
nm_activeHoney(){
	global HiveBees, GameFrozenCounter
	if (hwnd := GetRobloxHWND()) {
		GetRobloxClientPos(hwnd)
		offsetY := GetYOffset(hwnd)
		x1 := windowX + windowWidth//2 - 90
		y1 := windowY + offsetY
		try
			for colour in [0xFFE280, 0xF6C26E, 0xEEA25C, 0xE6824A]
				if (result := PixelSearch(&bx2, &by2, x1, y1+3, x1+70, y1+34, colour, 20))
					break
		catch
			result := 0
		if (result = 1){
			GameFrozenCounter:=0
			return 1
		} else {
			if(HiveBees<25){
				x1 := windowX + windowWidth//2 + 210
				y1 := windowY + offsetY
				try
					result := PixelSearch(&bx2, &by2, x1, y1, x1+70, y1+34, 0xFFFFFF, 20)
				catch
					result := 0
				return result
			} else {
				return 0
			}
		}
	} else {
		return 0
	}
}
nm_searchForE(){
	global FwdKey, LeftKey, BackKey, RightKey, RotLeft, RotRight, bitmaps

	movement :=
	(
	'
	Loop 8
	{
		i := A_Index
		Loop 2
		{
			Send "{' FwdKey ' down}"
			Walk(3*i)
			Send "{' FwdKey ' up}{' RotRight ' 2}"
		}
	}
	'
	)
	nm_createWalk(movement)
	KeyWait "F14", "D T5 L"

	hwnd := GetRobloxHWND()
	offsetY := GetYOffset(hwnd)
	GetRobloxClientPos(hwnd)
	MouseMove windowX+350, windowY+offsetY+100
	success := 0
	DllCall("GetSystemTimeAsFileTime","int64p",&s:=0)
	n := s, f := s+90*10000000 ; 90 second timeout
	while (n < f && GetKeyState("F14"))
	{
		pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY+36 "|200|120")
		if (Gdip_ImageSearch(pBMScreen, bitmaps["e_button"], , , , , , 2, , 6) = 1)
		{
			success := 1, Gdip_DisposeImage(pBMScreen)
			break
		}
		Gdip_DisposeImage(pBMScreen)
		Sleep 50
		DllCall("GetSystemTimeAsFileTime","int64p",&n)
	}
	nm_endWalk()

	if (success = 1) ; check that planter was not overrun, at the expense of a small delay
	{
		Loop 10
		{
			if (A_Index = 10)
			{
				success := 0
				break
			}
			Sleep 500
			pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY+36 "|200|120")
			if (Gdip_ImageSearch(pBMScreen, bitmaps["e_button"], , , , , , 2, , 6) = 1)
			{
				Gdip_DisposeImage(pBMScreen)
				break
			}
			else
			{
				movement := nm_Walk(1.5, BackKey)
				nm_createWalk(movement)
				KeyWait "F14", "D T5 L"
				KeyWait "F14", "T5 L"
				nm_endWalk()
			}
			Gdip_DisposeImage(pBMScreen)
		}
	}
	return success
}
nm_boostBypassCheck() => 0 ; always returns 0 for now: no field boost bypass implemented
nm_Night(){
	global CheckNight

	if CheckNight != 1
		return

	if !nm_confirmNight()
		return CheckNight := 0

	nm_NightMemoryMatch()
	nm_ViciousBee()
	CheckNight := 0
}

nm_confirmNight()
{
	isNight := 0
	nm_Reset(0, 0, 0)
	nm_setStatus("Confirming", "Night")
	ActivateRoblox()
	GetRobloxClientPos()

	Send "{" RotUp " 10}"

	loop 7
		Send("{" ZoomOut "}"), Sleep(25)

	pBMArea := Gdip_BitmapFromScreen(windowX+300 "|" windowY+windowHeight//2+50 "|" windowWidth-600 "|" windowHeight//2-50) ; searches bottom middle of the screen with offset

	for key, bitmap in bitmaps["confirm_night"]
		if Gdip_ImageSearch(pBMArea, bitmap,,,,,, 4) = 1
			isNight := 1

	Gdip_DisposeImage(pBMArea)
	Send "{" RotDown " 4}"

	if isNight
		nm_SetStatus("Confirmed", "Night")
	else
		nm_SetStatus("Aborting", "Not night")

	return isNight
}

nm_NightMemoryMatch(){
	; night (general) + no amulet + nightmm ready + night confirmed (last b/c reset)
	if (!nm_NightInterrupt() || nm_AmuletPrompt() || !(NightMemoryMatchCheck && (nowUnix()-LastNightMemoryMatch)>28800))
			return
	nm_MemoryMatch("Night")
}
nm_NightInterrupt() => CheckNight=1 && ((NightMemoryMatchCheck && (nowUnix()-LastNightMemoryMatch)>28800) || !(StingerCheck=0 || (StingerDailyBonusCheck=1 && (VBStart-VBLastKilled)<79200)))
nm_ViciousBee(){
	if nm_locateVB() = 0
		VBEnd({ result: VBResults.notfound, reason: "All fields checked" })
}
/**
 * Check each enabled field for vicious
 * @returns {x < 0} if not enabled
 * @returns {x = 0} if all fields checked
 * @returns {x = 1} if success
 */
nm_locateVB(){
	global VBfieldStart, VBStart := nowUnix(), fieldsChecked := 0, attackingVB := 0
	; don't run if disabled or only daily bonus
	if (StingerCheck=0) || (StingerDailyBonusCheck=1 && (VBStart-VBLastKilled)<79200) {
		return -1
	}

	static VBData := [
		{ field: "Pepper", enabled: StingerPepperCheck
		, bees: 35
		, reps: 1
		, lrdist: 20
		, fbdist: 7
		, initRight: 10
		, initFwd: 7 },

		{ field: "MountainTop", enabled: StingerMountainTopCheck
		, bees: 25
		, reps: 2
		, lrdist: 17
		, fbdist: 5.5
		, initRight: 8.5
		, initFwd: 10.5 },

		{ field: "Rose", enabled: StingerRoseCheck
		, bees: 15
		, reps: 2
		, lrdist: 13
		, fbdist: 6
		, initRight: 6.5
		, initFwd: 12 },

		{ field: "Cactus", enabled: StingerCactusCheck
		, bees: 15
		, reps: 1
		, lrdist: 26
		, fbdist: 5.5
		, initRight: 13
		, initFwd: 3.7 },

		{ field: "Spider", enabled: StingerSpiderCheck
		, bees: 5
		, reps: 2
		, lrdist: 21
		, fbdist: 5.7
		, initRight: 10.5
		, initFwd: 9.5 },

		{ field: "Clover", enabled: StingerCloverCheck
		, bees: 0
		, reps: 2
		, lrdist: 22
		, fbdist: 5.7
		, initRight: 11
		, initFwd: 10 }
	]

	for data in VBData { ; if no fields enabled, return
		if data.enabled
			break
		if A_Index = VBData.Length
			return -2
	}


	nm_setStatus("Starting", "Vicious Bee Cycle")
	nm_updateAction("Stingers")

	for data in VBData
	{
		if !data.enabled || data.bees > HiveBees
			continue
		; This is built into the game
		if (nowUnix() - VBStart) > 300
			return VBEnd('Timeout - 5 minute limit')

		fieldsChecked++
		global VBfieldStart := nowUnix()

		fieldloop:
		while (A_Index < 4) || attackingVB ; keep going to field if attacking vb, max 3 loops otherwise
		{
			nm_Reset(0, 2000, 0)
			nm_setStatus("Traveling", "Vicious Bee (" data.field ")" ((A_Index > 1) ? " — Attempt " A_Index : ""))
			nm_gotoField(data.field)

			if attackingVB {
				switch (vic := nm_killVB(data.field)).result {
					case VBResults.success, VBResults.failed: ; death message or timeout
						return VBEnd(vic)
					case VBResults.retry: ; return to field
						continue fieldloop
				}
			}
			nm_setStatus("Searching", "Vicious Bee (" data.field ")")

			if !DisableToolUse
				Click "Down"

			patterns := [
				nm_Walk(data.initRight, RightKey) "`n" nm_Walk(data.initFwd, FwdKey),
				nm_Walk(data.lrdist, LeftKey) "`n" nm_Walk(data.fbdist, BackKey) "`n" nm_Walk(data.lrdist, RightKey) "`n" nm_Walk(data.fbdist, BackKey),
				nm_Walk(data.lrdist, LeftKey)
			]

			Loop 3 { ; 1 alignment, 2 search
				i := A_Index
				Loop (i = 2 ? data.reps : 1) { ; only repeat for search pattern
					switch (vic := SearchforVB(patterns[i], data.field)).result {
						case VBResults.success, VBResults.failed, VBResults.dead: ; end loop
							return VBEnd(vic)
						case VBResults.retry: ; return to field
							continue fieldloop
					}
				}
			}

			; nothing found, no issues
			Click "Up"
			break fieldloop
		}
	}
	; vb not found
	return 0
}
/**
 * End cycle and send status message using vic Obj
 */
VBEnd(vic){
	global VBLastKilled
	Click "Up"

	nm_setStatus("Completed"
	, "Vicious Bee — " vic.result  " — " vic.reason
	. "`nTime: " DurationFromSeconds(nowUnix() - VBStart, "mm:ss")
	. "`nFields Checked: " fieldsChecked)

	if vic.result = VBResults.success {
		nm_IncrementStat("ViciousKills")

		IniWrite((VBLastKilled:=nowUnix()), "settings\nm_config.ini", "Collect", "VBLastKilled")
		return 1
	}
}
/**
 * Create a movement with vicious bee detection. Used in both find and attack VB
 * @returns {{result: found/dead/retry/0, reason?: youDied/inactivehoney}}
 */
WalkwithVBCheck(movement, search:=true){
    local inactiveHoney := 0
    nm_OpenChat() ; just to ensure that chat is open 😭
    start := nowUnix()
    nm_createWalk(movement)
    KeyWait "F14", "D T5 L"
    while (GetKeyState("F14") && nowUnix()-start <= 20) ;20sec timeout
    {
        vic := nm_VBCheck()
		switch {
			case vic.result:
				if (!search && vic.result = VBResults.found) ; we dont care if VB is detected during atk phase
					continue

				nm_endWalk()
				return vic
			case !nm_activeHoney():
				if (inactiveHoney++ >= 10) { ; just increase inactive honey counter, break on 10
					nm_endWalk()
					return {result: VBResults.retry, reason: VBReasons.inactivehoney}
            	}
			case youDied: ; retry field
				nm_endWalk()
            	return {result: VBResults.retry, reason: VBReasons.youDied}
		}
    }
    nm_endWalk()
    return { result: 0 }
}
/**
 * Search for vicious bee
 *  @returns {{result: found | dead | retry | 0 , reason?: otherplayer | inactivehoney | youDied}}
 *  @returns {{result: success | failed | retry , reason?: killed | timeout}} VB found
 */
SearchforVB(movement, field){
	static inactiveHoney := 0
	vic := WalkwithVBCheck(movement)
	switch vic.result {
		case VBResults.found: ; VB found bitmap found
			return nm_killVB(field)
		case VBResults.dead: ; VB dead bitmap found BEFORE VB found bitmap
			nm_setStatus("Detected", "Vicious Bee - Killed")
			vic.reason := VBReasons.otherPlayer
		case VBResults.retry: ; retry field: inactive honey/died
			if (vic.reason = VBReasons.inactivehoney) {
				if (++inactiveHoney < 5) {
					inactiveHoney := 0
					nm_setStatus("Warning", "Vicious Bee — Inactive Honey — Retrying")
				} else {
					; don't retry yet: not enough inactive honey triggers
					vic.result := 0
				}
			}
	}

	return vic
}
/**
 * Kill vicious bee using battle pattern
 * @returns {{result: retry | success | failed}}
 */
nm_killVB(field) {
	global state:="Attacking", attackingVB := 1
	nm_setStatus("Attacking", "Vicious Bee (" field ")")

	battlepattern :=
	(
		nm_Walk(4, FwdKey) "
		Sleep 1000
		" nm_Walk(4, RightKey) "
		Sleep 1000
		" nm_Walk(4, BackKey) "
		Sleep 1000
		" nm_Walk(4, LeftKey)
	)

	while nowUnix()-VBfieldStart <= 300 { ; 5 minute timeout
		switch (vic := WalkwithVBCheck(battlepattern, false)).result {
			case VBResults.retry:
				nm_setStatus("Retrying", "Vicious Bee (" field ")")
				return vic
			case VBResults.dead:
				nm_setStatus("Killed", "Vicious Bee (" field ")")
				attackingVB := 0
				return {result: VBResults.success, reason: VBReasons.killed}
		}
	}
	nm_setStatus("Aborting", "Vicious Bee - Timeout")
	attackingVB := 0
	return {result: VBResults.failed, reason: VBReasons.timeout}
}
/**
 * Vicious bee detection using chat
 * @returns {{result: found/dead/0}}
 */
nm_VBCheck() {
	; static LastRan := 0
	GetRobloxClientPos()
	; offsetY := GetYOffset()
	; if (nowUnix()-LastRan>=40) { ; chat translucent after 3 seconds, text dissapears after 40 seconds
	; 	if !GetKeyState("F14")
	; 		nm_OpenChat()
	; 	else
	; 		MouseMove(windowX + windowWidth - 22, windowY + offsetY + 60), MouseMove(windowX+350, windowY+offsetY+100)
	; 	sleep 50
	; 	LastRan := nowUnix()
	; }

	; pBMScreen := Gdip_BitmapFromScreen(windowX + windowWidth - 8 - (windowWidth>=1195 ? 475 : windowWidth/2.5) "|" windowY+offsetY+40 "|" (windowWidth>=1195 ? 475 : windowWidth/2.5) "|" (windowHeight>=1156 ? 334 : windowHeight/3.464))
    lines := nm_cornerPrompt()
	for line in lines {
		if InStr(line.Text, "Vic") && InStr(line.Text, "eated")
			return { result: VBResults.dead }
		if InStr(line.Text, "Vic") && InStr(StrReplace(line.Text, "H", "tt"), "attack")
			return { result: VBResults.found }
	}

    return { result: 0 }
}
; open roblox chat
nm_openChat(){
	static BaselineHex := 0xffF7F7F8
	static nOpen := (p := Gdip_CreateBitmap(14, 3), G := Gdip_GraphicsFromImage(p), Gdip_GraphicsClear(G, BaselineHex), Gdip_DeleteGraphics(G), p)
	static nClosed := Gdip_CloneBitmapArea(nOpen, 0, 0, 1, 3)

    GetRobloxClientPos()
	yOffset := GetYOffset()

	;14w bitmap to avoid mistaking a notification for the chat color being filled.
    pBMHaystack := Gdip_BitmapFromScreen(windowX + 120 "|" windowY + yOffset - 20 "|250|50")

    isOpen := (Gdip_ImageSearch(pBMHaystack, nOpen, , , , , , 20) > 0)
    isClosed := (Gdip_ImageSearch(pBMHaystack, nClosed, &out, , , , , 0) > 0)

	Gdip_DisposeImage(pBMHaystack)

    if (!isOpen && isClosed)
	{
        coords := StrSplit(out, ",")
        Click(windowX + 120 + coords[1], windowY + yOffset - 20 + coords[2])
    }
}
nm_cornerPrompt() {
	global OCREngine
	GetRobloxClientPos()
	pBMScreen := Gdip_BitmapFromScreen(windowX + (windowWidth - 400) "|" windowY + windowHeight * 2 // 3  "|400|" windowHeight // 3)
	lines := []
	try lines := OCREngine.ReadFromGpBitmap(pBMScreen).Lines
	if !lines.Length
		lines := nm_OCRBackupLines(pBMScreen, 2)
	Gdip_DisposeImage(pBMScreen)
	return lines
}
nm_IncrementStat(stat, amount:=1){ ; //todo: add to Quests/Bugrun when they are rewritten
	global TotalBossKills, SessionBossKills
	, TotalViciousKills, SessionViciousKills
	, TotalBugKills, SessionBugKills
	, TotalPlantersCollected, SessionPlantersCollected
	, TotalQuestsComplete, SessionQuestsComplete
	, TotalDisconnects, SessionDisconnects
	, TotalPineTree, SessionPineTree
	, TotalBlueFlower, SessionBlueFlower
	, TotalBamboo, SessionBamboo
	static StatEnum := Map("BossKills", 1
		, "ViciousKills", 2
		, "BugKills", 3
		, "PlantersCollected", 4
		, "QuestsComplete", 5
		, "Disconnects", 6
		, "PineTree", 7
		, "BlueFlower", 8
		, "Bamboo", 9
	)
	IniWrite (Total%stat% += amount), "settings\nm_config.ini", "Status", "Total" stat
	IniWrite (Session%stat% += amount), "settings\nm_config.ini", "Status", "Session" stat
	PostSubmacroMessage("StatMonitor", 0x5555, StatEnum[stat], amount)
}
nm_hotbar(boost:=0){
	global state, fieldOverrideReason, GatherStartTime, ActiveHotkeys, bitmaps
		, HotbarMax2, HotbarMax3, HotbarMax4, HotbarMax5, HotbarMax6, HotbarMax7
		, LastHotkey2, LastHotkey3, LastHotkey4, LastHotkey5, LastHotkey6, LastHotkey7
		, GatherFieldBoosted, beesmasActive, QuestBoostCheck
	;whileNames:=["Always", "Attacking", "Gathering", "At Hive"]
	;ActiveHotkeys.push([val, slot, HBSecs, LastHotkey%slot%])
	for key, val in ActiveHotkeys {
		;ActiveLen:=ActiveHotkeys.Length
		;temp1:=ActiveHotkeys[1][1]
		;temp2:=ActiveHotkeys[key][2]
		;temp3:=ActiveHotkeys[key][3]
		;temp4:=ActiveHotkeys[key][4]
		;always
		if(ActiveHotkeys[key][1]="Always" && (nowUnix()-ActiveHotkeys[key][4])>ActiveHotkeys[key][3]) {
			HotkeyNum:=ActiveHotkeys[key][2]
			send "{sc00" HotkeyNum+1 "}"
			LastHotkeyN:=nowUnix()
			IniWrite LastHotkeyN, "settings\nm_config.ini", "Boost", "LastHotkey" HotkeyNum
			ActiveHotkeys[key][4]:=LastHotkeyN
			break
		}
		;attacking
		else if(state="Attacking" && ActiveHotkeys[key][1]="Attacking" && (nowUnix()-ActiveHotkeys[key][4])>ActiveHotkeys[key][3]) {
			HotkeyNum:=ActiveHotkeys[key][2]
			send "{sc00" HotkeyNum+1 "}"
			LastHotkeyN:=nowUnix()
			IniWrite LastHotkeyN, "settings\nm_config.ini", "Boost", "LastHotkey" HotkeyNum
			ActiveHotkeys[key][4]:=LastHotkeyN
			break
		}
		;gathering
		else if(state="Gathering" && (fieldOverrideReason!="Quest" || (QuestBoostCheck = 1 && fieldOverrideReason="Quest")) && ActiveHotkeys[key][1]="Gathering" && (nowUnix()-ActiveHotkeys[key][4])>ActiveHotkeys[key][3]) {
			HotkeyNum:=ActiveHotkeys[key][2]
			send "{sc00" HotkeyNum+1 "}"
			LastHotkeyN:=nowUnix()
			IniWrite LastHotkeyN, "settings\nm_config.ini", "Boost", "LastHotkey" HotkeyNum
			ActiveHotkeys[key][4]:=LastHotkeyN
			break
		}
		;GatherStart
		else if(state="Gathering" && (fieldOverrideReason="None" || fieldOverrideReason="Boost" || (QuestBoostCheck = 1 && fieldOverrideReason="Quest")) && (nowUnix()-GatherStartTime)<10 && ActiveHotkeys[key][1]="GatherStart" && (nowUnix()-ActiveHotkeys[key][4])>ActiveHotkeys[key][3]) {
			HotkeyNum:=ActiveHotkeys[key][2]
			send "{sc00" HotkeyNum+1 "}"
			LastHotkeyN:=nowUnix()
			IniWrite LastHotkeyN, "settings\nm_config.ini", "Boost", "LastHotkey" HotkeyNum
			if(ActiveHotkeys[key][3]<=10) {
				ActiveHotkeys[key][4]:=LastHotkeyN+10
			} else {
				ActiveHotkeys[key][4]:=LastHotkeyN
			}
			break
		}
		;at hive
		else if(state="Converting" && ActiveHotkeys[key][1]="At Hive" && (nowUnix()-ActiveHotkeys[key][4])>ActiveHotkeys[key][3]) {
			HotkeyNum:=ActiveHotkeys[key][2]
			send "{sc00" HotkeyNum+1 "}"
			LastHotkeyN:=nowUnix()
			IniWrite LastHotkeyN, "settings\nm_config.ini", "Boost", "LastHotkey" HotkeyNum
			ActiveHotkeys[key][4]:=LastHotkeyN
			break
		}
		else if((ActiveHotkeys[key][1]="WhileBoosted") && nm_GatherBoostInterrupt() && (nowUnix()-ActiveHotkeys[key][4])>ActiveHotkeys[key][3]) {
			HotkeyNum:=ActiveHotkeys[key][2]
			send "{sc00" HotkeyNum+1 "}"
			LastHotkeyN:=nowUnix()
			IniWrite LastHotkeyN, "settings\nm_config.ini", "Boost", "LastHotkey" HotkeyNum
			ActiveHotkeys[key][4]:=LastHotkeyN
			break
		}
		;snowflake
		else if(beesmasActive && (ActiveHotkeys[key][1]="Snowflake") && (nowUnix()-ActiveHotkeys[key][4])>ActiveHotkeys[key][3]) {
			GetRobloxClientPos()
			offsetY := GetYOffset()
			;check that roblox window exists
			if (windowWidth > 0) {
				pBMArea := Gdip_BitmapFromScreen(windowX "|" windowY+offsetY+30 "|" windowWidth "|50")
				;check that: science buff visible and e button not visible (buffs not obscured)
				if ((Gdip_ImageSearch(pBMArea, bitmaps["science"]) = 1) && (Gdip_ImageSearch(pBMArea, bitmaps["e_button"]) = 0)) {
					if (Gdip_ImageSearch(pBMArea, bitmaps["snowflake_identifier"], &pos, , 20, , , , , 7) = 1) {
						;detect current snowflake buff amount
						x := SubStr(pos, 1, InStr(pos, ",")-1)

						if ((num := nm_OCRReadStack(pBMArea, x-32, 15, x-8, 50, 100)) = "")
						{
						(digits := Map()).Default := ""
						Loop 10
						{
							n := 10-A_Index
							if ((n = 1) || (n = 3))
								continue
							Gdip_ImageSearch(pBMArea, bitmaps["buffdigit" n], &list, x-32, 15, x-8, 50, 1, , 5, 5, , "`n")
							Loop Parse list, "`n"
								if (A_Index & 1)
									digits[Integer(A_LoopField)] := n
						}
						for m,n in [1,3]
						{
							Gdip_ImageSearch(pBMArea, bitmaps["buffdigit" n], &list, x-32, 15, x-8, 50, 1, , 5, 5, , "`n")
							Loop Parse list, "`n"
							{
								if (A_Index & 1)
								{
									if (((n = 1) && (digits[A_LoopField - 5] = 4)) || ((n = 3) && (digits[A_LoopField - 1] = 8)))
										continue
									digits[Integer(A_LoopField)] := n
								}
							}
						}
						num := ""
						for m,n in digits
							num .= n
						}
					}
					else
						num := 0

					Gdip_DisposeImage(pBMArea)
					HotkeyNum:=ActiveHotkeys[key][2]
					;use snowflake if detected snowflake buff is below user selected maximum (num = "" implies 100% or indeterminate)
					if ((num != "") && (num < HotbarMax%HotkeyNum%)) {
						send "{sc00" HotkeyNum+1 "}"
						LastHotkeyN:=nowUnix()
						IniWrite LastHotkeyN, "settings\nm_config.ini", "Boost", "LastHotkey" HotkeyNum
						ActiveHotkeys[key][4]:=LastHotkeyN
						break
					}
				}
				Gdip_DisposeImage(pBMArea)
			}
		}
	}
}

nm_bugDeathCheck(){
	global objective, TotalBugKills, SessionBugKills, LastBugrunLadybugs, LastBugrunRhinoBeetles, LastBugrunSpider, LastBugrunMantis, LastBugrunScorpions, LastBugrunWerewolf, BugDeathCheckLockout, BugrunLadybugsCheck, BugrunRhinoBeetlesCheck, BugrunMantisCheck, BugrunWerewolfCheck
	if(BugDeathCheckLockout && (nowUnix() - BugDeathCheckLockout)>20)
		BugDeathCheckLockout:=0
	if(BugDeathCheckLockout)
		return
	;ladybugs
	if(InStr(objective,"strawberry") || InStr(objective,"mushroom") || InStr(objective,"clover")) {
		searchRet := nm_imgSearch("ladybug.png",30,"lowright")
		If (searchRet[1] = 0) {
			BugDeathCheckLockout:=nowUnix()
			LastBugrunLadybugs:=nowUnix()
			IniWrite LastBugrunLadybugs, "settings\nm_config.ini", "Collect", "LastBugrunLadybugs"
			TotalBugKills:=TotalBugKills+1
			SessionBugKills:=SessionBugKills+1
			PostSubmacroMessage("StatMonitor", 0x5555, 3, 1)
			IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
			IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
		}
	}
	;rhino beetles
	else if(InStr(objective,"blue flower") || InStr(objective,"bamboo")) {
		searchRet := nm_imgSearch("rhino.png",30,"lowright")
		If (searchRet[1] = 0) {
			BugDeathCheckLockout:=nowUnix()
			LastBugrunRhinoBeetles:=nowUnix()
			IniWrite LastBugrunRhinoBeetles, "settings\nm_config.ini", "Collect", "LastBugrunRhinoBeetles"
			if(InStr(objective,"bamboo")) {
				TotalBugKills:=TotalBugKills+2
				SessionBugKills:=SessionBugKills+2
				PostSubmacroMessage("StatMonitor", 0x5555, 3, 2)
			} else {
				TotalBugKills:=TotalBugKills+1
				SessionBugKills:=SessionBugKills+1
				PostSubmacroMessage("StatMonitor", 0x5555, 3, 1)
			}
			IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
			IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
		}
	}
	;spider
	else if(InStr(objective,"spider")) {
		searchRet := nm_imgSearch("spider.png",30,"lowright")
		If (searchRet[1] = 0) {
			BugDeathCheckLockout:=nowUnix()
			LastBugrunSpider:=nowUnix()
			IniWrite LastBugrunSpider, "settings\nm_config.ini", "Collect", "LastBugrunSpider"
			TotalBugKills:=TotalBugKills+1
			SessionBugKills:=SessionBugKills+1
			PostSubmacroMessage("StatMonitor", 0x5555, 3, 1)
			IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
			IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
		}
	}
	;mantis/rhino beetle
	else if(InStr(objective,"pineapple")) {
		searchRet := nm_imgSearch("mantis.png",30,"lowright")
		If (searchRet[1] = 0) {
			BugDeathCheckLockout:=nowUnix()
			LastBugrunMantis:=nowUnix()
			IniWrite LastBugrunMantis, "settings\nm_config.ini", "Collect", "LastBugrunMantis"
			TotalBugKills:=TotalBugKills+1
			SessionBugKills:=SessionBugKills+1
			PostSubmacroMessage("StatMonitor", 0x5555, 3, 1)
			IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
			IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
		}
		searchRet := nm_imgSearch("rhino.png",30,"lowright")
		If (searchRet[1] = 0) {
			if(!BugrunMantisCheck)
				BugDeathCheckLockout:=nowUnix()
			LastBugrunRhinoBeetles:=nowUnix()
			IniWrite LastBugrunRhinoBeetles, "settings\nm_config.ini", "Collect", "LastBugrunRhinoBeetles"
			TotalBugKills:=TotalBugKills+1
			SessionBugKills:=SessionBugKills+1
			PostSubmacroMessage("StatMonitor", 0x5555, 3, 1)
			IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
			IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
		}
	}
	;mantis/werewolf
	else if(InStr(objective,"pine tree")) {
		searchRet := nm_imgSearch("mantis.png",30,"lowright")
		If (searchRet[1] = 0) {
			BugDeathCheckLockout:=nowUnix()
			LastBugrunMantis:=nowUnix()
			IniWrite LastBugrunMantis, "settings\nm_config.ini", "Collect", "LastBugrunMantis"
			TotalBugKills:=TotalBugKills+2
			SessionBugKills:=SessionBugKills+2
			PostSubmacroMessage("StatMonitor", 0x5555, 3, 2)
			IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
			IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
		}
		searchRet := nm_imgSearch("werewolf.png",30,"lowright")
		If (searchRet[1] = 0) {
			BugDeathCheckLockout:=nowUnix()
			LastBugrunWerewolf:=nowUnix()
			IniWrite LastBugrunWerewolf, "settings\nm_config.ini", "Collect", "LastBugrunWerewolf"
			TotalBugKills:=TotalBugKills+1
			SessionBugKills:=SessionBugKills+1
			PostSubmacroMessage("StatMonitor", 0x5555, 3, 1)
			IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
			IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
		}
	}
	;werewolf
	else if(InStr(objective,"pumpkin") || InStr(objective,"cactus")) {
		searchRet := nm_imgSearch("werewolf.png",30,"lowright")
		If (searchRet[1] = 0) {
			BugDeathCheckLockout:=nowUnix()
			LastBugrunWerewolf:=nowUnix()
			IniWrite LastBugrunWerewolf, "settings\nm_config.ini", "Collect", "LastBugrunWerewolf"
			TotalBugKills:=TotalBugKills+1
			SessionBugKills:=SessionBugKills+1
			PostSubmacroMessage("StatMonitor", 0x5555, 3, 1)
			IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
			IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
		}
	}
	;scorpions
	else if(InStr(objective,"rose")) {
		searchRet := nm_imgSearch("scorpion.png",30,"lowright")
		If (searchRet[1] = 0) {
			BugDeathCheckLockout:=nowUnix()
			LastBugrunScorpions:=nowUnix()
			IniWrite LastBugrunScorpions, "settings\nm_config.ini", "Collect", "LastBugrunScorpions"
			TotalBugKills:=TotalBugKills+1
			SessionBugKills:=SessionBugKills+1
			PostSubmacroMessage("StatMonitor", 0x5555, 3, 1)
			IniWrite TotalBugKills, "settings\nm_config.ini", "Status", "TotalBugKills"
			IniWrite SessionBugKills, "settings\nm_config.ini", "Status", "SessionBugKills"
		}
	}
}

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; PATH FUNCTIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
nm_createPath(path) => nm_createWalk(path, , nm_PathVars())
nm_PathVars(pattern_only := false, validate := false){
	static camera :=
	(
	'
	nm_CameraRotation(Dir, count) {
		Static LR := 0, UD := 0, init := OnExit((*) => send("{" Rot%(LR > 0 ? "Left" : "Right")% " " Mod(Abs(LR), 8) "}{" Rot%(UD > 0 ? "Up" : "Down")% " " Abs(UD) "}"), -1)
		send "{" Rot%Dir% " " count "}"
		Switch Dir,0 {
			Case "Left": LR -= count
			Case "Right": LR += count
			Case "Up": UD -= count
			Case "Down": UD += count
		}
	}
	'
	)
	static shared := '#Include "%A_ScriptDir%\lib\BloomVision.ahk"' "`n" camera
	if validate
		return "BloomVision() => false`n" camera
	if pattern_only
		return shared

	return
	(
	'
	' shared '
	HiveSlot:=' HiveSlot '
	MoveMethod:="' MoveMethod '"
	HiveBees:=' HiveBees '
	KeyDelay:=' KeyDelay '

	CoordMode "Mouse", "Screen"
	CoordMode "Pixel", "Screen"

	nm_gotoRamp() {
		nm_Walk(5, FwdKey)
		nm_Walk(9.2*HiveSlot-4, RightKey)
	}

	CannonPromptSeen(pBM, pBMCannon) {
		static lastOCR := 0
		if (Gdip_ImageSearch(pBM, pBMCannon, , , , , , 2, , 2) = 1)
			return 1
		if nm_PromptLearnedMatch(pBM, "cannon")
			return 1
		if (A_TickCount - lastOCR < 400)
			return 0
		lastOCR := A_TickCount
		if (box := nm_OCRFindPhraseBox(pBM, ["cannon"], 1)) {
			nm_PromptLearnSample(pBM, "cannon", box)
			return 1
		}
		return 0
	}

	nm_gotoCannon() {
		static pBMCannon := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAABsAAAAMAQMAAACpyVQ1AAAABlBMVEUAAAD3//lCqWtQAAAAAXRSTlMAQObYZgAAAEdJREFUeAEBPADD/wDAAGBgAMAAYGAA/gBgYAD+AGBgAMAAYGAAwABgYADAAGBgAMAAYGAAwABgYADAAGBgAMAAYGAAwABgYDdgEn1l8cC/AAAAAElFTkSuQmCC")

		hwnd := GetRobloxHWND()
		GetRobloxClientPos(hwnd)
		SendEvent "{Click " windowX+350 " " windowY+offsetY+100 " 0}"

		success := 0
		Loop 10
		{
			Send "{" SC_Space " down}{" RightKey " down}"
			Sleep 100
			Send "{" SC_Space " up}"
			nm_Walk(2, RightKey)
			nm_Walk(1.5, FwdKey, RightKey)
			Send "{" RightKey " down}"

			DllCall("GetSystemTimeAsFileTime","int64p",&s:=0)
			n := s, f := s+100000000
			while (n < f)
			{
				pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY "|400|125")
				if (CannonPromptSeen(pBMScreen, pBMCannon))
				{
					success := 1, Gdip_DisposeImage(pBMScreen)
					break
				}
				Gdip_DisposeImage(pBMScreen)
				Sleep 50
				DllCall("GetSystemTimeAsFileTime","int64p",&n)
			}
			Send "{" RightKey " up}"

			if (success = 1) ; check that cannon was not overrun, at the expense of a small delay
			{
				Loop 10
				{
					if (A_Index = 10)
					{
						success := 0
						break
					}
					Sleep 500
					pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+offsetY "|400|125")
					if (CannonPromptSeen(pBMScreen, pBMCannon))
					{
						Gdip_DisposeImage(pBMScreen)
						break 2
					}
					else
						nm_Walk(1.5, LeftKey)
					Gdip_DisposeImage(pBMScreen)
				}
			}

			if (success = 0)
			{
				nm_Reset()
				nm_gotoRamp()
			}
		}
		if (success = 0)
			ExitApp
	}

	nm_Reset()
	{
		static hivedown := 0
		static pBMR := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACgAAAAGCAAAAACUM4P3AAAAAnRSTlMAAHaTzTgAAAAXdEVYdFNvZnR3YXJlAFBob3RvRGVtb24gOS4wzRzYMQAAAyZpVFh0WE1MOmNvbS5hZG9iZS54bXAAAAAAADw/eHBhY2tldCBiZWdpbj0n77u/JyBpZD0nVzVNME1wQ2VoaUh6cmVTek5UY3prYzlkJz8+Cjx4OnhtcG1ldGEgeG1sbnM6eD0nYWRvYmU6bnM6bWV0YS8nIHg6eG1wdGs9J0ltYWdlOjpFeGlmVG9vbCAxMi40NCc+CjxyZGY6UkRGIHhtbG5zOnJkZj0naHR0cDovL3d3dy53My5vcmcvMTk5OS8wMi8yMi1yZGYtc3ludGF4LW5zIyc+CgogPHJkZjpEZXNjcmlwdGlvbiByZGY6YWJvdXQ9JycKICB4bWxuczpleGlmPSdodHRwOi8vbnMuYWRvYmUuY29tL2V4aWYvMS4wLyc+CiAgPGV4aWY6UGl4ZWxYRGltZW5zaW9uPjQwPC9leGlmOlBpeGVsWERpbWVuc2lvbj4KICA8ZXhpZjpQaXhlbFlEaW1lbnNpb24+NjwvZXhpZjpQaXhlbFlEaW1lbnNpb24+CiA8L3JkZjpEZXNjcmlwdGlvbj4KCiA8cmRmOkRlc2NyaXB0aW9uIHJkZjphYm91dD0nJwogIHhtbG5zOnRpZmY9J2h0dHA6Ly9ucy5hZG9iZS5jb20vdGlmZi8xLjAvJz4KICA8dGlmZjpJbWFnZUxlbmd0aD42PC90aWZmOkltYWdlTGVuZ3RoPgogIDx0aWZmOkltYWdlV2lkdGg+NDA8L3RpZmY6SW1hZ2VXaWR0aD4KICA8dGlmZjpPcmllbnRhdGlvbj4xPC90aWZmOk9yaWVudGF0aW9uPgogIDx0aWZmOlJlc29sdXRpb25Vbml0PjI8L3RpZmY6UmVzb2x1dGlvblVuaXQ+CiAgPHRpZmY6WFJlc29sdXRpb24+OTYvMTwvdGlmZjpYUmVzb2x1dGlvbj4KICA8dGlmZjpZUmVzb2x1dGlvbj45Ni8xPC90aWZmOllSZXNvbHV0aW9uPgogPC9yZGY6RGVzY3JpcHRpb24+CjwvcmRmOlJERj4KPC94OnhtcG1ldGE+Cjw/eHBhY2tldCBlbmQ9J3InPz77yGiWAAAAI0lEQVR42mNUYyAOMDJggOUMDAyRmAqXMxAHmBiobjWxngEAj7gC+wwAe1AAAAAASUVORK5CYII=")

		(bitmaps:=Map()).CaseSense := 0
		#include "%A_ScriptDir%\nm_image_assets\reset\bitmaps.ahk"

		success := 0
		hwnd := GetRobloxHWND()
		GetRobloxClientPos(hwnd)
		SendEvent "{Click " windowX+350 " " windowY+offsetY+100 " 0}"

		Loop 10
		{
			DetectHiddenWindows 1
			if WinExist("Background.ahk ahk_class AutoHotkey") {
				PostMessage 0x5554, 1, DateDiff(A_NowUTC, "19700101000000", "Seconds")
			}
			DetectHiddenWindows 0
			ActivateRoblox()
			GetRobloxClientPos(hwnd)
			SetKeyDelay 250+KeyDelay
			SendEvent "{" SC_Esc "}{" SC_R "}{" SC_Enter "}"
			SetKeyDelay 100+KeyDelay

			n := 0
			while ((n < 2) && (A_Index <= 80))
			{
				Sleep 100
				pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|50")
				n += (Gdip_ImageSearch(pBMScreen, pBMR, , , , , , 10) = (n = 0))
				Gdip_DisposeImage(pBMScreen)
			}
			Sleep 1000

			if hivedown
				Send "{" RotDown "}"
			region := windowX "|" windowY+3*windowHeight//4 "|" windowWidth "|" windowHeight//4
			sconf := windowWidth**2//3200
			Loop 4 {
				sleep 250
				pBMScreen := Gdip_BitmapFromScreen(region), s := 0
				for i, k in bitmaps["hive"] {
					s := Max(s, Gdip_ImageSearch(pBMScreen, k, , , , , , 4, , , sconf))
					if (s >= sconf) {
						Gdip_DisposeImage(pBMScreen)
						success := 1
						Send "{" RotRight " 4}"
						if hivedown
							Send "{" RotUp "}"
						SendEvent "{" ZoomOut " 5}"
						break 3
					}
				}
				Gdip_DisposeImage(pBMScreen)
				Send "{" RotRight " 4}"
				if (A_Index = 2)
				{
					if hivedown := !hivedown
						Send "{" RotDown "}"
					else
						Send "{" RotUp "}"
				}
			}
		}
		for k,v in bitmaps["hive"]
			Gdip_DisposeImage(v)
		if (success = 0)
			ExitApp
	}
	'
	)
}
nm_gotoField(location){
	global HiveConfirmed:=0
	path := paths["gtf"][StrReplace(location, " ")]

	nm_setShiftLock(0)

	nm_createPath(path)
	KeyWait "F14", "D T5 L"
	KeyWait "F14", "T120 L"
	nm_endWalk()
}
nm_walkFrom(field){
	path := paths["wf"][StrReplace(field, " ")]

	nm_setShiftLock(0)

	nm_createPath(path)
	KeyWait "F14", "D T5 L"
	nm_setStatus("Traveling", "Hive")
	KeyWait "F14", "T120 L"
	nm_endWalk()
}
nm_gotoCollect(location, waitEnd := 1){
	global HiveConfirmed:=0
	path := paths["gtc"][StrReplace(location, " ")]

	nm_setShiftLock(0)

	nm_createPath(path)
	KeyWait "F14", "D T5 L"
	if waitEnd
	{
		KeyWait "F14", "T120 L"
		nm_endWalk()
	}
}
nm_gotoBooster(booster){
	global HiveConfirmed:=0
	path := paths["gtb"][booster]

	nm_setShiftLock(0)

	nm_createPath(path)
	KeyWait "F14", "D T5 L"
	KeyWait "F14", "T120 L"
	nm_endWalk()
}
nm_textPrompt(pBitmap, searchText, &x?, &y?, &ocr_lines?) {
	global bitmaps, OCREngine

	if !IsInteger(pBitmap) || pBitmap <= 1 || !searchText
		return false

	needle := bitmaps.Get(searchText, 0)

	if needle && Gdip_ImageSearch(pBitmap, needle, &result, , , , , 2) > 0 {
		pos := StrSplit(result, ",")
		if searchText = "Close" {
			Gdip_GetImageDimensions(needle, &width, &height)
			x := Integer(pos[1]) + width // 2, y := Integer(pos[2]) + height // 2
		} else
			x := Integer(pos[1]) + 30, y := Integer(pos[2]) + 30
		if !OCREngine || searchText != "Yes" && searchText != "No"
			return true

		amulet := false
		if !IsSet(ocr_lines) || !ocr_lines {
			ocr_lines := []
			try ocr_lines := OCREngine.ReadFromGpBitmap(pBitmap).Lines
		}
		for line in ocr_lines
			if RegExMatch(line.Text, "i)^\W*(keep|replace)\b")
				amulet := true
		if !amulet
			return true
	}

	if !OCREngine
		return nm_textPromptBackup(pBitmap, searchText, &x, &y)

	if !IsSet(ocr_lines) || !ocr_lines {
		ocr_lines := []
		try ocr_lines := OCREngine.ReadFromGpBitmap(pBitmap).Lines
	}

	for line in ocr_lines {
		if Trim(line.Text) != searchText && !RegExMatch(line.Text, "i)^\s*(yes\s+no|no\s+yes|keep\s+replace|replace\s+keep)\s*$")
			continue

		for word in line.Words {
			if word.Text != searchText
				continue

			x := Floor(word.X + word.Width/2)
			y := Floor(word.Y + word.Height/2)

			return true
		}
	}

	return nm_textPromptBackup(pBitmap, searchText, &x, &y)
}
nm_textPromptBackup(pBitmap, searchText, &x?, &y?) {
	if (Gdip_GetImageWidth(pBitmap) > 700 || Gdip_GetImageHeight(pBitmap) > 500)
		return false
	for invert in [0, 1] {
		for line in nm_OCRBackupLines(pBitmap, nm_OCRConfig.ButtonScale, invert) {
			if Trim(line.Text) != searchText && !RegExMatch(line.Text, "i)^\s*(yes\s+no|no\s+yes|keep\s+replace|replace\s+keep)\s*$")
				continue
			for word in line.Words {
				if word.Text != searchText
					continue
				x := Floor(word.X + word.Width/2)
				y := Floor(word.Y + word.Height/2)
				return true
			}
		}
	}
	return false
}

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; TIMER FUNCTIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
getout(*){
	global
	nm_saveGUIPos()
	nm_endWalk()
	DetectHiddenWindows 1
	try IniWrite !!WinExist("PlanterTimers.ahk ahk_class AutoHotkey"), "settings\nm_config.ini", "Planters", "TimersOpen"
	CloseScripts()
	try Gdip_Shutdown(pToken)
	DllCall(A_WorkingDir "\nm_image_assets\Styles\USkin.dll\USkinExit")
}

Background(){
	;auto field boost
	if (AFBrollingDice && state!="Disconnected")
		nm_fieldBoostDice()
	;use/check hotbar boosts
	if PFieldBoosted {
		nm_hotbar(1)
	} else {
		nm_hotbar()
	}
	;bug death check
	if(state="Gathering" || state="Searching" || (nm_NightInterrupt() && state="Attacking"))
		nm_bugDeathCheck()
	;stats
	nm_setStats()
	nm_PresetCycleTick()
}

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; HOTKEYS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;START MACRO
/**
 * Force start: errors/info are suppressed.
 * RC start: errors/info are sent to status instead of msgboxes.
 */
start(*){
	global
	static DigitizerReady := 0x80, TouchscreenPresent := 0x03, SM_DIGITIZER := 94

	UnlockStartButton() => (MainGui["StartButton"].Enabled := 1, Hotkey(StartHotkey, "On"), nm_LockTabs(0), nm_setStatus("Error", "Incorrect Roblox Configuration"))

	SetKeyDelay 100+KeyDelay
	nm_LockTabs()
	MainGui["StartButton"].Enabled := 0
	Hotkey StartHotkey, "Off"
	nm_setStatus("Begin", "Macro")

	;//todo: make startup errors an array

	for i in StrSplit(priorityListNumeric)
		priorityList.push(defaultPriorityList[i])

	if !ForceStart {
		robloxtype := nm_DetectRobloxType()
		if RemoteStart && (robloxtype = RobloxTypes.UWP || robloxtype = RobloxTypes.NotFound) {
			nm_setStatus("Error","Unable to start macro. Invalid Roblox installation detected. Please install Roblox from https://www.roblox.com/download")
			return UnlockStartButton()
		} else {
			if robloxtype = RobloxTypes.UWP {
				MsgBox "UWP Roblox installation is detected, Natro Macro currently does not support it.`nPlease install Roblox from https://www.roblox.com/download", "UWP Roblox Detected", 0x40010 " T60"
				return UnlockStartButton()
			}
			if robloxtype = RobloxTypes.NotFound {
				MsgBox "Unable to detect a Roblox installation.`nPlease install Roblox from https://www.roblox.com/download", "Roblox Not Found", 0x40010 " T60"
				return UnlockStartButton()
			}
		}

		if !RemoteStart && !ForceStart {
			if nm_MsgBoxIncorrectRobloxSettings()
				(MainGui["StartButton"].Enabled := 1, Hotkey(StartHotkey, "On"), nm_LockTabs(0))
		}

		; Touchscreen WARNING @ start
		; @src https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getsystemmetrics
		if !IgnoreTouchscreen {
			Digitizer := DllCall("GetSystemMetrics", "Int", SM_DIGITIZER)
			if (Digitizer & DigitizerReady) && (Digitizer & TouchscreenPresent) {
				if RemoteStart
					nm_setStatus("Error", "Touchscreen enabled, please disable it for the macro to function correctly.")
				else
					IgnoreTouchscreen := nm_DisplayWarning("Touchscreen",
						"Touchscreen is enabled. This can prevent the macro from resetting your character.`n`n"
						. "Open Device Manager, expand Human Interface Devices, right-click HID-compliant touch screen, select Disable device, then restart your PC.",
						"IgnoreTouchscreen")
			}
		}

		if !IgnoreHDR && nm_isHDREnabled() {
			local hdrWarning := "HDR is enabled and may interfere with image detection. Turn off HDR in Windows Settings > System > Display."
			if RemoteStart
				nm_setStatus("Warning", hdrWarning)
			else
				IgnoreHDR := nm_DisplayWarning("HDR", hdrWarning, "IgnoreHDR")
		}

		;Auto Field Boost WARNING @ start
		;nm_SetStatus("Debug", "AFB" AutoFieldBoostActive " RC" RemoteStart " Force" ForceStart)
		if AutoFieldBoostActive {
			local futureDice  := (AFBDiceEnable ? (AFBDiceLimitEnable ? (AFBDiceLimit-AFBdiceUsed) : 'All') : 'None')
			local futureGlitter  := (AFBGlitterEnable ? (AFBGlitterLimitEnable ? (AFBGlitterLimit-AFBglitterUsed) : 'All') : 'None')
			if !RemoteStart {
				MsgBox
				(
				"Automatic Field Boost is ACTIVATED.
				------------------------------------------------------------------------------------
				If you continue the following quantity of items can be used:
				Dice: " futureDice "
				Glitter: " futureGlitter "

				HIGHLY RECOMMENDED:
				Disable any non-essential tasks such as quests, bug runs, stingers, etc. Any time away from your gathering field can result in the loss of your field boost."
				), "WARNING!!", 257 " T30"
			} else {
				nm_setstatus("Warning","Automatic Field Boost is ACTIVATED.`nIf you continue the following quantity of items can be used`nDice: " futureGlitter "`nGlitter: " futureGlitter)
			}
		}
		;Field drift compensation warning
		;if gathering in a field with FDC on and without supreme set in settings, warn user
		if (FDCWarn = 1 && SprinklerType != "Supreme") {
			local Driftablefields := []
			Loop 3 {
				if (FieldName%A_Index% != "None" && FieldName%A_Index% && FieldDriftCheck%A_Index%)
					Driftablefields.Push(A_Index)
			}
			if (Driftablefields.Length > 0){
				; humanize text
				local formattedfields := "field" (Driftablefields.Length > 1 ? "s" : "") " "
				local index, field
				for index, field in Driftablefields {
					formattedfields .= field " (" FieldName%field% ")" ((index < Driftablefields.Length) ? (index = Driftablefields.Length-1 ? ", and " : ", ") : "")
				}

				if !RemoteStart {
					MsgBox
					(
					"You have Field Drift Compensation enabled for gathering " formattedfields ". However, you do not have supreme saturator as your sprinkler type set in settings.
					Please note that Field Drift Compensation requires you to own the Supreme saturator, as it searches for the blue pixel."
					), "Field Drift Compensation", 0x1040 " T30"
					if (MsgBox("Would you like to disable this warning for the future?", "Field Drift Compensation", 0x1124 " T30") = "Yes")
						IniWrite (FDCWarn := 0), "settings\nm_config.ini", "Settings", "FDCWarn"
				} else
					nm_setStatus("Warning","`nField Drift Compensation is enabled for gathering " formattedfields " without supreme saturator. This means that you may run out of the fields easily in these fields.")
			}
		}
		;Sticker Warning
		if ((StickerStackCheck = 1) && InStr(StickerStackItem, "Sticker")) { ;Warns user about stickers
			if !RemoteStart
				Msgbox(
				(
					"You have enabled the Sticker option for Sticker Stack!
					Consider trading all of your valuable stickers to alternative account, to ensure that you do not lose any valuable stickers."
					(((StickerStackHive + StickerStackCub + StickerStackVoucher > 0) ?
						(
						"`n`nEXTRA WARNING!!
						You have enabled the donation of:" ((StickerStackHive = 1) ? "`n- Hive Skins" : "") ((StickerStackCub = 1) ? "`n- Cub Skins" : "") ((StickerStackVoucher = 1) ? "`n- Vouchers" : "") "
						Make sure this is correct because the macro WILL use them!"
						))
					: "")
				), "Sticker Stack", 0x1040 " T30")
			else
				nm_setStatus("Warning",
					(StickerStackHive + StickerStackCub > 0) ? ("`nSticker Stack is enabled. Unwanted stickers may be donated.`nYou have also enabled **VALUABLE STICKERS:**"
					(StickerStackHive ? "`n- **__Hive Skins__**" : "")
					(StickerStackCub ? "`n- **__Cub Skins__**" : "")
					(StickerStackVoucher ? "`n- **__Vouchers__**" : ""))
				: "")
		}
		;Guid star Warning
		if AnnounceGuidingStar
			if !RemoteStart
				nm_AnnounceGuidWarn(MainGui["AnnounceGuidingStar"])
			else
				nm_setStatus("Warning","`nAnnounce Guiding Star is enabled. Make sure you are in a private server.")
	}
	ActivateRoblox()
	disconnectCheck()
	nm_setShiftLock(0)
	offsetY := GetYOffset((hRoblox := GetRobloxHWND()), &offsetfail)

	;addition warnings after roblox window is confirmed
	if !ForceStart {
		;check UIPI
		try PostMessage 0x100, 0x7, 0, , "ahk_id " hRoblox
		catch {
			if !RemoteStart
				MsgBox "
				(
				Your Roblox window is run as admin, but the macro is not!
				This means the macro will be unable to send any inputs to Roblox.
				You must either reinstall Roblox without administrative rights, or run Natro Macro as admin!

				NOTE: It is recommended to stop the macro now, as this issue also causes hotkeys to not work while Roblox is active."
				)", "WARNING!!", 0x1030 " T60"
			else
				nm_setStatus("Error","`nRoblox is run as admin, but the macro is not. The macro cannot work in this state.")
		}
		try PostMessage 0x101, 0x7, 0xC0000000, , "ahk_id " hRoblox
		if (offsetfail = 1)
			if !RemoteStart
				MsgBox "
				(
				Unable to detect in-game GUI offset!
				This means the macro will NOT work correctly!

				There are a few reasons why this can happen, including:
				- Incorrect graphics settings
				- Your 'Experience Language' is not set to English
				- Something is covering the top of your Roblox window

				Join our Discord server for support and our Knowledge Base post on this topic (Unable to detect in-game GUI offset)!
				)", "WARNING!!", 0x1030 " T60"
			else
				nm_setStatus("Error","`nUnable to detect in-game GUI offset! Please check that all of your settings are correct.")
	}
	nm_OpenMenu()
	MouseMove windowX+350, windowY+offsetY+100
	DetectHiddenWindows 1
	MacroState:=2
	nm_PresetCycleUpdateStateText()
	if WinExist("Status.ahk ahk_class AutoHotkey")
		try PostMessage 0x5552, 23, MacroState
	if WinExist("Heartbeat.ahk ahk_class AutoHotkey")
		try PostMessage 0x5552, 23, MacroState
	if WinExist("Background.ahk ahk_class AutoHotkey")
		try PostMessage 0x5552, 23, MacroState
	DetectHiddenWindows 0
	;set stats
	MacroStartTime:=nowUnix()
	global PausedRuntime:=0
	nm_ResetSessionStats()
	global CurrentField
	global RecentFBoost:="None"
	global QuestGatherField:="None"
	global QuestGatherFieldSlot:=0
	global BugDeathCheckLockout:=0
	global AFBrollingDice:=0
	global AFBuseGlitter:=0
	global AFBuseBooster:=0
	global QuestLadybugs:=0
	global QuestRhinoBeetles:=0
	global QuestSpider:=0
	global QuestMantis:=0
	global QuestScorpions:=0
	global QuestWerewolf:=0
	global BuckoRhinoBeetles:=0
	global BuckoMantis:=0
	global RileyLadybugs:=0
	global RileyScorpions:=0
	global RileyAll:=0
	global GatherFieldBoosted:=0
	global GatherFieldBoostedStart:=Max(nowUnix()-3600, IniRead("settings\nm_config.ini", "Boost", "LastBoostedTime", 0) || 0)
	global ConvertGatherFlag:=0
	global SkipBoostStickerStackUntil:=0
	CurrentField := MainGui["CurrentField"].Text
	;set ActiveHotkeys[]
	global ActiveHotkeys:=[]
	;set hotbar values for actions handled by nm_hotbar()
	whileNames:=["Always", "WhileBoosted", "Attacking", "Gathering", "At Hive", "GatherStart"]
	for key, val in whileNames {
		loop 6 {
			slot:=A_Index+1
			if(HotbarWhile%slot%=val) {
				;calculate seconds
				HBSecs:=HotbarTime%slot%
				;set array values
				last:=LastHotkey%slot%
				ActiveHotkeys.push([val, slot, HBSecs, last])
			}
		}
	}
	;special hotbar cases
	;MicroConverterKey
	global MicroConverterKey
	MicroConverterKey:="None"
	loop 6 {
		slot:=A_Index+1
		if(HotbarWhile%slot%="Microconverter") {
			MicroConverterKey:="sc00" slot+1
			break
		}
	}
	;WhirligigKey
	global WhirligigKey
	WhirligigKey:="None"
	loop 6 {
		slot:=A_Index+1
		if(HotbarWhile%slot%="Whirligig") {
			WhirligigKey:="sc00" slot+1
			break
		}
	}
	;EnzymesKey
	global EnzymesKey
	EnzymesKey:="None"
	loop 6 {
		slot:=A_Index+1
		if(HotbarWhile%slot%="Enzymes") {
			EnzymesKey:="sc00" slot+1
			break
		}
	}
	;GlitterKey
	global GlitterKey
	GlitterKey:="None"
	loop 6 {
		slot:=A_Index+1
		if(HotbarWhile%slot%="Glitter") {
			GlitterKey:="sc00" slot+1
			break
		}
	}
	;Snowflake
	loop 6 {
		slot:=A_Index+1
		if(HotbarWhile%slot%="Snowflake") {
			ActiveHotkeys.push(["Snowflake", slot, HotbarTime%slot%, LastHotkey%slot%])
			break
		}
	}
	;start ancillary macros
	try run
	(
	'"' exe_path32 '" /script "' A_WorkingDir '\submacros\Background.ahk" "' 0 '" "' 0 '" "' StingerCheck '" "' 0 '" '
	'"' AnnounceGuidingStar '" "' ReconnectInterval '" "' ReconnectHour '" "' ReconnectMin '" "' EmergencyBalloonPingCheck '" "' ConvertBalloon '" "' NightMemoryMatchCheck '" "' 0 '"'
	)
	;(re)start stat monitor
	global SessionTotalHoney, HoneyAverage
	if (discordCheck && (((discordMode = 0) && RegExMatch(webhook, "i)^https:\/\/(canary\.|ptb\.)?(discord|discordapp)\.com\/api\/webhooks\/([\d]+)\/([a-z0-9_-]+)$"))
		|| ((discordMode = 1) && (ReportChannelCheck = 1) && (ReportChannelID || MainChannelID))))
		run '"' exe_path64 '" /script "' A_WorkingDir '\submacros\StatMonitor.ahk" "' VersionID '"'
	;start main loop
	nm_assetInit()
	nm_setStatus("Begin", "Main Loop")
	nm_Start()
}
;STOP MACRO
stop(*){
	global
	try {
		Hotkey StopHotkey, "Off"
		Hotkey PauseHotkey, "Off"
		Hotkey StartHotkey, "Off"
	}
	nm_endWalk()
	sendinput "{" FwdKey " up}{" BackKey " up}{" LeftKey " up}{" RightKey " up}{" SC_Space " up}"
	Click "Up"
	if(MacroState) {
		TotalRuntime:=TotalRuntime+(nowUnix()-MacroStartTime)
		SessionRuntime:=SessionRuntime+(nowUnix()-MacroStartTime)
		if(!GatherStartTime)
			GatherStartTime:=nowUnix()
		TotalGatherTime:=TotalGatherTime+(nowUnix()-GatherStartTime)
		SessionGatherTime:=SessionGatherTime+(nowUnix()-GatherStartTime)
		if(!ConvertStartTime)
			ConvertStartTime:=nowUnix()
		TotalConvertTime:=TotalConvertTime+(nowUnix()-ConvertStartTime)
		SessionConvertTime:=SessionConvertTime+(nowUnix()-ConvertStartTime)
	}
	IniWrite TotalRuntime, "settings\nm_config.ini", "Status", "TotalRuntime"
	IniWrite SessionRuntime, "settings\nm_config.ini", "Status", "SessionRuntime"
	IniWrite TotalGatherTime, "settings\nm_config.ini", "Status", "TotalGatherTime"
	IniWrite SessionGatherTime, "settings\nm_config.ini", "Status", "SessionGatherTime"
	IniWrite TotalConvertTime, "settings\nm_config.ini", "Status", "TotalConvertTime"
	IniWrite SessionConvertTime, "settings\nm_config.ini", "Status", "SessionConvertTime"
	nm_setStatus("End", "Macro")
	DetectHiddenWindows 1
	MacroState:=0
	nm_PresetCycleUpdateStateText()
	Reload
	Sleep 10000
}
;PAUSE MACRO
nm_Pause(*){
	global
	if(state="startup")
		return
	if(A_IsPaused) {
		nm_LockTabs()
		ActivateRoblox()
		DetectHiddenWindows 1
		if WinExist("ahk_class AutoHotkey ahk_pid " currentWalk.pid)
			Send "{F16}"
		else
		{
			if(FwdKeyState)
				sendinput "{" FwdKey " down}"
			if(BackKeyState)
				sendinput "{" BackKey " down}"
			if(LeftKeyState)
				sendinput "{" LeftKey " down}"
			if(RightKeyState)
				sendinput "{" RightKey " down}"
			if(SpaceKeyState)
				sendinput "{" SC_Space " down}"
		}
		MacroState:=2
		if WinExist("Status.ahk ahk_class AutoHotkey")
			try PostMessage 0x5552, 23, MacroState
		if WinExist("Heartbeat.ahk ahk_class AutoHotkey")
			try PostMessage 0x5552, 23, MacroState
		if WinExist("Background.ahk ahk_class AutoHotkey")
			try PostMessage 0x5552, 23, MacroState
		youDied:=0
		;manage runtimes
		MacroStartTime:=nowUnix()
		GatherStartTime:=nowUnix()
		DetectHiddenWindows 0
		nm_setStatus(PauseState, PauseObjective)
	} else {
		if (ShowOnPause = 1)
			WinActivate "ahk_id " MainGui.Hwnd
		DetectHiddenWindows 1
		if WinExist("ahk_class AutoHotkey ahk_pid " currentWalk.pid)
			Send "{F16}"
		else
		{
			FwdKeyState:=GetKeyState(FwdKey), BackKeyState:=GetKeyState(BackKey), LeftKeyState:=GetKeyState(LeftKey), RightKeyState:=GetKeyState(RightKey), SpaceKeyState:=GetKeyState(SC_Space)
			sendinput "{" FwdKey " up}{" BackKey " up}{" LeftKey " up}{" RightKey " up}{" SC_Space " up}"
			Click "Up"
		}
		MacroState:=1
		nm_PresetCycleUpdateStateText()
		if WinExist("Status.ahk ahk_class AutoHotkey")
			try PostMessage 0x5552, 23, MacroState
		if WinExist("Heartbeat.ahk ahk_class AutoHotkey")
			try PostMessage 0x5552, 23, MacroState
		if WinExist("Background.ahk ahk_class AutoHotkey")
			try PostMessage 0x5552, 23, MacroState
		PauseState:=state
		PauseObjective:=objective
		;manage runtimes
		TotalRuntime:=TotalRuntime+(nowUnix()-MacroStartTime)
		PausedRuntime:=PausedRuntime+(nowUnix()-MacroStartTime)
		SessionRuntime:=SessionRuntime+(nowUnix()-MacroStartTime)
		if(GatherStartTime) {
			TotalGatherTime:=TotalGatherTime+(nowUnix()-GatherStartTime)
			SessionGatherTime:=SessionGatherTime+(nowUnix()-GatherStartTime)
		}
		IniWrite TotalRuntime, "settings\nm_config.ini", "Status", "TotalRuntime"
		DetectHiddenWindows 0
		nm_setStatus("Paused", "Press " PauseHotkey " to Continue")
		nm_LockTabs(0)
	}
	Pause -1
}
;AUTOCLICKER
autoclicker(*){
	global ClickDuration, ClickDelay
	static toggle:=0
	toggle := !toggle

	for var, default in Map("ClickDuration", 50, "ClickDelay", 10)
		if !IsNumber(%var%)
			%var% := default

	while ((ClickMode || (A_Index <= ClickCount)) && toggle) {
		sendinput "{click down}"
		sleep ClickDuration
		sendinput "{click up}"
		sleep ClickDelay
	}
	toggle := 0
}
;TIMERS
timers(*) => ba_showPlanterTimers()

nm_WM_COPYDATA(wParam, lParam, *){
	Critical
	global LastGuid, PMondoGuid, MondoAction, MondoBuffCheck, currentWalk, FwdKey, BackKey, LeftKey, RightKey, SC_Space, PetalCalibCache
	StringAddress := NumGet(lParam + 2*A_PtrSize, "Ptr")  ; Retrieves the CopyDataStruct's lpData member.
	StringText := StrGet(StringAddress)  ; Copy the string out of the structure.
	if InStr(StringText, "NMPCAL|") {
		parts := StrSplit(StringText, "|")
		if ((parts.Length >= 8) && (parts[1] = "NMPCAL")) {
			try {
				PetalCalibCache.ready := ((parts[2] + 0) != 0) ? 1 : 0
				PetalCalibCache.vfX := parts[3] + 0.0
				PetalCalibCache.vfY := parts[4] + 0.0
				PetalCalibCache.vrX := parts[5] + 0.0
				PetalCalibCache.vrY := parts[6] + 0.0
				PetalCalibCache.vfSign := ((parts[7] + 0) < 0) ? -1 : 1
				PetalCalibCache.vrSign := ((parts[8] + 0) < 0) ? -1 : 1
			} catch {
				return 0
			}
		}
		return 0
	}
	if(wParam=1){ ;guiding star detected
		nm_setStatus("Detected", "Guiding Star in " . StringText)
		;pause
		DetectHiddenWindows 1
		if WinExist("ahk_class AutoHotkey ahk_pid " currentWalk.pid)
			Send "{F16}"
		else
		{
			FwdKeyState:=GetKeyState(FwdKey)
			BackKeyState:=GetKeyState(BackKey)
			LeftKeyState:=GetKeyState(LeftKey)
			RightKeyState:=GetKeyState(RightKey)
			SpaceKeyState:=GetKeyState(SC_Space)
			PauseState:=state
			PauseObjective:=objective
			sendinput "{" FwdKey " up}{" BackKey " up}{" LeftKey " up}{" RightKey " up}{" SC_Space " up}"
			click "up"
		}
		;Announce Guiding Star
		;calculate mins
		GSMins:=SubStr("0" Mod(A_Min+10, 60), -2)
		Sleep 200
		Send "{Text}/<<Guiding Star>> in " StringText " until __:" GSMins "`n"
		sleep 250
		;set LastGuid
		LastGuid:=nowUnix()
		IniWrite LastGuid, "settings\nm_config.ini", "Boost", "LastGuid"
		if(PMondoGuid && MondoBuffCheck && MondoAction="Guid") {
			nm_mondo()
			DetectHiddenWindows 0
			return 0
		} else {
			if WinExist("ahk_class AutoHotkey ahk_pid " currentWalk.pid)
				Send "{F16}"
			else
			{
				if(FwdKeyState)
					sendinput "{" FwdKey " down}"
				if(BackKeyState)
					sendinput "{" BackKey " down}"
				if(LeftKeyState)
					sendinput "{" LeftKey " down}"
				if(RightKeyState)
					sendinput "{" RightKey " down}"
				if(SpaceKeyState)
					sendinput "{" SC_Space " down}"
			}
		}
		DetectHiddenWindows 0
	}
	else {
		InStr(StringText, ": ") ? nm_setStatus(SubStr(StringText, 1, InStr(StringText, ": ")-1), SubStr(StringText, InStr(StringText, ": ")+2)) : nm_setStatus(StringText)
	}
	return 0
}
nm_ForceLabel(wParam, *){
	Critical
	switch wParam
	{
		case 1:
		if (MainGui["StartButton"].Enabled = 1){
			global RemoteStart := 1
			SetTimer start, -500
		}

		case 2:
		nm_pause()

		case 3:
		stop()
	}
	return 0
}
nm_ForceStickerStack(wParam := 1, *){
	Critical
	global ForceStickerStackInterrupt, LastStickerStackUse, StickerStackCheck, MainGui
	interruptEnabled := (IsSet(MainGui) && IsObject(MainGui)) ? MainGui["StickerStackInterruptCheck"].Value : 0
	ForceStickerStackInterrupt := ((wParam != 0) && (StickerStackCheck = 1) && (interruptEnabled = 1))
	if (ForceStickerStackInterrupt)
		LastStickerStackUse := 1
	return 0
}
nm_ForceBlueBooster(wParam := 1, *){
	Critical
	global ForceBlueBoosterInterrupt
	ForceBlueBoosterInterrupt := (wParam != 0)
	return 0
}
nm_ForceReconnect(wParam, lParam := 0, *){
	Critical
	global ReconnectDelay := wParam, DailyReconnectPending := 0, ReconnectSyncBroadcastPending := 0, ReconnectSyncMode
	FileAppend(A_Now " - DailyReconnect request received: " wParam " / " lParam "`r`n", "settings\debug_log.txt", "UTF-8")
	if (ReconnectSyncMode = "Alt") {
		nm_endWalk()
		nm_setStatus("Closing", "Roblox, Reconnect Sync")
		CloseRoblox()
		DisconnectCheck()
		return 0
	}
	DailyReconnectPending := 1
	ReconnectSyncBroadcastPending := (lParam = 1)
	if (wParam = 60 && lParam = 1)
		FileAppend(A_Now " - DailyReconnect test queued`r`n", "settings\debug_log.txt", "UTF-8")
	nm_endWalk()
	return 0
}
nm_sendHeartbeat(*){
	Critical
	PostSubmacroMessage("Heartbeat", 0x5556, 1)
	return 0
}
nm_backgroundEvent(wParam, lParam, *){
	Critical
	global youDied, BackpackPercent, BackpackPercentFiltered, FieldGuidDetected, HasPopStar, PopStarActive, CheckNight
	static arr:=["youDied", 0, 0, "BackpackPercent", "BackpackPercentFiltered", "FieldGuidDetected", "HasPopStar", "PopStarActive"]
	var := arr[wParam], %var% := lParam
	return 0
}
nm_setGlobalStr(wParam, lParam, *)
{
	global
	Critical
	; enumeration
	#Include "%A_ScriptDir%\..\lib\enum\EnumStr.ahk"
	static sections := ["Boost","Collect","Gather","Planters","Quests","Settings","Status","Blender","Shrine"]

	local var := arr[wParam], section := sections[lParam]
	try %var% := IniRead("settings\nm_config.ini", section, var)
	nm_UpdateGUIVar(var)
	return 0
}
nm_setGlobalInt(wParam, lParam, *)
{
	global
	Critical
	; enumeration
	#Include "%A_ScriptDir%\..\lib\enum\EnumInt.ahk"

	local var := arr[wParam]
	try %var% := lParam
	nm_UpdateGUIVar(var)
	return 0
}
nm_UpdateGUIVar(var)
{
	global
	local k, z, num

	try
		MainGui[var]
	catch
		k := ""
	else
		k := var

	switch k, 0
	{
		case "FieldPatternSize1", "FieldPatternSize2", "FieldPatternSize3":
		MainGui[k].Text := %k%
		MainGui[k "UpDown"].Value := FieldPatternSizeArr[%k%]

		case "FieldUntilPack1", "FieldUntilPack2", "FieldUntilPack3", "FieldBoosterMins":
		MainGui[k].Text := %k%
		MainGui[k "UpDown"].Value := %k%//5

		case "FieldName1":
		MainGui[k].Text := %k%
		nm_FieldSelect1(1)

		case "FieldName2":
		MainGui[k].Text := %k%
		nm_FieldSelect2(1)

		case "FieldName3":
		MainGui[k].Text := %k%
		nm_FieldSelect3(1)

		case "FieldPattern1", "FieldPattern2", "FieldPattern3":
		MainGui[k].Text := %k%

		case "FieldBooster1", "FieldBooster2", "FieldBooster3":
		MainGui[k].Text := %k%
		nm_FieldBooster()

		case "HotbarWhile2", "HotbarWhile3", "HotbarWhile4", "HotbarWhile5", "HotbarWhile6", "HotbarWhile7":
		MainGui[k].Text := %k%
		nm_HotbarWhile()

		case "KingBeetleAmuletMode", "ShellAmuletMode":
		MainGui[k].Value := %k%
		nm_saveAmulet(MainGui[k])

		case "HotbarTime2", "HotbarTime3", "HotbarTime4", "HotbarTime5", "HotbarTime6", "HotbarTime7":
		MainGui[k].Value := %k%
		nm_HotbarWhile()

		Case "SnailTime":
		MainGui["SnailTimeUpDown"].Value := (SnailTime = "Kill") ? 4 : SnailTime//5
		nm_SnailTime()

		Case "ChickTime":
		MainGui["ChickTimeUpDown"].Value := (ChickTime = "Kill") ? 4 : ChickTime//5
		nm_ChickTime()

		case "InputSnailHealth":
		MainGui["SnailHealthEdit"].Value := Round(30000000*InputSnailHealth/100)
		MainGui["SnailHealthText"].SetFont("c" Format("0x{1:02x}{2:02x}{3:02x}", Round(Min(3*(100-InputSnailHealth), 150)), Round(Min(3*InputSnailHealth, 150)), 0)), MainGui["SnailHealthText"].Redraw()
		MainGui["SnailHealthText"].Text := InputSnailHealth "%"

		case "InputChickHealth":
		MainGui["ChickHealthText"].SetFont("c" Format("0x{1:02x}{2:02x}{3:02x}", Round(Min(3*(100-InputChickHealth), 150)), Round(Min(3*InputChickHealth, 150)), 0)), MainGui["ChickHealthText"].Redraw()
		MainGui["ChickHealthText"].Text := InputChickHealth "%"

		case "MondoAction":
		MainGui[k].Text := %k%
		nm_MondoAction()

		case "":
		k := var
		switch k, 0
		{
			case "BlenderItem1", "BlenderItem2", "BlenderItem3":
			MainGui[k "Picture"].Value := hBitmapsSB[%k%] ? ("HBITMAP:*" hBitmapsSB[%k%]) : ""
			z := SubStr(k, -1)
			MainGui["BlenderAdd" z].Text := (BlenderItem%z% = "None") ? "Add" : "Clear"

			case "BlenderIndex1", "BlenderIndex2", "BlenderIndex3":
			Num := SubStr(k, -1)
			local BlenderData1, BlenderData2, BlenderData3
			BlenderData%Num% := MainGui["BlenderData" Num].Text
			MainGui["BlenderData" Num].Text := StrReplace(BlenderData%Num%, SubStr(BlenderData%Num%, InStr(BlenderData%Num%, " ") + 1), "[" ((%k% = "Infinite") ? "∞" : %k%) "]")

			case "BlenderAmount1", "BlenderAmount2", "BlenderAmount3":
			Num := SubStr(k, -1)
			local BlenderData1, BlenderData2, BlenderData3
			BlenderData%Num% := MainGui["BlenderData" Num].Text
			MainGui["BlenderData" Num].Text := StrReplace(BlenderData%Num%, SubStr(BlenderData%Num%, 1, InStr(BlenderData%Num%, " ") - 1), "(" %k% ")")

			case "ShrineItem1", "ShrineItem2":
			MainGui[k "Picture"].Value := hBitmapsSB[%k%] ? ("HBITMAP:*" hBitmapsSB[%k%]) : ""
			z := SubStr(k, -1)
			MainGui["ShrineAdd" z].Text := (ShrineItem%z% = "None") ? "Add" : "Clear"

			case "ShrineIndex1", "ShrineIndex2":
			Num := SubStr(k, -1)
			local ShrineData1, ShrineData2, ShrineData3
			ShrineData%Num% := MainGui["ShrineData" Num].Text
			MainGui["ShrineData" Num].Text := StrReplace(ShrineData%Num%, SubStr(ShrineData%Num%, InStr(ShrineData%Num%, " ") + 1), "[" ((%k% = "Infinite") ? "∞" : %k%) "]")

			case "ShrineAmount1", "ShrineAmount2":
			Num := SubStr(k, -1)
			local ShrineData1, ShrineData2, ShrineData3
			ShrineData%Num% := MainGui["ShrineData" Num].Text
			MainGui["ShrineData" Num].Text := StrReplace(ShrineData%Num%, SubStr(ShrineData%Num%, 1, InStr(ShrineData%Num%, " ") - 1), "(" %k% ")")

			case "StickerStackMode":
			nm_StickerStackMode()
		}

		default:
		switch MainGui[k].Type, 0
		{
			case "DDL", "Text":
			MainGui[k].Text := %k%
			default: ; "CheckBox", "Edit", "UpDown", "Slider"
			MainGui[k].Value := %k%
		}
	}
}

nm_TabExtensionsLock(){
	MainGui["FieldFollowingGUI"].Enabled := 0
	MainGui["StatMonitorEditorGUI"].Enabled := 0
	MainGui["ReconnectSyncGUI"].Enabled := 0
	MainGui["PFieldBoosted"].Enabled := 0
	MainGui["PreGlitterCheck"].Enabled := 0
	MainGui["BlueBoosterInterruptCheck"].Enabled := 0
	MainGui["StickerStackInterruptCheck"].Enabled := 0
	MainGui["MondoInterruptCheck"].Enabled := 0
	MainGui["EnzymesBoostedOnly"].Enabled := 0
}
nm_TabExtensionsUnLock(){
	MainGui["FieldFollowingGUI"].Enabled := 1
	MainGui["StatMonitorEditorGUI"].Enabled := 1
	MainGui["ReconnectSyncGUI"].Enabled := 1
	MainGui["PFieldBoosted"].Enabled := 1
	MainGui["PreGlitterCheck"].Enabled := 1
	MainGui["BlueBoosterInterruptCheck"].Enabled := 1
	MainGui["StickerStackInterruptCheck"].Enabled := 1
	MainGui["MondoInterruptCheck"].Enabled := 1
	MainGui["EnzymesBoostedOnly"].Enabled := 1
}
nm_TabTadSyncLock(){
	nm_TabExtensionsLock()
}
nm_TabTadSyncUnLock(){
	nm_TabExtensionsUnLock()
}
nm_TadsyncInterrupt() => tadsync_ShouldInterruptFollowing(FieldName)
