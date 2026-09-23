local function bracket_indent()
  local lnum = vim.v.lnum
  local sw = vim.bo.shiftwidth
  if sw == 0 then sw = vim.bo.tabstop end

  local depth = 0

  -- Count bracket depth in all preceding lines.
  for i = 1, lnum - 1 do
    local line = vim.fn.getline(i)

    for c in line:gmatch(".") do
      if c == "{" or c == "[" or c == "(" then
        depth = depth + 1
      elseif c == "}" or c == "]" or c == ")" then
        depth = math.max(0, depth - 1)
      end
    end
  end

  -- A closing bracket on this line belongs one level out.
  local line = vim.fn.getline(lnum)
  if line:match("^%s*[}%]%)]") then
    depth = math.max(0, depth - 1)
  end

  return depth * sw
end

_G.bracket_indent = bracket_indent
vim.bo.indentexpr = "v:lua.bracket_indent()"

local open_to_close = { ["("] = ")", ["["] = "]", ["{"] = "}" }
local close_to_open = { [")"] = "(", ["]"] = "[", ["}"] = "{" }

-- Tokenize enough of Rocq syntax to keep delimiters in strings and nested
-- comments from affecting indentation or formatting.
local function lex(text)
  local tokens = {}
  local i = 1
  local n = #text

  while i <= n do
    local c = text:sub(i, i)

    if c:match("%s") then
      local first = i
      repeat
        i = i + 1
        c = text:sub(i, i)
      until i > n or not c:match("%s")
      tokens[#tokens + 1] = { kind = "space", text = text:sub(first, i - 1) }
    elseif text:sub(i, i + 1) == "(*" then
      local first = i
      local comment_depth = 1
      i = i + 2
      while i <= n and comment_depth > 0 do
        local pair = text:sub(i, i + 1)
        if pair == "(*" then
          comment_depth = comment_depth + 1
          i = i + 2
        elseif pair == "*)" then
          comment_depth = comment_depth - 1
          i = i + 2
        else
          i = i + 1
        end
      end
      tokens[#tokens + 1] = { kind = "atom", text = text:sub(first, i - 1) }
    elseif c == '"' then
      local first = i
      i = i + 1
      while i <= n do
        local current = text:sub(i, i)
        if current == "\\" then
          i = math.min(i + 2, n + 1)
        elseif current == '"' and text:sub(i + 1, i + 1) == '"' then
          i = i + 2
        elseif current == '"' then
          i = i + 1
          break
        else
          i = i + 1
        end
      end
      tokens[#tokens + 1] = { kind = "atom", text = text:sub(first, i - 1) }
    elseif open_to_close[c] then
      tokens[#tokens + 1] = { kind = "open", text = c }
      i = i + 1
    elseif close_to_open[c] then
      tokens[#tokens + 1] = { kind = "close", text = c }
      i = i + 1
    elseif c == "," or c == ";" then
      tokens[#tokens + 1] = { kind = "separator", text = c }
      i = i + 1
    else
      local first = i
      repeat
        i = i + 1
        c = text:sub(i, i)
      until i > n
        or c:match("%s")
        or open_to_close[c]
        or close_to_open[c]
        or c == '"'
        or text:sub(i, i + 1) == "(*"
        or c == ","
        or c == ";"
      tokens[#tokens + 1] = { kind = "atom", text = text:sub(first, i - 1) }
    end
  end

  return tokens
end

local function indentation_width()
  if vim.bo.shiftwidth > 0 then
    return vim.bo.shiftwidth
  end
  return vim.bo.tabstop
end

local function parse(tokens)
  local root = { children = {} }
  local stack = { root }

  for _, token in ipairs(tokens) do
    local parent = stack[#stack]
    if token.kind == "open" then
      local group = { kind = "group", open = token.text, children = {} }
      parent.children[#parent.children + 1] = group
      stack[#stack + 1] = group
    elseif token.kind == "close" then
      local group = stack[#stack]
      if #stack == 1 or open_to_close[group.open] ~= token.text then
        return nil, "The selected range has unbalanced brackets. Select the complete expression."
      end
      group.close = token.text
      stack[#stack] = nil
    else
      parent.children[#parent.children + 1] = token
    end
  end

  if #stack ~= 1 then
    return nil, "The selected range has unbalanced brackets. Select the complete expression."
  end
  return root.children
end

local function attach_scope_suffixes(nodes)
  local i = 1
  while i <= #nodes do
    local node = nodes[i]
    if node.kind == "group" then
      attach_scope_suffixes(node.children)
      local following = nodes[i + 1]
      if following and following.kind == "atom" and following.text:match("^%%[%w_]+$") then
        node.suffix = following.text
        table.remove(nodes, i + 1)
      end
    end
    i = i + 1
  end
end

local function flat_text(nodes)
  local parts = {}
  local pending_space = false
  for _, node in ipairs(nodes) do
    local text
    if node.kind == "group" then
      text = node.open .. flat_text(node.children) .. node.close .. (node.suffix or "")
    elseif node.kind == "separator" then
      if parts[#parts] then
        parts[#parts] = parts[#parts]:gsub("%s+$", "")
      end
      parts[#parts + 1] = node.text
      pending_space = true
    elseif node.kind == "space" then
      pending_space = true
    else
      text = node.text
    end

    if text then
      if pending_space and #parts > 0 then
        parts[#parts + 1] = " "
      end
      parts[#parts + 1] = text
      pending_space = false
    end
  end
  return table.concat(parts):gsub("%s+$", "")
end

local function format_range(first_line, last_line)
  local buf = vim.api.nvim_get_current_buf()
  local source_lines = vim.api.nvim_buf_get_lines(buf, first_line - 1, last_line, false)
  local source = table.concat(source_lines, "\n")
  local base_line = first_line
  while base_line <= last_line do
    local line = vim.api.nvim_buf_get_lines(buf, base_line - 1, base_line, false)[1]
    if line and line:match("%S") then break end
    base_line = base_line + 1
  end
  local base_indent = base_line <= last_line and vim.fn.indent(base_line) or 0

  local nodes, err = parse(lex(source))
  if not nodes then
    vim.notify(err, vim.log.levels.ERROR, { title = "CoqExprFormat" })
    return
  end
  attach_scope_suffixes(nodes)

  local width = vim.bo.textwidth
  if width == 0 then width = 80 end
  local indent_width = indentation_width()
  local output = {}
  local current = ""
  local current_indent = 0
  local has_content = false
  local pending_space = false

  local function flush()
    local line = current:gsub("%s+$", "")
    if line:match("%S") then
      output[#output + 1] = line
    end
    current = string.rep(" ", current_indent)
    has_content = false
    pending_space = false
  end

  local function append(text)
    if pending_space and has_content then
      current = current .. " "
    end
    current = current .. text
    has_content = true
    pending_space = false
  end

  local function render(nodes_to_render, indent, multiline)
    current_indent = indent
    if not has_content then current = string.rep(" ", indent) end

    for _, node in ipairs(nodes_to_render) do
      if node.kind == "space" then
        pending_space = true
      elseif node.kind == "separator" then
        pending_space = false
        current = current:gsub("%s+$", "") .. node.text
        has_content = true
        if multiline then flush() else pending_space = true end
      elseif node.kind == "group" then
        local suffix = node.suffix or ""
        local flat = node.open .. flat_text(node.children) .. node.close .. suffix
        local needed = #current + (pending_space and has_content and 1 or 0) + #flat
        if needed <= width then
          append(flat)
        else
          if pending_space and has_content and #current + #node.open + 1 > width then
            flush()
          end
          append(node.open)
          flush()
          render(node.children, indent + indent_width, true)
          if has_content then flush() end
          current_indent = indent
          current = string.rep(" ", indent) .. node.close .. suffix
          has_content = true
          pending_space = false
        end
      else
        local text = node.text
        local needed = #current + (pending_space and has_content and 1 or 0) + #text
        if multiline and pending_space and has_content and needed > width then
          flush()
        end
        if multiline and not has_content and #current + #text > width then
          current_indent = math.max(0, width - #text)
          current = string.rep(" ", current_indent)
        end
        append(text)
      end
    end
  end

  render(nodes, base_indent, false)
  if has_content then flush() end

  local cursor = vim.api.nvim_win_get_cursor(0)
  vim.api.nvim_buf_set_lines(buf, first_line - 1, last_line, false, output)
  local last_line = math.max(1, vim.api.nvim_buf_line_count(buf))
  vim.api.nvim_win_set_cursor(0, { math.min(cursor[1], last_line), cursor[2] })
end

vim.api.nvim_buf_create_user_command(0, "CoqExprFormat", function(opts)
  format_range(opts.line1, opts.line2)
end, {
  range = true,
  desc = "Format the selected Coq expression within textwidth",
})
