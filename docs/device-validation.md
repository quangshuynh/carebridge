# Device validation

This checklist is for testing CareBridge on physical phones and tablets. It is a **software usability** checklist. It is not a clinical assessment protocol and does not evaluate the communicator.

!!! warning "Put the person first"
    Test CareBridge alongside the person's existing ways of communicating. Never punish, withhold something from, or pressure a communicator into using CareBridge for the sake of a test.

The current build has not yet completed this checklist on physical devices. Families who only want to try CareBridge do not need it: see [Trying CareBridge at home](family-guide.md).

## Before each session

Install a release build, as described in [Put it on someone's device](getting-started.md#put-it-on-someones-device). A debug build is slower and may use the network.

Record the device model, operating system version, CareBridge commit, date, and orientation. Do not record private information in the repository. Use made-up boards, not a family's own, for anything that is shared.

## Device checks

### Launch and appearance

- [ ] The home screen icon shows the CareBridge mark and the name "CareBridge".
- [ ] The app opens directly to the board without an account or network connection, including in airplane mode.
- [ ] The launch screen shows only the mark on the board's light background, with no white or black flash, including when the system is in dark mode.
- [ ] With a board of its own, CareBridge never shows the original choices first, and tapping the launch screen chooses nothing.
- [ ] Updating from the previous version keeps the same choices, words, pictures, order, and hidden choices.
- [ ] On the oldest device at hand, a board with 24 photographs opens and turns its pages without a noticeable wait.

### Layout and touch

- [ ] All six original choices are visible at once, without scrolling, in phone and tablet portrait and landscape.
- [ ] Choices stay clear of notches, rounded corners, and system bars.
- [ ] Choices are large, do not overlap, and respond across their full visible area.
- [ ] One tap immediately shows the configured phrase and a border and check on the selected choice. The message does not cover another choice.
- [ ] Selection requires no swipe, long press, hover, or other gesture-only action.
- [ ] With 24 choices and **All at once**, every choice can be reached by tapping alone, in portrait and landscape.

### Folders, quick answers, and pages

- [ ] A folder opens at one tap, its sign shows its name, and **Back** leads to the page before. On Android, the system's back gesture does the same.
- [ ] Going back shows the page before where it was left.
- [ ] Quick answers stay in exactly the same place on every page.
- [ ] A fast double tap on a folder does not choose anything on the page that opens.
- [ ] With a set number of choices on a page, adding and hiding choices does not move the others.

### Repeats, holding, and switching

- [ ] A rapid double tap on one choice produces only one communication. A deliberate repeat after about 0.6 seconds works.
- [ ] Switching immediately to a different choice updates the message and replaces speech rather than queuing it.
- [ ] A quick tap that slides a little still chooses, and so does a finger while the other hand holds the device with a thumb on the screen. Lifting that thumb chooses nothing.
- [ ] With **Hold to choose** on, brushing the screen chooses nothing, the filling is easy to see, and a trembling finger can still complete the hold.
- [ ] With **Hold to choose** on, TalkBack, VoiceOver, a switch, and a keyboard still choose at once.
- [ ] With **Hold to choose** on, the settings button takes about one second longer than a choice.
- [ ] A key or a switch that is held down counts once.

### Speech

- [ ] Each phrase is understandable through the device speaker at the volume of the intended environment. Also check muted and low-volume behavior.
- [ ] On iPhone and iPad, speech stays audible with the ring/silent switch or silent mode on, and other audio briefly lowers rather than stopping. It is as loud as before after a phrase, after a recording, after either was stopped, and after either was replaced by a choice that no voice can say.
- [ ] The first choice after launch is spoken without a noticeably longer delay than later choices.
- [ ] The first choice after launch is read by a voice of its own language: an English one on a device set to Vietnamese, and a Vietnamese one on a device set to English.
- [ ] Choosing one thing after another as fast as possible, on the slowest device at hand, says the last choice in full, in both languages.
- [ ] Tapping the message stops the voice at once, and the choice stays selected.
- [ ] The message remains usable when speech is unavailable or interrupted.
- [ ] On Android 11 and later, CareBridge finds the voices of the device.
- [ ] With the speech engine turned off in Android's settings, three choices more than a second apart still show at once, CareBridge stays open, and the message soon stops showing that something is said. After the engine is turned on again, the next choice is said, and none of the earlier ones.
- [ ] After the speech engine was updated from the app store while CareBridge stayed open, the next Vietnamese phrase is still said by the Vietnamese voice.
- [ ] On iPhone and iPad, choosing in turns between a recorded choice and one with the device's voice says each of them in full.

### Vietnamese

- [ ] **Languages and voices** lists the Vietnamese voices that are installed. Without one, it explains how to add one, and the steps match the device.
- [ ] A Vietnamese voice that is installed while CareBridge stays open is used without a restart, also on iPhone and iPad.
- [ ] A Vietnamese phrase is said with the chosen voice, also after a restart. A person who speaks Vietnamese at home finds it understandable. Note the voice's name, and leave the accent to that person's ears.
- [ ] With both languages, a phrase is said in the first and then the second, without cutting off the end of either.
- [ ] Letters with stacked accents, such as in <span lang="vi">"Muốn nghỉ"</span> and <span lang="vi">"Cần giúp đỡ"</span>, are whole at every text size.
- [ ] A fluent speaker has read every ready-made choice and settings page. Note each word that sounds wrong or not Southern.
- [ ] TalkBack and VoiceOver read Vietnamese labels with a Vietnamese voice where there is one.

### Haptics

- [ ] Each accepted choice gives one light haptic tap on devices that support it, with system touch feedback on.
- [ ] A rapid repeat gives no extra tap.
- [ ] The board works the same with vibration or touch feedback turned off, on the device and in CareBridge.

### Leaving and returning

- [ ] Selecting a choice and immediately leaving CareBridge (home, app switcher, or lock) stops speech.
- [ ] Returning shows the same selection and does not replay or resume the old phrase.
- [ ] Opening settings while a phrase is speaking stops it. Returning shows the same selection and does not replay the phrase.
- [ ] A phone call or the notification shade alone does not change the selection.
- [ ] Note whether edge swipes (the Android back gesture or the iOS home indicator) or the back button cause accidental exits. CareBridge does not block them. Android app pinning or iOS Guided Access can keep the app on screen if caregivers choose to use them.

### Accessibility settings

- [ ] At the largest practical accessibility text size, choices remain reachable and important text stays understandable without layout errors.
- [ ] With TalkBack on Android or VoiceOver on Apple devices, each choice is announced as an enabled button with its label, phrase hint, and selected state.
- [ ] Note whether the screen reader's announcement of the message overlaps the spoken phrase.
- [ ] With bold text turned on in the device's settings, the words on choices are whole.
- [ ] With **Remove animations** on Android, **Reduce Motion** on iPhone and iPad, or **Less motion** in CareBridge, nothing moves.
- [ ] With a Bluetooth keyboard or switch access, a ring is clearly visible around the focused choice, and every control can be reached.
- [ ] While a phrase is being said, a keyboard or switch can reach the message and stop the voice.

### High contrast, dark background, and settings

- [ ] Tapping or briefly pressing the settings button does nothing. Holding it for about one second fills its ring and opens settings.
- [ ] With TalkBack or VoiceOver, double-tap and hold on "Settings" opens settings.
- [ ] Turning on **High contrast** changes the board at once. Text, icons, and borders are clearly darker, and the selected choice is still obvious in bright light and glare.
- [ ] High contrast is still on after force-closing and reopening CareBridge, and after a device restart.
- [ ] On iPhone and iPad, turning on Settings, Accessibility, Display & Text Size, Increase Contrast switches CareBridge to high contrast.
- [ ] On Android 14 or later, note which system contrast setting (if any) switches CareBridge to high contrast.
- [ ] On Android 13 or later, choosing a language for CareBridge in the device's settings changes the settings pages when **Same as the device** is on.
- [ ] A settings code is asked for after a restart. **Forgot the code?** removes it only after the full ten seconds.

### Editing

- [ ] Editing is reachable only from settings; nothing on the board starts it.
- [ ] Adding a choice with the on-screen keyboard works in portrait and landscape, in both languages, and the keyboard does not hide the field being typed in.
- [ ] A changed spoken phrase is what the device speaks; the button's words stay as set.
- [ ] Pressing Move earlier or Move later repeatedly never lands on a different button.
- [ ] A fast double tap on **Erase everything**, **Delete**, or **Cancel** only asks. It never answers the question that comes up.
- [ ] Hidden choices disappear from the board and come back in the same place.
- [ ] Changes survive force-closing, a device restart, rotating, and leaving and returning to the app.
- [ ] Deleting a folder and pressing Undo brings back everything in it.
- [ ] With TalkBack and VoiceOver, rows, picture and color options, reorder buttons, and result messages are announced, and reordering works.
- [ ] With a Bluetooth keyboard or switch access, focus stays on Move earlier or Move later after each move.
- [ ] At the largest text size on a small phone, every settings page is usable.

### Photographs

- [ ] **Take a photo** opens the camera, and **Choose a photo** the system's picker. Cancelling either changes nothing, and nothing typed is lost.
- [ ] Photographs taken in portrait and landscape, and in the HEIC format of an iPhone, are upright and sharp on the largest card.
- [ ] Refusing the camera is explained in words, and everything else still works.
- [ ] Turning the device, or leaving and coming back, while the camera is open does not lose what was typed.
- [ ] The kept copy has no location in it. Check a backup file, whose `media` folder has the pictures.

### Recorded voices

- [ ] The device asks for the microphone only when recording starts for the first time. Refusing is explained in words.
- [ ] A recording is as loud and clear as the voices of the device, on the speaker, with a hearing aid, and with headphones.
- [ ] The system's microphone sign goes away as soon as recording stops, also after the 15 second limit, a phone call, or leaving the page.
- [ ] After recording on iPhone and iPad, the voices of the device are as loud as before.
- [ ] A recording plays on the board after a restart and in airplane mode.
- [ ] A choice with a recording in each of two languages plays both in full, every time.
- [ ] During a phone call, a recording that cannot be heard leaves the message and all choices usable, and the message stops showing that it is speaking within a few seconds.

### Backup and restore

- [ ] **Export board backup** opens the system save dialog, saves `carebridge-backup-YYYY-MM-DD.zip`, and shows "Backup saved". Cancelling shows "Export cancelled".
- [ ] Exporting works in airplane mode to a local folder.
- [ ] Importing that file on a second device, also between Android and iPhone or iPad, restores the same boards, words, phrases, pictures, photographs, recordings, order, hidden choices, and settings, and they survive a restart.
- [ ] A backup of a board with many photographs is saved and opened without the app being closed by the system.
- [ ] **Undo the import** brings back the boards and settings from before it.
- [ ] Importing a photograph, a damaged backup, and a backup from a newer version each shows a clear message and changes nothing.
- [ ] A version 1 backup (settings only) leaves the boards unchanged, and a version 2 backup restores its one board. Both are `.json` files. Check that they can be picked, above all on Android 7 to 9.
- [ ] A backup saved over a larger file with the same name can be imported, above all on Android 10 and later.
- [ ] If Android closes CareBridge while a system dialog is open, CareBridge opens again with every board as it was saved.
- [ ] With TalkBack or VoiceOver, the backup buttons, confirmation, and result messages are announced.

### Storage and privacy

- [ ] The release Android app asks for no permission at installation, and has no network access.
- [ ] **Erase everything** leaves CareBridge as on its first day, also after a restart.
- [ ] A cloud backup of the device does not bring boards, photographs, or recordings back after reinstalling. A direct transfer to a new Android device does.

## Caregiver observations

Observe the interaction. Do not coach toward a preferred result or guess at a cause.

- Was a target selected intentionally?
- Was the intended target clear to the caregiver?
- Was accidental or repeated activation observed?
- Was the visual confirmation noticeable and understandable?
- Was the spoken phrase understandable?
- Did the communicator appear to recognize any picture?
- Was any choice consistently ignored?
- Did the caregiver still have to guess what the selection meant?
- Did device position, reach, glare, volume, or orientation affect the interaction?

## Interpreting results

Record only what happened and what the software displayed or spoke.

!!! danger "What a test result can and cannot mean"
    A result such as **"the software interaction was not understood"** is a finding about CareBridge.

    It does **not** mean **"the person is incapable of using AAC."** CareBridge testing cannot establish that, and that conclusion must never be drawn from it. CareBridge does not replace evaluation by a qualified AAC professional.

## Result notes

For each observation, note:

- the selected target,
- the expected phrase,
- the displayed phrase,
- the spoken result,
- any steps needed to reproduce a device problem.

Avoid medical, psychological, behavioral, or cognitive conclusions.
