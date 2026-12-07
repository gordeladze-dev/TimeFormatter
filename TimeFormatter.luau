--!strict
--!optimize 2

--[[

Time Formatter
Converts elapsed time to human-readable formatted strings, among other time-related functions.

Author: @Gorde1adz3
Coauthor: @xerseer (helped suggest refactoring ideas, provided code samples)

Date: 7th December, 2026
Version: 2.0.0

]]

-- CONFIGURATION

const SECONDS_IN_YEAR = 31_556_952 -- 365.2425 days (leap years average out)

const SECONDS_IN_UNIT = table.freeze({
	["%f"] = 1,
	["%s"] = 1,
	["%m"] = 60,
	["%h"] = 60 * 60,
	["%D"] = 60 * 60 * 24,
	["%W"] = 60 * 60 * 24 * 7,
	["%M"] = SECONDS_IN_YEAR / 12,
	["%Y"] = SECONDS_IN_YEAR
})

const NAMES_TO_FORMATS = table.freeze({
	["FractionalSeconds"] = "%f",
	["Seconds"] = "%s",
	["Minutes"] = "%m",
	["Hours"] = "%h",
	["Days"] = "%D",
	["Weeks"] = "%W",
	["Months"] = "%M",
	["Years"] = "%Y"
})

const UNIT_ORDER = table.freeze({"%f", "%s", "%m", "%h", "%D", "%W", "%M", "%Y"}) :: {read Format}

const MAX_FRACTION_DIGITS = 12 -- safe up to ~2.5 hours, change if needed
const MAX_WIDTH = 99 -- max width of string.format(), errors beyond 99

-- CONSTANTS

const NEXT_UNIT = (function(): {read [Format]: Format}
	local map = {}

	for i = 1, #UNIT_ORDER - 1 do
		map[UNIT_ORDER[i]] = UNIT_ORDER[i + 1]
	end

	return table.freeze(map)
end)()

const FORMAT_PATTERN = (function(): string
	local letters = table.create(#UNIT_ORDER)

	for i, format in UNIT_ORDER do
		letters[i] = string.sub(format, 2, 2)
	end

	return `%%(%d*)([{table.concat(letters)}])`
end)()

-- DECLARATIONS

local has_warned_about_fractional = false

-- TYPES

export type Format = keyof<typeof(SECONDS_IN_UNIT)>
export type Name = keyof<typeof(NAMES_TO_FORMATS)>
export type Identifier = Format | Name

-- HELPERS

const FORMATS_MAP: {read [Identifier | string]: Format} = NAMES_TO_FORMATS :: any
const SECONDS_MAP: {read [Identifier | string]: number} = SECONDS_IN_UNIT :: any

local function to_format(identifier: string): Format
	const format = FORMATS_MAP[identifier]
	if format then return format end

	assert(SECONDS_MAP[identifier] ~= nil, `"{identifier}" is not a valid Identifier.`)
	return identifier :: Format
end

local function clamp_precision(precision: string, max: number): number
	const digits = tonumber(precision) or 0

	if digits > max then
		warn(`Precision too long ({digits}), shortening to {max} digits...`)
		return max
	end

	return digits
end

-- FUNCTIONS

local function convert_to_unit(elapsed: number, current_unit: string, new_unit: string): number
	const new_format = to_format(new_unit)
	const converted = elapsed * SECONDS_MAP[to_format(current_unit)] / SECONDS_MAP[new_format]

	if new_format == "%f" then
		return math.fmod(converted, 1)
	end

	return converted
end

local function format_time(elapsed: number, unit: string, formatter: string): string
	local unit_format = to_format(unit)

	if unit_format == "%f" and not has_warned_about_fractional then
		has_warned_about_fractional = true
		warn(`"%f" is not a valid Identifier when formatting time, treating it as "%s" instead...`)
	end

	local units_used = {} :: {string}
	local fraction_digits: number? = nil

	for precision, letter in string.gmatch(formatter, FORMAT_PATTERN) do
		local format = "%" .. letter

		if format == "%f" then
			local digits = MAX_FRACTION_DIGITS
			if precision ~= "" then
				digits = clamp_precision(precision, MAX_FRACTION_DIGITS)
			end
			fraction_digits = math.max(fraction_digits or 0, digits)
		elseif not table.find(units_used, format) then
			if precision ~= "" then
				clamp_precision(precision, MAX_WIDTH)
			end
			table.insert(units_used, format)
		end
	end

	table.sort(units_used, function(a, b)
		return SECONDS_MAP[a] > SECONDS_MAP[b]
	end)

	local total_seconds = math.abs(elapsed * SECONDS_MAP[unit_format])
	local whole_seconds = math.floor(total_seconds)
	local fraction = ""

	-- round before splitting so 59.9999 becomes 1:00.000 instead of 0:59.000
	if fraction_digits then
		local scale = 10 ^ fraction_digits
		local rounded = math.round(total_seconds * scale)

		whole_seconds = rounded // scale

		if fraction_digits > 0 then
			fraction = string.format(`%0{fraction_digits}d`, rounded % scale)
		end
	end

	local unit_values = {}
	local remaining = whole_seconds

	for _, format in units_used do
		local amount = remaining // SECONDS_MAP[format]
		unit_values[format] = amount
		remaining -= amount * SECONDS_MAP[format]
	end

	local sign = ""
	if elapsed < 0 and (whole_seconds > 0 or (tonumber(fraction) or 0) > 0) then
		sign = "-"
	end

	local result = string.gsub(formatter, FORMAT_PATTERN, function(...: string): string
		local precision, letter = ...
		local text: string

		if letter == "f" then
			if precision == "" then
				text = string.gsub(fraction, "0+$", "") -- trim trailing zeros
				if text == "" then
					text = "0"
				end
			else
				text = string.sub(fraction, 1, math.min(tonumber(precision) or 0, MAX_FRACTION_DIGITS))
			end
		else
			local amount = unit_values["%" .. letter] or 0

			if precision == "" then
				text = string.format("%d", amount)
			else
				text = string.format(`%0{math.min(tonumber(precision) or 0, MAX_WIDTH)}d`, amount)
			end
		end

		text = sign .. text
		sign = ""

		return text
	end)

	return result
end

-- MODULE

const TimeFormatter = {}

TimeFormatter.SecondsInUnit = SECONDS_IN_UNIT
TimeFormatter.NamesToFormats = NAMES_TO_FORMATS
TimeFormatter.FormatPattern = FORMAT_PATTERN

--[[ 
Converts an <em>Identifier</em> to its <em>Format</em> equivalent.

<strong>Parameters:</strong>
	<em>identifier (Identifier)</em>: The Identifier to convert to a Format.
	
<strong>Returns:</strong>
	<em>format (Format)</em>: The specified Format of the identifier given.

<strong>Examples:</strong>
	<code>TimeFormatter.IdentifierToFormat("%f") -> "%f"</code>
	<code>TimeFormatter.IdentifierToFormat("FractionalSeconds") -> "%f"</code>
]]
function TimeFormatter.IdentifierToFormat(identifier: Identifier): Format
	return to_format(identifier)
end

--[[
Gets the next largest <em>Format</em> from the specified <em>unit</em>.

<strong>Parameters:</strong>
	<em>unit (Identifier)</em>: The specified unit to get the next of.
	
<strong>Returns:</strong>
	<em>format (Format?)</em>: The next largest Format from the specified Identifier. If there is none, returns nil.

<strong>Examples:</strong>
	<code>TimeFormatter.GetNextLargestUnit("%f") -> "%s"</code>
	<code>TimeFormatter.GetNextLargestUnit("Minutes") -> "%h"</code>
]]
function TimeFormatter.GetNextLargestUnit(unit: Identifier): Format?
	return NEXT_UNIT[to_format(unit)]
end

--[[
Converts the elapsed time's units from the <em>current_unit</em> to the <em>new_unit</em>.

<strong>Parameters:</strong>
	<em>elapsed (number)</em>: The amount of time (in current_unit's units) that has passed.
	<em>current_unit (Identifier)</em>: The identifier of which unit is being used in "elapsed" (e.g. "%s", "Seconds").
	<em>new_unit (Identifier)</em>: The unit that elapsed is being converted to.
	
<strong>Returns:</strong>
	<em>elapsed_units (number)</em>: The elapsed time of current_unit, converted to new_unit's units.

<strong>Examples:</strong>
	<code>TimeFormatter.ConvertToUnit(120, "Seconds", "Minutes") -> 2</code>
	<code>TimeFormatter.ConvertToUnit(1.75, "%s", "%f") -> 0.75</code>
]]
function TimeFormatter.ConvertToUnit(elapsed: number, current_unit: Identifier, new_unit: Identifier): number
	return convert_to_unit(elapsed, current_unit, new_unit)
end

--[[
Formats a time using the specified <em>elapsed_unit</em> based on the specified <em>formatting string</em>.

<strong>Parameters:</strong>
	<em>elapsed (number)</em>: The amount of time (in any unit) that has passed.
	<em>elapsed_unit (Identifier)</em>: The identifier of which unit is being used in "elapsed" (e.g. "%s", "Seconds").
	<em>formatter (string?)</em>: Optional formatting string for the timestamp. Defaults to "%2h:%2m:%2s.%2f".
	
<strong>Returns:</strong>
	<em>formatted_time (string)</em>: The specified time, formatted correctly based on elapsed's units.

<strong>Examples:</strong>
	<code>TimeFormatter.FormatTime(100.123, "%s", "%2m:%2s.%3f") -> "1:40.123"</code>
	<code>TimeFormatter.FormatTime(64, "%m", "%hh, %2mm.") -> "1h, 4m."</code>
	<code>TimeFormatter.FormatTime(128.1312, "%m", "%m:%2s.%3f") -> "128:07.872"</code>
	<code>TimeFormatter.FormatTime(128.1312, "%m", "%h:%2m:%2s.%3f") -> "2:08:07.872"</code>
	<code>TimeFormatter.FormatTime(100 * 60 + 4, "%s", "%2m:%2s (expands naturally beyond precision)") -> "100:04 (expands naturally beyond precision)"</code>
	<code>TimeFormatter.FormatTime(1293419908.123, "Seconds", "%Y:%2M:%2W:%2D:%2h:%2m:%2s.%3f") -> "40:11:03:04:15:10:22.123"</code>
]]
function TimeFormatter.FormatTime(elapsed: number, elapsed_unit: Identifier, formatter: string?): string
	return format_time(elapsed, elapsed_unit, formatter or "%2h:%2m:%2s.%2f")
end

return table.freeze(TimeFormatter)