# Accessibility

Accessibility is part of CareBridge's architecture, not a later layer. This page describes the decisions in the current build and what still needs testing.

!!! warning "Needs differ between people"
    Communicators differ in vision, hearing, motor control, attention, and how they relate to pictures, sound, and touch. CareBridge does not guess what suits someone. What follows can be adjusted, starts from a plain default, and has been checked in automated tests, not with communicators.

## What a caregiver can adjust

| Need | Setting |
| --- | --- |
| Larger words or pictures, only pictures, or only words | **Look** |
| High contrast, a dark background, choices without their own colors | **Settings** and **Look** |
| Less motion | **Look** |
| No sound, less sound, a slower voice, a familiar voice | **Sound and vibration**, **Languages and voices** |
| No vibration | **Sound and vibration** |
| Choosing only after a hold, ignoring repeats for longer, or not at all | **Touch and timing** |
| Fewer choices at once, choices that never move | **Board layout** |
| No message area | **Look** |

[Settings](settings.md) describes each of them.

## Large, stable targets

- Choices are sized to fill the available space, and the whole visible area of a choice responds to a tap.
- Targets do not move under a finger. The board does not scroll, the message area has a fixed size that never depends on the phrase, and buttons that cannot be used at the moment are faded rather than removed.
- Nothing is hidden below an edge. When a page has more choices than fit at a size that is easy to touch, two buttons turn to the others.
- Everything on the board needs only a single tap. There are no swipes, double taps, or drags, and a hold only if a caregiver turns it on. Reordering in settings uses ordinary buttons.
- In a window much smaller than a phone, choices and buttons keep a minimum size, and the board scrolls as a whole instead of shrinking them further.

## Selection without relying on color

A selected choice is shown in several ways at once:

- a much thicker border,
- a check mark on the choice, and
- the choice's picture and phrase in the message area, which also changes its background.

Color is never the only signal. Folders are marked by a sign with its own shape and place, and hidden choices in settings by a word.

## Pictures and words together

Each choice shows a picture and a label by default, the message shows the picture beside the full phrase, and the phrase is also spoken. Nobody has to read to use the board, and nobody has to recognize a picture alone.

A picture can be a drawing, a photograph, an emoji, a letter, or none. A choice without a picture always shows its words, also when a board shows only pictures, and so does one whose photograph is missing from the device.

## Contrast

The board has four looks: a light or a dark background, each in standard or high contrast. In all of them, words and drawn pictures have a contrast ratio of at least 7:1 against every color a choice can have, and so does the phrase in the message area. That is the WCAG AAA threshold for normal text. The focus ring has at least 3:1 against the background around a choice, the threshold for controls.

These ratios are calculated from the colors in the source code, and tests fail if they drop. Screen brightness, glare, and a person's vision still affect what is visible in practice. CareBridge does not check the contrast inside photographs.

![A board with a dark background on a tablet. Choices keep their light colors, and Break is selected.](images/screenshots/everyday-tablet-dark.png){ width="520" }

### High contrast

<figure markdown>
![The board in high contrast on a phone with Drink selected](images/screenshots/phone-portrait-high-contrast.png){ width="260" }
</figure>

High contrast makes text, icons, and every border pure black (or white on a dark background), thickens the borders, and shows the selected message in white on black. Each choice keeps its own background color so choices stay easy to tell apart, and selection still shows as a heavier border plus a check mark.

High contrast turns on in either of two ways:

- **The CareBridge setting.** Hold the round settings button until its ring is full, then turn on **High contrast**. It is saved on the device.
- **The device.** When the system asks apps for more contrast, CareBridge uses high contrast regardless of its own setting. Flutter reports this request from iOS and iPadOS (**Increase Contrast**) and from Android 14 and later. On older Android versions, use the CareBridge setting.

Changing contrast takes effect at once, with no fade, and never changes the choices, phrases, speech, or current selection.

## Keyboard and switch access

- Every control can be reached and used with a keyboard or switch. On the board the order is choices, quick answers, buttons, settings, and last, while a phrase is being said, the message, which stops the voice.
- A thick ring appears around whatever has focus. It stands a little apart from it, so it covers no words and cannot be confused with the border of a selected choice. Touch does not show the ring.
- After a folder or page opens, focus is on its first choice. Buttons keep focus when they become unavailable, so focus is never lost. In a window too small for everything, the board scrolls to what has focus.
- Escape stops the voice or goes back a page.
- Holding to choose applies only to touch. A keyboard, switch, or screen reader chooses at once. A key or switch that is held down counts once.

## Text scaling

Labels and phrases follow the system text size, multiplied by **Size of words**, and the bold text a device can ask for. When the scaled text would not fit its space, it shrinks to the largest size that fits without splitting words. Where two languages would both get too small, the first is shown alone. Text is cut off only if it cannot fit even at the minimum size. That can happen to a very long phrase in the message on a very small phone. It is still said in full.

Widget tests check that every choice stays visible, and its label whole, on phone and tablet sizes in both orientations: the original board at 1x, 2x, and 3x text scale, and the fullest boards at 1x and 2x. Settings follow the system text size up to twice the default.

## Screen readers

- Each choice is announced as an enabled button with its label, a hint of the form “Says: I would like a drink.”, and its selected state. Folders say that they open more choices.
- Words are marked with their language, so a Vietnamese label is read by a Vietnamese voice where the screen reader has one.
- The message area is a live region once something is selected. It announces “Selected.” followed by the phrase, and when the message is cleared, that something can be chosen. While a phrase is being said, it has a “Stop speaking” button.
- The sign with a folder's name announces the page that opened and, where there are several, which one it is.
- The check mark and the pictures are hidden from screen readers, because the label and the selected state already say it.
- The settings button is announced as “Settings” with a long-press action only. Screen-reader users open it with the reader's own long-press gesture (double-tap and hold).
- In settings, switches and options announce their state, results are live regions, and every state shown by color or position is also written as a word.

With TalkBack or VoiceOver on, the screen reader's announcement and CareBridge's own speech may overlap. How this sounds on real devices has not been checked yet. Turning off **Say phrases aloud** is one way around it.

## Sound, touch, and motion

- Speech can be turned off, made quieter, or slowed down. It always ends when something else is chosen, when it is stopped, and when the board is left.
- The board makes no other sounds. Android's click for each touch is turned off on the board, because it would also sound for taps that do not count.
- Vibration is a single light tap per accepted choice and can be turned off.
- Selection appears instantly with no easing. The few animations are a short color change in the message area, the fill while holding, and page transitions in settings. They are removed when the **Less motion** setting or the device asks for it: **Remove animations** on Android, **Reduce Motion** on iPhone and iPad.
- Nothing flashes, plays by itself, or rewards.

## Orientation and screen size

- Phones and tablets are supported in portrait and landscape.
- Devices whose shortest side is at least 600 logical pixels get tablet spacing and margins.
- On very wide screens the board is limited to 1200 logical pixels wide and centered, so choices stay within reach.
- The board respects safe areas such as notches, rounded corners, and system bars.

See [Communicator board](communicator-board.md#layout) for how the message moves beside the choices on short landscape screens.

## Still to verify on devices

Automated tests cannot confirm how CareBridge feels in use. The [device validation checklist](device-validation.md) covers what remains, including screen-reader announcements in both languages, large accessibility text settings, speech audibility, haptics, and accidental exits.
