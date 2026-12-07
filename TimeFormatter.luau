--[[

Time Formatter
Converts elapsed time to human-readable formatted strings, among other time-related functions.

Author: @Gorde1adz3
Date: 5th April, 2026
Version: 1.0.0

]]

local module = {
	["SecondsUnitConversions"] = {
		["%f"] = 1,
		["%s"] = 1,
		["%m"] = 1 / 60,
		["%h"] = 1 / (60 * 60),
		["%D"] = 1 / (60 * 60 * 24),
		["%W"] = 1 / (60 * 60 * 24 * 7),
		["%M"] = 1 / (60 * 60 * 24 * 7 * 4),
		["%Y"] = 1 / (60 * 60 * 24 * 7 * 4 * 12)
	},
	["NamesToFormats"] = {
		["FractionalSeconds"] = "%f",
		["Seconds"] = "%s",
		["Minutes"] = "%m",
		["Hours"] = "%h",
		["Days"] = "%D",
		["Weeks"] = "%W",
		["Months"] = "%M",
		["Years"] = "%Y"
	},
	["SecondsInUnit"] = {},
	["UnitsSorted"] = {},
	["Identifiers"] = {},
	["FormatPattern"] = ""
}

local Initiated = false

type Format = keyof<typeof(module.SecondsUnitConversions)>
type Name = keyof<typeof(module.NamesToFormats)>
type Identifier = Format | Name

--[[ 
Initiates the TimeFormatter module.
]]
function module:Init()
	if Initiated then warn(`{script:GetFullName()} has already been initiated!`) return end
	
	local units = {}
	
	for format: Format, multiple: number in pairs(module.SecondsUnitConversions) do
		local seconds = 1 / multiple
		
		table.insert(units, {
			["Format"] = format, ["Seconds"] = seconds
		})
		
		module.SecondsInUnit[format] = seconds
	end
	
	table.sort(units, function(a, b)
		-- %f should always be less than any other unit if the units are unique
		if a.Format == "%f" and b.Format ~= "%f" then return true end
		if a.Format ~= "%f" and b.Format == "%f" then return false end
		
		return a.Seconds < b.Seconds
	end)
	
	for name: Name, format: Format in pairs(module.NamesToFormats) do
		table.insert(module.Identifiers, name)
		table.insert(module.Identifiers, format)
	end
	
	module.UnitsSorted = units
	
	local format_letters = {}

	for name: Name, format: Format in pairs(module.NamesToFormats) do
		local letter = string.sub(format, 2, 2)
		table.insert(format_letters, letter)
	end
	
	module.FormatPattern = "%%(%d*)([" .. table.concat(format_letters, "") .. "])"
	
	Initiated = true
end

--[[ 
Converts an <em>Identifier</em> to its <em>Format</em> equilivant.

<strong>Parameters:</strong>
	<em>identifier (Identifier)</em>: The Identifier to convert to a Format.
	
<strong>Returns:</strong>
	<em>format (Format)</em>: The specified Format of the identifier given.

<strong>Examples:</strong>
	<code>IdentifierToFormat("%f") -> "%f"</code>
	<code>IdentifierToFormat("FractionalSeconds") -> "%f"</code>
]]
function module:IdentifierToFormat(identifier: Identifier): Format
	return module.NamesToFormats[identifier] or identifier
end

--[[
Gets the next largest <em>Format</em> from the specified <em>unit</em>.

<strong>Parameters:</strong>
	<em>unit (Identifier)</em>: The specified unit to get the next of.
	
<strong>Returns:</strong>
	<em>format (Format?)</em>: The next largest Format from the specified Identifier. If there is none, returns nil.

<strong>Examples:</strong>
	<code>module:GetNextLargestUnit("%f") -> "%s"</code>
	<code>module:GetNextLargestUnit("Minutes") -> "%h"</code>
]]
function module:GetNextLargestUnit(unit: Identifier): Format
	assert(table.find(module.Identifiers, unit), `"{unit}" is not a valid Identifier.`)
	
	local format: Format = module:IdentifierToFormat(unit)
	
	local idx = 0
	
	-- find index where the format is
	for index, unit_info in ipairs(module.UnitsSorted) do
		if unit_info.Format == format then
			idx = index
			break
		end
	end
	
	if #module.UnitsSorted ~= idx then
		return module.UnitsSorted[idx + 1].Format
	end
end

--[[
Converts the elapsed time's units from the <em>current_unit</em> to the <em>new_unit</em>.

<strong>Parameters:</strong>
	<em>elapsed (number)</em>: The amount of time (in current_unit's units) that has passed.
	<em>current_unit (Identifier)</em>: The identifier of which unit is being used in "elapsed" (e.g. %s, Seconds).
	<em>new_unit (Identifier)</em>: The unit that elapsed is being converted to.
	
<strong>Returns:</strong>
	<em>elapsed_units (number)</em>: The elapsed time of current_unit, converted to next_unit's units.

<strong>Examples:</strong>
	<code>module:FormatTime() -> "%f"</code>
]]
function module:ConvertToUnit(elapsed: number, current_unit: Identifier, new_unit: Identifier): number
	assert(table.find(module.Identifiers, current_unit), `"{current_unit}" is not a valid Identifier.`)
	assert(table.find(module.Identifiers, new_unit), `"{new_unit}" is not a valid Identifier.`)
	
	local current_unit_format: Format = module:IdentifierToFormat(current_unit)
	local new_unit_format: Format = module:IdentifierToFormat(new_unit)
	
	local seconds = (1 / (module.SecondsUnitConversions[current_unit_format])) * elapsed
	
	if new_unit_format == "%f" then
		return (seconds * module.SecondsUnitConversions[new_unit_format]) % 1
	else
		return seconds * module.SecondsUnitConversions[new_unit_format]
	end
end

--[[
Formats a time using the specified <em>unit</em> based on the specified <em>formatting string</em>.

<strong>Parameters:</strong>
	<em>elapsed (number)</em>: The amount of time (in any unit) that has passed.
	<em>unit (Identifier)</em>: The identifier of which unit is being used in "elapsed" (e.g. "%s", "Seconds").
	<em>formatter (string)</em>: The string to be used in the formatting of a timestamp.
	
<strong>Returns:</strong>
	<em>formatted_time (string)</em>: The specified time, formatted correctly based on elapsed's units.

<strong>Examples:</strong>
	<code>module:FormatTime(100.123, "%s", "%2m:%2s.%3f") -> "1:40.123"</code>
	<code>module:FormatTime(64, "%m", "%hh, %2mm.") -> "1h, 4m."</code>
	<code>module:FormatTime(128.1312, "%m", "%m:%2s.%3f") -> "128:07.872"</code>
	<code>module:FormatTime(128.1312, "%m", "%h:%2m:%2s.%3f") -> "2:08:07.872"</code>
	<code>module:FormatTime(100 * 60 + 4, "%s", "%2m:%2s (clamps to precision specified)") -> "99:04 (clamps to precision specified)"</code>
	<code>module:FormatTime(1293419908.123, "Seconds", "%Y:%2M:%2W:%2D:%2h:%2m:%2s.%3f") -> "44:05:02:04:03:18:28.123"</code>
]]
function module:FormatTime(elapsed: number, unit: Identifier, formatter: string): string
	assert(table.find(module.Identifiers, unit), `"{unit}" is not a valid Identifier.`)
	
	if unit == "%f" or unit == "FractionalSeconds" then
		warn(`"%f" is not a valid Identifier when attempting to format time. Using "{module:GetNextLargestUnit(unit)}" instead...`)
	end
	
	local seconds_elapsed = module:ConvertToUnit(elapsed, unit, "Seconds")
	
	-- Gets all valid format letters for the regex
	local format_letters = {}
	
	for name: Name, format: Format in pairs(module.NamesToFormats) do
		local letter = string.sub(format, 2, 2)
		table.insert(format_letters, letter)
	end
	
	-- Get all format letters in the formatter to find the largest unit present
	local largest_format_letter: string = "f"
	local seconds_in_format: number = 0
	
	for precision, letter in string.gmatch(formatter, "%%(%d*)([" .. table.concat(format_letters, "") .. "])") do
		if letter == largest_format_letter then continue end
		
		local seconds = module:ConvertToUnit(1, "%"..letter, "Seconds")
		
		if seconds > seconds_in_format then
			largest_format_letter = letter
			seconds_in_format = seconds
		end
	end
	
	-- Gets all occurances of a valid Format string within the formatter, subbing them and returning the final formatted string
	formatter = string.gsub(formatter, module.FormatPattern, function(precision: string, letter: string)
		local format: Format = "%" .. letter
		local format_units: number
		
		local next_largest_format = module:GetNextLargestUnit(format)
		local wraparound: number
		
		if next_largest_format then
			-- Gets the amount of seconds required for the unit to wraparound using the inverse of the next largest format
			wraparound = module.SecondsInUnit[next_largest_format] / module.SecondsInUnit[format]
		end

		format_units = module:ConvertToUnit(seconds_elapsed, "Seconds", format)
		
		if format ~= "%f" then
			format_units = math.floor(format_units) -- Remove any fractional part
			
			if letter ~= largest_format_letter and wraparound then
				format_units = format_units % wraparound -- Apply wraparound
			end
		end
		
		if precision ~= "" then
			if tonumber(precision) > 99 then
				warn(`Precision of digits for timer too long ({precision}), shortening to 99 digits...`)
				precision = 99
			end
			
			if format == "%f" then
				local rounded_fractional_secs = math.round(format_units * 10^precision) / 10^precision
				
				return string.sub(string.format(`%.{precision}f`, rounded_fractional_secs), 3)
			else
				return string.format(`%0{precision}d`, math.min(format_units, 10^precision - 1))
			end
		else
			if format == "%f" then
				return string.sub(tostring(format_units), 3)
			else
				return tostring(format_units)
			end
		end
	end)
	
	return formatter
end

do
	module:Init()
end

return module
