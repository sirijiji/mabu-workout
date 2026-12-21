# Mabu stance shadow — source and provenance

`mabu-stance.png` is a locally generated icon, not a stock or third-party asset.

- **Generator:** local ComfyUI 0.49.0, Z-Image Turbo
  (`z_image_turbo_bf16.safetensors`) with the Qwen3-4B text encoder
  (`qwen_3_4b.safetensors`, `lumina2`) and `ae.safetensors` VAE.
- **Sampler:** 1024 x 1024, 8 steps, CFG 1.0, `euler` / `simple`, shift 3.1,
  seed 12345, batch of 4. The third image of the batch was used.
- **Prompt:** "traditional Chinese ink painting silhouette of one martial
  artist holding a deep horse stance (mabu), front view, full body from head
  to toe, feet planted wide apart, knees bent deeply with thighs nearly
  horizontal, torso upright and centered, both fists held at the waist, loose
  traditional trousers and a simple tunic, a solid flat warm ivory silhouette
  on a pure black background, crisp clean edges, high contrast, minimal 2D
  graphic icon, no facial features, generous black margin around the figure,
  centered, no text, no letters, no props, no weapons, no furniture, no ground
  line, no cast shadow, no gradients, no 3D"
- **Negative:** text, watermark, signature, letters, numbers, multiple people,
  crowd, color, gradient, background scenery, furniture, weapon, sword,
  cropped head, cropped feet, extra limbs, blurry edges, 3D render, glossy,
  photorealistic.
- **Post-processing:** the cream figure is cut out by luminance into an alpha
  mask, recoloured to the app's paper tone `#F2EADA`, cropped to a square with
  the same framing as the launcher icon, and exported as a 512 x 512 RGBA PNG
  (about 20 kB). The 512 px export takes its alpha from the 1024 px mono master
  so the splash seal no longer upscales on high-density phones.

In the app the PNG appears as a dimmed 72 px countdown cue, then as a full 96 px
muted shadow stacked above or set beside the running hold ring. It also fills
the cinnabar seal frame on Train, Splash and empty History, replacing the former
馬步 hanzi mark.

The same generated silhouette replaces the Chinese character in every Android
system icon: `assets/icon/mabu.png` and `mabu_fg.png` place a paper cutout
inside the cinnabar seal square on ink, `mabu_mono.png` is the white Android 13
themed layer, and `android/app/src/main/res/drawable-*/ic_stat_mabu.png` are
white notification masks. This note lives outside `assets/` so it is not
bundled in the APK.
