# AgriVision360 — Stage 7 lean Admin portal package

## Use in Codex

1. Extract this ZIP into a documentation/reference folder in the existing project (for example `docs/stage-7/lean-admin/`). Do not overwrite prior project code or earlier records.
2. Give Codex the complete `Stage7_Codex_Prompt.md`. This is the only Stage 7 master prompt needed. The owner confirms Stage 6 complete. Read section 12; submitting the prompt accepts its proposed lean policy choices unless conflicting approved local requirements exist.
3. Point Codex to `Mockup_Index.md` and `mockups/`. Load only the relevant references for the current increment; avoid injecting all 101 images into every prompt. Open `Gallery.html` locally after extraction to browse the complete pack. `Core_Layouts_Preview.png` is a contact sheet for quick orientation.
4. Follow the prompt's end-to-end tests and definition of done. All screenshots are STATIC VISUAL REFERENCES ONLY, not actual implemented UI or data. No hardcoded values, fake controls, unreviewed publications or new business rules from the graphics.

## Contents

- Stage7_Codex_Prompt.md: standalone implementation requirements
- Mockup_Index.md: original screen traceability and exact image filenames
- Gallery.html: offline visual index
- Core_Layouts_Preview.png: nine core layout preview
- mockups/desktop, dialogs, states, responsive, rtl: 101 PNGs
- source/: static HTML/CSS/Python generator, machine-readable manifest and browser render checks (optional reference; NOT production code, no bundled fonts)
- Consistency_Report.md: actual design artifact QA and scope decisions

The main Flutter application remains the primary product. Admin portal uses existing Blade/Bootstrap and Laravel/MySQL; do not build Stage 8 or independently repeat earlier-stage work.
