# MediBook Brand & UI Design System

This document outlines the visual identity, color architecture, typography, and iconography derived from the **MediBook** brand mark. The design system balances medical authority and trust with modern digital accessibility and vitality.

---

## 1. Brand Essence & Aesthetic Direction
* **Keywords:** Trustworthy, Vital, Accessible, Modern, Clinical-yet-Warm.
* **Visual Metaphor:** Combines a **location pin** (representing booking, accessibility, and local healthcare discovery) with an **electrocardiogram (ECG) pulse** (representing health, vitality, and medical precision).
* **Surface Philosophy:** Clean, high-key off-white surfaces that evoke clinical hygiene and clarity, paired with vibrant, layered translucent gradients.

---

## 2. Color System

### Primary Brand Palette
| Token Name | Hex Code | RGB | Usage |
| :--- | :--- | :--- | :--- |
| `--color-brand-navy` | `#0E1A5C` | `rgb(14, 26, 92)` | Primary wordmark ("Medi"), primary headings, high-contrast UI anchors. |
| `--color-brand-teal` | `#16A38A` | `rgb(22, 163, 138)` | Secondary wordmark ("Book"), active states, primary CTAs. |
| `--color-brand-azure` | `#055AC8` | `rgb(5, 90, 200)` | Gradient base, interactive links, trust badges. |
| `--color-brand-lime` | `#74D66B` | `rgb(116, 214, 107)` | Gradient highlight, positive health indicators, success states. |

### Neutral & Surface Palette
| Token Name | Hex Code | RGB | Usage |
| :--- | :--- | :--- | :--- |
| `--color-surface-canvas` | `#F6F7F8` | `rgb(246, 247, 248)` | Primary background canvas (soft off-white). |
| `--color-surface-pure` | `#FFFFFF` | `rgb(255, 255, 255)` | Iconography strokes (ECG pulse), elevated cards. |
| `--color-text-muted` | `#5A657D` | `rgb(90, 101, 125)` | Secondary body copy, metadata, inactive icons. |
| `--color-border-subtle` | `#E2E6EC` | `rgb(226, 230, 236)` | Card dividers, input borders. |

### Brand Gradients
The icon mark utilizes overlapping translucent shapes to create depth and organic movement.
* **Primary Pin Gradient:** `linear-gradient(135deg, #055AC8 0%, #16A38A 55%, #74D66B 100%)`
* **Overlay Accent:** Soft radial highlights at `15%`–`25%` opacity (`#FFFFFF` at top-center, `#093B9C` at bottom-left) to simulate layered glass/overlapping geometric curves.

---

## 3. Typography

The wordmark relies on a clean, geometric sans-serif structure with deliberate weight contrast to separate the two root words without needing a space.

### Font Family Recommendation
* **Primary Typeface:** `Montserrat`, `Plus Jakarta Sans`, or `Poppins` (Geometric Sans-Serif).
* **Fallback Stack:** `-apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif`

### Type Scale & Hierarchy
| Role | Weight | Case | Tracking | Color Token |
| :--- | :--- | :--- | :--- | :--- |
| **Wordmark Part 1 ("Medi")** | Bold (`700`) | Title Case | `-0.02em` | `--color-brand-navy` |
| **Wordmark Part 2 ("Book")** | Regular (`400`) | Title Case | `-0.01em` | `--color-brand-teal` |
| **H1 / Page Title** | Bold (`700`) | Sentence | `-0.02em` | `--color-brand-navy` |
| **H2 / Section Header** | SemiBold (`600`) | Sentence | `-0.01em` | `--color-brand-navy` |
| **Body Copy** | Regular (`400`) | Sentence | `0em` | `#2D3748` |
| **Button / CTA** | SemiBold (`600`) | Title Case | `+0.01em` | `--color-surface-pure` |

---

## 4. Iconography & Graphic Elements

### Logo Mark Construction
1. **Container Shape:** Classic teardrop/map-pin silhouette with a smooth top arc (`border-radius: 50% 50% 50% 0` rotated `-45deg` with slightly softened bottom vertex).
2. **Internal Geometry:** Subtle overlapping curved paths inside the pin create a sense of dynamic flow and multi-dimensional care.
3. **ECG Waveform:** 
   * **Stroke Color:** Pure White (`#FFFFFF`).
   * **Stroke Caps & Joins:** Rounded (`stroke-linecap: round`, `stroke-linejoin: round`).
   * **Stylistic Detail:** The horizontal baseline enters cleanly from the left edge, spikes into a sharp 5-point pulse, and features a deliberate **broken-line gap** before exiting the right edge—adding visual rhythm and modern minimalism.
   * **Elevation:** Subtle drop shadow (`0px 2px 4px rgba(14, 26, 92, 0.25)`) separating the white pulse from the gradient background.

### UI Icon Guidelines
* **Style:** Outlined with `2px` stroke weight and rounded terminals to match the ECG line.
* **Corner Radius:** `12px` for cards, `8px` for buttons and inputs, `9999px` (pill) for tags and badges.

---

## 5. CSS Variables Snippet (Ready for Implementation)

```css
:root {
  /* Brand Colors */
  --mb-navy: #0E1A5C;
  --mb-teal: #16A38A;
  --mb-azure: #055AC8;
  --mb-lime: #74D66B;

  /* Neutrals */
  --mb-bg-canvas: #F6F7F8;
  --mb-white: #FFFFFF;
  --mb-text-body: #2D3748;
  --mb-text-muted: #5A657D;

  /* Gradients & Shadows */
  --mb-gradient-primary: linear-gradient(135deg, #055AC8 0%, #16A38A 55%, #74D66B 100%);
  --mb-shadow-pulse: 0 2px 4px rgba(14, 26, 92, 0.25);
  --mb-shadow-card: 0 8px 24px rgba(14, 26, 92, 0.06);

  /* Typography */
  --mb-font-sans: 'Plus Jakarta Sans', 'Montserrat', sans-serif;
}
```