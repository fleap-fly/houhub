/**
 * HouHub's own composer floor, kept out of `composer-sizing.ts`.
 *
 * Upstream moved the box onto `ComposerFrame`, which eases to its grid's
 * height, so it states a ceiling on the editor (`COMPOSER_EDITOR_MAX_HEIGHT`)
 * and no floor at all — and 0.57.0 deleted `COMPOSER_SIZING` along with
 * `composerBoxMinHeight` / `composerEditableMinHeight`.
 *
 * The fork's composer is not on `ComposerFrame`. It still rests on an explicit
 * floor, and stating both halves of one number is what keeps the layout off
 * free-space distribution (#746), so the two helpers live on here. They are in
 * their own file so a sync that rewrites `composer-sizing.ts` cannot take them
 * away again.
 */

/** Active and historical conversations. */
const COMPACT = { box: "min-h-24", editable: "min-h-[3.375rem]" } as const
/** The welcome (new-conversation) input, which sits in a roomy empty state. */
const TALL = { box: "min-h-30", editable: "min-h-[4.875rem]" } as const

/** The box's floor. */
export function composerBoxMinHeight(tall: boolean): string {
  return (tall ? TALL : COMPACT).box
}

/**
 * The editable area's floor.
 *
 * `hasStripAbove` is the thumbnail strip for image attachments. It stands the
 * floor down, because the floor only has to be stated while the box is actually
 * resting on it: with a strip above the editor the box already clears its floor
 * on content alone, so no free space is in play, and the editable area keeps
 * the natural height it has always had there.
 */
export function composerEditableMinHeight(
  tall: boolean,
  hasStripAbove: boolean
): string {
  if (hasStripAbove) return "min-h-0"
  return (tall ? TALL : COMPACT).editable
}
