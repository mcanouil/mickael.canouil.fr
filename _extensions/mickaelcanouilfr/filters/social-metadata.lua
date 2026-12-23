--- mickaelcanouilfr - Social Metadata Filter
--- @module "social-metadata"
--- @note Copied from the `atelier` extension
--- (https://github.com/mcanouil/quarto-atelier); kept in step with it, with
--- the extension name changed and blog posts typed as `article`.
--- @license MIT
--- @copyright 2026 Mickaël Canouil
--- @author Mickaël Canouil
--- @brief Emit the head tags Quarto's website machinery leaves out.
--- @description Quarto's `website.open-graph` covers title, description,
--- image, image dimensions, image alt, locale, and site name, and
--- `website.twitter-card` covers the Twitter equivalents. Neither emits
--- `og:type` or `og:url`, `<meta name="description">` needs the pandoc
--- `description-meta` variable that Quarto never populates, and the icon and
--- manifest links beyond `rel="icon"` have no configuration key. This filter
--- fills those gaps and nothing else. The canonical link is Quarto's own
--- `canonical-url`, which the format turns on.
--- Remove when https://github.com/quarto-dev/quarto-cli/issues/14306 is fixed.

--- Extension name constant
local EXTENSION_NAME = 'mickaelcanouilfr'

--- Load modules
local str = require(quarto.utils.resolve_path('_modules/string.lua'):gsub('%.lua$', ''))
local log = require(quarto.utils.resolve_path('_modules/logging.lua'):gsub('%.lua$', ''))
local meta_mod = require(quarto.utils.resolve_path('_modules/metadata.lua'):gsub('%.lua$', ''))

--- Link tags built from the configured paths, in head order.
--- `option` names the `extensions.atelier` key that supplies the `href`;
--- `type` and `sizes` are optional and emitted only when present.
--- @type table<integer, { option: string, rel: string, type: string?, sizes: string? }>
local ICON_LINKS = {
  { option = 'icon', rel = 'icon', type = 'image/svg+xml' },
  { option = 'apple-touch-icon', rel = 'apple-touch-icon', sizes = '180x180' },
  { option = 'manifest', rel = 'manifest' },
}

--- Colour schemes read from the `theme-color` option, in head order.
--- @type string[]
local THEME_COLOUR_SCHEMES = { 'light', 'dark' }

--- Name of the page Quarto renders for missing paths. It is served from any
--- URL depth, so it must not claim a URL of its own.
--- @type string
local NOT_FOUND_FILE = '404.html'

--- Name of a directory index, served from its directory rather than from the
--- file itself.
--- @type string
local INDEX_FILE = 'index.html'

--- Directory holding the blog posts. Pages below it are long-form writing and
--- take `og:type: article`; everything else is `website`.
--- @type string
local POSTS_DIRECTORY = 'posts/'

--- The output file, relative to the output directory, with forward slashes.
--- Taken from the output rather than from the input, so a page that sets
--- `output-file` gets the URL that the site serves, which is the one that
--- Quarto uses for the canonical link. Quarto 1 reports the output of such a
--- page as an absolute path outside the output directory, below the project
--- directory, so that path is made relative to the project directory.
--- @return string|nil The relative path, or nil when it cannot be resolved
local function project_relative_output()
  local output = quarto.doc.output_file
  local directory = quarto.project.output_directory
  if not output or not directory then
    return nil
  end
  local relative = pandoc.path.make_relative(output, directory)
  local project = quarto.project.directory
  if pandoc.path.is_absolute(relative) and project then
    relative = pandoc.path.make_relative(output, project)
  end
  if pandoc.path.is_absolute(relative) then
    return nil
  end
  return (relative:gsub('\\', '/'))
end

--- Whether the page is the project's 404 page.
--- @param relative_output string The output path relative to the output directory
--- @return boolean
local function is_not_found_page(relative_output)
  return relative_output == NOT_FOUND_FILE
end

--- The page path as the site serves it, relative to the site root.
--- Matches the URL Quarto's own `canonical-url` builds: a directory index is
--- served from its directory rather than from `index.html`, so `index.html`
--- maps to the site root and `<directory>/index.html` to `<directory>/`.
--- @param relative_output string The output path relative to the output directory
--- @return string The served path, empty at the site root
local function served_path(relative_output)
  if relative_output == INDEX_FILE then
    return ''
  end
  local directory = relative_output:match('^(.*)/' .. INDEX_FILE .. '$')
  if directory then
    return directory .. '/'
  end
  return relative_output
end

--- The Open Graph type for the page.
--- @param relative_output string The output path relative to the output directory
--- @return string
local function og_type(relative_output)
  if relative_output:sub(1, #POSTS_DIRECTORY) == POSTS_DIRECTORY then
    return 'article'
  end
  return 'website'
end

--- Build the `og:url` for the page.
--- Uses `extensions.atelier.site-url`, because Quarto keeps the `website`
--- block out of the metadata it hands to Lua filters. Anchor the two together
--- in `_quarto.yml` so the URL is written once, and so this matches the
--- canonical link Quarto builds from `website.site-url`.
--- @param meta table The document metadata
--- @param relative_output string The output path relative to the output directory
--- @return string|nil The absolute URL, or nil when `site-url` is unset
local function page_url(meta, relative_output)
  local site_url = meta_mod.get_metadata_value(meta, EXTENSION_NAME, 'site-url')
  if str.is_empty(site_url) then
    return nil
  end
  return (site_url:gsub('/+$', '')) .. '/' .. served_path(relative_output)
end

--- Render one `<link>` tag.
--- The `href` is written exactly as configured, relative to the site root.
--- Quarto's website resource resolver rewrites every `link[href]` it finds in
--- the rendered page, prefixing the page's own offset to the project root, so
--- adding one here too would double it on any page below the root. The 404
--- page is rewritten to a site-absolute path by the same pass.
--- @param link table<string, string> One entry of `ICON_LINKS`
--- @param href string The configured path, relative to the site root
--- @return string
local function link_tag(link, href)
  local attributes = { string.format('rel="%s"', link.rel) }
  if link.type then
    table.insert(attributes, string.format('type="%s"', link.type))
  end
  if link.sizes then
    table.insert(attributes, string.format('sizes="%s"', link.sizes))
  end
  table.insert(attributes, string.format('href="%s"', str.escape_attribute(href)))
  return '<link ' .. table.concat(attributes, ' ') .. '>'
end

--- Give pandoc a `description-meta` so it emits `<meta name="description">`.
--- Falls back to `subtitle`, which most pages carry; `description` wins when
--- both are set. Left alone when the document sets it itself.
--- @param meta table The document metadata, modified in place
--- @return nil
local function set_description_meta(meta)
  if meta['description-meta'] then
    return
  end
  local source = meta.description or meta.subtitle
  if source then
    meta['description-meta'] = pandoc.MetaString(str.stringify(source))
  end
end

--- Collect the icon and manifest link tags for the page.
--- @param config table|nil The `extensions.atelier` configuration table
--- @return table<integer, string>
local function icon_tags(config)
  local tags = {}
  if not config then
    return tags
  end
  for _, link in ipairs(ICON_LINKS) do
    local href = config[link.option] and str.stringify(config[link.option])
    if not str.is_empty(href) then
      table.insert(tags, link_tag(link, href))
    end
  end
  return tags
end

--- Collect the `theme-color` tags for the page.
--- @param config table|nil The `extensions.atelier` configuration table
--- @return table<integer, string>
local function theme_colour_tags(config)
  local tags = {}
  local colours = config and config['theme-color']
  if not colours then
    return tags
  end
  for _, scheme in ipairs(THEME_COLOUR_SCHEMES) do
    local colour = colours[scheme] and str.stringify(colours[scheme])
    if not str.is_empty(colour) then
      table.insert(
        tags,
        string.format(
          '<meta name="theme-color" content="%s" media="(prefers-color-scheme: %s)">',
          str.escape_attribute(colour),
          scheme
        )
      )
    end
  end
  return tags
end

--- @param meta table The document metadata
--- @return table|nil
local function social_metadata(meta)
  if not quarto.doc.is_format('html:js') then
    return nil
  end

  set_description_meta(meta)

  local relative_output = project_relative_output()
  if not relative_output then
    log.log_warning(EXTENSION_NAME, 'No project context; skipping the social metadata head tags.')
    return meta
  end

  local config = meta_mod.get_extension_config(meta, EXTENSION_NAME)
  local tags = {
    string.format('<meta property="og:type" content="%s">', og_type(relative_output)),
  }

  if not is_not_found_page(relative_output) then
    local url = page_url(meta, relative_output)
    if url then
      table.insert(
        tags,
        string.format('<meta property="og:url" content="%s">', str.escape_attribute(url))
      )
    end
  end

  for _, tag in ipairs(theme_colour_tags(config)) do
    table.insert(tags, tag)
  end

  for _, tag in ipairs(icon_tags(config)) do
    table.insert(tags, tag)
  end

  quarto.doc.include_text('in-header', table.concat(tags, '\n'))

  return meta
end

return {
  { Meta = social_metadata }
}
