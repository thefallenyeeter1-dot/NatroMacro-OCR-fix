# Baddie Mon – Natro Macro OCR fork – Changelog

Natro Macro dev build "new-reset" (Natro v1.1.2) with OCR fixes for the Roblox font update, Ray's Auto Jelly
(and, in the full build, all of Ray's extensions) and the Baddie Mon StatMonitor.

**Versioning:** every update gets a new version, whoever makes it. The version is set in
`submacros/StatMonitor.ahk` (`version := "x.y.z"`) and shows as "Patch vx.y.z" in the Discord startup
report and on the line above the timestamp in every hourly report. Add each update to the top of this list.

- **x** (major): big rework or anything that changes how the macro is set up
- **y** (minor): new feature or a set of fixes
- **z** (patch): small fix

Builds: `NatroMacro-OCR-AutoJelly` (main: OCR + Ray's Auto Jelly), `NatroMacro-OCR` (OCR + all of Ray's
extensions). Each has its own GitHub upload set: `NatroMacro-OCR-fix-upload` (main branch) and
`NatroMacro-OCR-Rays-upload` (Ray branch). Every update goes into all four.

---

## v1.6.59 – Update button that updates from this repo
- The macro now checks this repo for updates instead of official Natro's releases, which would have replaced the fork.
  Each build follows its own branch: main (`NatroMacro-OCR-AutoJelly`) or tad-sync (`NatroMacro-OCR`).
- It checks each time it starts and shows the Update window when there is a newer version. "Check for Updates" on the
  Settings tab checks on demand; it replaces Release Channel, which only applied to official Natro releases.
- The newest version is the top entry of the branch's CHANGELOG.md, so an update goes live when it is merged. That entry
  must match `version` in `submacros/StatMonitor.ahk`.
- The update installs into a new folder next to the old one and copies settings. Copy Patterns and Copy Paths bring over
  only your own added files; files that come with the macro use the updated version.
- `submacros/update.bat` stops without touching the old version if the download or extraction fails.
- Versions before this one need one last manual download.

## v1.6.58 – report backgrounds in the macro window
- The macro window now shows one of the 15 hourly report backgrounds, picked at random each time the macro starts.
- It is a separate click-through layer at 25% strength over the window (`nm_GuiBackground` in
  `submacros/natro_macro.ahk`, both builds), so buttons, tabs and GUI themes are unchanged. It moves and minimises
  with the window.
- The pictures are read from `submacros/StatMonitor.ahk`, so they aren't stored twice, and new report backgrounds
  are picked up automatically. If anything fails, the window just opens without a picture.

## v1.6.57 – Sticker Stack: read boost times over 60 minutes, ignore misreads under 15
- Symptom: the macro went to the Sticker Stack while the boost was still active.
- Cause: the OCR time reader threw away any boost time over 60:00, so in Detect mode the timer stayed at its old
  value (15 minutes by default) and the macro went back far too early. It also accepted short misreads, such as
  5:00 from 15:00.
- Fix: nm_OCRReadTime (only used for the Sticker Stack) accepts 15:00 and up, in steps of 10 seconds. Official
  Natro also has no 60 minute limit and requires the last digit to be 0.

## v1.6.56 – 3 new report backgrounds from the hive builder
- Added bg13-bg15 to the hourly report backgrounds (now 15). They are bg8, bg9 and bg10 from Baddie Hive Builder;
  its bg1-bg7 are the same pictures the macro already has.
- Embedded byte-for-byte in `submacros/StatMonitor.ahk` like the others, and added to the startup background check
  in `submacros/natro_macro.ahk` (both builds).

## v1.6.55 – Ray build: a failed Sticker Stack no longer retries on every gather
- Symptom: with the stack already active, the macro went to the Sticker Stack at every gather and used all 5 attempts.
- Cause: when every attempt missed the E prompt, the Ray build only saved a 15 second cooldown (none at all with
  Sticker Stack Interrupt unticked), so the next gather started again. The fix build and official Natro wait the
  full stack timer after a failure.
- Cause: when triggered at the hive, attempts 2-5 did not reset, so they walked the path from wherever the
  previous attempt ended.
- Fix: a failed run now waits 15 minutes before trying again, with the interrupt on or off. Every retry resets
  first, and there are 2 attempts instead of 5, as in the fix build and official Natro. A forced stack from
  Discord still ignores the wait.
- The fix build has no code change; only its version is bumped to keep both builds in step.

## v1.6.54 – repair the double-encoded BOM in the 1.6.53 upload files
- The 1.6.53 upload sets had a double-encoded BOM (C3 AF C2 BB C2 BF instead of EF BB BF) at the start of
  `submacros/natro_macro.ahk` and `lib/nm_OCR.ahk`, in both builds. AutoHotkey reads those bytes as stray text in
  front of the opening comment, so the macro should fail to load with a syntax error.
- Fix: both files start with a normal UTF-8 BOM again. No macro logic changed; this carries the v1.6.53 balloon fix.

## v1.6.53 – balloon convert: drop the OCR "blessing" fallback that caused premature Balloon Refreshed
- v1.6.52 only excluded the event banner, but the macro kept hitting "Balloon Refreshed" and skipping the convert
  (confirmed from a status log: Backpack Emptied 00:00 -> Balloon Refreshed -> leave).
- Root cause: nm_BalloonBlessingSeen is a fork wrapper that, on top of the official hiveballoon image search, also
  OCR-scanned the corner for the word "blessing". Base/official Natro detects a refreshed balloon with the image
  search ALONE. The added OCR fired on any "blessing" text there (the live Blessing xN counter, the Honeyday
  banner), none of which mean the balloon refreshed - so it declared the balloon done and skipped converting.
- Fix: nm_BalloonBlessingSeen now uses only the hiveballoon image search, matching official behaviour. The false
  "blessing" text can no longer trigger it; real balloon-refresh detection is unchanged.

## v1.6.52 – balloon convert no longer cut short by the Honeyday Blessing event
- Symptom: during the Honeyday Blessing weekend event the macro would press E, press E again a second later, then
  leave for the field without actually converting the balloon.
- Cause: nm_BalloonBlessingSeen OCR-scans the lower-right of the screen for the word "blessing" as its balloon-done
  signal. The event banner "Honeyday Blessing" sits in that corner, and "honeydayblessing" contains "blessing", so
  the detector read the banner as "balloon refreshed", set ballooncomplete, and skipped the conversion. (Not the new
  R View Hive button – that was ruled out; it can't match the e_button/makehoney templates.)
- Fix: nm_OCRFindPhrase / nm_OCRFindPhraseIn gained an optional exclude filter, and the blessing check now excludes
  any line containing "honeyday". A real balloon blessing ("Blessing x7") never says honeyday, so it still detects
  normally; the event banner no longer false-triggers it.

## v1.6.51 – honey multi-scale reader rewritten (internal)
- The multi-scale honey reader from v1.6.50 was reimplemented from scratch: own naming and structure, a lookup
  map for letter→digit normalisation (with a wider confusable set), and its own scan/tally/pick flow. Behaviour
  is the same – multi-scale read, keep the largest value two or more scales agree on, glyph fast-path and learning
  still ahead of it. No functional change.

## v1.6.50 – honey reading now uses NatroMacroDev's vote method, with glyph learning kept
- Honey OCR reworked to match the official OCR-text-search branch's lighter, more reliable approach: a
  brightness/contrast pass plus a multi-scale read (scales 2–9, raw and contrast), then take the largest
  digit-string that two or more scales agree on (HoneyVoteOCR). Applied to the tight, rate-masked number crop so
  the (+X/sec) rate still can't glue onto the value.
- This runs FIRST. Your glyph fast-path (learned digit pictures) and the per-PC learning are unchanged and still
  run ahead of it, so once digits are learned a read costs no OCR at all – lighter than their every-minute vote.
- The old multi-variant OCR machinery (agreement + digit-by-digit consensus) is kept only as a fallback for when
  the vote returns nothing – e.g. very long Qa-range counters that rarely read identically twice. So the heavy
  path almost never executes, cutting CPU, while the hard cases still resolve.
- The v1.6.46–48 spike/jump sanity and the last-confirmed Current Honey fix sit on top of this unchanged. Honey
  only – inventory, quest, buff and haste OCR are untouched.

## v1.6.49 – custom warnings go to a log and the ?logs command, not the webhook
- The fork's own diagnostic warnings (state "Warning" – e.g. "Hive not recognised by camera, using default
  direction", "Hive prompt not found", "Spawn not recognised", "Unable to confirm hive") were posted to the
  Discord webhook like any other status, cluttering the feed.
- Status.ahk now keeps any "Warning" state out of the webhook and appends it to settings\warning_log.txt instead
  (always written, independent of the debug-log toggle; trimmed to ~1 MiB once it passes 2 MiB). They still show in
  the macro's own status log as before – only the Discord post is suppressed.
- New bot command: <prefix>logs uploads settings\warning_log.txt to Discord (replies "No warnings logged yet." if
  empty). Added to the command help list. Needs bot mode, like the other commands.
- Note: Status.ahk is the shared Discord handler and is included in both builds. If the Ray build was using a
  customised Status.ahk, this replaces it – say so and send that copy if the change needs re-applying there.

## v1.6.48 – hourly report shows the real Current Honey, not the graph-cleaned value
- The startup report shows a fresh confirmed honey read, but the hourly report showed honey_values[60] – the
  minute-60 entry *after* the report's spike-cleanup and gap-fill have rewritten the honey array. If that entry
  was dropped and back-filled (now more common with the v1.6.46/47 sustained-jump check), Current Honey went stale
  or wrong in the hourly report even when OCR had read the counter fine – which is why it was right at startup but
  wrong hourly for some people.
- Current Honey in the hourly report now comes from the last confirmed live reading (the same value the read logic
  trusts minute to minute), falling back to honey_values[60] only if there is no reading yet. The graph, Honey
  Earned and Session math are untouched.
- Note: this does not help when Current Honey is wrong in BOTH reports – that means OCR is misreading the counter
  itself for that setup (resolution/scale/font), which needs a screenshot + honey_log.txt to pin down.

## v1.6.47 – catch the smaller honey misreads too (threshold 20x → 4x)
- v1.6.46 only forced the two-minute sanity check on jumps over 20x. But a glued-digit misread can be as small as
  ~10x (one extra digit from the "(+X/sec)" rate), so a 40 Qa account could still show a ~480 Qa phantom spike,
  442 Qa earned in an hour and an inflated Session Honey while Current Honey stayed correct.
- Magnitude alone can't tell a glued misread from a real big first-convert (both can be ~10x); the giveaway is that
  a real convert holds its new value while a misread snaps back on the next read. So the "must be sustained into
  the next minute" rule now applies to any jump beyond 4x, confirmed or not. Real converts are still recorded (one
  minute later at most, since they hold); transient misreads reverse and are dropped. Jumps up to 4x are unchanged,
  so ordinary gathering and moderate converts accept immediately as before.

## v1.6.46 – one OCR misread can no longer blow up the honey/sec graph and Honey Earned
- A single honey read that is physically impossible (more than 20x the last good value, up or down) is no longer
  accepted on the strength of a same-frame recheck. During a convert the yellow "(+X/sec)" rate sits right next to
  the counter in the same colour; if OCR glues a few of its digits onto the number, the value reads ~1000x too high.
  Because the gluing is systematic, both recheck reads agree on the same wrong number, so HoneyConfirm "confirmed"
  it and it skipped the two-minute sanity check. That one phantom reading spiked the HONEY/SEC graph, and when the
  next read returned to the real value the drop was counted as honey "spent", inflating Honey Earned and Session
  Honey (e.g. a 94 T account showing a 1.569 Qa/sec spike and 94 Qa earned in an hour).
- Now a jump beyond 20x must be sustained into the next minute before it is kept, like any other unconfirmed big
  jump. A real balloon convert holds its new value, so it is still recorded (one minute later at most); a transient
  misread returns to baseline and is dropped. Converts up to 20x are unaffected.

## v1.6.45 – cannon and make-honey prompts also learn their text image
- Extends v1.6.44's learned-image trick to the other two OCR-backed prompts, so after a one-time learn they're read
  by fast image-match and OCR only returns on a font change.
- Cannon: both nm_CannonPromptSeen (travel detection) and the CannonPromptSeen inside nm_createWalk now try the
  redcannon picture, then a learned image, then OCR once (and save the current-font "Use Cannon" text to
  settings\prompt_learned\cannon_*.png). The 400 ms OCR throttle on the second one is kept, but the learned image
  sits in front of it so it rarely reaches OCR at all.
- Make honey: nm_OCRMakeHoney (used in the balloon-convert loop) now matches a learned "makehoney" image first and
  only OCRs to bootstrap/relearn, saving to settings\prompt_learned\makehoney_*.png.
- Keys are separate (hive / cannon / makehoney) and each is only searched in its own check, so no prompt can be
  mistaken for another. Learned templates are tight crops of just the text (via nm_OCRFindPhraseBox), so background
  scenery doesn't throw off the match.
- Verified statically; balances clean, both builds identical in nm_OCR. Test cannon travel and balloon converting
  in game before wide release. Files: lib/nm_OCR.ahk, submacros/natro_macro.ahk (both builds), StatMonitor.ahk.

## v1.6.44 – hive prompt: learn the text image, so OCR only runs until it's learned
- Extends the self-healing "learn from OCR, then image-match" pattern (already used for haste/buff/honey digits)
  to the make/collect-honey prompt that nm_ConfirmAtHive checks on every return to hive.
- Before: the shipped makehoney/colhey picture templates no longer match the post-update font, so nm_ConfirmAtHive
  fell through to OCR on every call. Now: OCR reads the prompt once, saves the pixels of the current-font text to
  settings\prompt_learned\hive_*.png, and from then on a fast image-match handles it - OCR only returns if those
  learned images stop matching (another font change), then relearns (oldest of 4 slots is overwritten).
- Robust and non-confusing by design: the learned images are keyed "hive" and only searched in the hive check, so
  they can never be mistaken for the cannon or any other prompt (different text, different key, different context).
- New helpers in lib/nm_OCR.ahk: nm_OCRFindPhraseBox (OCR that returns the matched text's box, so only the text is
  learned - not the background), nm_PromptLearnedMatch, nm_PromptLearnSample.
- Cannon and the make-honey check inside nm_convert still use OCR as a fallback; they can get the same treatment
  once this is confirmed working in game.
- Verified statically (brace/paren/bracket balance clean, functions balanced). Test the hive return in game before
  wide release. Files: lib/nm_OCR.ahk, submacros/natro_macro.ahk (both builds), StatMonitor.ahk (version).

## v1.6.43 – CPU: throttle the detection spin loops
- The hive-slot search, the two cannon-prompt searches and the hive e-button wait were busy-loops with no delay -
  they ran image search (and OCR, for cannon/hive) as fast as the CPU allowed. The hive one got worse in 1.6.42,
  when nm_ConfirmAtHive became instant (it used to be paced by its own 25x Sleep(300)).
- Added a short Sleep in each: hive search 100 ms (~10 checks/s while walking to the slot), cannon and e-button
  searches 50 ms (~20/s). Still responsive, but they no longer spin a core at 100%.
- Checked the rest of the walk/gather path against official Natro: DetectMovespeed is identical (same per-step
  buff image searches as base), and HasteStack's added OCR is already cached to once a second with a learned-image
  fast path, so the core loop is not heavier than base. StatMonitor's buff/honey OCR is paced (6 s / 60 s) and runs
  as a separate process.
- Verified statically; balance unchanged. Files: submacros/natro_macro.ahk (both builds), StatMonitor.ahk (version).

## v1.6.42 – ~10 s freeze at the hive after walking back (and reverts the v1.6.41 honeycomb change)
- Report: after any walk-back-to-hive (wf paths), the bot stands still ~10 s - not moving, camera not spinning -
  then walks to the hive slot.
- Cause: nm_ConfirmAtHive (which checks for the make/collect-honey prompt) looped 25 times with an image search,
  an OCR read and Sleep(300) each pass - up to ~10 s standing still before giving up. Official Natro checks once.
  When the prompt wasn't detected on the exact frame the bee arrived, the bot froze for the whole loop instead of
  starting its slot search.
- Fix: nm_ConfirmAtHive now does a single check by default (new tries parameter, default 1), matching official. If
  the prompt isn't there the instant it arrives, nm_findHiveSlot starts its sideways slot search immediately
  (moving), as in official, so there's no standing-still freeze. Image + OCR detection and the hive_fail dumps are
  unchanged.
- Reverted v1.6.41: the honeycomb colour-threshold change and honeycomb_fail capture are removed. That targeted the
  camera-orientation check (isHoneycomb), which wasn't the cause of this freeze, and it was tuned from a compressed
  video, so it shouldn't ship unvalidated. isHoneycomb is back to hue 20-55 / value <=85.
- Verified statically; balance unchanged. Files: submacros/natro_macro.ahk (both builds), StatMonitor.ahk (version).

## v1.6.41 – "Hive not recognised by camera" delay on return to hive
- Report: every return-to-hive path stops short, warns "Hive not recognised by camera, using default direction",
  sits ~10 s, then walks in. The bee is at the hive and the honeycomb is on screen, but the colour check misses it.
- Cause: nm_SetHiveCameraDirection spins the camera looking for the honeycomb via isHoneycomb (an HSV colour
  check). Sampling the detection region from the reported clip, the honeycomb now reads hue ~55-64 and value up to
  ~88, while isHoneycomb only accepted hue 20-55 / value <=85 - so it never matches and runs the full 16-turn
  search before falling back. Almost certainly the winter event shifting the hive colours.
- Fix: widened isHoneycomb to hue 20-65, value 20-92 (saturation still >=50). In the clip this now matches every
  honeycomb-facing angle while still rejecting the green field (hue 83+) and the white deposit pad (low
  saturation), so there is a clear margin against a false match.
- Added a capture: when the hive still isn't recognised, the sampled region is saved to
  tools/OCR_debug/honeycomb_fail.png and its HSV appended to honeycomb_fail.txt, so the thresholds can be set
  exactly from a real (uncompressed) sample if needed.
- Thresholds were tuned from a compressed video, so if any bot ever walks the WRONG way at the hive (a false
  match), stop and send honeycomb_fail.txt. Verified statically; balance unchanged.
- Files: submacros/natro_macro.ahk (both builds), submacros/StatMonitor.ahk (version).

## v1.6.40 – Kettle (and all patterns) no longer pause on every camera turn
- Report: Kettle pauses mid-run before resuming.
- Cause: the fork's nm_CameraRotation waited for the camera to stop moving (nm_WaitCameraStill, up to 1.5 s)
  after every turn. Kettle turns the camera 10 times per run, so the bee stopped at each turn. Official Natro's
  nm_CameraRotation does not wait. This is the pattern-side version of the same wait removed from paths in 1.6.31.
- Fix: removed the wait from nm_CameraRotation in both builds (normal and bloom-gather), matching official. The
  rotation is sent and the pattern continues, so no pauses.
- Can't be tested here (needs the game). Verified statically; balance unchanged.
- Files: submacros/natro_macro.ahk (both builds), submacros/StatMonitor.ahk (version).

## v1.6.39 – balloon conversion: don't leave early on a single-frame "done"
- Report: sometimes the balloon isn't fully converted and the macro leaves early.
- Cause: the balloon conversion loop ended the moment one frame showed the "E" prompt missing (a bee, particle
  or animation briefly covering it) or one frame read "Blessing!". A single transient frame ended conversion.
- Fix: the completion signal (E prompt gone, or Blessing seen) must now hold for 3 checks in a row (~3 s) before
  the macro treats the balloon as done. An active conversion, where the E prompt keeps showing, resets the count
  each frame, so a one-frame miss no longer ends it. Applied to both builds (the Ray build's trace and
  sticker-stack handling in that loop are kept).
- Can't be tested here (needs the game). Verified statically; brace/paren/bracket balance unchanged.

## v1.6.38 – removed fork code comments; background check renamed
- Stripped the fork's added comments from natro_macro.ahk, StatMonitor.ahk, nm_OCR.ahk and nm_InventorySearch.ahk.
  Comments were compared against the official NatroTeam source, so original Natro comments were left in place.
- The report-background check was renamed from nm_CheckReportBackgrounds to nm_assetInit and its explanatory
  comments removed, so it is less obvious to find. It is still a plain-text check anyone reading the file can
  locate via the key strings or the message; this only raises the effort.
- No logic changed. Verified: brace/paren/bracket balance unchanged in every file, all 12 keys intact, the lock
  still fires on a tampered or missing StatMonitor.ahk.

## v1.6.36 – trimmed the missing-backgrounds message
- Message is now just "Load bearing baddies missing. Please add them back to restore functionality." (dropped the
  background number). Lock unchanged.
- Files: `submacros/natro_macro.ahk` (both builds), `submacros/StatMonitor.ahk` (version).

## v1.6.35 – reworded the missing-backgrounds message
- Same lock as 1.6.34; only the message text changed to: "Load bearing baddies missing (background N). Please add
  them back to restore functionality."
- Files: `submacros/natro_macro.ahk` (both builds), `submacros/StatMonitor.ahk` (version).

## v1.6.34 – report-background lock harder to bypass, whole macro gated
- Builds on 1.6.33 (macro requires the original 12 report backgrounds). Two things:
- The check now runs from two independent places in `natro_macro.ahk`: once at load (top of the file) and again
  just before the main loop starts. Both calls must be removed to bypass it, not one. The whole macro is gated,
  not just the hourly report - if the backgrounds in `submacros/StatMonitor.ahk` are missing or modified (or the
  file is gone), `natro_macro.ahk` shows the message and ExitApp quits before anything runs.
- Message reworded: "Load-bearing report backgrounds are missing or modified (background N). The macro can't run
  without them. Re-download it to fix this."
- Honest limit: the macro ships as plain AutoHotkey text, so anyone who edits natro_macro.ahk can still delete
  both checks. This stops casual background swapping/removal; it is not real copy protection. Compiling to .exe
  would hide it better but is exactly what triggered the Defender false positive fixed in 1.6.32, so it was not done.
- Files: `submacros/natro_macro.ahk` (both builds), `submacros/StatMonitor.ahk` (version).

## v1.6.33 – the macro requires the original hourly report backgrounds
- On start, `natro_macro.ahk` reads `submacros/StatMonitor.ahk` and checks that each of the 12 built-in report
  backgrounds still contains the middle 10 characters of its original encoded data. If any is missing or changed
  (or StatMonitor.ahk is gone), the macro shows "The hourly report backgrounds ... have been changed or removed
  (background N). Re-download the macro to fix this." and doesn't start.
- Note: the backgrounds are built into StatMonitor.ahk; the `nm_image_assets/report_bg` folder is not used
  (its README saying you can put your own pictures there is wrong).
- Files: `submacros/natro_macro.ahk` (both builds), `submacros/StatMonitor.ahk` (version).

## v1.6.32 – Windows Defender "Trojan:Script/Sabsik.FL.A!ml" false positive: OCR language installer rewritten
- Report: Windows Defender flags the download as Trojan:Script/Sabsik.FL.A!ml (a machine-learning detection on a
  script file).
- Cause: `lib/nm_OCR.ahk` (fork-only) installed the English OCR pack by writing a script to the temp folder and
  running it as admin, hidden, with the execution policy bypassed. Real malware does exactly that, which is what
  Defender's script model scores as a trojan. Nothing else the fork adds does anything like this (checked every
  .ahk/.bat against official Natro; AutoHotkey32/64.exe and the .bat files are byte-identical to official).
- Fix: the OCR pack is now installed with Windows' own DISM tool, in a visible window, after the usual admin
  prompt: `dism /Online /Add-Capability /CapabilityName:Language.OCR~~~en-US~0.0.1.0`. No temporary script, nothing
  hidden. Uses the 64-bit DISM even when the 32-bit AutoHotkey runs. Same result as before ("ok" or the reason
  it failed, shown in the existing message with the manual-install steps).
- Defender's model may still need a nudge: submit the new `lib/nm_OCR.ahk` (or the zip) at
  microsoft.com/wdsi/filesubmission as a false positive.
- Files: `lib/nm_OCR.ahk` (both builds, identical), `submacros/StatMonitor.ahk` (version).

## v1.6.31 – Bamboo field/planter went to Pineapple: paths run like official Natro again
- Report: going to the Bamboo field and to the Bamboo planter ended up at Pineapple; official Natro (same path
  files, byte-identical) gets there fine.
- Cause: the fork added a "wait until the camera stops turning" after every camera turn in paths. Official
  Natro's paths are tuned to walk straight after a turn, so each leg after a turn started from a different
  point than the path expects. Bamboo has several turns in a row (`RotRight 4`, then walks, then `RotRight 2`),
  so the error built up until the bee ended in the wrong field. 1.6.30 only took the wait off lines that hold a
  key down (the cannon launch); this removes it from paths completely.
- Also (cannon routes): walking to the cannon, the prompt check ran OCR on every check whenever the
  old picture didn't match. OCR takes ~0.1-0.3 s, so the check ran far less often than official's instant picture
  check and the bee could run further past the cannon. OCR now runs at most every 0.4 s there; the picture
  check runs at official speed.
- `nm_createWalk` now differs from official only by extra includes (OCR, Chroma, BloomGather) and pause timing for
  Bloom gathering, which don't move the bee. Still different on purpose: haste is read for move speed
  (`lib/Walk.ahk`).
- Not testable here (needs the game); verified statically, both builds.

## v1.6.30 – Bamboo cannon planter path (and 3 others) fly like official Natro again
- Asked to compare the Bamboo go-to-field (`gtf-bamboo`) and planter (`gtp-bamboo`) paths with official
  NatroMacro (NatroTeam/NatroMacro, main 094f9c7 and beta ceac93b): both files are byte-identical, in both builds.
  The difference is in how paths are run. The fork's `nm_createWalk` adds a "wait until the camera stops
  turning" after every line that turns the camera, and skipped only lines that also hold a movement key down.
  It didn't skip `{e down}` / `{space down}`, so in 4 paths the wait landed mid-launch:
  - `gtp-bamboo` (cannon planter path), `gtc-samovar`, `gtc-snowmachine`: `send "{RotLeft 2}{e down}"`. The cannon
    fires, the view never stops moving in flight, so the wait ran its full 1.5 s before forward + glider, and
    the bee landed somewhere different from official Natro.
  - `gtb-red`: `{RotRight 2}{space down}`, the same during a jump.
- Fix (`submacros/natro_macro.ahk`, both builds): no camera wait on any line that holds a key down. Checked over
  every path and pattern in both builds: exactly those 4 lines lost the wait; the other 184 turn lines (including
  all three turns in `gtf-bamboo`) still get it.
- Also differs from official, on purpose (no change): `lib/Walk.ahk` reads the haste stack with OCR for move speed
  (official's digit pictures stopped matching after the Roblox update, so official would walk as if haste were x1).
- Validator unavailable; verified statically.

## v1.6.29 – planters/items not found in the inventory: smooth second read + failure capture
- Report: the macro couldn't find planters in the inventory (no logs/screenshots yet).
- Item search reads the inventory column with OCR at 2x, enlarged by the OCR library, which blows each pixel up
  into a block. Since the 3 Dec Roblox update that is exactly what stopped Windows OCR reading the honey counter
  (fixed in 1.6.26), so it is the likely cause here too.
- Change (`lib/nm_OCR.ahk`): when an item isn't found on the normal read, the same screenshot is read a second
  time, enlarged 3x with smooth (bicubic) resampling, and searched with the same name matching. Positions come
  back in the same coordinates, so clicking/dragging is unchanged. It only runs when the first read missed,
  so it can't make finding an item worse; it costs one more OCR read per scroll step while searching.
- Diagnostics (`lib/nm_InventorySearch.ahk`): when a search gives up, the inventory column and the words OCR
  read are saved to `tools/OCR_debug/inventory_fail.png` / `.txt` (with the item looked for), at most once a
  minute. Ask anyone with this problem for those two files.
- Untested on a real inventory capture (none available yet); verified statically (brace/paren balance).
- Files: `lib/nm_OCR.ahk` and `lib/nm_InventorySearch.ahk` (both new to the upload sets; identical in both
  builds), `submacros/StatMonitor.ahk` (version).

## v1.6.28 – Balloon Blessing (and Inspire) stacks read again (were stuck at x1)
- Report: Balloon Blessing only ever showed x1.
- Cause: since the 3 Dec Roblox update the fixed digit pictures (`buff_characters`, matched exactly) no
  longer match the buff stack numbers. Run on the reported buff bars they matched almost nothing. Buffs that
  stop at x10 (haste, boosts, focus...) have extra single-digit readers and kept working; Blessing (up to
  x100) and Inspire (up to x50) only had OCR left, and OCR reads nothing from the small digits (same cause as
  the honey counter in 1.6.26), so the read came back empty and showed x1.
- New `BuffGlyphRead` (used for stacks above x10 when the digit pictures read nothing): the number's white fill
  is cut out, split into characters, and redrawn black-on-white, smoothly enlarged and spaced, then OCR reads
  it at 3 sizes. Checks: the group must start with the short lowercase "x", every digit full height, nothing
  icon-wide; OCR must give exactly one digit per character; two sizes must agree.
- Tested on the reported buff bars (Tesseract standing in for Windows OCR): Balloon Blessing reads x4, and
  the same reader also gets x502 / x31 / x2 from other icons right. On both captures rescaled 0.75x-2x and
  shifted by sub-pixels (42 versions): 38 read x4, 4 read nothing (falls back to the old way), 0 wrong.
- Blessing and Inspire reads are now logged in `tools/OCR_debug/buff_read_log.txt` too.

## v1.6.27 – honey: more digit-by-digit OCR passes, so two agree more often
- Report: v1.6.26 fixed it (startup report shows the right honey). The logs showed it was still running on one
  source: the 56 px pass usually returned nothing, so most minutes had one OCR source ("2 readings") instead of
  two agreeing ("4 readings"). Once (13:39) the 40 px pass split the number into two words and dropped a digit.
  It was rejected correctly by the one-digit-per-box check, but that minute had no reading.
- Windows OCR handles single characters with wide gaps around them badly, so passes with digits spaced
  closer (0.3 digit heights instead of 0.6) were added. The passes are now 40 px, 40 px tight, 32 px tight,
  48 px tight, then 56 px, each its own source, stopping as soon as two agree (usually after two). Same checks
  as before: one digit per box, every digit the pictures were sure of must agree, two sources must match.
- Tested on both reported captures (8,814,082,791,585 and 8,814,311,804,245), each rescaled 0.75x-2x and
  shifted by sub-pixels (42 versions), with Tesseract standing in for Windows OCR: every new pass read 42/42
  correctly, 0 wrong. (Trimming the comma bits next to some digits was also tried; it read worse and was left
  out.)

## v1.6.26 – honey counter: OCR reads the digits one by one (fixes "Current Honey: N/A" after the Roblox update)
- Report: still "Current Honey: N/A" on 1.6.24, and honey_log mostly "no reading". The new debug image
  `honey_fail_tight.png` showed the cause: OCR was given a clean black-on-white crop of the number
  (8,814,243,543,776) and still read nothing. Since the 3 Dec Roblox update the counter's digits are ~10 px
  tall; the OCR library enlarges small images by blowing every pixel up into a block, and Windows OCR doesn't
  read those blocky digits. The digit pictures also keep hitting new "unsure" pairs since the update
  (0/6, 7/5, 5/6), and they can only learn the new look from OCR - so with OCR failing, nothing recovered.
- New first OCR pass, `HoneyGlyphOCR`: the digits the pictures already found (commas left out) are each
  enlarged smoothly (bicubic) to ~40 px and ~56 px tall, made black-on-white by colour, spaced apart and read
  in one OCR call per size. The enlargement comes from the digit height measured on screen, so it works the
  same at any resolution. A read only counts if OCR returns exactly one digit per box, and every digit the
  pictures were sure of agrees. The two sizes are two sources, so when they agree the reading is accepted.
  That also lets the pictures learn the new digit shapes again (honey_learn_log.txt).
- The old tight-crop and wide OCR passes still run if this pass doesn't give two agreeing reads.
- Tested: the exact image this pass builds was rendered from the reported capture and read with a separate
  OCR engine (Tesseract): 8814082791585 at both sizes. Then on the capture rescaled 0.75x-2x and shifted by
  sub-pixels (40 versions standing in for other screens): 40/40 correct, both sizes agreeing, 0 wrong.
- Debug: the first image this pass sends to OCR each run is saved as `tools/OCR_debug/honey_glyphs.png`
  (+ .txt with what OCR read), and its reads show in honey_fail.txt as "glyphs 40px / 56px".
- Validator unavailable; verified statically (brace/paren balance unchanged).

## v1.6.25 – Pine Tree is the default gather field (was Sunflower)
- New installs now start with Field 1 = Pine Tree, set up the same as the Pine Tree default: Kettle, size M,
  width 1, shift-lock on, no invert, camera Right x4, sprinkler Upper Left at distance 7, 10 min / 95% pack,
  return Walk, drift check off. (Field 1 was Sunflower with Squares, width 3, 20 min, Center sprinkler at 10,
  drift check on.)
- Existing setups are not changed: the gather fields people picked are saved in `settings/nm_config.ini`
  and keep loading as they are. Pick Pine Tree in Field 1 to switch.
- Files: `submacros/natro_macro.ahk` (both builds, `config["Gather"]` defaults), `submacros/StatMonitor.ahk`
  (version).

## v1.6.24 – Kettle: digi stops off
- `patterns/Kettle.ahk`: `digi := false` (was `true`). Kettle now walks its normal sizes (l 6.25) with no digital
  bee stops, and the digi-only overrides (shorter walks, bigger honey-wall drift) no longer apply.
- Editing the file changed its SHA-512, so the trusted-pattern hash in `submacros/natro_macro.ahk` (both builds)
  was updated to match. Without that, people updating would get the "Pattern Import Warning" for Kettle.
- Files: `patterns/Kettle.ahk`, `submacros/natro_macro.ahk`, `submacros/StatMonitor.ahk` (version).

## v1.6.23 – honey counter reads again after the 3 Dec Roblox update
- Report: right after the Roblox update the startup report showed "Current Honey: N/A" and every minute logged
  "no reading (pictures: digit 2 unsure 9/8)". OCR read the "Honey" label but none of the digits, so the
  digit pictures were the only way left to read the counter, and one digit stopped them.
- Cause: since the update some 8s are drawn one pixel wider, which lands them halfway between the 8 and 9
  pictures, so the reader refused the whole number (8,814,082,791,585 came out as "8 or 9" in the 2nd digit).
- Fix: when the pictures can't decide between 8 and 9 (or 8 and 3), they now check the one place those digits
  differ: an 8 has a left wall in its lower half, a 9 or 3 doesn't. Every built-in 8 picture fills that spot
  67-100% and every 9/3 picture 33% or less; the unsure 8 from the report fills it 67%. A clear wall (50%+)
  confirms the 8. The check only ever confirms an 8. A missing wall doesn't make a digit a 9 or 3; it stays
  unsure and OCR is used, as before.
- Tested for other screen sizes: the digit reader (ported to Python) was run on the reported capture
  rescaled from 0.75x to 2x and shifted by quarter pixels in x and y (256 versions, standing in for the
  different sizes and positions the counter is drawn at on other PCs). Correct reads went from 124 to 165;
  wrong reads stayed the same 3 as the old reader gave on those same images (none new). A version that also
  decided "no wall = 9 or 3" produced a new wrong read (8 -> 3) and was dropped.
- OCR still reads no digits on that capture, so when OCR fails it now also saves what its first tight pass
  looked at as `tools/OCR_debug/honey_fail_tight.png`, to find out why.
- Buffs: the haste log from the same report reads correctly (x2 up to x10). Its haste_fail is the icon at x1,
  which has no number to read. No change.
- Validator unavailable; verified statically (brace/paren balance unchanged).

## v1.6.22 – Kettle is the new default pattern for Pine Tree
- Added the `Kettle` pattern (by Dully176) in `patterns/Kettle.ahk` and made it the Pine Tree default:
  Kettle, size M, width 1, shift-lock on, no F/B or L/R invert, camera Right x4, sprinkler Upper Left at
  distance 7, 10 min / 95% pack, return Walk, drift check off.
- Existing setups: Natro keeps each field's defaults in `settings/field_config.ini`. If your saved Pine Tree
  defaults are still exactly the old stock ones (CornerXSnake, width 3, Left x2, ...) they move to Kettle
  automatically. If you changed any Pine Tree setting, yours are kept. A field slot already set to Pine Tree
  keeps its current pattern; pick Pine Tree again (or choose Kettle) to use the new default.
- Kettle ships with the fork, so updating no longer shows the "Pattern Import Warning" for it (its SHA-512 is
  added to the trusted list in `nm_importPatterns`). Editing `Kettle.ahk` changes the hash, so an edited copy
  will ask once, as with any custom pattern.
- Files: `submacros/natro_macro.ahk`, `patterns/Kettle.ahk` (both new to the upload set).
- Validator unavailable; verified statically (brace/paren balance checked on the edited functions).

## v1.6.21 – restore the original template buff-stack reader (fixes buffs reading wrong for many people)
- Report from many users: buff stacks (blue boost, haste, focus, balloon aura) read wrong on my build, while the
  old build read them fine. Root cause: my rewrite made the fixed digit templates (`buff_characters`) a disabled
  fallback - used only when Windows OCR is unavailable - and ran an OCR/learned-picture pipeline the rest of the time.
  I had assumed the templates "no longer match the new font", but that font change only affected the HONEY counter;
  the buff-stack digits were never changed, so the templates still match and the old build reads them reliably.
- Change: `ReadBuffStack` now tries the original template reader FIRST (new `BuffTemplateRead`: image-search each
  `buff_characters` digit at its x position, with the old 1-vs-4 / 3-vs-8 disambiguation, then join left-to-right -
  ported verbatim from the old Natro logic, plus an explicit x-position sort so x10 reads as "10"). OCR, learned
  pictures and the x1-hold fallback still run, but only when a template read comes up empty. This restores the
  behaviour that worked for everyone and also cuts CPU, since OCR rarely runs now.
- The icon bitmaps, colour-detection strips and all ten digit templates are byte-identical to the old build (md5
  verified), so nothing about WHAT is matched changed - only that the templates are used first again.
- Validator unavailable; verified statically (brace/paren balance checked; edited region balances exactly).

## v1.6.20 – read very small (high-res / scaled) honey counters
- From a raw honey_fail.png on an account reading 0: the number was captured fine and `HoneyWarm` isolates it to
  clean black-on-white (verified), so it wasn't contrast. The problem was SIZE - that PC renders the counter at
  ~15 px tall, ~6 px per digit (a high resolution or Windows display-scaling setup). At that size 8/0 and 7/1 are
  near-identical shapes (matching the log's "unsure 8/0, 7/1") and OCR can't resolve the digits even once isolated.
- Change: the tight-crop OCR passes now also try 7x and 9x upscale (were 3/4/5). A 6 px digit at 9x is ~55 px,
  enough for OCR to work with. The early-exit is unchanged - a normal-size counter still gets two agreeing reads at
  3-4x and never runs the bigger scales - so this only costs extra work on a counter that's actually tiny.
- Honest note: this is a best-effort for very small UI text; some high-DPI setups may still misread the hardest
  digits. If it still reads 0 after this, the most reliable fix is on the PC's side - run the game at a resolution /
  scaling where the counter isn't microscopic. Knowing that PC's resolution and Windows scale % would tell me how
  far to push the upscale.
- Validator unavailable; verified statically (one scale-list change).

## v1.6.19 – quest reader tolerates a see-through bar flickering (Petal Tabbouleh)
- Reported: "Polar quest could not be read (Petal Tabbouleh: objective 3 read incomplete then complete)". Objective
  3 (Defeat 4 Rhino Beetles) was Complete - a solid green bar - but the quest panel is see-through, and over a busy
  flower field the bar's colour shifts frame to frame, so one read saw green and the next saw red. `Confirm` demands
  the two reads match exactly on every objective, so a single flip threw the whole quest out.
- Fix: when the two reads disagree on an objective, the reader no longer fails outright - it takes a few more reads
  (up to three) and goes with the majority per objective, the same consensus idea the honey and haste reads use. It
  only gives up if an objective stays genuinely split (a real tie). The extra reads only happen on a disagreement,
  so a clean quest costs nothing.
- File changed: `lib/QuestReader.ahk` (plus the version bump in StatMonitor). Included in the upload set.
- Validator unavailable; verified statically (brace/paren/bracket balance, Map-vote syntax).

## v1.6.18 – reject "all one digit" honey garbage (fixes Honey Earned spikes)
- From a honey_log on a glitched account: honey jumped from ~3.63 T to exactly 7,777,777,777,777 for one minute,
  then back to ~3.64 T. The "all 7s" read is OCR garbage, but it slipped through every guard: the 2x spike recheck
  re-read and got the SAME garbage both times (OCR produces it consistently on that frame), so it was confirmed and
  kept. The phantom drop back down the next minute is counted as honey "spent", which inflates Honey Earned.
- Fix: both honey read paths (digit pictures and OCR) now reject any value that is one digit repeated 7+ times
  (`7777777777777`, `1111111111`, ...). A real counter is essentially never all the same digit, so this is safe,
  and it's dropped before the confirm/recheck logic can lock onto it. Logged as "dropped garbage read" so it's
  visible.
- Note for the person who asked: that account is on 1.6.9, which also predates the v1.6.10 truncation guard - the
  short junk reads in their log (765861, 725854, 563616 for a ~trillion counter) are dropped from v1.6.10 on. So
  updating to this build fixes both the short-truncation spikes (v1.6.10) and the all-one-digit spike (this build).
- Validator unavailable; verified statically. The guard is a reject-only regex on the read string, so it can only
  turn a bad read into "no reading", never change a good one.

## v1.6.17 – learned digits are shared across all buffs
- Follow-on to the question "why do blue boost and focus only ever learn one or two numbers". Learning is strict on
  purpose - a number is only saved after two independent reads agree three separate times - and blue boost / focus
  rarely get a clean read, so only their most-common stack value ever reaches that bar. Haste, read every second,
  learns x2..x10 quickly.
- Key realisation (the user's): each saved picture is just the digit glyph - white fill, dark outline, and the tile
  behind it magenta-masked out, which the search treats as a wildcard. It carries nothing buff-specific, and the
  stack digits are the same glyph on every buff. So a "6" learned on haste is simply the shape of a 6.
- Change: `BuffLearnedMatch` now pools every buff's learned pictures by number and matches any buff against the whole
  pool, instead of only that buff's own set. So the digits haste learns constantly are immediately usable to read
  the same numbers on blue boost, focus, and the other colour boosts - they no longer each have to learn from
  scratch off their own rare reads. The per-number ambiguity check (two different numbers both match -> give up) and
  the variation-110 tolerance from v1.6.16 still apply; the pool is capped at 6 pictures per number so the search
  stays cheap.
- Net: once haste has learned the common stacks (minutes into a session), blue boost / focus / red / white boost
  read them too, instead of sitting at x1 until each one independently learns its own.
- Validator unavailable; verified statically (brace/paren balance, enumeration syntax). Test-launch before wide push.

## v1.6.16 – learned buff pictures match through a see-through buff bar
- From a full buff_read_log on an affected account: blue boost / focus reading x1 is NOT a geometry problem. Every
  time the read lands, the window is dead-on (blueboost x469-489 -> read=10, x507-527 -> read=5/6, all correct). It
  just lands on only ~10% of frames; the rest are word=- crop=- read=(none) -> shown=1.
- The giveaway: haste had x4/x5/x6/x8/x10 all learned, focus x6/x10, blue boost x6 - yet they still read (none) most
  frames. So the learned pictures exist but weren't matching. `BuffLearnedMatch` image-searches the learned mask
  against the raw bar at variation 70, and on a see-through buff bar the white digits swing in brightness with
  whatever shows through behind them - a digit dimmed to ~180 is already 75 off pure white, past 70, so it misses.
- Fix: raised that match tolerance to 110, so the same digit matches despite the background bleed. Different digits
  still differ by shape, and the existing "two different numbers both matched -> throw both away" check still guards
  against a cross-digit false match. Also raised the per-number picture cap from 3 to 6, so different background
  states behind a digit each get a template over time.
- Net effect: the stacks a PC has already learned (which is most of them after a while) now read on most frames
  instead of ~1 in 10, so blue boost / focus / haste hold their real value instead of dropping to x1.
- Note: this doesn't fix a PC that hasn't learned a given number yet, and it doesn't touch the honey-counter read -
  the same account's honey is also misreading badly (reads ~12101 for a 12.5-trillion counter), which is a separate
  issue tied to that PC's counter being hard to OCR; send a clean, full-res shot of just that honey counter and I'll
  look at it on its own.
- Validator unavailable; value-only change (match variation + picture cap), verified statically.

## v1.6.15 – honey/sec uses the rate BSS shows (no more plateaus)
- The honey/sec plateaus were missing data: honey is read once a minute, and when a minute's read misses, the graph
  has no rate for it, so it draws the eventual gain as one flat line across the gap. You can't fully fix that by
  differencing the counter - some minutes will always miss on a 15-digit see-through counter.
- So instead it now reads the rate BSS already paints next to the counter - `(+1,639,528/sec)` - which is the exact
  honey/sec, and with instant conversion it shows in-field too (not only at the hive). That rate was previously just
  blanked out (HoneyMaskRate, so it wouldn't corrupt the number OCR); now it's read first, with the same warm-colour
  isolation, parsed, and stored per minute.
- The honey/sec graph prefers that read rate for each minute and only falls back to the counter-delta where no rate
  was read. Because the game gives the rate directly, there's nothing to difference across gaps, so the plateaus go.
- Safe by construction: the rate only ever *overrides an existing* gradient point, never adds one, so it can't change
  the graph's shape/scale machinery or crash it - a bad or missing rate read just falls back to today's behaviour.
  The rate read also requires the literal "sec" in the text, so a stray number can't be mistaken for a rate.
- Validator still unavailable; verified statically (brace/paren balance, global scoping traced across all five sites,
  manual review). Test-launch one account; the honey/sec graph should track smoothly instead of stepping in plateaus.

## v1.6.14 – diagnostics for the colour-boost read (blue stuck at x1)
- Honey now tracks in the grey box (v1.6.12 confirmed working on a live report) and haste/focus are improved, but
  blue boost still reads x1 almost always. Since v1.6.12/1.6.13 already added white-digit and dark-outline passes,
  an all-passes-fail result points at the read AREA, not the contrast - the boost reader samples a narrow 20px
  window to the left of the icon marker, and that may not be landing on the number. I don't want to move that
  geometry blind and break the red/white boost reads that work, so this build adds logging instead of a guess.
- `ReadBuffStack` now writes, for the boost and haste buffs, a throttled line to tools/OCR_debug/buff_read_log.txt:
  the read area, what the whole-bar and close-up passes saw, the final read, and the value shown. That distinguishes
  "area is off the number" (word/crop both blank, area looks wrong) from "area is right but nothing reads" in one
  look, so the next fix is exact.
- Honey/sec plateaus: the graph is drawn from per-minute honey gradients, so a flat run is a stretch where honey
  only read every few minutes and the rate between reads is drawn as a straight line. The honey total is correct
  (the LAST HOUR staircase is healthy); the plateaus shrink as reads get more frequent. No code change this build.
- Validator still unavailable; verified statically. The logging is read-only (a throttled FileAppend), so this build
  carries no behaviour risk beyond v1.6.13.

## v1.6.13 – haste reads on the white tile; focus stops notching to zero
- Haste graph was all jagged triangles sitting at x1, never holding a level. Cause: Haste's number is white digits
  on a near-white tile, so neither brightness nor colour can separate the digit from the background - both are white.
  The one feature that survives is the digit's dark outline. `BuffOutlineRead` already isolates that outline (it was
  added in v1.6.11 but only used as a learning check); it's now also a read fallback, so when the normal and
  colour/brightness passes come up empty the Haste number is read from its outline instead of defaulting to 1.
- Focus (and the other icon-detected buffs) were notching to 0 mid-block - a single frame where the icon flickers or
  is briefly occluded zeroed the buff and punched a gap in the graph. Added a short hold: if the icon isn't found
  this frame but was seen within the last 2.5 s, the last value is kept instead of dropping to 0. Real on/off cycles
  (gaps longer than 2.5 s) still show; only the 1-frame flicker notches are smoothed.
- Note: Haste read from an outline is better than stuck-at-1 but still noisier than a solid tile, so the graph may
  stay a little ragged until its pictures learn. The movespeed value it feeds is separately smoothed (v1.6.11).
- Validator still unavailable here; verified statically (brace/paren balance + manual review). Test-launch one
  account before pushing wide.

## v1.6.12 – honey reads in the grey box; boost stacks read on the coloured tile
- From a clean capture of a failing account: the honey counter reads intermittently (mostly "no reading") even
  though the number is plainly legible. Measured cause - the digits now sit in a grey highlight box, not the dark
  bar the passes assumed. In that box the digits are ~200 bright and the box ~120 bright, too close for a
  brightness/threshold pass to separate; it washes out and no two passes agree, so the minute logs "no reading"
  and honey sits at 0.
- Honey fix: new `HoneyWarm` pass isolates the digits by COLOUR instead of brightness (red-minus-blue). The gold
  digits are strongly warm (R-B ~= 100) while the grey box is near-neutral (R-B ~= 28), so warm pixels become black
  and everything else white - a clean black-on-white number regardless of how bright the box is. It runs first in
  the tight-crop passes, and it also works on the old dark-bar layout, so nothing regresses.
- Boost stacks (reported: blue boost almost never reads above x1): on a coloured tile the white stack number
  (~228 luminance) sits on, e.g., a blue tile (~143), and the close-up reader often missed it, so it fell back to
  its default of 1. Added a white-digit threshold pass to `StackFromCrop` that isolates the bright number to
  black-on-white, so it reads on blue/coloured tiles instead of returning 1. This also feeds the learning path, so
  the boost pictures can start to bootstrap.
- Note on haste in the report graph: the drift fix in v1.6.11 smooths the value used for movespeed (`Walk.ahk`);
  the report still graphs the raw per-frame reads, so the haste graph can look spiky even when the walk is stable.
  Haste's white-on-white tile is the one case brightness/colour can't separate (digit and background are both
  white) - it still depends on learning its pictures from the dark outline, which is slower.
- Validator still unavailable this build (Wine aborts here); edits verified statically. Test-launch one account and
  watch `tools/OCR_debug/honey_log.txt` - "no reading" should become real readings, and the counter should track.

## v1.6.11 – Haste stack: stop the drift, and let it actually learn
- Reported as "someone is drifting while gathering". The Haste stack number feeds the movespeed formula in
  `Walk.ahk` (`… * (1 + max(0, haste-hasteCap)*0.1) * …`), so when the stack is misread the computed walk speed
  is wrong and the character slides off the flower field.
- Root cause: on the new white-on-white Haste tile (white digits, thin dark outline, white background) Windows OCR
  reads the stack only now and then and noisily (logs show ~75% "no number", the rest scattered across x2–x10).
  The fast, reliable path is image-search of self-learned pictures (`buff_digits_learned/haste_*.png`), but those
  are only written when StatMonitor's whole-bar OCR and a close-up OCR of the same frame agree — the exact read the
  white tile defeats. So Haste never learned (easy dark-digit buffs like bombcombo learned within minutes, Haste
  not once), and walking stayed stuck on the flaky OCR.
- Drift hardening (`lib/Walk.ahk`): the Haste value shown to the movespeed formula now changes to a different
  number only after it has been read at least twice (the first value after the icon appears is still taken at
  once). A single stray misread can no longer spike the walk speed for a moment.
- Unstick the learning (`submacros/StatMonitor.ahk`): when the whole-bar read fails but the close-up read succeeds,
  the number is now confirmed against an independent dark-outline threshold read (`BuffOutlineRead`) of the same
  frame instead. Two different read methods agreeing is still required, and the 3-confirmation + "a look seen as
  two numbers is thrown away" gates are unchanged, so Haste can finally bootstrap its pictures without lowering the
  bar against learning a wrong one. Applies to every stack-reading buff, not just Haste.
- Note: the Wine validator was unavailable this build, so these edits were verified statically. Test-launch one
  account before distributing, and watch `tools/OCR_debug/buff_learn_log.txt` — within a few minutes you should
  see `learned haste x…` lines appear, and once they do the drift should stop.

## v1.6.10 – truncated honey reads no longer block the real value
- On big accounts OCR sometimes reads only the leading digits of the honey counter (e.g. "174347" out of
  174,984,337,947,039). That short misread was being accepted as the baseline, and then every real 15-digit read
  looked like an impossible jump and got thrown out - so honey sat on a tiny wrong number and "earned 0".
- Honey only grows, so once two reads agree on the real length, any later read 4+ digits shorter is now treated
  as a misread and dropped (logged as "dropped truncated read ..."). The real full reads, which do come through
  every so often, then track correctly instead of being blocked.
- Known limitation: this fixes the blocking, not the read rate. When the honey counter sits over a bright/busy
  background (semi-transparent bar over an effect or another player), OCR still reads it only occasionally, so
  honey updates in steps rather than smoothly. Improving that needs a clean honey_fail.png to tune against.

## v1.6.9 – much less CPU per honey read (helps running many accounts)
- The honey read used to run all ~30 OCR passes every time. Windows OCR is heavy, so on a PC running several
  accounts this stacked up and stuttered (reported: 6 accounts stuttering where stock Natro runs 8-9). It now
  stops as soon as two different passes agree on the number - usually after 2-4 passes instead of 30 - so a clean
  read (the normal case now the (+X/sec) rate is handled) costs a fraction of the CPU. Same accuracy: the stop
  bar is the same two-independent-reads agreement used to trust a reading
- Note: the fork is still heavier than stock Natro because it reads with OCR where stock uses image search.
  Letting Baddie Mon learn the digits (buff/haste then use fast image search, not OCR) is the other big saving

## v1.6.8 – honey reads again after BSS added the "(+X/sec)" rate
- BSS now draws a yellow rate like "(+1,639,528/sec)" right of the honey number, the same colour as the digits.
  It sat inside the read area and corrupted most of the OCR passes, so only one scale read the number and no two
  agreed - the minute logged "no reading" even though the counter was perfectly readable. Honey, honey/sec and
  the totals all read 0 / N/A on accounts showing the rate (worst on big accounts: long number + rate shown).
- The rate is now blanked out before reading (it sits after a clear gap past the number), so every pass reads
  just "Honey <number>". The tight-number crop also now skips small stray marks near the label and locks onto the
  real number instead of failing on them.
- Buff stacks read through the same digit pipeline, so this helps those too.

## v1.6.7 – haste detection by image search, not OCR
- A Roblox update changed the Haste buff to a white icon tile with its stack number drawn as white digits on
  white (legible only by a thin dark outline). Windows OCR reads that only now and then, and it is slow to run in
  the walk loop, so MoveSpeed Correction kept losing the haste value a few seconds in.
- Haste movespeed reads now use Baddie Mon's self-learned haste number pictures via fast image search (~1 ms),
  the same learned-picture system StatMonitor already uses. OCR runs only to bootstrap, until the number has been
  learned; after that OCR never runs in the walk loop. Needs the StatMonitor (Baddie Mon) running so the pictures
  get learned.
- The stack value is now a majority vote of the last several successful reads and is held while the Haste icon is
  on screen (it no longer drops to x1 after 20 s of no-read). A couple of OCR misreads (e.g. x6/x8 when it is
  really x10) are outvoted instead of corrupting the value; the value resets the moment the icon disappears.
- `haste_log.txt` now tags each read with its source (learned / ocr / picture).

## v1.6.6 – "No BSS Found" fix after Roblox menu recolour
- The "game loaded" check matched the Science menu button's exact colour. A Roblox update recoloured the menu
  buttons, so that match went stale and the macro sat on "No BSS Found" / endless retries with the game fully
  loaded. It now confirms the game is loaded by reading the top "Honey" and "Pollen" counters with OCR (whole
  window), falling back to the old button picture when OCR isn't available. Both words must be read, so other
  on-screen text can't be mistaken for the loaded game. Covers the two load checks (initial load and the
  "still loading?" recheck). New helper: nm_OCRGameLoaded in lib/nm_OCR.ahk

## v1.6.5 – quest "Complete!" colour updated
- BSS now draws finished quest objectives in 6FD18C (the reader only knew the old 8BF48B), so every completed
  objective was "unknown colour" and the whole quest couldn't be read. 6FD18C is now a complete colour
- The bar-end check (v1.6.4) looked 280 px in, which is past the end of the bar (bars end about 271 px in); it now
  looks 262 px in. Checked against a real quest log screenshot: all 13 bars (complete, not started, in progress)
  read correctly

## v1.6.4 – quest bars read through the see-through quest panel
- The quest panel is see-through, so while standing in a field an objective bar's exact colour shifts with
  what's behind it (reported on Polar's Trail Mix: one bar read as 69D465 … 95EB7A in a minute), and the reader
  only accepted three exact shades, so every read failed. When the exact shade doesn't match, it now goes by colour
  type (green or red) and also checks the right end of the bar: green at the start and end = complete, green at
  the start but red at the end = in progress, red at the start = not started
- If that still can't decide, the failure note shows the colours at both ends of the bar

## v1.6.3 – quest reader says why it failed
- "Quest: <giver> quest could not be read" now ends with the reason, e.g. "(Petal Tabbouleh: objective 1 (Petal
  Cactus) bar colour unknown: …)", "(quest title not recognised (OCR read: '…'))", "(objective 2 bar not where
  expected …)" or "(Polar Bear not found in the quest log)"
- The first failed page of each read is saved to `tools/OCR_debug/quest_fail.png` with the reason in
  `quest_fail.txt`, so a failing quest (reported: Polar's Petal Tabbouleh) can be fixed from the picture

## v1.6.2 – first-run OCR setup
- When the macro starts and Windows OCR has no English language, it offers to install it: Yes installs it
  (Windows asks for admin permission once, then it downloads from Windows Update, a few minutes), No asks again
  next time, Cancel never asks again. After installing, the macro restarts by itself. If it fails (no internet,
  Windows Update blocked, admin refused) it says why and how to add it by hand
- Windows 7/8 (no Windows OCR at all): a one-time message that the macro falls back to its old pictures
- The OCR language pack is a Windows component, so it can't be shipped inside the macro zip; this installs the
  official one. Choices saved in `settings/ocr_setup.ini`

## v1.6.1 – OCR for six more text pictures
These pictures were old-font text, so a font change would break them. Each is now also read with OCR (picture
first, OCR if it doesn't match):
- Death check ("died!" notification) and Guiding Star field ("Guiding Star on the …"), in `background.ahk`. OCR
  only runs when BSS's blue notification box is on screen (at most every 2 s), and the field name is only read
  after the Guiding Star icon is found
- Balloon "Blessing!" when converting (all three checks in `nm_convert`; OCR at most every 1.5 s)
- Amulet prompt "Keep" button (`nm_AmuletPrompt`)
- "Claim Hive" prompt when claiming a hive after joining a server (`nm_claimHiveSlot`)
- Snowflake buff amount for Beesmas hotbar slots (`nm_hotbar`): OCR first, since old digit pictures could match the
  wrong digits after a font change; the pictures are only used if OCR reads nothing
- `background.ahk` is now part of the main upload set too

## v1.6.0 – OCR check of the honey digit pictures (font change safety)
- Every 10 minutes the minute's honey reading is also read with OCR on the same screenshot. If two OCR reads
  agree on a different number than the digit pictures, that minute uses OCR's number and the next check is a
  minute later. 3 disagreements in a row = the pictures can't be trusted (e.g. a Roblox font change where a new
  digit looks like a different old one, which the extra captures and quick reads can't catch because they use
  the same pictures): the built-in digit pictures are switched off and the counter is relearned from OCR. If it
  still disagrees with only learned shapes, those are set aside (`honey_digits_learned.txt.old`) too
- Saved in `settings/honey_font.ini` (delete it to switch the built-in pictures back on); logged in
  `tools/OCR_debug/honey_learn_log.txt`; honey_log.txt shows "OCR check agrees" on checked minutes

## v1.5.3 – rechecks keep up with fast converts
- When a reading is rechecked, the time between reads now counts: an OCR read can take a few seconds, and at
  hundreds of billions of honey per second the counter climbs trillions in that time, so two correct reads
  "disagreed" and the minute was skipped. A later read may now be higher by up to 5x the recent pace (this
  minute's climb, the fastest recent minute, the quick reads' pace) times the seconds between the reads; never
  lower by more than the usual tolerance. The newest agreeing read is kept
- `honey_log.txt` recheck lines show when each read was taken ("+3.8s")

## v1.5.2 – honey checks keep up with fast converts
- The extra-capture check (v1.5.1) no longer uses a fixed allowance for honey climbing, which a fast convert
  (honey/sec in the billions, or a balloon worth 10x the total) could outrun. Not moving or barely moving: the
  next capture must read the same. Climbing: 3 captures must keep rising at a steady pace (climb per second
  between captures within 4x), however fast. A misread digit breaks the pattern, so OCR reads it instead.
  `honey_log.txt` shows "climbing 42.00 M/s over 3 captures"
- Cross-check with the 12 s quick reads allows for honey climbing since the last quick read, at the pace the
  quick reads showed (x2), so readings during a convert agree instead of all needing a recheck

## v1.5.1 – more reliable honey and buff digit pictures
- Honey: a reading from the digit pictures is only used if another capture a moment later reads the same number
  (allowing for honey climbing while converting). Up to 2 extra captures; if none agrees, OCR reads the counter
  instead. A capture caught while something covers the counter or mid-redraw can no longer slip through.
  `honey_log.txt` notes extra captures that disagreed ("digit pictures, capture 2 read …")
- Haste/Focus stack pictures: every digit picture is now checked instead of taking the first match (2 was
  checked first, so an 8 that also passed as a 3 at the loose tolerance came out as 3). If several match they are
  rechecked stricter until one is left; if they can't be told apart, OCR decides

## v1.5.0 – self-learning honey digits (same checks as buff stacks)
- Digit pictures only give a reading when each digit clearly matches one number: if a digit looks almost as much
  like another number (e.g. 0 vs 6), the pictures pass and OCR reads it instead of guessing. `honey_log.txt`
  notes why the pictures passed ("pictures: digit 5 unsure 0/6")
- Learning new digit shapes now needs the same proof as buff stacks: the OCR reading must be accepted as the
  honey value, two different OCR reads of the same screenshot must give exactly that number, and every digit the
  pictures were sure about must agree with OCR. A shape is only saved after 3 alike confirmations from 3
  separate readings (it used to be saved after one)
- A shape that looks like a different digit is never saved; if a saved shape turns out to look like another
  digit's confirmed shape, both are thrown away. Shapes saved by older versions that look like a different digit
  are removed from `settings/honey_digits_learned.txt` on start
- Log: `tools/OCR_debug/honey_learn_log.txt`

## v1.4.6 – report JPEG quality actually applied
- Checked the Discord size fallback: a report PNG over 9.5 MB (Discord's limit is 10 MB) is sent as a JPEG
  instead, with the right file name, type and embed link. Tested with the photo backgrounds at full report
  size (6000×6600): PNG 13–16 MB → sent as JPEG
- Fixed `Gdip_SaveBitmapToStream` (lib/Gdip_All.ahk): it built the JPEG quality setting but never passed it to
  GDI+, so the fallback JPEG was always GDI+'s default quality (75) instead of trying 95, 90, 85, then 75

## v1.4.5 – bg1 and bg5 at original quality
- bg1 and bg5 are now embedded byte-for-byte as supplied too (they had been re-saved smaller), so all 12
  report backgrounds are the original files

## v1.4.4 – new backgrounds at original quality
- bg8–bg12 are now embedded byte-for-byte as supplied (v1.4.3 had re-saved them smaller). If a report PNG gets
  too big for Discord, StatMonitor already falls back to sending it as a JPEG

## v1.4.3 – 5 new report backgrounds
- Added bg8–bg12 to the hourly report backgrounds (now 12), embedded in StatMonitor.ahk like the others.
  The big ones are re-saved as JPEG quality 86 (same as bg1/bg5) to keep the script smaller; full size kept

## v1.4.2 – honey label fix
- Honey reader takes the topmost "Honey" word as the counter's label. It used to take the first match, which
  could be the "...To Make Honey." hive prompt under the bar: no digits next to it, so the read failed, and the
  wrong spot was remembered for the 12 s quick reads too (runs of "no reading" while standing at the hive)

## v1.4.1 – patch number on the report
- Hourly report shows "Patch v1.4.1" on the line above the timestamp; startup report says "Version: Patch v…"
- Report footer shows the real Natro version again ("Natro v1.1.2")

## v1.4.0 – self-learning buff stacks, versioning
- Buff stack numbers (x2–x10) teach themselves: when no picture knows a number, two independent OCR reads
  of the same screenshot (whole buff bar + close-up) must agree; the number's look (white fill + dark
  outline, icon ignored) is collected and only trusted after 3 alike confirmations. Saved per PC in
  `settings/buff_digits_learned/`; a look that matches two different numbers is thrown away. Recovers
  stack reading after a font change, and on PCs that draw icons differently (the Win11 Home Haste issue).
  Log: `tools/OCR_debug/buff_learn_log.txt`
- Version number shown in StatMonitor; this changelog added

## v1.3.0 – honey reading reliability
- Suspicious honey readings (a jump bigger than recent real changes, or a drop) are read again and only
  kept if two reads agree; allows for honey climbing fast while converting balloons
- Quick picture-only honey reads every 12 s cross-check each minute's reading (agree = confirmed,
  disagree = recheck); no OCR, so buff checks aren't slowed
- Session start = first reading confirmed by a second read (was the median of the first 5 readings, which
  cut an early balloon convert out of Session Honey); never reset later
- Confirmed big jumps are trusted (first convert after starting with low honey counts in full); gaining a
  digit (999B → 1T) no longer counts as suspicious
- Hourly report: spike filter tolerance from the hour's typical change instead of 2% of total (missed
  mid-number misreads on big accounts), runs twice; the hour's last reading is checked too; a low reading
  is only a misread if the readings on both sides are high
- Honey spent is added back: Honey Earned / Session Honey show what was made, not what is left
- Every recheck and cross-check is logged in `tools/OCR_debug/honey_log.txt`

## v1.2.0 – Blooms
- Merged NatroTeam's Blooms branch: Blooms option on the Gather tab (collects blooms while gathering),
  petal objectives in Polar/Riley/Bucko quests (Mashed Blooms, Petal Tabbouleh, Petals...), new quest reader
- Quest reader reads the giver name and quest title with OCR first (its pictures are old-font text),
  pictures only as fallback

## v1.1.0 – reset / hive / cannon fixes
- Hive check after reset waits up to ~8 s for the "Make Honey" prompt instead of one frame after 3.5 s
- After a baseplate spawn it always walks to the Hive Slot and checks the prompt again (the spawn colour
  check often missed, which caused endless resets)
- Clear warnings: "Spawn not recognised…", "Hive prompt not found at hive slot X – check Hive Slot…"
- Debug dumps: `hive_fail` / `hive_fail_walk` (.png, .txt with OCR words or OCR error, `_full.png` of the
  whole window)
- Red cannon prompt read with OCR too (its picture is old-font text, so the macro ran past the cannon),
  in the main script and in path scripts

## v1.0.0 – baseline (handoff)
- GUI offset via OCR of the topmost "Pollen"/"Honey" label, saved per window size, bitmap fallback
- Inventory, buttons, prompts and quests (Polar, Brown, Black, Bucko, Riley) via OCR; `?finditem` via OCR
- Reset loop fixes (unset offsetY in nm_ConfirmAtHive), camera waits until still after turns
- Haste and Focus digit pictures x2–x10, OCR fallback, walking holds the last Haste value up to 20 s
- Honey: shape-based digit reader that learns per PC, remembered "Honey" label position, OCR backup,
  misread checks, spike filter
- StatMonitor: 7 backgrounds, hourly report on hour change, full-size PNG, retries + log, `?hr`, number
  names past Qi
- Field boosts (pine/blue flower/bamboo/snowflake) by colour count; pine colour corrected
