#!/usr/bin/env python3
"""
Replaces Frame 2 of assets/sprites/npcs.png (Ada) from the old chibi red-hooded mage
to a crisp, hand-crafted 56x56 mature 35yo slate-blue clerical auditor pixel sprite
matching her 64x64 pixel bust portrait (dark low bun, high-collared slate-blue coat
with brass clasp, official audit ledger & wax-sealed scroll).
"""
import os
import numpy as np
from PIL import Image

SPR_PATH = "/Users/li/Desktop/Game1-/assets/sprites/npcs.png"


def paint_ada_56():
    # Crisp 56x56 RGBA canvas, feet planted at y=54, centered at x=28
    canvas = np.zeros((56, 56, 4), dtype=np.uint8)

    # Palette matching Orin & Vael's soft warm-sepia HD-2D shading (never harsh pure black!)
    OUT  = (54, 40, 36, 255)      # warm dark umber outline matching Orin/Vael
    H_DK = (48, 36, 30, 255)      # espresso hair shadow
    H_MD = (74, 56, 46, 255)      # espresso hair mid
    H_LT = (108, 84, 68, 255)     # espresso hair highlight
    SK_S = (182, 134, 102, 255)   # skin shadow
    SK_M = (224, 180, 146, 255)   # skin mid
    SK_L = (242, 206, 174, 255)   # skin light
    EYE  = (44, 48, 60, 255)      # calm grey-dark eye
    EWHT = (236, 230, 218, 255)   # subtle sclera
    C_DK = (42, 60, 76, 255)      # slate-blue coat deep shadow
    C_MD = (64, 88, 108, 255)     # slate-blue coat mid
    C_LT = (92, 118, 138, 255)    # slate-blue coat highlight
    C_HI = (122, 148, 166, 255)   # slate-blue coat rim light
    BR_D = (146, 108, 50, 255)    # brass shadow
    BR_L = (218, 182, 104, 255)   # brass highlight
    L_DK = (68, 46, 34, 255)      # leather belt / boots / ledger cover shadow
    L_MD = (106, 74, 52, 255)     # leather mid
    P_LT = (234, 222, 194, 255)   # parchment pages / scroll
    P_SD = (188, 172, 142, 255)   # parchment shadow
    SEAL = (178, 56, 48, 255)     # official red wax seal

    def px(x, y, col):
        if 0 <= x < 56 and 0 <= y < 56:
            canvas[y, x] = col

    def rect(x0, y0, x1, y1, col):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                px(x, y, col)

    def ellipse(cx, cy, rx, ry, col):
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                    px(x, y, col)

    # 1. Dark leather boots planted firmly at y=50..53
    rect(23, 50, 26, 53, L_DK)
    rect(29, 50, 32, 53, L_DK)
    px(24, 51, L_MD); px(30, 51, L_MD)

    # 2. Long tailored slate-blue clerical auditor coat skirt (y=36..50)
    for y in range(36, 51):
        t = (y - 36) / 14.0
        half = int(round(5.0 + t * 2.5))
        for x in range(28 - half, 28 + half + 1):
            if x <= 28 - half + 1 or x >= 28 + half - 1:
                px(x, y, C_DK)
            elif x < 27:
                px(x, y, C_LT if (x % 2 == 0) else C_MD)
            elif x == 28:
                px(x, y, C_DK)
            else:
                px(x, y, C_MD)
    for x in range(21, 36):
        px(x, 50, C_DK)
        px(x, 49, C_LT if x % 2 == 0 else C_MD)

    # 3. Tailored upper torso & shoulders (y=27..36)
    for y in range(27, 37):
        half = 6 if y < 32 else 5
        for x in range(28 - half, 28 + half + 1):
            if x < 26:
                px(x, y, C_LT)
            elif x > 30:
                px(x, y, C_DK)
            else:
                px(x, y, C_MD)
    for x in range(22, 26):
        px(x, 27, C_HI)
    for x in range(30, 34):
        px(x, 27, C_LT)

    # High clerical collar + ornate brass clasp!
    rect(25, 25, 31, 27, C_DK)
    rect(26, 25, 30, 26, C_MD)
    px(27, 26, BR_L); px(28, 26, BR_L); px(29, 26, BR_D)
    px(28, 27, BR_D)
    for y in range(28, 36):
        px(28, y, C_DK)
    px(28, 30, BR_L); px(28, 33, BR_L)
    rect(23, 35, 33, 36, L_DK)
    px(27, 35, BR_L); px(28, 35, BR_L); px(29, 35, BR_D)

    # 4. Sleeves, hands, audit ledger & wax-sealed scroll
    rect(20, 28, 22, 37, C_MD)
    rect(20, 28, 21, 35, C_LT)
    px(21, 37, SK_M); px(22, 37, SK_L); px(21, 38, SK_S)
    rect(33, 28, 35, 37, C_DK)
    rect(34, 28, 35, 34, C_MD)
    px(33, 37, SK_M); px(34, 37, SK_S)

    # Audit Ledger Book held at waist-left
    rect(17, 33, 23, 40, L_DK)
    rect(18, 34, 22, 39, L_MD)
    rect(19, 34, 22, 35, P_LT)
    px(22, 36, P_SD); px(22, 37, P_SD); px(22, 38, P_SD)
    px(20, 37, SEAL); px(21, 37, SEAL)

    # Rolled official parchment scroll in right hand
    rect(33, 36, 37, 38, P_LT)
    rect(33, 38, 37, 38, P_SD)
    px(35, 37, SEAL)

    # 5. Neck & Mature 35yo Face (exact Vael head scale: 11px wide x 12px tall, sleek!)
    rect(27, 23, 29, 25, SK_S)
    px(28, 24, SK_M)

    ellipse(28.0, 18.8, 5.2, 5.8, SK_M)
    ellipse(26.8, 18.2, 3.0, 3.6, SK_L)
    for y in range(18, 24):
        px(32, y, SK_S)
    px(31, 22, SK_S); px(31, 23, SK_S); px(28, 24, SK_S); px(29, 24, SK_S)
    # Clean mature brows & composed eyes
    px(24, 17, H_DK); px(25, 17, H_DK); px(26, 17, H_MD)
    px(29, 17, H_MD); px(30, 17, H_DK); px(31, 17, H_DK)
    px(25, 19, EWHT); px(26, 19, EYE)
    px(29, 19, EYE); px(30, 19, EWHT)
    px(28, 20, SK_S)
    px(27, 22, (168, 114, 96, 255)); px(28, 22, (168, 114, 96, 255))

    # 6. Sleek, close-fitting parted espresso hair + tidy small low bun behind viewer-left ear!
    ellipse(21.4, 21.0, 1.8, 1.8, H_DK)
    px(21, 20, H_MD); px(22, 20, H_LT)
    # Sleek thin hair cap closely hugging crown (y=12..15, NOT a bulky helmet!)
    for x in range(24, 33):
        px(x, 12, H_DK)
    for x in range(23, 34):
        px(x, 13, H_MD)
    for x in range(25, 31):
        px(x, 13, H_LT)
    for x in range(23, 34):
        if x not in (27, 28):
            px(x, 14, H_MD)
    px(27, 14, H_DK); px(28, 14, H_LT)  # crisp center-left hair part
    # Slim temple locks framing cheekbones cleanly
    px(23, 15, H_MD); px(22, 16, H_MD); px(22, 17, H_DK); px(22, 18, H_DK); px(23, 19, H_DK)
    px(33, 15, H_DK); px(33, 16, H_DK); px(33, 17, H_DK); px(32, 18, H_DK)

    # 7. Crisp 1px dark sepia pixel outline around entire silhouette (matching Vael & Orin!)
    alpha = canvas[:, :, 3] > 0
    outlined = canvas.copy()
    for y in range(56):
        for x in range(56):
            if not alpha[y, x]:
                for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                    if 0 <= ny < 56 and 0 <= nx < 56 and alpha[ny, nx]:
                        outlined[y, x] = OUT
                        break
    return Image.fromarray(outlined)


def main():
    sheet = Image.open(SPR_PATH).convert("RGBA")
    ada_56 = paint_ada_56()
    # Replace Frame 2 (x = 112..168) cleanly!
    sheet.paste(ada_56, (112, 0))
    sheet.save(SPR_PATH)
    # Also save 4x zoomed preview for visual QA
    sheet.resize((sheet.width * 4, sheet.height * 4), Image.Resampling.NEAREST).save(
        "/Users/li/Desktop/Game1-/docs/preview_npcs_sheet.png"
    )
    print("Replaced Ada sprite (npcs.png frame 2) with 35yo slate-blue clerical auditor!")


if __name__ == "__main__":
    main()
