# Settings

Settings are for caregivers. They are kept apart from the board, and nothing on the board starts them by accident.

<div class="cb-screens" markdown>

<figure markdown>
![The first page of settings, with high contrast, the way back to the board, and what can be done with choices and boards](images/screenshots/settings.png)
</figure>

<figure markdown>
![The page for the look of the board, with a small picture of the board above the options](images/screenshots/settings-look.png)
</figure>

</div>

## Opening them

Hold the round button on the board for about one second, until the ring around it is full. When choices have to be held too, it takes one second longer than they do. With a screen reader, use its long-press gesture on "Settings". With a keyboard, move to the button and hold Enter or Space.

**Back to board** is on the first page. A bar at the bottom of the pages for boards and choices says what happened and offers **Undo** and **Redo**.

The button at the top right shows settings in the other language, for someone who cannot read the present one. It does not change the board.

## High contrast

The first switch on the page. See [Accessibility](accessibility.md#high-contrast).

## Look

A small picture of the board at the top shows each change.

| Setting | Options | |
| --- | --- | --- |
| **Size of words** | Standard, Large, Largest | Multiplied by the device's own text size. Words shrink only where they would not fit. |
| **Size of pictures** | Small, Standard, Large | |
| **What each choice shows** | Pictures and words, Pictures only, Words only | A choice without a picture always shows its words. Screen readers always read the words. |
| **Colors of choices** | On, off | Off gives every choice the same plain background. |
| **Dark background** | On, off | |
| **Show what was chosen** | On, off | The message area. The choice itself is marked either way. |
| **Less motion** | On, off | Also used whenever the device asks for it, with **Remove animations** on Android or **Reduce Motion** on iPhone and iPad. |

## Touch and timing

Every hand is different, so both of these can be changed and tried on a practice choice that says nothing.

**Hold to choose** is off at first: a tap is enough. It can be set to 0.3, 0.6, 1, or 2 seconds, which helps when a hand brushes the screen or rests on it for a moment. The finger may tremble or slide a little while it holds. Only touch waits. A screen reader, a keyboard, or a switch still chooses at once. The settings button always takes one second longer than a choice.

**The same choice again** decides when choosing the same thing twice counts twice. The usual setting is after 0.6 seconds, so an accidental double tap counts once. It can be 1, 2, or 5 seconds, or every tap can count. Another choice always works at once. Nothing is shown or said about a tap that does not count.

Repeating something is also a way to say it. Prefer the shortest pause that helps.

## Sound and vibration

- **Say phrases aloud.** When it is off, the board only shows what was chosen.
- **Volume** is compared with the volume of the device. CareBridge cannot be louder than that.
- **Speaking speed** applies to the voices of the device, not to recordings.
- **Vibrate** gives one light buzz for each choice that counts, if the device can and its own settings allow it.

A button says the first choice of the board as it would sound. Nothing else in settings makes a sound by itself.

On iPhone and iPad, phrases are heard even when the device is set to silent, because they are someone's words. To keep the board quiet there, turn off **Say phrases aloud**.

## Languages and voices

The language of settings, the languages of the board, the Vietnamese word for "I", and the voices. See [English and Vietnamese](languages.md).

## Boards and layout

See [Customizing boards](customizing-choices.md).

## Protect settings

An optional code of four digits is asked for after holding the settings button. It is off at first.

It is a guard against accidents, not a lock. If the code is forgotten, **Forgot the code?** removes it after a button is held for ten seconds, and nothing else changes. CareBridge keeps only a scrambled form of the code, on this device, and never in a backup file.

The communicator never needs the code. Everything on the board works without it.

## Start over

Three separate actions, each saying what it changes and asking first:

- **Bring back the original choices** replaces every board with the six choices CareBridge starts with. The boards are kept as an earlier version, and it can be undone.
- **Use standard settings** puts look, sound, and touch back. It can be undone while the page is open.
- **Erase everything** deletes every board, earlier version, photograph, recording, recent choice, and setting, and the code, from the device. It cannot be undone. Backup files saved elsewhere are not touched.

## How settings are saved

Look, sound, and touch change at once and are then saved on the device. If saving fails, the change still holds until CareBridge closes, and a message at the bottom of the page says so. They apply to every board.
