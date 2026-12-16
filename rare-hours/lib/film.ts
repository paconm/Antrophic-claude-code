// The home page film. Seven scenes, 140 frames, one caption each (two lines at most).
// To swap in the real shoot: export it to public/film/m (720x1280) and public/film/d (1600x900) as
// 001.webp ... 140.webp and keep the frame ranges below in step with the edit.
export const FILM_FRAMES = 140;
export const SCENES = [
  { name: "Sealed bag", from: 1, to: 18, caption: ["One piece.", "One time."] },
  { name: "Bag opens", from: 19, to: 40, caption: ["Opened by us", "before it reaches you."] },
  { name: "Jacket front", from: 41, to: 58, caption: ["Checked by hand,", "seam by seam."] },
  { name: "Slow turn", from: 59, to: 94, caption: ["Every side,", "as it is."] },
  { name: "Label close-up", from: 95, to: 110, caption: ["Label checked.", "Code verified."] },
  { name: "Badge close-up", from: 111, to: 124, caption: ["The details", "hold up."] },
  { name: "Worn", from: 125, to: 140, caption: ["Then it's yours.", "Only yours."] },
];
