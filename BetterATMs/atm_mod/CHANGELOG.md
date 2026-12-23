# Changelog

## 1.0.1 - 2026-12-22

- The camera is where the original ATM has it from the first visit. In 1.0.0 it
  was a little off until the original ATM had been used once.
- The Deposit page now says why nothing can be deposited: the bank account is
  full, there is no cash, or the account cannot be read. Before, the amount just
  stayed at $0.
- The mod is now one folder, `packages/atm_mod`. If the files of 1.0.0 are still
  there, VISE uses the new folder and leaves them out.

## 1.0.0 - 2026-12-22

First public release.

- New deposit and withdraw pages: pick a digit (1, 10, 100, 1K, 10K, 100K) and
  count the amount up or down by it.
- Shows what will be left in your bank or wallet before you confirm.
- Deposits start at the most you can deposit.
- Transactions page with the game's own list, names and pictures.
- Uses the game's own ATM prompt, walk-up, animation, sounds and closing page.
- Controller and keyboard support. Other controls are blocked while you are at the ATM.
- Page Down switches between Better ATMs and the original ATM.

### Known issues

- After about 8 seconds at the ATM the character plays the leaving animation
  early, behind the screen. The screen stays open and works; there is just no
  leaving animation when you close it.
