# UI Best Practices

This app is mobile-first. Every new screen should feel like a focused native flow, not a compressed desktop layout.

## Native Feel

- Prefer iPhone app structure over web-page structure: top bar, large title, grouped list, bottom tab bar.
- Keep each screen inside one mobile shell width and make transitions feel like moving between app screens, not opening separate pages.
- Use compact grouped surfaces and inset rows instead of large floating marketing cards.
- Favor system-like typography and spacing rhythm over decorative web typography inside the authenticated app.

## Interaction

- Make the main card surface tappable when the action is obvious. Avoid adding a separate `Open` button for the same destination.
- Keep one primary action per surface. Secondary actions should read like lightweight chips or text pills.
- Hide create forms behind a clear trigger such as a `+` button when the form is not the main task on the screen.
- Prefer bottom sheets or compact dialogs for short creation and rename flows on mobile.

## Visual Hierarchy

- Use one title size and one button size family per screen. Do not mix large and small call-to-action buttons in the same card.
- Reserve warm gold for the main action. Use a contrasting cool tone for tags such as `Default` so status is not confused with an action.
- Keep helper text muted, but never below comfortable contrast on dark surfaces.
- Use tags for stable state and buttons for changeable actions.
- Never place long explanatory paragraphs under inputs. Use a short inline hint such as `18/18`, `Available`, `Required`, or `No account`.
- Keep labels and menu items short. If text wraps into a sentence, the UI copy is too long.

## Form Rules

- Prefer inline async validation for unique names, account lookup, and required fields.
- Show one compact status line per field instead of separate explanation blocks.
- Put technical detail in server errors, not in the resting UI.
- Use placeholders as examples, not as documentation.

## Ledger Patterns

- Default personal ledger name should start as `Default Ledger`.
- Ledger names must be unique per owner.
- On the ledger picker, tapping a ledger card should switch to it immediately.
- `Set default` should be a secondary action, not a competing primary button.
- Rename is available to the ledger owner only.

## Review Checklist

- Buttons on the same screen share the same typography and vertical rhythm.
- Inputs, placeholder text, and autofill states are readable on dark backgrounds.
- Cards do not require both tap-to-open and an `Open` button.
- Tags, labels, and helper copy remain readable on iPhone-sized screens.
- No form has a long paragraph beneath the input in its default state.
