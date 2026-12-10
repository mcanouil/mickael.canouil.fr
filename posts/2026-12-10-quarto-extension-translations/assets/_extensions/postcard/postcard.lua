--- Keep a div with a `lang` attribute only when it matches the document.
local function keep_language(lang)
  return {
    Div = function(div)
      local div_lang = div.attributes.lang
      if div_lang == nil then
        return nil
      end
      if lang == div_lang or lang:sub(1, #div_lang + 1) == div_lang .. '-' then
        return nil
      end
      return {}
    end,
  }
end

--- Put the translated label in front of a postscript.
local function postscript(div)
  if not div.classes:includes('ps') then
    return nil
  end
  local label = quarto.doc.language['postcard-ps']
  local first = div.content[1]
  if first and (first.t == 'Para' or first.t == 'Plain') then
    first.content:insert(1, pandoc.Space())
    first.content:insert(1, pandoc.Strong(label))
  else
    div.content:insert(1, pandoc.Para({ pandoc.Strong(label) }))
  end
  return div.content
end

function Pandoc(doc)
  local lang = pandoc.utils.stringify(doc.meta.lang or 'en')
  return doc:walk(keep_language(lang)):walk({ Div = postscript })
end
