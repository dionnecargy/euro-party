local function text(value, fallback)
  local result = value and pandoc.utils.stringify(value) or ""
  if result == "" then return fallback end
  return result
end

local function escape(value)
  return value:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;")
end

local function title_parts(title)
  local year, country = title:match("^%s*(%d%d%d%d)%s+(.-)%s*$")
  return year or "", (country or title):gsub("%s*%(%d+%)%s*$", "")
end

function Pandoc(doc)
  if not doc.meta.infographic then return doc end
  local meta = doc.meta
  local year, country = title_parts(text(meta.title, "Eurovision"))
  local artist = text(meta.artist, "Details coming soon")
  local song = text(meta.song, "")
  local rank = text(meta.rank, "—")
  local verdict = text(meta.verdict, "My verdict is coming soon.")
  local verdict_html = escape(verdict)
  if meta.verdict then
    verdict_html = pandoc.write(pandoc.Pandoc({pandoc.Plain(meta.verdict)}), "html"):gsub("%s+$", "")
  end
  local video = text(meta.video, "")
  local images = {}
  doc.blocks:walk({ Image = function(image)
    table.insert(images, { src = image.src, alt = pandoc.utils.stringify(image.caption) })
  end })
  if #images == 0 and meta.image then
    table.insert(images, { src = text(meta.image, ""), alt = year .. " " .. country })
  end

  local visual
  if #images > 1 then
    visual = {'::: {.carousel arrows="true" dots="true" loop="true" height="510px"}'}
    for _, image in ipairs(images) do
      table.insert(visual, string.format('![%s](%s)', escape(image.alt), image.src))
    end
    table.insert(visual, ':::')
  else
    visual = {string.format('<img class="euro-photo" src="%s" alt="%s">', images[1].src, escape(images[1].alt))}
  end

  local video_html = ""
  if video ~= "" then
    video_html = string.format('<a class="euro-video" href="%s">Watch the video</a>', escape(video))
  end
  local tags = {}
  if meta.categories then
    for _, category in ipairs(meta.categories) do
      table.insert(tags, '<span class="euro-tag">' .. escape(pandoc.utils.stringify(category)) .. '</span>')
    end
  end
  local tags_html = '<div class="euro-tags">' .. table.concat(tags) .. '</div>'
  local artist_html = escape(artist)
  if song ~= "" then artist_html = artist_html .. " — " .. escape(song) end

  local html = string.format([[<article class="euro-infographic">
<div class="euro-hero"><div class="euro-story">
<p class="euro-kicker">Eurovision Song Contest · %s</p>
<div class="euro-country"><small>Representing</small></div><h1>%s</h1>
<div class="euro-details"><p class="euro-artist"><span>Artist &amp; song</span>%s</p>
<div class="euro-rank"><strong>%s</strong><span>Final place</span></div><div class="euro-result">%s</div></div>%s
</div><div class="euro-visual">]], escape(year), escape(country), artist_html, escape(rank), video_html, tags_html)
  local blocks = pandoc.Blocks({pandoc.RawBlock("html", '<a class="euro-back" href="../index.html">← Go back</a>' .. html)})
  blocks:extend(pandoc.read(table.concat(visual, "\n"), "markdown").blocks)
  blocks:insert(pandoc.RawBlock("html", '</div></div><div class="euro-verdict"><span class="tag">My verdict</span><p>' .. verdict_html .. '</p></div></article>'))
  return pandoc.Pandoc(blocks, doc.meta)
end
