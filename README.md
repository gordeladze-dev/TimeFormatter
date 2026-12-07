# TimeFormatter

A `--!strict` optimized Luau utility module for converting elapsed durations into human-readable formatted strings, handling unit conversions, and building live timers in Roblox.

## Features

* **Strict Typing & Autocomplete:** Exports `Format`, `Name`, and `Identifier` types for full `--!strict` type checking.
* **Immutable & Precomputed:** Constants and lookup tables are precomputed at load time and locked with `table.freeze()`.
* **Smart Unit Breakdown:** Automatically carries remaining time into smaller units when intermediate units are omitted, while keeping the largest unit in the format string unwrapped.
* **Rollover-Safe Rounding:** Rounds fractional seconds before splitting units so values like `59.9996s` cleanly roll over to `00:01:00.00`.
* **Negative Durations:** Accurately formats negative elapsed times.

---

## Supported Units

| Name (`Name`) | Format Code (`Format`) | Duration in Seconds |
| :--- | :--- | :--- |
| `FractionalSeconds` | `%f` | Sub-second remainder (`0` to `< 1`) |
| `Seconds` | `%s` | `1` |
| `Minutes` | `%m` | `60` |
| `Hours` | `%h` | `3,600` |
| `Days` | `%D` | `86,400` |
| `Weeks` | `%W` | `604,800` |
| `Months` | `%M` | `2,629,746` (`1/12` of a Gregorian year) |
| `Years` | `%Y` | `31,556,952` (`365.2425` days) |

> **Width & Precision:** Prefix any format code with a number (e.g., `%2m`, `%3f`) to set minimum zero-padding for whole units (up to `99` digits) or fixed decimal places for `%f` (up to `12` digits). Omitting precision on `%f` trims trailing zeros.

---

## Usage Examples

```lua
--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TimeFormatter = require(ReplicatedStorage:WaitForChild("TimeFormatter"))

-- BASIC FORMATTING

print(TimeFormatter.FormatTime(125, "Seconds", "%m:%2s"))
--> 2:05

print(TimeFormatter.FormatTime(3725.5, "Seconds", "%2h:%2m:%2s.%2f"))
--> 01:02:05.50

print(TimeFormatter.FormatTime(90, "Minutes", "%h hours %m minutes"))
--> 1 hours 30 minutes

print(TimeFormatter.FormatTime(200000, "Seconds", "%Dd %hh %mm"))
--> 2d 7h 33m

-- Short format codes work as the input unit too
print(TimeFormatter.FormatTime(45, "%s", "%m:%2s"))
--> 0:45

-- LARGEST UNIT SHOWN DOESN'T WRAP

-- No %h in the format, so minutes keep counting past 59
print(TimeFormatter.FormatTime(150, "Minutes", "%m:%2s"))
--> 150:00

-- FRACTIONS AND ROUNDING

-- No precision on %f: up to 12 digits, trailing zeros trimmed
print(TimeFormatter.FormatTime(12.25, "Seconds", "%s.%f"))
--> 12.25

-- Rounding carries into the seconds and minutes
print(TimeFormatter.FormatTime(59.9996, "Seconds", "%2h:%2m:%2s.%2f"))
--> 00:01:00.00

-- NEGATIVE TIMES

print(TimeFormatter.FormatTime(-65, "Seconds", "%m:%2s"))
--> -1:05

-- CONVERSIONS AND LOOKUPS

print(TimeFormatter.ConvertToUnit(2, "Hours", "Minutes"))
--> 120

print(TimeFormatter.ConvertToUnit(1.75, "Minutes", "Seconds"))
--> 105

print(TimeFormatter.IdentifierToFormat("Weeks"))
--> %W

print(TimeFormatter.GetNextLargestUnit("Hours"))
--> %D

print(TimeFormatter.GetNextLargestUnit("Years"))
--> nil

-- INVALID INPUT

local ok, err = pcall(function()
	return TimeFormatter.FormatTime(10, "Fortnights" :: any, "%s")
end)
print(ok, err)
--> false  ...: "Fortnights" is not a valid Identifier.

-- LIVE STOPWATCH

-- Prints a running stopwatch every half second for 3 seconds
local start = os.clock()

while os.clock() - start < 3 do
	print(TimeFormatter.FormatTime(os.clock() - start, "Seconds", "%2m:%2s.%2f"))
	task.wait(0.5)
end
--> 00:00.00
--> 00:00.50  (roughly, depends on frame timing)
--> ...
```

---

## API Reference

* `TimeFormatter.FormatTime(elapsed: number, elapsed_unit: Identifier, formatter: string?): string`  
  Formats `elapsed` time according to `formatter` (defaults to `"%2h:%2m:%2s.%2f"` if omitted).
* `TimeFormatter.ConvertToUnit(elapsed: number, current_unit: Identifier, new_unit: Identifier): number`  
  Converts a numeric duration from `current_unit` to `new_unit`. Returns the sub-second remainder when converting to `"%f"` / `"FractionalSeconds"`.
* `TimeFormatter.IdentifierToFormat(identifier: Identifier): Format`  
  Normalizes either a unit name or format code into its `Format` code (e.g., `"Minutes"` -> `"%m"`).
* `TimeFormatter.GetNextLargestUnit(unit: Identifier): Format?`  
  Returns the next largest `Format` unit in order, or `nil` if `unit` is `"Years"` / `"%Y"`.