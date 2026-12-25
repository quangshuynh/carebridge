# Customizing boards

Caregivers can change everything a board shows and says: words, pictures, voices, order, and how many choices there are. Everything happens in settings, on the device, with no account or network connection.

The communicator's board has no editing controls. If it is possible, decide together with the person who will use it.

## Finding your way

Hold the settings button on the board until the ring around it is full, then choose:

- **Edit choices** for the choices of the board in use,
- **Board layout** for how many are on one page and which buttons the board has, or
- **Boards** to add, rename, copy, or change to another board.

**Try the board** opens a board exactly as the communicator would have it. What is chosen there is not remembered.

## Choices

**Edit choices** lists every choice in its order on the board, including hidden ones. Choosing one opens its own page.

| To do this | Use |
| --- | --- |
| Add your own | **Add a choice** |
| Add ones CareBridge knows, in both languages | **Add a ready-made choice**. Mark as many as you like in nine topics, and add them together. |
| Change words, phrase, picture, color, or recording | **Change words or picture** |
| Change the order | **Move earlier**, **Move later** |
| Put it in a folder or among the quick answers | **Move to another place** |
| Take it off the board but keep it | **Hide from board** |
| Remove it | **Delete** |

New choices go at the end. The others keep their place if a number is set under [Board layout](#layout). Otherwise all choices are laid out again, as large as they fit.

### Words

The label is what the choice shows, and the phrase is what CareBridge says. They are independent: a choice can show <span lang="vi">"Banh"</span> and say <span lang="vi">"Con muốn chơi banh."</span> With two languages on the board, each has its own label and phrase.

![The page for changing a choice: the choice as it will look, then for each language the words on the button, what CareBridge says, and buttons to hear it or to record a familiar voice](images/screenshots/settings-choice.png){ width="260" }

**Hear it** says exactly what is typed at that moment, with the voice and speed of the board. Nothing is said unless it is pressed, nothing is saved by it, and nothing on the board changes.

### Pictures

A choice has one of these:

- a **drawn picture**, one of 70 that come with CareBridge,
- a **photograph**, taken with the camera or picked from the device, filling the space or shown whole,
- one **emoji or letter**, or
- **no picture**, only its words, shown larger.

A photograph of the actual cup, car, or person is often clearer than a drawing, but that differs between people. See [Privacy](privacy.md#photographs-and-recordings) for what CareBridge keeps of a photograph.

An Android device that is short of memory may close CareBridge while its camera is open. CareBridge then starts on the board, without the photograph and without words that were not saved yet. If that happens, take photographs with the camera app of the device first, and then use **Choose a photo**.

### Recorded voices

Under each phrase, **Record a familiar voice** records it, for at most 15 seconds. The recording is then played instead of the voice of the device. It can be heard, recorded again, or removed at any time. See [English and Vietnamese](languages.md#recorded-familiar-voices).

### Folders

**Folder: opens more choices** turns a choice into a folder. Choosing it then opens a page with the choices inside. **Also says its phrase** decides whether it also speaks, for example "I am hungry." before showing what there is to eat. Folders can be up to three deep.

Everything important should be reachable without opening a folder. That is what quick answers are for.

### Quick answers

Up to four choices that stay in the same place on every page. Yes, no, stop, and help are a good start, because refusing and stopping should never take a search. They are under **Quick answers** on the first page of **Edit choices**.

### Favorites

The switch **Favorite** also puts a choice on the favorites page. Its place on the board does not change. The page opens with a button that is turned on under **Board layout**.

## Layout

**Board layout** belongs to one board.

- **Choices on one page.** **All at once** shows every choice, as large as they fit. With a number, every choice keeps its place when others are added after it. Either way, choices that do not fit go to further pages. When a board gets its first further page, all choices become a little smaller, once, to make room for the buttons that turn pages.
- **Keep places.** A hidden choice leaves its place empty instead of moving the others up.
- **Buttons on the board.** **Favorites**, **Recent**, and **Clear**, which takes the message back. All are off at first.

For someone who finds choices by where they are, set a number, turn on **Keep places**, and add new choices at the end.

## Several boards

A board is a complete set of choices with its own languages and layout. Up to 12 can be kept, for example one for home and one for school. Exactly one is in use, and it changes only in settings, with **Use this board**.

**Add a board** offers a start:

| Start | What is on it |
| --- | --- |
| Original choices | The six choices CareBridge starts with. |
| Everyday | Quick answers, words used often, and folders such as food, things to do, and feelings. |
| Four large choices | More, Finished, Help, and Stop. |
| Yes and no | Two choices, as large as the screen allows. |
| Empty board | Nothing yet. |

It takes the languages of the board in use and does not replace it until you say so. **Make a copy** is a safe way to try a larger change.

## Going back

- **Undo** and **Redo** are at the bottom of every page that changes boards, in the same place all the time. They cover the last 50 changes since CareBridge was opened, on whichever page they were made, also deleting. An import is undone as one step, boards and settings together.
- **Earlier versions** keeps the boards as they were before the first change of each visit to settings, and before boards were imported, brought back, or started over. The last 20 are kept. Bringing one back asks first and can itself be undone.
- **Restore original six choices** on the page of a board, and **Start over** in settings, bring back what CareBridge came with.
- A [backup file](backup.md) is the only copy that survives a lost or broken device.

## How changes are saved

Each change is saved to the device first and shown only once saved. If saving fails, a message says so and nothing changes, on screen or in storage. A change requested while another is still saving is ignored.

All boards are saved together as one file, so a force-close or power loss leaves either the previous boards or the new ones, never part of each.

## What stays the same

Every choice has a permanent id. Editing, hiding, or moving it never changes that, and never changes the others.

The message on the board shows only what was actually communicated. If the selected choice's words, phrase, or picture change, or it is hidden, the message is cleared rather than showing words that were never spoken. Moving a choice does not clear it.

With nothing changed, the board shows the original six choices, and nothing is written to the device. A board from an earlier version of CareBridge is taken over as it was, with the same choices, words, pictures, order, and hidden choices.

If the saved boards are damaged, CareBridge opens the newest earlier version it can read, or the original six choices, and says so on the first page of settings and under **Edit choices**. A copy of the damaged file is kept aside.

## Limits

| | At most |
| --- | --- |
| Choices in one place, hidden ones included | 24 |
| Choices on one board, in all its folders | 200 |
| Quick answers | 4 |
| Folders inside each other | 3 |
| Boards | 12 |
| Characters in a label | 24 |
| Characters in a phrase | 150 |

Typed text is trimmed, and line breaks or repeated spaces become single spaces. Blank words, blank phrases, and control characters are refused with a message beside the field. Leaving a form with unsaved changes asks first.

## Pictures and colors

The drawn pictures are Material Symbols bundled with the app (Apache 2.0), in six groups: food, home, outside, play, people, and signs. Screen readers announce each by what it shows, in the language of settings. Emoji are drawn by the device, so they look different on different devices.

Colors are orange, blue, green, red, purple, gray, yellow, pink, teal, and white. Each is light enough that text and drawings on it reach a contrast ratio of 7:1. Color names are shown under each swatch, and the selected one has a check mark, so color is never the only cue.

## Accessibility of the editor

- Every control is at least 56 points tall. The main buttons are at least 72 points tall, and picture and color options at least 72 points square.
- Rows are announced as one sentence: the label, the phrase, whether the choice is shown, and its position.
- Reordering uses ordinary buttons, so it works with TalkBack, VoiceOver, keyboards, and switch access. The buttons stay in place, so repeated presses never land on a different control, and focus is not lost while a change saves.
- A page or a question takes touches only 0.6 seconds after it came up, so the second tap of a double tap never answers a question or changes something nobody has seen yet. Screen readers, keyboards, and switches do not wait.
- Results appear in a bar at the bottom of the page and are announced by screen readers. The bar is there from the start and keeps its height, so it never comes up over the button that was just pressed.
- Pages honor text size up to twice the default, high contrast, a dark background, and reduced motion.
