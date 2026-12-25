# Communicator board

The communicator board is the screen CareBridge opens to when it starts. Settings are reached from it only by a deliberate hold. Nothing waits for speech, an account, or a network connection.

<div class="cb-screens" markdown>

<figure markdown>
![The board on a phone before any selection, showing the prompt "Choose what you want to say"](images/screenshots/phone-portrait-initial.png)
</figure>

<figure markdown>
![The board on a phone in portrait with Drink selected](images/screenshots/phone-portrait-selected.png)
</figure>

</div>

## Original choices

Until a caregiver changes something, the board shows six built-in choices, in English:

| Choice   | Spoken phrase                    |
| -------- | -------------------------------- |
| Food     | I would like something to eat.   |
| Drink    | I would like a drink.            |
| Drive    | I want to go for a drive.        |
| Help     | I need help.                     |
| Rest     | I need to rest.                  |
| Finished | I am finished.                   |

!!! info "Starting point"
    These choices are a starting point, not personalized content. Caregivers can change every part of the board, start from a larger ready-made one, or keep several. See [Customizing boards](customizing-choices.md).

The built-in pictures have not been validated with any particular communicator.

## Choosing something

One tap on a choice does the following, in this order:

1. **Visual confirmation.** The choice gets a thick dark border and a check mark, and the message area shows its picture and phrase on a dark teal background. This appears immediately and does not wait for anything else.
2. **Haptic acknowledgment.** The device gives one light tap if it supports haptics and its vibration or touch feedback settings allow it.
3. **Speech.** The phrase is said, with a recorded familiar voice where there is one and the device's text-to-speech otherwise. With two spoken languages, the phrase is said in the first and then in the second.

Speech and haptics are supplementary. If either fails, is unavailable, or is turned off, the selection still appears and stays visible.

### Changing your mind

- Choosing something else replaces the message at once. Nothing has to be finished, confirmed, or closed first.
- **Stopping the voice.** While a phrase is being said, the message area shows a stop sign. Tapping anywhere on the message, or pressing Escape on a keyboard, stops the voice. What was chosen stays selected.
- **Taking it back.** A caregiver can add a **Clear** button. It removes the message and stops the voice, so nothing is selected any more.

Otherwise the selection stays until another choice is selected. There is no timeout, and the board never asks for anything, praises, or counts.

## Folders, quick answers, and pages

All of this is optional. The original board has none of it.

![The folder Things to do is open on a phone, with twelve activities in English and Vietnamese. Music is selected. The quick answers are below, then Back, the name of the folder, and Clear.](images/screenshots/everyday-phone-folder.png){ width="260" }

- **Folders.** A choice can open a page with more choices, for example Food with rice, noodles, and fruit. A mark in the corner shows that it opens. A folder can also say its own phrase when it opens. While a folder is open, a sign shows its name, and a **Back** button leads to the page before.
- **Quick answers.** Up to four choices, such as Yes, No, Stop, and Help, that stay in the same place on every page.
- **More pages.** When a page holds more choices than a caregiver wants at once, or than the screen can show at a size that is easy to touch, **Previous** and **Next** turn to the others. The same number and arrangement of choices comes back every time.
- **Favorites** opens the choices marked as favorites. **Recent** opens the last choices made, most recent first. Its order does not change while it is open. A choice that gets other words leaves it, so it never shows something that was not said.

A touch that begins within 0.4 seconds of a page opening chooses nothing on it, so the second tap of a double tap never lands on whatever appeared there. Quick answers, which do not move, are the exception.

Going back opens the page before where it was left.

## Repeated taps

A second activation of the **same** choice within 600 milliseconds is ignored. It produces no new speech, haptic tap, or event. This absorbs accidental double taps. A **different** choice is always accepted at once, however quickly it follows the previous one.

A caregiver can turn this off or set a longer pause of one, two, or five seconds. See [Settings](settings.md#touch-and-timing).

The pause counts only time that has passed. A device clock that jumps backwards, for example after an automatic time correction, never blocks a choice. Leaving the board ends the pause, so the first tap after coming back is always accepted.

## Touching a choice

A choice is made when a finger is lifted from it. The finger may slide or tremble on the way, as long as it ends on the choice it began on. One that slides onto another choice chooses neither.

Every finger counts on its own. A palm that rests on the screen, or a thumb that holds the device by its edge, does not keep another finger from choosing. When it is lifted after something else was chosen, it chooses nothing itself.

## Holding to choose

A caregiver can require a short hold instead of a tap, of 0.3, 0.6, 1, or 2 seconds. The choice then fills from the bottom while the finger rests on it, and lifting the finger or sliding it off before it is full chooses nothing. A trembling finger does not interrupt the hold, nor does it scroll the page. Choices made with a screen reader, a keyboard, or a switch are not delayed.

## Speech behavior

- A new selection replaces any phrase that is still speaking. Phrases never queue up behind each other.
- A phrase that has not started yet when a newer selection arrives is discarded, so an old phrase is never spoken late.
- If the speech engine fails to interrupt the previous phrase, the new phrase is still spoken.
- Voices are set up on the first selection, not at startup. A language without a voice on the device is left out, and the phrase is said in the other language if there is one.
- On iPhone and iPad, speech uses the playback audio category. It stays audible with the silent switch on, and other audio is lowered briefly rather than stopped.

## Leaving the app

When CareBridge is hidden (for example, sent to the home screen, shown in the app switcher, or the device locks), or when settings are opened, any speech stops. Returning shows the same selection. The old phrase is not replayed or resumed.

Brief interruptions that do not hide the app, such as pulling down the notification shade, do not stop speech.

## Layout

<div class="cb-screens" markdown>

<figure markdown>
![The board on a phone in landscape with Help selected. The message sits in a panel to the left of the choices.](images/screenshots/phone-landscape-selected.png)
</figure>

<figure markdown>
![The board on a tablet in portrait with Rest selected](images/screenshots/tablet-portrait-selected.png)
</figure>

<figure markdown>
![The board on a tablet in landscape with Food selected](images/screenshots/tablet-landscape-selected.png)
</figure>

</div>

- **Message area.** It sits in a fixed band above the choices. On short landscape screens it moves to a panel beside them, leaving the height for the choices. Its size depends only on the screen, never on the phrase, so a long phrase shrinks rather than pushing the choices. Two languages are shown together where both are large enough to read, and otherwise the first alone. A caregiver can hide the message area; the selected choice is still marked.
- **Not an overlay.** The message is never a dialog or popup. The next choice can be tapped immediately.
- **Every choice at once.** Unless a caregiver sets a number, the page shows every choice, in the arrangement that makes them largest. Most phones have room for 12 to 18, fewer beside quick answers and other buttons, and a tablet for all 24 a page can hold. Where more would get too small to touch easily, they are divided over further pages.
- **A number of places.** With a fixed number of choices on a page, each choice keeps its place when others are added after it. With **Keep places**, hiding a choice leaves its place empty, so the others do not move either. A small screen shows fewer at a time rather than choices too small to touch. The size of the choices stays the same as well, except once: when the first further page is needed, they get a little smaller to make room for the buttons that turn pages.
- **Nothing below the edge.** Everything on a page is in sight. The board does not scroll, so no choice is hidden where only a swipe would find it, and nothing moves under a finger. Only a window much smaller than a phone, such as one that shares a phone's screen with another app, scrolls the board as a whole.
- **Orientation.** Portrait and landscape are both supported on phones and tablets.

## Settings button

The board has no editing controls. Its one way to settings is a round button at the end of the message area, away from the choices. It opens only after a deliberate **one-second hold**, during which a ring fills around it, so a tap or an ordinary long press does nothing and the communicator stays on the board. Where choices need a hold too, the button takes one second longer than they do, so that holding a choice never becomes a way into settings. A caregiver can also turn on a [code](settings.md#protect-settings). A large **Back to board** button, the back arrow, or the system back gesture returns to the board.

Edge gestures such as the Android back gesture or the iOS home indicator are not blocked. On Android, back leads out of an open folder before it leaves CareBridge. Caregivers who want to keep the app on screen during a session can use Android app pinning or iOS Guided Access.

## Keyboards and switches

Tab moves through the choices first, then the quick answers, the buttons, the settings button, and, while a phrase is being said, the message, where Enter or Space stops the voice. Elsewhere, Enter or Space chooses. A key or switch that is held down counts once. Escape stops the voice or, when nothing is being said, goes back one page. Holding Enter or Space on the settings button opens settings, after the same time as holding a finger on it. After a page opens, focus moves to its first choice.

## Communication events

Each accepted selection is recorded as an event with the choice, its phrase, and the time. Events exist only in memory for the running session. They are not displayed, saved, or sent anywhere, and they are lost when the app closes. See [Privacy](privacy.md#what-was-chosen).
