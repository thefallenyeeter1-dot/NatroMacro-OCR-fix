/***********************************************************
* @description: OCR-based replacements for the font-dependent
*   GUI offset bitmap (toppollen) and inventory item bitmaps.
*   Uses Windows.Media.Ocr through nm_OCRLib.ahk, so it keeps
*   working when Roblox changes its UI font.
* @requires: Gdip_All.ahk loaded and started by the including script,
*   and an English OCR language pack on Windows (en-US preferred).
***********************************************************/

#Include "%A_LineFile%\..\nm_OCRLib.ahk"

class nm_OCRConfig {
	static OffsetCorrection := 0
	static OffsetScale := 3
	static InventoryScale := 2
	static ButtonScale := 2
	static TimerScale := 3
	static Debug := 0
}

nm_OCR_Log(msg) {
	if nm_OCRConfig.Debug
		OutputDebug "[Natro OCR] " msg
}

nm_OCR_Language() {
	static lang := -1
	if (lang != -1)
		return lang
	lang := ""
	try {
		nm_OCRLib.nm_Init()
		Loop Parse nm_OCRLib.GetAvailableLanguages(), "`n", "`r" {
			if (A_LoopField = "")
				continue
			if (A_LoopField = "en-US") {
				lang := A_LoopField
				break
			}
			if (lang = "") && (InStr(A_LoopField, "en-") = 1)
				lang := A_LoopField
		}
		if (lang = "")
			Loop Parse nm_OCRLib.GetAvailableLanguages(), "`n", "`r"
				if (A_LoopField != "") {
					lang := A_LoopField
					break
				}
		if (lang != "")
			nm_OCRLib.LoadLanguage(lang)
	} catch as e {
		lang := ""
		nm_OCR_Log("Windows OCR unavailable: " e.Message)
	}
	if (lang = "")
		nm_OCR_Log("No OCR language installed. Add English (United States) in Windows language settings.")
	return lang
}

nm_OCR_FirstRunSetup() {
	ini := A_WorkingDir "\settings\ocr_setup.ini"
	if (IniRead(ini, "Setup", "DontAsk", 0) = 1)
		return
	if (VerCompare(A_OSVersion, "10.0") < 0) {
		MsgBox "This Natro version reads the game with Windows OCR, which needs Windows 10 or 11.`n`n"
			. "On this PC (Windows " A_OSVersion ") the macro will fall back to its old pictures, which stopped "
			. "matching after Roblox's font update, so some features won't work.", "Natro OCR", 0x30
		nm_OCR_SetupSave(ini, "DontAsk", 1)
		return
	}
	langs := "", english := 0
	try {
		nm_OCRLib.nm_Init()
		langs := nm_OCRLib.GetAvailableLanguages()
	}
	Loop Parse langs, "`n", "`r"
		if (InStr(A_LoopField, "en-") = 1)
			english := 1
	if english
		return
	msg := (Trim(langs, "`r`n ") = "")
		? "Windows OCR has no language installed on this PC, so the macro can't read the game's text (prompts, inventory, honey, buffs).`n`n"
		: "Windows OCR has no English language installed (only: " StrReplace(Trim(langs, "`r`n "), "`n", ", ") "). English reads BSS's text much more reliably.`n`n"
	msg .= "Install Windows' English OCR language now? It's a small Windows component downloaded from Windows Update. "
		. "Windows will ask for admin permission, and it can take a few minutes.`n`n"
		. "Yes = install now`nNo = ask again next time`nCancel = don't ask again"
	switch MsgBox(msg, "Natro OCR setup", 0x23) {
		case "No": return
		case "Cancel":
			nm_OCR_SetupSave(ini, "DontAsk", 1)
			return
	}
	result := nm_OCR_InstallEnglish()
	if (result = "ok") {
		MsgBox "English OCR is installed. The macro will now restart so it can use it.", "Natro OCR setup", 0x40
		Reload
		ExitApp
	}
	MsgBox "The English OCR language couldn't be installed automatically:`n" result "`n`n"
		. "You can install it by hand: Settings > Time & language > Language & region > Add a language > "
		. "English (United States) (the 'Optical character recognition' part is enough). Then restart the macro.", "Natro OCR setup", 0x30
}
nm_OCR_SetupSave(ini, key, value) {
	try {
		DirCreate A_WorkingDir "\settings"
		IniWrite value, ini, "Setup", key
	}
}
nm_OCR_InstallEnglish() {
	dism := A_WinDir ((A_Is64bitOS && A_PtrSize = 4) ? "\Sysnative" : "\System32") "\dism.exe"
	if !FileExist(dism)
		return "Windows' DISM tool wasn't found (" dism ")"
	g := Gui("+AlwaysOnTop -SysMenu +ToolWindow", "Natro OCR setup")
	g.SetFont("s10")
	g.Add("Text", "w340", "Installing Windows' English OCR language with DISM...`nThis can take a few minutes. Please wait.")
	g.Show()
	try
		code := RunWait('*RunAs "' dism '" /Online /Add-Capability /CapabilityName:Language.OCR~~~en-US~0.0.1.0 /NoRestart')
	catch {
		g.Destroy()
		return "admin permission was refused"
	}
	g.Destroy()
	if (code = 0) || (code = 3010)
		return "ok"
	return "DISM error " Format("0x{:08X}", code & 0xFFFFFFFF) " (no internet, or Windows Update is blocked on this PC?)"
}

nm_OCR_FromBitmap(pBitmap, scale := 1, invert := 0) {
	if ((lang := nm_OCR_Language()) = "")
		return 0
	w := Gdip_GetImageWidth(pBitmap), h := Gdip_GetImageHeight(pBitmap)
	if (w < 1 || h < 1)
		return 0
	scale := Min(scale, (nm_OCRLib.MaxImageDimension - 1) / Max(w, h))
	try
		return nm_OCRLib.FromBitmap(pBitmap, {lang: lang, scale: scale, invertcolors: invert})
	catch as e {
		nm_OCR_LastError(e.Message " (line " e.Line ")")
		nm_OCR_Log("OCR failed: " e.Message)
		return 0
	}
}

nm_OCR_Norm(str) => RegExReplace(StrLower(str), "[^a-z]")

nm_OCR_Distance(a, b) {
	la := StrLen(a), lb := StrLen(b)
	if !la
		return lb
	if !lb
		return la
	prev := []
	Loop lb + 1
		prev.Push(A_Index - 1)
	Loop la {
		i := A_Index, ca := SubStr(a, i, 1), cur := [i]
		Loop lb {
			j := A_Index
			cur.Push(Min(prev[j+1] + 1, cur[j] + 1, prev[j] + ((ca == SubStr(b, j, 1)) ? 0 : 1)))
		}
		prev := cur
	}
	return prev[lb+1]
}

nm_OCR_MatchDistance(target, text) {
	d := nm_OCR_Distance(target, text), lt := StrLen(target)
	if (StrLen(text) > lt) && (StrLen(text) - lt <= 3)
		d := Min(d, nm_OCR_Distance(target, SubStr(text, 1, lt)))
	return d
}

nm_OCR_Allowed(len) => (len >= 12) ? 2 : (len >= 6) ? 1 : 0

nm_OCR_WordsRect(words) {
	x1 := y1 := 100000, x2 := y2 := -100000
	for word in words
		x1 := Min(x1, word.x), y1 := Min(y1, word.y), x2 := Max(x2, word.x + word.w), y2 := Max(y2, word.y + word.h)
	return {x: x1, y: y1, w: x2 - x1, h: y2 - y1}
}


nm_OCR_ItemNames(item) {
	static aliases := Map(
		"planterofplenty", ["theplanterofplenty"],
		"theplanterofplenty", ["planterofplenty"],
		"sunflowerseed", ["sunflowerseeds"],
		"gumdrops", ["gumdrop"],
		"mooncharm", ["mooncharms"],
		"mooncharms", ["mooncharm"]
	)
	key := nm_OCR_Norm(item), names := [key]
	if aliases.Has(key)
		for n in aliases[key]
			names.Push(n)
	return names
}

nm_OCR_LineName(words) {
	name := ""
	for word in words
		if !RegExMatch(word.Text, "i)^[x×]?[\d,.:]*$")
			name .= word.Text
	return nm_OCR_Norm(name)
}

nm_OCR_ReadInventory(pBitmap, searchW := 306, smooth := 0) {
	w := Gdip_GetImageWidth(pBitmap), h := Gdip_GetImageHeight(pBitmap), cw := Min(w, searchW), f := 1
	if smooth {
		f := Min(3, (nm_OCRLib.MaxImageDimension - 1) / Max(cw, h))
		pS := Gdip_CreateBitmap(Round(cw * f), Round(h * f)), G := Gdip_GraphicsFromImage(pS)
		Gdip_SetInterpolationMode(G, 7)
		Gdip_DrawImage(G, pBitmap, 0, 0, Round(cw * f), Round(h * f), 0, 0, cw, h)
		Gdip_DeleteGraphics(G)
		result := nm_OCR_FromBitmap(pS, 1)
		Gdip_DisposeImage(pS)
	} else if (w > searchW) {
		pCol := Gdip_CloneBitmapArea(pBitmap, 0, 0, searchW, h)
		result := nm_OCR_FromBitmap(pCol, nm_OCRConfig.InventoryScale)
		Gdip_DisposeImage(pCol)
	} else
		result := nm_OCR_FromBitmap(pBitmap, nm_OCRConfig.InventoryScale)
	global nm_OCR_LastInventoryResult := result
	if !result
		return 0

	lines := []
	for line in result.Lines {
		words := line.Words
		if !words.Length
			continue
		r := nm_OCR_WordsRect(words), entry := {name: nm_OCR_LineName(words), x: Round(r.x / f), y: Round(r.y / f), w: Round(r.w / f), h: Round(r.h / f)}
		i := lines.Length + 1
		while (i > 1 && lines[i-1].y > entry.y)
			i--
		lines.InsertAt(i, entry)
	}
	if nm_OCRConfig.Debug {
		s := ""
		for row in lines
			s .= row.y ":" row.name " | "
		nm_OCR_Log("inventory: " s)
	}
	return lines
}

nm_OCRFindItem(pBitmap, item, searchW := 306) {
	y := nm_OCRFindItemPass(pBitmap, item, searchW, 0)
	if (y = "")
		y := nm_OCRFindItemPass(pBitmap, item, searchW, 1)
	return y
}
nm_OCRFindItemPass(pBitmap, item, searchW, smooth) {
	if !(lines := nm_OCR_ReadInventory(pBitmap, searchW, smooth))
		return ""
	names := nm_OCR_ItemNames(item), found := 0, bestY := 0, bestD := 99
	for i, row in lines {
		texts := [row.name]
		if (i < lines.Length) {
			nx := lines[i+1]
			if (nx.y > row.y) && (nx.y - (row.y + row.h) <= row.h) && (Abs(nx.x - row.x) <= 40)
				texts.Push(row.name nx.name)
		}
		for text in texts
			for target in names {
				d := nm_OCR_MatchDistance(target, text)
				if (d <= nm_OCR_Allowed(StrLen(target))) && (!found || d < bestD || (d = bestD && row.y < bestY))
					found := 1, bestY := row.y, bestD := d
			}
	}
	nm_OCR_Log("find " item (smooth ? " (smooth)" : "") ": " (found ? "y=" bestY " (distance " bestD ")" : "not found"))
	return found ? bestY : ""
}

nm_OCRHasText(pBitmap, searchW := 306) {
	if !(lines := nm_OCR_ReadInventory(pBitmap, searchW))
		return 0
	for row in lines
		if (StrLen(row.name) >= 3)
			return 1
	return 0
}


nm_OCR_IsLabelColor(argb) {
	r := (argb >> 16) & 0xFF, g := (argb >> 8) & 0xFF, b := argb & 0xFF
	return (0.299*r + 0.587*g + 0.114*b < 80)
}

nm_OCRFindPollenLabel(winX, winY, winW, pass := 1, dump := 0) {
	if (pass = 3)
		x0 := Max(0, winW//2 - 400), w := Min(800, winW - x0), h := 170
	else
		x0 := Max(0, winW//2 - 120), w := Min(360, winW - x0), h := 130
	if (w < 40)
		return ""
	pBM := Gdip_BitmapFromScreen(winX + x0 "|" winY "|" w "|" h)
	found := 0, bestD := 99, honeyWord := 0, isHoney := 0
	if (result := nm_OCR_FromBitmap(pBM, nm_OCRConfig.OffsetScale, pass = 2)) {
		for line in result.Lines {
			words := line.Words
			if !words.Length
				continue
			word := words[1]
			if (nm_OCR_MatchDistance("honey", nm_OCR_Norm(word.Text)) <= 1) && (!honeyWord || word.y < honeyWord.y - 4)
				honeyWord := word
			d := nm_OCR_MatchDistance("pollen", nm_OCR_Norm(word.Text))
			if (d <= 1) && (!found || (word.y < found.y - 4) || (Abs(word.y - found.y) <= 4 && d < bestD))
				found := word, bestD := d
		}
	}
	if !found && honeyWord
		found := honeyWord, isHoney := 1
	if !found {
		if dump
			nm_OCR_SaveDebug(pBM, result, "offset_fail")
		Gdip_DisposeImage(pBM)
		nm_OCR_Log("Pollen label not found (pass " pass ")")
		return ""
	}

	top := "", bottom := ""
	x1 := Max(0, found.x), x2 := Min(w - 1, found.x + found.w - 1)
	y1 := Max(0, found.y - 4), y2 := Min(h - 1, found.y + found.h + 4)
	Loop y2 - y1 + 1 {
		yy := y1 + A_Index - 1, count := 0
		Loop x2 - x1 + 1
			if nm_OCR_IsLabelColor(Gdip_GetPixel(pBM, x1 + A_Index - 1, yy))
				count++
		if (count >= 2) && (count <= (x2 - x1 + 1) * 0.6) {
			if (top = "")
				top := yy
			bottom := yy
		}
	}
	Gdip_DisposeImage(pBM)
	if (top = "")
		top := found.y, bottom := found.y + found.h - 1
	nm_OCR_Log((isHoney ? "Honey" : "Pollen") " label rows " top "-" bottom " (pass " pass ", OCR box y=" found.y " h=" found.h ")")
	return isHoney ? top + 4.5 : (top + bottom) / 2
}

nm_OCR_RootDir() {
	SplitPath A_LineFile, , &libDir
	SplitPath libDir, , &root
	return root
}

nm_OCR_SaveOffset(offset, w, h) {
	try {
		DirCreate nm_OCR_RootDir() "\settings"
		IniWrite offset "|" w "|" h, nm_OCR_RootDir() "\settings\nm_ocr.ini", "Offset", "Last"
	}
}

nm_OCR_SavedOffset(w, h) {
	try
		v := IniRead(nm_OCR_RootDir() "\settings\nm_ocr.ini", "Offset", "Last", "")
	catch
		return ""
	parts := StrSplit(v, "|")
	return (parts.Length = 3 && parts[2] = w && parts[3] = h && IsInteger(parts[1])) ? Integer(parts[1]) : ""
}

nm_OCR_LastError(msg?) {
	static last := ""
	if IsSet(msg)
		last := FormatTime(, "HH:mm:ss") " " msg
	return last
}

nm_OCR_SaveDebug(pBM, result, name) {
	try {
		dir := nm_OCR_RootDir() "\tools\OCR_debug"
		DirCreate dir
		Gdip_SaveBitmapToFile(pBM, dir "\" name ".png")
		txt := FormatTime(, "yyyy-MM-dd HH:mm:ss") "`nOCR language: " nm_OCR_Language() "`nWords read:`n"
		if result {
			for word in result.Words
				txt .= word.Text "  (x" Round(word.x) " y" Round(word.y) ")`n"
		} else if (err := nm_OCR_LastError())
			txt .= "(OCR error: " err ")`n"
		else
			txt .= "(OCR did not run)`n"
		f := FileOpen(dir "\" name ".txt", "w"), f.Write(txt), f.Close()
	}
}


nm_OCRFindWord(pBitmap, word, &pos?, minX := 0) {
	target := nm_OCR_Norm(word), allowed := nm_OCR_Allowed(StrLen(target))
	for invert in [0, 1]
	{
		if !(result := nm_OCR_FromBitmap(pBitmap, nm_OCRConfig.ButtonScale, invert))
			return 0
		best := 0, bestScore := 99
		for line in result.Lines {
			words := line.Words
			for w in words {
				if (w.x < minX)
					continue
				d := nm_OCR_MatchDistance(target, nm_OCR_Norm(w.Text))
				if (d > allowed)
					continue
				score := d + ((words.Length = 1) ? 0 : 10)
				if (score < bestScore)
					best := w, bestScore := score
			}
		}
		if best {
			pos := best.x "," best.y
			nm_OCR_Log("button " word " at " pos (invert ? " (inverted)" : ""))
			return 1
		}
	}
	return 0
}


nm_OCRReadTime(pBitmap, minX := 0, name := "timer_fail") {
	w := Gdip_GetImageWidth(pBitmap), h := Gdip_GetImageHeight(pBitmap)
	pPart := (minX > 0 && minX < w) ? Gdip_CloneBitmapArea(pBitmap, minX, 0, w - minX, h) : pBitmap
	secs := "", lastResult := 0
	for invert in [0, 1]
	{
		if !(result := nm_OCR_FromBitmap(pPart, nm_OCRConfig.TimerScale, invert))
			break
		lastResult := result
		for line in result.Lines {
			text := ""
			for word in line.Words
				text .= word.Text " "
			fixed := RegExReplace(RegExReplace(text, "[Oo]", "0"), "[lI|!]", "1")
			if RegExMatch(fixed, "(\d{1,2})\s*[:;]\s*(\d{2})(?!\d)", &m) && (m[2] < 60) && (60*m[1] + m[2] >= 900) && (Mod(m[2], 10) = 0) {
				secs := 60*m[1] + m[2]
				nm_OCR_Log("time read from '" Trim(text) "' = " secs "s" (invert ? " (inverted)" : ""))
				break 2
			}
		}
	}
	if (secs = "")
		nm_OCR_SaveDebug(pPart, lastResult, name)
	if (pPart != pBitmap)
		Gdip_DisposeImage(pPart)
	return secs
}


nm_OCR_Threshold(pBM, threshold, lightToBlack := 1) {
	w := Gdip_GetImageWidth(pBM), h := Gdip_GetImageHeight(pBM), k := lightToBlack ? -12 : 12
	r := k*0.299, g := k*0.587, b := k*0.114, t := (lightToBlack ? 12*threshold : -12*threshold) + 0.5
	matrix := r "|" r "|" r "|0|0|" g "|" g "|" g "|0|0|" b "|" b "|" b "|0|0|0|0|0|1|0|" t "|" t "|" t "|0|1"
	pOut := Gdip_CreateBitmap(w, h), G := Gdip_GraphicsFromImage(pOut)
	Gdip_DrawImage(G, pBM, 0, 0, w, h, 0, 0, w, h, matrix)
	Gdip_DeleteGraphics(G)
	return pOut
}

nm_OCR_StackFromWords(words, x1, y1, x2, y2, maxVal) {
	for pass in [1, 2]
	{
		for word in words
		{
			cx := word.x + word.w/2, cy := word.y + word.h/2
			if (cx < x1 - 6 || cx > x2 + 6 || cy < y1 - 6 || cy > y2 + 6)
				continue
			hasX := RegExMatch(word.text, "i)^[x×*]")
			if ((pass = 1) != !!hasX) || !RegExMatch(word.text, "i)^[x×*]?[0-9OoIlS|B]{1,3}$")
				continue
			t := RegExReplace(word.text, "i)^[x×*]")
			t := StrReplace(StrReplace(StrReplace(t, "O", "0"), "S", "5"), "B", "8")
			t := RegExReplace(t, "[Il|]", "1")
			if IsInteger(t) && (t >= 2) && (t <= maxVal)
				return Integer(t)
		}
	}
	return ""
}

nm_OCRReadStack(pBM, x1, y1, x2, y2, maxVal := 10) {
	w := Gdip_GetImageWidth(pBM), h := Gdip_GetImageHeight(pBM)
	if (maxVal = 10) && nm_OCR_HasX10(pBM, x1, y1, x2, y2)
		return 10
	if (maxVal = 10) && ((n := nm_OCR_BuffDigit(pBM, x1, y1, x2, y2)) != "")
		return n
	sx1 := Max(0, x1 - 120), sx2 := Min(w, x2 + 120)
	if (sx2 - sx1 >= 20) {
		pStrip := Gdip_CloneBitmapArea(pBM, sx1, 0, sx2 - sx1, h)
		for invert in [0, 1]
		{
			if !(result := nm_OCR_FromBitmap(pStrip, 3, invert))
				break
			words := []
			for word in result.Words
				words.Push({text: word.Text, x: word.x + sx1, y: word.y, w: word.w, h: word.h})
			if ((n := nm_OCR_StackFromWords(words, x1, y1, x2, y2, maxVal)) != "") {
				Gdip_DisposeImage(pStrip)
				return n
			}
		}
		for variant in [[0.8, 1], [0.35, 0]]
		{
			pT := nm_OCR_Threshold(pStrip, variant[1], variant[2])
			result := nm_OCR_FromBitmap(pT, 4, 0)
			Gdip_DisposeImage(pT)
			if !result
				break
			words := []
			for word in result.Words
				words.Push({text: word.Text, x: word.x + sx1, y: word.y, w: word.w, h: word.h})
			if ((n := nm_OCR_StackFromWords(words, x1, y1, x2, y2, maxVal)) != "") {
				Gdip_DisposeImage(pStrip)
				return n
			}
		}
		Gdip_DisposeImage(pStrip)
	}
	cx1 := Max(0, x1 - 10), cy1 := Max(0, y1 - 6), cx2 := Min(w, x2 + 10), cy2 := Min(h, y2 + 4)
	cw := cx2 - cx1, ch := cy2 - cy1
	if (cw < 4 || ch < 4)
		return ""
	pCanvas := Gdip_CreateBitmap(cw + 80, ch + 40), G := Gdip_GraphicsFromImage(pCanvas)
	Gdip_GraphicsClear(G, 0xff202020)
	Gdip_DrawImage(G, pBM, 40, 20, cw, ch, cx1, cy1, cw, ch)
	Gdip_DeleteGraphics(G)
	n := ""
	for invert in [0, 1]
	{
		if !(result := nm_OCR_FromBitmap(pCanvas, 5, invert))
			break
		words := []
		for word in result.Words
			words.Push({text: word.Text, x: word.x - 40 + cx1, y: word.y - 20 + cy1, w: word.w, h: word.h})
		if ((n := nm_OCR_StackFromWords(words, x1, y1, x2, y2, maxVal)) != "")
			break
	}
	Gdip_DisposeImage(pCanvas)
	return n
}


nm_OCRFindPhrase(pBM, phrases, allowed := 2, scale := 2, exclude := "") {
	for invert in [0, 1]
	{
		if !(result := nm_OCR_FromBitmap(pBM, scale, invert))
			return 0
		for line in result.Lines
		{
			text := ""
			for word in line.Words
				text .= word.Text
			n := nm_OCR_Norm(text)
			if (exclude != "") && InStr(n, exclude)
				continue
			for ph in phrases
			{
				if InStr(n, ph)
					return 1
				L := StrLen(ph)
				if (StrLen(n) < L - allowed)
					continue
				Loop Max(1, StrLen(n) - L + 1)
					if (nm_OCR_Distance(ph, SubStr(n, A_Index, L)) <= allowed)
						return 1
			}
		}
	}
	return 0
}

nm_OCRFindPhraseIn(pBM, phrases, x, y, w, h, allowed := 1, scale := 2, exclude := "") {
	bw := Gdip_GetImageWidth(pBM), bh := Gdip_GetImageHeight(pBM)
	x := Max(0, Round(x)), y := Max(0, Round(y))
	w := Min(w ? Round(w) : bw, bw - x), h := Min(h ? Round(h) : bh, bh - y)
	if (w < 4 || h < 4)
		return 0
	pPart := Gdip_CloneBitmapArea(pBM, x, y, w, h)
	r := nm_OCRFindPhrase(pPart, phrases, allowed, scale, exclude)
	Gdip_DisposeImage(pPart)
	return r
}

nm_OCRGameLoaded(pBM) {
	w := Gdip_GetImageWidth(pBM), h := Gdip_GetImageHeight(pBM)
	if (h > 110) {
		pPart := Gdip_CloneBitmapArea(pBM, 0, 0, w, 110)
		r := nm_OCRFindPhrase(pPart, ["honey"], 1) && nm_OCRFindPhrase(pPart, ["pollen"], 1)
		Gdip_DisposeImage(pPart)
		if r
			return 1
	}
	return nm_OCRFindPhrase(pBM, ["honey"], 1) && nm_OCRFindPhrase(pBM, ["pollen"], 1)
}

nm_OCRFindPhraseBox(pBM, phrases, allowed := 2, scale := 2) {
	for invert in [0, 1] {
		if !(result := nm_OCR_FromBitmap(pBM, scale, invert))
			return 0
		for line in result.Lines {
			text := ""
			for word in line.Words
				text .= word.Text
			n := nm_OCR_Norm(text)
			matched := 0
			for ph in phrases {
				found := 0
				if InStr(n, ph)
					found := 1
				else {
					L := StrLen(ph)
					if (StrLen(n) >= L - allowed)
						Loop Max(1, StrLen(n) - L + 1)
							if (nm_OCR_Distance(ph, SubStr(n, A_Index, L)) <= allowed) {
								found := 1
								break
							}
				}
				if found {
					matched := 1
					break
				}
			}
			if matched {
				r := nm_OCR_WordsRect(line.Words)
				return {x: r.x / scale, y: r.y / scale, w: r.w / scale, h: r.h / scale}
			}
		}
	}
	return 0
}

nm_PromptLearnedMatch(pBM, key) {
	static pics := Map(), nextScan := 0
	if (A_TickCount >= nextScan) {
		nextScan := A_TickCount + 30000
		for k, list in pics
			for pp in list
				Gdip_DisposeImage(pp)
		pics := Map()
		Loop Files A_WorkingDir "\settings\prompt_learned\*.png" {
			if !RegExMatch(A_LoopFileName, "^(.+)_\d+\.png$", &m)
				continue
			if !(pT := Gdip_CreateBitmapFromFile(A_LoopFileFullPath))
				continue
			kk := m[1]
			if !pics.Has(kk)
				pics[kk] := []
			pics[kk].Push(pT)
		}
	}
	if !pics.Has(key)
		return 0
	w := Gdip_GetImageWidth(pBM), h := Gdip_GetImageHeight(pBM)
	for pT in pics[key]
		if (Gdip_ImageSearch(pBM, pT, , 0, 0, w, h, 50) = 1)
			return 1
	return 0
}

nm_PromptLearnSample(pBM, key, box) {
	dir := A_WorkingDir "\settings\prompt_learned"
	try DirCreate(dir)
	w := Gdip_GetImageWidth(pBM), h := Gdip_GetImageHeight(pBM)
	cx := Max(0, Round(box.x) - 2), cy := Max(0, Round(box.y) - 2)
	cw := Min(w - cx, Round(box.w) + 4), ch := Min(h - cy, Round(box.h) + 4)
	if (cw < 8 || ch < 6)
		return
	target := ""
	Loop 4 {
		cand := dir "\" key "_" A_Index ".png"
		if !FileExist(cand) {
			target := cand
			break
		}
	}
	if (target = "") {
		files := []
		Loop Files dir "\" key "_*.png"
			files.Push({path: A_LoopFileFullPath, t: A_LoopFileTimeModified})
		if !files.Length
			return
		oldest := files[1]
		for f in files
			if (f.t < oldest.t)
				oldest := f
		target := oldest.path
	}
	if (crop := Gdip_CloneBitmapArea(pBM, cx, cy, cw, ch)) {
		Gdip_SaveBitmapToFile(crop, target)
		Gdip_DisposeImage(crop)
	}
}

nm_HasteLearnedMatch(pBMArea, x1, y1, x2, y2) {
	static pics := Map(), nextScan := 0
	if (A_TickCount >= nextScan) {
		nextScan := A_TickCount + 30000
		for n, list in pics
			for p in list
				Gdip_DisposeImage(p)
		pics := Map()
		Loop Files A_WorkingDir "\settings\buff_digits_learned\haste_*.png" {
			if !RegExMatch(A_LoopFileName, "^haste_(\d+)_\d+\.png$", &m)
				continue
			if !(pT := Gdip_CreateBitmapFromFile(A_LoopFileFullPath))
				continue
			k := Integer(m[1])
			if !pics.Has(k)
				pics[k] := []
			pics[k].Push(pT)
		}
	}
	if !pics.Count
		return ""
	w := Gdip_GetImageWidth(pBMArea), h := Gdip_GetImageHeight(pBMArea)
	found := ""
	for n, list in pics
		for pT in list
			if (Gdip_ImageSearch(pBMArea, pT, , Max(0, x1 - 8), Max(0, y1 - 6), Min(w, x2 + 10), Min(h, y2 + 4), 70, 0xFF00FF) = 1) {
				if (found != "") && (found != n)
					return ""
				found := n
				break
			}
	return found
}

nm_OCRMakeHoney(pBM) {
	if nm_PromptLearnedMatch(pBM, "makehoney")
		return 1
	w := Gdip_GetImageWidth(pBM), h := Gdip_GetImageHeight(pBM)
	if (w > 400 || h > 120) {
		pPart := Gdip_CloneBitmapArea(pBM, 0, 0, Min(400, w), Min(120, h))
		box := nm_OCRFindPhraseBox(pPart, ["makehoney"], 1)
		if box
			nm_PromptLearnSample(pPart, "makehoney", box)
		Gdip_DisposeImage(pPart)
		return box ? 1 : 0
	}
	box := nm_OCRFindPhraseBox(pBM, ["makehoney"], 1)
	if box {
		nm_PromptLearnSample(pBM, "makehoney", box)
		return 1
	}
	return 0
}


nm_OCR_PhraseDistance(ph, text) {
	if InStr(text, ph)
		return 0
	L := StrLen(ph), best := 99
	if (StrLen(text) <= L)
		return nm_OCR_Distance(ph, text)
	Loop StrLen(text) - L + 1
		best := Min(best, nm_OCR_Distance(ph, SubStr(text, A_Index, L)))
	if (StrLen(text) - L <= 3)
		best := Min(best, nm_OCR_Distance(ph, text))
	return best
}

nm_OCRMatchNames(names, x, y, w, h, winX, winY, allowed := 2) {
	if (y < 0)
		h += y, y := 0
	if (w < 10 || h < 8)
		return 0
	norms := []
	for n in names
		norms.Push(nm_OCR_Norm(n))
	pBM := Gdip_BitmapFromScreen(winX + x "|" winY + y "|" w "|" h)
	best := 0, bestD := 99
	for invert in [0, 1]
	{
		if !(result := nm_OCR_FromBitmap(pBM, 3, invert))
			break
		for line in result.Lines
		{
			text := "", lx := 100000, ly := 100000
			for word in line.Words
				text .= word.Text, lx := Min(lx, word.x), ly := Min(ly, word.y)
			t := nm_OCR_Norm(text)
			if (t = "")
				continue
			for i, ph in norms
			{
				d := nm_OCR_PhraseDistance(ph, t)
				if (d <= Min(allowed, StrLen(ph)//5)) && (d < bestD)
					best := [i, x + Round(lx), y + Round(ly)], bestD := d
			}
		}
		if best
			break
	}
	Gdip_DisposeImage(pBM)
	nm_OCR_Log("quest names: " (best ? names[best[1]] " at y=" best[3] : "none"))
	return best
}

nm_OCR_X10() {
	static pBM := 0
	if !pBM
		pBM := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAA8AAAAOCAIAAAB/6NG4AAAAcklEQVR4nL2RQRLAIAgDN07//+X0IgJWr+XgIC4YQMZChBkvf8VXUPNiAEmVTjeqDbdyHNDij5q6PUuSQo6DrrrTF8azq6XkpuHb4oW+29+0oG0kZ/BsZPZkpLa7A90yXTYkgFi1M1Q/quikVc6ufx/5C6bBMRVIFFL2AAAAAElFTkSuQmCC")
	return pBM
}

nm_OCR_HasX10(pBM, x1, y1, x2, y2) {
	static fn := "Gdip_ImageSearch"
	w := Gdip_GetImageWidth(pBM), h := Gdip_GetImageHeight(pBM)
	try return (%fn%(pBM, nm_OCR_X10(), , Max(0, x1 - 8), Max(0, y1 - 6), Min(w, x2 + 8), Min(h, y2 + 4), 80, 0xFF00FF) = 1)
	return 0
}

nm_OCR_HasteDigits() {
	static digits := 0
	if !digits
	{
		digits := Map()
		for d, b64 in Map(9, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAaklEQVR4nHWQSRKAQAgDO5T//3I8OAYclRNL0hTImERSdacAIcxUTukBBCPpFhgvUilEMdWJ2uo2pGMs5A/zvaWtu3kwthXhSbJd606PiZf8Kqvh85axdb8lbwjxpRj//mE8x8DRxfsfAJy3IC4QbaeouQAAAABJRU5ErkJggg==", 8, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAaElEQVR4nIWQQQ4AMQgCB9P/f5k9WKtNNiknRUVFxhycUM0EoCRGZ8bJr4vSnrWNt1LwQmkIjD021SkvDaH9iytPplIgdOSqLJoD4vLjD+MOkwK95XS0rMuJwerp+toFwfR0PKjLpT98KkEvFVAnc0oAAAAASUVORK5CYII=", 7, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAZklEQVR4nG2QQQ7AIAzDbLT/fzk7bHSU0UOFgiFtDAGetpcA43TT6nppXdUkO1GS+vqKGDJdXPoEQshvjvqg0EaItVTmaZSAHf0mXZL4WwCDtuZu0ebwyK5E2ssTwZOsbSPANeBj3aUKJRo5H0egAAAAAElFTkSuQmCC", 6, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAbUlEQVR4nG2PwQ3AMAgDz6j7r+w+AiS04YMExj5kjAEQo5w9sutYeChjrbUkN7Ooy5nlqVBfCaF0rNkzuNpK5WeUo0l34mtfasf1BAjPc//c4lwO6o4y1qL5o6gUH5v9C+D1bUFJB2nn2tdHd72afS4OH3HkFAAAAABJRU5ErkJggg==", 5, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAa0lEQVR4nHWRUQ7AIAhD+8zuf+XuY6jUbcQoaKEFsYywrbchWePjIe2KHOih5RPhupQaMlkcDkIsBLUDxTULUsd0oh5NaXQbcjV2JrVIyNgKxPO2OnrCSf8eKaUme+l0M21PbA30qPrzZ81ugAsnJIXx3RAAAAAASUVORK5CYII=", 4, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAY0lEQVR4nG2QwREAIQgDE8f+W957oJwieQFZI2qE0JJ3wW7R0CuStxSEjwAqP5L/5Y6IQBGVK2E59y22pHHZrraseT+C0lo2dV4zeh+ANZ/RX8eObYDmTzM1ioaIH8kklytefQMlKhV7fbGZAAAAAElFTkSuQmCC", 3, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAZklEQVR4nIWQQRKAIAwDdx3+/+V4EJCijjl1mpCGGMLEHL03xwtd50UhiKpeIrEqPtCKs4QRbET58/ChuJIg062tJJDk/ur7FffFUKR3IIprH8JIn/pWxBB/W2+dEKC3WV1NNvcdJ2MNJB4K9NjlAAAAAElFTkSuQmCC", 2, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAZ0lEQVR4nH2QQQ4AIQgDp8b/f7l7gKCwidzAaYvImLui02l1iE4Wt4dUCDBHuM5cCBkbB4cR0tyD5HCmrF94i2hEOadaia/pfO0brWwXPi4RtesLTQ0oPfs9xpKAWDl/1PvZWPbTAD57tzUMjI5PhwAAAABJRU5ErkJggg==")
			digits[d] := Gdip_BitmapFromBase64(b64)
	}
	return digits
}

nm_OCR_HasteDigit(pBM, x1, y1, x2, y2) {
	return nm_OCR_UniqueDigit(pBM, nm_OCR_HasteDigits(), x1 - 8, y1 - 6, x2 + 10, y2 + 4)
}
nm_OCR_UniqueDigit(pBM, pics, x1, y1, x2, y2) {
	static fn := "Gdip_ImageSearch"
	w := Gdip_GetImageWidth(pBM), h := Gdip_GetImageHeight(pBM)
	x1 := Max(0, x1), y1 := Max(0, y1), x2 := Min(w, x2), y2 := Min(h, y2)
	cands := []
	for d, pDigit in pics
		try if (%fn%(pBM, pDigit, , x1, y1, x2, y2, 60, 0xFF00FF) = 1)
			cands.Push([d, pDigit])
	for variation in [45, 30, 18, 8]
	{
		if (cands.Length <= 1)
			break
		left := []
		for c in cands
			try if (%fn%(pBM, c[2], , x1, y1, x2, y2, variation, 0xFF00FF) = 1)
				left.Push(c)
		if !left.Length
			return ""
		cands := left
	}
	return (cands.Length = 1) ? cands[1][1] : ""
}

nm_OCR_FocusDigits() {
	static digits := 0
	if !digits
	{
		digits := Map()
		for d, b64 in Map(9, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAXElEQVR4nIWQSQ6AMAwDxxb//7I5gEpogsihymqPSkgIHxFybPWzLIQAhVxZ0pS0nnItvTvCLwgNKNbY3q06Zpm75LPcbLEwhXTXbWWde581dc8Cxdwjfw3/fQcnFD8jDo6hMyAAAAAASUVORK5CYII=", 8, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAYElEQVR4nIWQSxKAMAhDXxjvf+W4sFpKP7IiwOQDxsZsyvgquB8LISBaX9YLDLZtzzAOJl61PetjJc4EnaMTCKEMo9y3ddL/V4kmkcSe93wzDQGmLEAMUy16lScopwPgBsOvNfjuarTmAAAAAElFTkSuQmCC", 7, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAV0lEQVR4nIWRQQoAMQgDJ7L//3L2sKVrIW29CBrHoBhzjOdLZqMUdQYA2jVsD0akj6IAShHTpoKPCfiGk1Mv0mp1d09zu35sZzRv93tUJC+KviHeXtfPvVm3IQZLKknhAAAAAElFTkSuQmCC", 6, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAXUlEQVR4nG2OQRKAMAwCl4z//zIeNLXUcEqXhiBjQIjWIs9Qg23wAtRgg/TBcv8/7MUjAzheAWyPTu39Qw2uY28dfWupM3I58iqQO2jPjY1fGUQFVc76Z5BNhyuTbjL4LAyzFGN7AAAAAElFTkSuQmCC", 5, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAY0lEQVR4nH1QQQ7AMAgC0/9/mR2cLZp1HhoRA1gIEoR7rd1JX3tEACD4pzFoskFBS5AvCZWqZjEtNJvwUPmSfL3kWt37yNCvvfxKJDdoDxeDSE6myOY6iqmhhk9fkJ5g2/vwAXKoJR0cukG0AAAAAElFTkSuQmCC", 4, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAXElEQVR4nH2RSxLAIAhDXxjvf+V0UdsRRNlhyAfE2JhzjfbVfCwRgFAPg1AU+B1ZK0qI2S6spDH1lXxjty++UWHVWHXbPdZ2D1/bBNm2gdGePO/S6fw0Y92/DXgA+SctB/wHrN0AAAAASUVORK5CYII=", 3, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAY0lEQVR4nHWQQRLAIAgDN4z//3J60GKLmAMDiZOAGBtzgfEo834shIBYfZGbGUqcbdtAJCs0zQoaatsLobhdcfUwFlomBhFFzpqIIp8YW/tsB8xTISNfn3PJ+LFqepX4/LTkH4y9NvmF9bLrAAAAAElFTkSuQmCC", 2, "iVBORw0KGgoAAAANSUhEUgAAAAsAAAAOCAIAAAB2A3HCAAAAY0lEQVR4nH2RSxYAEQwEuz33v3LNIn4xsEGq4xWEQOg+6rZv6WhxTziWgUnxHhsVWi16oqHA4uGE29lHzSgiAP/x5ntITF9LUnnjOU+bjJPUUNvcqxDOB+SHKwPcfscr8OlqH8KcQ+bFKtdbAAAAAElFTkSuQmCC")
			digits[d] := Gdip_BitmapFromBase64(b64)
	}
	return digits
}

nm_OCR_BuffDigit(pBM, x1, y1, x2, y2) {
	static fn := "Gdip_ImageSearch"
	if ((d := nm_OCR_HasteDigit(pBM, x1, y1, x2, y2)) != "")
		return d
	return nm_OCR_UniqueDigit(pBM, nm_OCR_FocusDigits(), x1 - 8, y1 - 6, x2 + 12, y2 + 4)
}

nm_OCRQuestObjective(pBM, keys, exclude := "") {
	text := ""
	for invert in [0, 1]
	{
		if !(result := nm_OCR_FromBitmap(pBM, 3, invert))
			return ""
		for line in result.Lines
			for word in line.Words
				text .= word.Text
		text := nm_OCR_Norm(text)
		if (StrLen(text) >= 4)
			break
	}
	if (StrLen(text) < 4)
		return ""
	if (nm_OCR_PhraseDistance("collect", text) > 1)
		return "unknown"
	best := "", bestD := 99
	for key in keys
	{
		if IsObject(exclude)
			for v in exclude
				if (v = key)
					continue 2
		allowed := (StrLen(key) >= 8) ? 1 : 0
		d := nm_OCR_PhraseDistance(key, text)
		if (d <= allowed) && ((d < bestD) || (d = bestD && (InStr(key, "pollen") || StrLen(key) > StrLen(best))))
			best := key, bestD := d
	}
	return (best != "") ? best : "unknown"
}

nm_OCRBackupLines(pBitmap, scale := 2, invert := 0) {
	lines := []
	if !(result := nm_OCR_FromBitmap(pBitmap, scale, invert))
		return lines
	for line in result.Lines {
		words := [], left := top := 999999, right := bottom := 0
		for word in line.Words {
			words.Push({Text: word.Text, X: word.x, Y: word.y, Width: word.w, Height: word.h})
			left := Min(left, word.x), top := Min(top, word.y)
			right := Max(right, word.x + word.w), bottom := Max(bottom, word.y + word.h)
		}
		if words.Length
			lines.Push({Text: line.Text, Words: words, X: left, Y: top, Width: right - left, Height: bottom - top})
	}
	return lines
}
