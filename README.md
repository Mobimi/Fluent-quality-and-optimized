<img src="Assets/logodark.png#gh-dark-mode-only" alt="fluent">
<img src="Assets/logolight.png#gh-light-mode-only" alt="fluent">

## ⚡ Features (Optimized Fork of Fluent 1.1.0)

- **100% Fluent 1.1.0 API Compatible** — drop-in replacement for existing scripts, `SaveManager`, and `InterfaceManager`.
- **Ultra-Low CPU & RAM:**
  - $O(1)$ Theme registration & `OverrideTag` (eliminates $O(N^2)$ startup & toggle-flip spikes).
  - Centralized single `RenderStepped` loop for all `Flipper` animations (0 connections when idle) + in-place state reuse.
  - Deterministic memory cleanup (`Creator.CleanUp`) for Notifications, Dialogs, Colorpickers, and destroyed elements.
  - **Shared Pooled Dropdown Popup** (1 popup container + reusable row pool across the entire UI) with opt-in **`Searchable = true`** live search bar.
  - **Separate `NotificationGUI`** + instant **`GUI.Enabled` Minimize** (~0.01ms toggle, zero layout stutter, notifications stay visible while minimized).
  - **Optional `TabAnimation = false`** for instant 0ms tab switching with zero `CanvasGroup` render-target overhead on mobile/low-end devices.
  - **Optional `MinimizeNotif = false`** to suppress the default first-minimize keybind toast.
  - **Executor-Friendly `gethui()` Priority** with automatic fallback to `CoreGui` / `PlayerGui`, and zero `CurrentCamera` footprint when `Acrylic = false`.
  - **`safeenv`-Preserving Bundler** (no `getfenv`/`setfenv`/`newproxy` in `dist/main.lua`, keeping 100% Luau VM fastcalls enabled) + compact numeric icon proxy (`Icons.lua`) + stripped `.spec.lua` test files.

See [OPTIMIZATION_REPORT.md](OPTIMIZATION_REPORT.md) for full Before vs After benchmarks.
<br/>

## 🔌 Installation

Load from GitHub Releases (recommended):

```lua
local Fluent = loadstring(game:HttpGet("https://github.com/Mobimi/Fluent-quality-and-optimized/releases/latest/download/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/Mobimi/Fluent-quality-and-optimized/main/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/Mobimi/Fluent-quality-and-optimized/main/Addons/InterfaceManager.lua"))()
```

Or load directly from the `main` branch:

```lua
local Fluent = loadstring(game:HttpGet("https://raw.githubusercontent.com/Mobimi/Fluent-quality-and-optimized/main/dist/main.lua"))()
```
<br/>

## 🛠️ New Optional Config Flags

```lua
local Window = Fluent:CreateWindow({
    Title = "Fluent " .. Fluent.Version,
    SubTitle = "Optimized",
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 460),
    Acrylic = false,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.LeftControl,
    TabAnimation = false,   -- Optional (default: true). Disable CanvasGroup fade for 0ms tab switches
    MinimizeNotif = false,  -- Optional (default: true). Suppress the first-minimize keybind notification
})

-- Opt-in Searchable Dropdown (shares the single pooled popup)
local Dropdown = Tab:AddDropdown("ItemSelect", {
    Title = "Select Item",
    Values = { "Sword", "Bow", "Staff", "Shield" },
    Default = "Sword",
    Searchable = true,
    SearchPlaceholder = "Search items...",
})
```
<br/>

## 📜 Usage

[Example Script](https://github.com/Mobimi/Fluent-quality-and-optimized/blob/main/Example.lua)
<br/>

## Credits

- [dawid-scripts/Fluent](https://github.com/dawid-scripts/Fluent) - Original Fluent Interface Suite
- [richie0866/remote-spy](https://github.com/richie0866/remote-spy) - Assets for the UI, some of the code
- [violin-suzutsuki/LinoriaLib](https://github.com/violin-suzutsuki/LinoriaLib) - Code for most of the elements, save manager
- [7kayoh/Acrylic](https://github.com/7kayoh/Acrylic) - Porting richie0866's acrylic module to lua
- [Latte Softworks & Kotera](https://discord.gg/rMMByr4qas) - Bundler
