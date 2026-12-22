-- Relative links work on GitHub but not in a PDF, so point them at the repository.
local base = "https://github.com/JackLandry/illinois-housing-reform/blob/main/"
function Link(el)
  local t = el.target
  if t:match("^%a+:") or t:match("^#") then return el end
  if t:match("^%.%./") then t = t:gsub("^%.%./", "") else t = "docs/" .. t end
  el.target = base .. t
  return el
end
