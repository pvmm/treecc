local function trim(value)
  return value:match("^%s*(.-)%s*$")
end

local function configured_sdcc_path()
  local home = os.getenv("HOME")
  if not home or home == "" then
    return nil
  end

  local config = io.open(string.format("%s/.config/treecc", home), "r")
  if not config then
    return nil
  end

  local in_sdcc_section = false
  local sdcc_path
  for line in config:lines() do
    line = trim(line)
    if line:match("^%[.-%]$") then
      in_sdcc_section = line == "[sdcc]"
    elseif in_sdcc_section and not line:match("^[#;]") then
      local key, value = line:match("^([%w_]+)%s*=%s*(.-)%s*$")
      if key == "path" then
        value = value:gsub('^"(.*)"$', "%1")
        value = value:gsub("^'(.*)'$", "%1")
        if value ~= "" then
          sdcc_path = value
        end
      end
    end
  end
  config:close()
  return sdcc_path
end

local function shell_quote(value)
  local escaped = value:gsub("'", [['"'"']])
  return string.format("'%s'", escaped)
end

local function print_command(command)
  io.stderr:write(string.format("%s\n", command))
end

local function is_working_sdcc(path)
  local command = io.popen(string.format("%s --version >/dev/null 2>&1", shell_quote(string.format("%s/sdcc", path))), "r")
  if not command then
    return false
  end
  local succeeded = command:close()
  return succeeded == true
end

local sdcc_executable
local sdcc_target
local output_prefix = ""

local fallback_sdcc_directory = "/usr/libexec/sdcc"

local function bootstrap()
  local configured_path = configured_sdcc_path()
  if configured_path and is_working_sdcc(configured_path) then
    sdcc_executable = string.format("%s/sdcc", configured_path)
    return
  end

  local command = io.popen("command -v sdcc 2>/dev/null", "r")
  if not command then
    error("could not check for SDCC in PATH")
  end

  local executable = command:read("*l")
  local succeeded = command:close()
  if executable and executable ~= "" and succeeded then
    sdcc_executable = executable
    return
  end

  if is_working_sdcc(fallback_sdcc_directory) then
    sdcc_executable = string.format("%s/sdcc", fallback_sdcc_directory)
    return
  end

  if configured_path then
    error(string.format("SDCC configured at '%s' is not a working compiler, 'sdcc' was not found in PATH, and %s/sdcc is unavailable", configured_path, fallback_sdcc_directory))
  end
  error(string.format("SDCC compiler 'sdcc' was not found in PATH and %s/sdcc is unavailable", fallback_sdcc_directory))
end

bootstrap()

local functions = {}
local sources = {}
local compile_options = {}
local link_options = {}
local c_includes = {}
local variables = _G.treecc_variables or {}
_G.treecc_variables = variables
local used_symbols = {}
local used_symbol_languages = {}
local translations = {}
local translations_asm = {}
local has_optional_function = false
local appended_output_files = {}
local file_function_includes = {}
local attributes = {
  [".OPTIONAL"] = true,
  [".SIZE"] = true,
  [".NOOVERWRITE"] = true,
  [".TARGET"] = true,
}
local current_function

local function interpolate(value, preserve_undefined)
  local result = {}
  local cursor = 1
  while cursor <= #value do
    local dollar = value:find("$", cursor, true)
    if not dollar then
      table.insert(result, value:sub(cursor))
      break
    end
    table.insert(result, value:sub(cursor, dollar - 1))

    if value:sub(dollar + 1, dollar + 1) == "$" then
      table.insert(result, "$$")
      cursor = dollar + 2
    else
      local braced = value:sub(dollar + 1, dollar + 1) == "{"
      local name_start = dollar + (braced and 2 or 1)
      local name_end = name_start
      while name_end <= #value and value:sub(name_end, name_end):match("[%w_:]") do
        name_end = name_end + 1
      end
      local name = value:sub(name_start, name_end - 1)
      local close_brace = braced and value:sub(name_end, name_end) == "}"
      if name ~= "" and (not braced or close_brace) then
        local variable_name = name:gsub(":+$", "")
        local trailing_colons = name:sub(#variable_name + 1)
        local replacement = variables[string.format("$%s", variable_name)]
        if replacement == nil then
          if not preserve_undefined then
            error(string.format("undefined variable `$%s`", variable_name))
          end
          table.insert(result, value:sub(dollar, name_end - 1))
          if close_brace then
            table.insert(result, "}")
          end
        else
          table.insert(result, string.format("%s%s", replacement, trailing_colons))
        end
        cursor = name_end + (close_brace and 1 or 0)
      else
        table.insert(result, "$")
        cursor = dollar + 1
      end
    end
  end
  return table.concat(result)
end

local function process_context(node, scope_id)
  if node.type == "string" and node.value then
    node.value = interpolate(node.value, true)
  end

  if node.type == "contents_include" then
    for _, child in ipairs(node.children) do
      process_context(child, scope_id)
    end
    return
  end

  if node.type == "function_call" then
    for _, argument in ipairs(node.args) do
      process_context(argument, scope_id)
    end

    if node.name == "variable" then
      local variable = node.args[1]
      local value = node.args[2]
      if not variable or variable.type ~= "variable" or not variable.value or
          not value or not value.value then
        error("variable requires a variable name and a value")
      end
      variables[variable.value] = tostring(value.value)
      if scope_id then
        local local_name = variable.value:gsub("^$", "")
        variables[string.format("$%s::%s", scope_id, local_name:gsub("^%$", ""))] =
          tostring(value.value)
      end
    elseif node.name == "debug" then
      local message = node.args[1]
      if not message or message.type ~= "string" or not message.value then
        error("debug requires a string")
      end
      io.stderr:write("debug: ", message.value, "\n")
    end
    return
  end

  for _, child in ipairs(node.children) do
    process_context(child, scope_id)
  end
end

local function collect_attributes(node, function_object)
  if node.type == "function_call" and node.name == "attributes" then
    local list = node.args[1]
    if not list or list.type ~= "list" then
      error("attributes requires a list")
    end

    function_object.current_attributes = {}
    for _, argument in ipairs(list.children) do
      local attribute = argument.children[1]
      if not attribute or not attribute.value then
        error("attributes entries must be names")
      end
      if not attributes[attribute.value] then
        error(string.format("unsupported SDCC attribute `%s`", attribute.value))
      end
      table.insert(function_object.current_attributes, attribute.value)
    end

    print(string.format("sdcc::current_attributes: [%s]", table.concat(function_object.current_attributes, ", ")))
  end

  for _, child in ipairs(node.children) do
    collect_attributes(child, function_object)
  end
end

local function extract_contents(blob_text, delimiters)
  if #delimiters == 0 then
    error("contents requires delimiters to be specified first")
  end

  local opening = delimiters[1]
  local closing = delimiters[2] or delimiters[1]
  if opening == "" or closing == "" then
    error("contents delimiters must not be empty")
  end

  local opening_start, opening_end = blob_text:find(opening, 1, true)
  if not opening_start then
    error("contents blob does not contain its opening delimiter")
  end
  local closing_start, closing_end = blob_text:find(closing, opening_end + 1, true)
  if not closing_start then
    error("contents blob does not contain its closing delimiter")
  end

  local value = blob_text:sub(opening_end + 1, closing_start - 1)
  value = value:gsub("^\r?\n", "", 1)
  return value
end

local function resolve_recipe_path(path)
  local resolved = path
  local recipe_path = treecc.path and treecc.path() or ""
  if recipe_path ~= "" then
    local directory = recipe_path:match("^(.*[/\\])")
    if directory then
      resolved = string.format("%s%s", directory, path)
    end
  end
  return resolved
end

local function read_contents_file(path)
  if not path or path == "" then
    error("contents .INCLUDE requires a file name")
  end

  local resolved = resolve_recipe_path(path)
  local file, open_error = io.open(resolved, "r")
  if not file then
    error(string.format("could not open contents include `%s`: %s", path, tostring(open_error)))
  end
  local contents = file:read("*a")
  local closed, close_error = file:close()
  if not contents then
    error(string.format("could not read contents include `%s`", path))
  end
  if not closed then
    error(string.format("could not close contents include `%s`: %s", path, tostring(close_error)))
  end
  return contents, resolved
end

local function read_contents_value(node, owner)
  if node.type == "blob" then
    return extract_contents(node.text, owner.delimiters)
  end
  if node.type == "contents_include" then
    local path = node.children[1]
    if not path or path.type ~= "string" or not path.value then
      error("contents .INCLUDE requires a string file name")
    end
    local destinations = {}
    if owner.filename then
      table.insert(destinations, owner.filename)
    end
    for _, destination in ipairs(owner.append_to or {}) do
      table.insert(destinations, destination)
    end
    for _, destination in ipairs(owner.output_to or {}) do
      table.insert(destinations, destination)
    end
    for _, destination in ipairs(destinations) do
      if destination == path.value then
        error(string.format("contents .INCLUDE `%s` cannot be the same as append-to/output-to destination", path.value))
      end
    end
    owner.contents_include = path.value
    local contents, resolved = read_contents_file(path.value)
    owner.contents_include = resolved
    return contents
  end
  return nil
end

local function prefixed_path(path)
  if output_prefix == "" or path:match("^/") then
    return path
  end
  return string.format("%s%s", output_prefix, path)
end

local function output_dir()
  if output_prefix ~= "" then
    return output_prefix
  end
  return "out/"
end

local function out_path(name)
  return string.format("%s%s", output_dir(), name)
end

local function copy_function_include(path)
  if not path or path == "" then
    error("include requires a file name")
  end

  local source = path
  local input = io.open(source, "rb")
  if not input then
    local resolved = resolve_recipe_path(path)
    input = io.open(resolved, "rb")
    if input then
      source = resolved
    else
      local msxgl_resolved = resolve_recipe_path(string.format("msxgl/%s", path))
      input = io.open(msxgl_resolved, "rb")
      if not input then
        error(string.format("could not open include `%s` (resolved to `%s`)", path, resolved))
      end
      source = msxgl_resolved
    end
  end
  local content = input:read("*a")
  input:close()
  if not content then
    error(string.format("could not read include `%s`", path))
  end

  local destination = out_path(string.format("includes/%s", path))
  local directories_created, directory_error =
    treecc.create_parent_directories(destination)
  if not directories_created then
    error(string.format("could not create parent directories for `%s`: %s", destination, directory_error))
  end
  local output, open_error = io.open(destination, "wb")
  if not output then
    error(string.format("could not open `%s` for writing: %s", destination, open_error))
  end
  local written, write_error = output:write(content)
  output:close()
  if not written then
    error(string.format("could not write to `%s`: %s", destination, write_error))
  end
  print(string.format("sdcc::include: copied %s -> %s", source, destination))
  return destination
end

local function is_c_function(function_object)
  for _, path in ipairs(function_object.append_to) do
    if path:lower():match("%.c$") then
      return true
    end
  end
  for _, path in ipairs(function_object.output_to) do
    if path:lower():match("%.c$") then
      return true
    end
  end
  return false
end

local function add_destination(function_object, list_name, path, label)
  if not path then
    error(string.format("sdcc::%s requires a path", label))
  end
  if function_object.contents_include == path then
    error(string.format("sdcc::function destination `%s` cannot be the same as contents .INCLUDE", path))
  end
  local resolved = prefixed_path(path)
  for _, existing in ipairs(function_object.append_to) do
    if existing == resolved then
      if list_name == "output_to" then
        error(string.format("sdcc::function destination `%s` cannot be used by both append-to and output-to", resolved))
      end
      error(string.format("sdcc::function destination `%s` is already used by append-to", resolved))
    end
  end
  for _, existing in ipairs(function_object.output_to) do
    if existing == resolved then
      if list_name == "append_to" then
        error(string.format("sdcc::function destination `%s` cannot be used by both append-to and output-to", resolved))
      end
      error(string.format("sdcc::function destination `%s` is already used by output-to", resolved))
    end
  end
  table.insert(function_object[list_name], resolved)
  if not function_object.language_explicit then
    function_object.language = is_c_function(function_object) and "c" or "asm"
  end
  print(string.format("sdcc::%s: received %s", label, resolved))
end

local function collect_destinations(node, function_object)
  if node.type == "function_call" and node.name == "append-to" then
    local path = node.args[1] and node.args[1].value
    add_destination(function_object, "append_to", path, "append-to")
  elseif node.type == "function_call" and node.name == "output-to" then
    local path = node.args[1] and node.args[1].value
    add_destination(function_object, "output_to", path, "output-to")
  end
  for _, child in ipairs(node.children) do
    collect_destinations(child, function_object)
  end
end

local function collect_signature(node, function_object)
  if node.type == "function_call" and node.name == "signature" then
    local signature = node.args[1] and node.args[1].value
    if not signature then
      error("signature requires a string")
    end
    function_object.signature = signature
    print(string.format("sdcc::signature: %s", signature))
  end
  for _, child in ipairs(node.children) do
    collect_signature(child, function_object)
  end
end

local function collect_delimiters(node, function_object)
  if node.type == "function_call" and node.name == "delimiters" then
    local list = node.args[1]
    if not list or list.type ~= "list" then
      error("delimiters requires a list")
    end

    local received_delimiters = {}
    for _, argument in ipairs(list.children) do
      local value = argument.children[1]
      if not value or value.type ~= "string" then
        error("delimiters entries must be strings")
      end
      table.insert(received_delimiters, value.value)
    end
    function_object.delimiters = received_delimiters
    print(string.format("sdcc::delimiters: received [%s]", table.concat(function_object.delimiters, ", ")))
  end

  for _, child in ipairs(node.children) do
    collect_delimiters(child, function_object)
  end
end

local function collect_includes(node, owner)
  if node.type == "function_call" and (node.name == "includes" or node.name == "include") then
    local values = {}
    local first = node.args[1]
    if node.name == "include" and first and first.type ~= "list" then
      local value = first.value or (first.children[1] and first.children[1].value)
      if not value then
        error("include requires a string")
      end
      values[#values + 1] = value
    else
      if not first or first.type ~= "list" then
        error("includes requires a list")
      end
      for _, argument in ipairs(first.children) do
        local value = argument.children[1]
        if not value or value.type ~= "string" then
          error("includes entries must be strings")
        end
        values[#values + 1] = value.value
      end
    end
    for _, value in ipairs(values) do
      table.insert(owner.includes, value)
    end
    print(string.format("sdcc::includes: [%s]", table.concat(owner.includes, ", ")))
  end

  for _, child in ipairs(node.children) do
    collect_includes(child, owner)
  end
end

local function collect_trim_contents(node, owner)
  if node.type == "trim_contents" then
    local option = node.children[1] and node.children[1].value
    if option ~= "left" and option ~= "right" and option ~= "both" then
      error("trim-contents requires left, right, or both")
    end
    owner.trim_contents = option
    print(string.format("sdcc::trim-contents: %s", option))
  end

  for _, child in ipairs(node.children) do
    collect_trim_contents(child, owner)
  end
end

local function collect_language(node, owner)
  if node.type == "function_call" and node.name == "language" then
    local arg = node.args[1]
    local value = arg and (arg.value or (arg.children[1] and arg.children[1].value))
    if value ~= "c" and value ~= "asm" then
      error("language requires c or asm")
    end
    owner.language = value
    owner.language_explicit = true
    print(string.format("sdcc::language: %s", value))
  end
  for _, child in ipairs(node.children) do
    collect_language(child, owner)
  end
end

local function collect_contents_interpolation(node, owner)
  if node.type == "contents_interpolation" then
    local option = node.children[1] and node.children[1].value
    if option ~= "true" and option ~= "false" then
      error("contents-interpolation requires true or false")
    end
    owner.contents_interpolation = option == "true"
    print(string.format("sdcc::contents-interpolation: %s", option))
  end

  for _, child in ipairs(node.children) do
    collect_contents_interpolation(child, owner)
  end
end

local function trim_contents(value, option)
  if option == "left" or option == "both" then
    value = value:gsub("^%s+", "")
  end
  if option == "right" or option == "both" then
    value = value:gsub("%s+$", "")
  end
  return value
end

local function format_include_line(include, language)
  if include:match("^<.*>$") or include:match('^".*"$') then
    if language == "c" then
      return string.format("#include %s\n", include)
    end
    return string.format(".include %s\n", include)
  end
  if language == "c" then
    return string.format('#include "%s"\n', include)
  end
  return string.format('.include "%s"\n', include)
end

local function finalize_contents(owner)
  if owner.contents_interpolation then
    owner.contents = interpolate(owner.contents, true)
  end
  if owner.trim_contents then
    owner.contents = trim_contents(owner.contents, owner.trim_contents)
  end
end

local function collect_contents(node, function_object)
  if node.type == "blob_property" then
    local contents
    for _, child in ipairs(node.children) do
      contents = read_contents_value(child, function_object)
      if contents ~= nil then
        break
      end
    end
    if contents == nil then
      error("contents property is missing its blob or .INCLUDE")
    end
    function_object.contents = contents
    function_object.has_contents = true
    finalize_contents(function_object)
    local function_includes = ""
    for _, include in ipairs(function_object.includes or {}) do
      function_includes = string.format("%s%s", function_includes, format_include_line(include, function_object.language))
    end
    local is_optional = false
    for _, attribute in ipairs(function_object.current_attributes) do
      if attribute == ".OPTIONAL" then
        is_optional = true
        local contents = function_object.contents
        if contents ~= "" and contents:sub(-1) ~= "\n" then
          contents = string.format("%s\n", contents)
        end
        local open_guard, close_guard
        if function_object.language == "c" then
          open_guard = string.format("#ifdef _USED_FUNCTION_%s\n", function_object.name)
          close_guard = "#endif\n"
        else
          open_guard = string.format(".ifdef _USED_FUNCTION_%s\n", function_object.name)
          close_guard = ".endif\n"
          contents = string.format(".globl %s\n%s", function_object.name, contents)
        end
        function_object.contents = string.format("%s%s%s%s", open_guard, function_includes, contents, close_guard)
        break
      end
    end
    if not is_optional then
      if function_object.language ~= "c" then
        function_object.contents =
          string.format(".globl %s\n%s", function_object.name, function_object.contents)
      end
      function_object.contents = string.format("%s%s", function_includes, function_object.contents)
    end
    local include_lines
    if function_object.language == "c" then
      include_lines = ""
      for _, include in ipairs(c_includes) do
        include_lines = string.format("%s%s", include_lines, format_include_line(include, "c"))
      end
      include_lines = string.format('%s#include "%s"\n#include "%s"\n#include "%s"\n', include_lines, out_path("defs.h"), out_path("translations.h"), out_path("prototypes.h"))
    else
      include_lines = string.format('.include "%s"\n.include "%s"\n.include "%s"\n', out_path("defs.asm"), out_path("translations.asm"), out_path("prototypes.asm"))
    end
    function_object.include_lines = include_lines
    print(string.format("sdcc::contents: received %s", function_object.contents))
  end

  for _, child in ipairs(node.children) do
    collect_contents(child, function_object)
  end
end

local function add_source_destination(source_object, path, mode, label)
  if not path then
    error(string.format("sdcc::source %s requires a path", label))
  end
  local resolved = prefixed_path(path)
  if source_object.contents_include == path or
     source_object.contents_include == resolved then
    error(string.format("sdcc::source destination `%s` cannot be the same as contents .INCLUDE", resolved))
  end
  if source_object.filename and source_object.filename ~= resolved then
    error(string.format("sdcc::source destination `%s%s", resolved, string.format("` conflicts with `%s`", source_object.filename)))
  end
  if source_object.output_mode and source_object.output_mode ~= mode then
    error(string.format("sdcc::source destination `%s` cannot be used by both append-to and output-to", resolved))
  end
  source_object.filename = resolved
  source_object.output_mode = mode
  print(string.format("sdcc::source %s: %s", label, resolved))
end

local function collect_source_metadata(node, source_object)
  if node.type == "function_call" then
    if node.name == "filename" or node.name == "output-to" then
      add_source_destination(source_object,
        node.args[1] and node.args[1].value, "wb", "output-to")
    elseif node.name == "append-to" then
      add_source_destination(source_object,
        node.args[1] and node.args[1].value, "ab", "append-to")
    elseif node.name == "include-dirs" or node.name == "library-dirs" then
      local list = node.args[1]
      if not list or list.type ~= "list" then
        error(string.format("%s requires a list", node.name))
      end
      local values = {}
      for _, argument in ipairs(list.children) do
        local value = argument.children[1]
        if not value or not value.value then
          error(string.format("%s entries must be values", node.name))
        end
        table.insert(values, value.value)
      end
      if node.name == "include-dirs" then
        source_object.include_dirs = values
      else
        source_object.library_dirs = values
      end
      print(string.format("sdcc::source %s: [%s]", node.name, table.concat(values, ", ")))
    elseif node.name == "includes" then
      local list = node.args[1]
      if not list or list.type ~= "list" then
        error("includes requires a list")
      end
      local values = {}
      for _, argument in ipairs(list.children) do
        local value = argument.children[1]
        if not value or value.type ~= "string" then
          error("includes entries must be strings")
        end
        table.insert(values, value.value)
      end
      source_object.includes = values
      print(string.format("sdcc::source includes: [%s]", table.concat(source_object.includes, ", ")))
    elseif node.name == "delimiters" then
      local list = node.args[1]
      if not list or list.type ~= "list" then
        error("delimiters requires a list")
      end
      local values = {}
      for _, argument in ipairs(list.children) do
        local value = argument.children[1]
        if not value or value.type ~= "string" then
          error("delimiters entries must be strings")
        end
        table.insert(values, value.value)
      end
      source_object.delimiters = values
      print(string.format("sdcc::delimiters: received [%s]", table.concat(source_object.delimiters, ", ")))
    end
  elseif node.type == "blob_property" then
    local contents
    for _, child in ipairs(node.children) do
      contents = read_contents_value(child, source_object)
      if contents ~= nil then
        break
      end
    end
    if contents == nil then
      error("contents property is missing its blob or .INCLUDE")
    end
    source_object.contents = contents
    source_object.has_contents = true
    finalize_contents(source_object)
    print(string.format("sdcc::source contents: received %s", source_object.contents))
  end

  for _, child in ipairs(node.children) do
    collect_source_metadata(child, source_object)
  end
end

local function copy_variables()
  local copied = {}
  for name, value in pairs(variables) do
    copied[name] = value
  end
  return copied
end

local function restore_variables(saved)
  for name in pairs(variables) do
    variables[name] = nil
  end
  for name, value in pairs(saved) do
    variables[name] = value
  end
end

local function write_translations_header()
  local path = out_path("translations.h")
  local directories_created, directory_error =
    treecc.create_parent_directories(path)
  if not directories_created then
    error(string.format("could not create parent directories for `%s`: %s", path, directory_error))
  end
  local output, open_error = io.open(path, "wb")
  if not output then
    error(string.format("could not open `%s` for writing: %s", path, open_error))
  end
  local content = "#pragma once\n"
  if #translations > 0 then
    content = string.format("%s%s\n", content, table.concat(translations, "\n"))
  end
  local written, write_error = output:write(content)
  if not written then
    output:close()
    error(string.format("could not write to `%s`: %s", path, write_error))
  end
  local closed, close_error = output:close()
  if not closed then
    error(string.format("could not finish writing `%s`: %s", path, close_error))
  end
  print(string.format("sdcc::translations: %s", path))
end

local function write_translations_assembly()
  local path = out_path("translations.asm")
  local directories_created, directory_error =
    treecc.create_parent_directories(path)
  if not directories_created then
    error(string.format("could not create parent directories for `%s`: %s", path, directory_error))
  end
  local output, open_error = io.open(path, "wb")
  if not output then
    error(string.format("could not open `%s` for writing: %s", path, open_error))
  end
  local content = ".ifndef _TRANSLATIONS_ASM_INCLUDED\n.define _TRANSLATIONS_ASM_INCLUDED /1/\n"
  if #translations_asm > 0 then
    content = string.format("%s%s\n", content, table.concat(translations_asm, "\n"))
  end
  content = string.format("%s.endif\n", content)
  local written, write_error = output:write(content)
  if not written then
    output:close()
    error(string.format("could not write to `%s`: %s", path, write_error))
  end
  local closed, close_error = output:close()
  if not closed then
    error(string.format("could not finish writing `%s`: %s", path, close_error))
  end
  print(string.format("sdcc::translations: %s", path))
end

local function normalize_eol(content)
  local eol = _G.treecc_eol
  if not eol then
    return content
  end
  local nl = "\n"
  if eol == "crlf" then
    nl = "\r\n"
  elseif eol == "native" then
    nl = package.config:sub(1, 1) == "\\" and "\r\n" or "\n"
  end
  content = content:gsub("\r\n", "\n"):gsub("\r", "\n")
  if nl ~= "\n" then
    content = content:gsub("\n", nl)
  end
  return content
end

local function write_source_file(source_object)
  if not source_object.filename then
    error("sdcc::source requires output-to or append-to")
  end
  local directories_created, directory_error =
    treecc.create_parent_directories(source_object.filename)
  if not directories_created then
    error(string.format("could not create parent directories for `%s`: %s", source_object.filename, directory_error))
  end
  local is_asm = (source_object.language == "asm") or source_object.filename:lower():match("%.asm$") ~= nil
  local signatures = {}
  for _, function_object in ipairs(functions) do
    if function_object.signature then
      table.insert(signatures, function_object.signature)
    end
  end
  local content = ""
  for _, include in ipairs(source_object.includes) do
    content = string.format("%s%s", content, format_include_line(include, is_asm and "asm" or "c"))
  end
  if not is_asm then
    content = string.format("%s%s", content, format_include_line(out_path("translations.h"), "c"))
    local seen_function_includes = {}
    for _, function_object in ipairs(functions) do
      for _, include in ipairs(function_object.includes or {}) do
        if not seen_function_includes[include] then
          seen_function_includes[include] = true
          local base = include:match("([^/\\]+)$") or include
          if base ~= "core.h" then
            content = string.format("%s%s", content, format_include_line(include, "c"))
          end
        end
      end
    end
    if #signatures > 0 then
      content = string.format("%s%s\n", content, table.concat(signatures, "\n"))
    end
  end
  content = string.format("%s%s", content, source_object.contents)
  content = normalize_eol(content)
  local mode = source_object.output_mode or "wb"
  local output, open_error = io.open(source_object.filename, mode)
  if not output then
    local action = mode == "ab" and "appending" or "writing"
    error(string.format("could not open `%s%s", source_object.filename, string.format("` for %s: %s", action, open_error)))
  end
  local written, write_error = output:write(content)
  if not written then
    output:close()
    error(string.format("could not write to `%s%s", source_object.filename, string.format("`: %s", write_error)))
  end
  local closed, close_error = output:close()
  if not closed then
    error(string.format("could not finish writing `%s%s", source_object.filename, string.format("`: %s", close_error)))
  end
  local action = mode == "ab" and "appended" or "created"
  print(string.format("sdcc::source file: %s %s", action, source_object.filename))
end

local function source_basename(filename)
  local base = filename:match("([^/\\]+)$") or filename
  return base:match("^(.*)%.[^.]+$") or base
end


local function is_append_target(path)
  for _, function_object in ipairs(functions) do
    for _, dest in ipairs(function_object.append_to) do
      if dest == path then
        return true
      end
    end
  end
  for _, source_object in ipairs(sources) do
    if source_object.output_mode == "ab" and source_object.filename == path then
      return true
    end
  end
  return false
end

local function has_source_attribute(source_object, attribute)
  for _, value in ipairs(source_object.current_attributes or {}) do
    if value == attribute then
      return true
    end
  end
  return false
end

local function compile_source(source_object)
  local base = source_basename(source_object.filename)
  local rel_path = out_path(string.format("%s.rel", base))
  local directories_created, directory_error =
    treecc.create_parent_directories(rel_path)
  if not directories_created then
    error(string.format("could not create parent directories for `%s`: %s", rel_path, directory_error))
  end

  if source_object.filename:lower():match("%.asm$") then
    local prefix = sdcc_executable:match("^(.*[/\\])") or ""
    local aname = "sdasz80"
    if sdcc_target then
      local target = sdcc_target:lower()
      if target:match("^z80") or target:match("^z180") or
         target:match("^ez80") or target:match("^gb") then
        aname = "sdasz80"
      else
        aname = string.format("sdas%s", target)
      end
    end
    local assembler = string.format("%s%s", prefix, aname)
    local command = string.format("%s -o %s %s", shell_quote(assembler), shell_quote(rel_path), shell_quote(source_object.filename))
    print_command(command)
    local handle = io.popen(string.format("%s 2>&1", command), "r")
    if not handle then
      error("could not execute assembler")
    end
    local output = handle:read("*a") or ""
    local ok, reason, status = handle:close()
    if ok ~= true then
      local exit_code = status or reason or "unknown"
      error(string.format("sdcc module failed (exit %s):\n%s", tostring(exit_code), output))
    end
    print(string.format("sdcc::source assembled: %s", rel_path))
    return out_path(string.format("%s.lst", base))
  end

  local command = string.format("%s -c", shell_quote(sdcc_executable))
  if sdcc_target then
    command = string.format("%s -m%s", command, sdcc_target)
  end
  for _, option in ipairs(compile_options) do
    command = string.format("%s %s", command, shell_quote(option))
  end
  local include_dirs = {}
  local seen = {}
  for _, src in ipairs(sources) do
    for _, include_dir in ipairs(src.include_dirs) do
      if not seen[include_dir] then
        seen[include_dir] = true
        table.insert(include_dirs, include_dir)
      end
    end
  end
  for _, include_dir in ipairs(source_object.include_dirs) do
    if not seen[include_dir] then
      seen[include_dir] = true
      table.insert(include_dirs, include_dir)
    end
  end
  for _, include_dir in ipairs(include_dirs) do
    command = string.format("%s -I%s", command, shell_quote(include_dir))
  end
  command = string.format("%s -o %s %s", command, shell_quote(rel_path), shell_quote(source_object.filename))

  print_command(command)
  local handle = io.popen(string.format("%s 2>&1", command), "r")
  if not handle then
    error("could not execute SDCC compiler")
  end
  local output = handle:read("*a") or ""
  local ok, reason, status = handle:close()
  if ok ~= true then
    local exit_code = status or reason or "unknown"
    error(string.format("sdcc module failed (exit %s):\n%s", tostring(exit_code), output))
  end
  print(string.format("sdcc::source compiled: %s", rel_path))
  return out_path(string.format("%s.lst", base))
end

local function write_defs_files()
  local function write_defs_file(path, language, header, footer, format_line)
    local symbols = {}
    for _, symbol in ipairs(used_symbols) do
      if used_symbol_languages[symbol] == language then
        table.insert(symbols, symbol)
      end
    end
    local directories_created, directory_error =
      treecc.create_parent_directories(path)
    if not directories_created then
      error(string.format("could not create parent directories for `%s`: %s", path, directory_error))
    end
    local output, open_error = io.open(path, "wb")
    if not output then
      error(string.format("could not open `%s` for writing: %s", path, open_error))
    end
    if header ~= "" then
      local written, write_error = output:write(header)
      if not written then
        output:close()
        error(string.format("could not write to `%s`: %s", path, write_error))
      end
    end
    for _, symbol in ipairs(symbols) do
      local written, write_error = output:write(string.format("%s\n", format_line(symbol)))
      if not written then
        output:close()
        error(string.format("could not write to `%s`: %s", path, write_error))
      end
    end
    if footer ~= "" then
      local written, write_error = output:write(footer)
      if not written then
        output:close()
        error(string.format("could not write to `%s`: %s", path, write_error))
      end
    end
    local closed, close_error = output:close()
    if not closed then
      error(string.format("could not finish writing `%s`: %s", path, close_error))
    end
    print(string.format("sdcc::defs: %s [%s]", path, table.concat(symbols, ", ")))
  end

  write_defs_file(out_path("defs.h"), "c", "#pragma once\n", "", function(symbol)
    return string.format("#define %s 1", symbol)
  end)
  write_defs_file(out_path("defs.asm"), "asm",
    ".ifndef _DEFS_ASM_INCLUDED\n.define _DEFS_ASM_INCLUDED /1/\n",
    ".endif\n",
    function(symbol)
      return string.format(".define %s /1/", symbol)
    end)
end

local function function_signatures_text(language)
  local lines = {}
  for _, function_object in ipairs(functions) do
    if function_object.signature and function_object.language == language then
      table.insert(lines, function_object.signature)
    end
  end
  if #lines == 0 then
    return ""
  end
  return string.format("%s\n", table.concat(lines, "\n"))
end

local function write_prototypes()
  local content = "#pragma once\n"
  local seen = {}
  for _, function_object in ipairs(functions) do
    for _, include in ipairs(function_object.includes or {}) do
      if not seen[include] then
        seen[include] = true
        content = string.format("%s%s", content, format_include_line(include, "c"))
      end
    end
  end
  content = string.format("%s%s", content, function_signatures_text("c"))
  local path = out_path("prototypes.h")
  local directories_created, directory_error =
    treecc.create_parent_directories(path)
  if not directories_created then
    error(string.format("could not create parent directories for `%s`: %s", path, directory_error))
  end
  local output, open_error = io.open(path, "wb")
  if not output then
    error(string.format("could not open `%s` for writing: %s", path, open_error))
  end
  local written, write_error = output:write(content)
  if not written then
    output:close()
    error(string.format("could not write to `%s`: %s", path, write_error))
  end
  local closed, close_error = output:close()
  if not closed then
    error(string.format("could not finish writing `%s`: %s", path, close_error))
  end
end

local function scan_lst_for_used(lst_path)
  local content = ""
  local input = io.open(lst_path, "r")
  if input then
    content = input:read("*a") or ""
    input:close()
  end

  local found = {}
  for _, function_object in ipairs(functions) do
    local symbol = string.format("_FUNCTION_%s", function_object.name)
    local macro = string.format("_USED_FUNCTION_%s", function_object.name)
    if not used_symbols[macro] and content:find(symbol, 1, true) then
      used_symbols[macro] = true
      used_symbol_languages[macro] = function_object.language
      table.insert(used_symbols, macro)
      table.insert(found, function_object)
    end
  end
  return found
end

local function collect_include_dirs()
  local include_dirs = {}
  local seen = {}
  for _, source_object in ipairs(sources) do
    for _, include_dir in ipairs(source_object.include_dirs) do
      if not seen[include_dir] then
        seen[include_dir] = true
        table.insert(include_dirs, include_dir)
      end
    end
  end
  return include_dirs
end

local function assembler_executable()
  local prefix = sdcc_executable:match("^(.*[/\\])") or ""
  local name = "sdasz80"
  if sdcc_target then
    local target = sdcc_target:lower()
    if target:match("^z80") or target:match("^z180") or
       target:match("^ez80") or target:match("^gb") then
      name = "sdasz80"
    else
      name = string.format("sdas%s", target)
    end
  end
  return string.format("%s%s", prefix, name)
end

local function compile_function_for_scan(function_object)
  local name = function_object.name
  local language = function_object.language or "asm"
  local ext = (language == "c") and ".c" or ".asm"
  local scan_base = string.format("scans/_scan_%s%s", name, ext)
  local scan_path = out_path(scan_base)
  local rel_path = out_path(string.format("scans/_scan_%s.rel", name))
  local lst_path = out_path(string.format("scans/_scan_%s.lst", name))

  local directories_created, directory_error =
    treecc.create_parent_directories(scan_path)
  if not directories_created then
    return {}
  end

  local content = ""
  if language == "c" then
    for _, include in ipairs(c_includes) do
      content = string.format('%s%s', content, format_include_line(include, "c"))
    end
    content = string.format('%s#include "%s"\n#include "%s"\n#include "%s"\n',
      content, out_path("defs.h"), out_path("translations.h"), out_path("prototypes.h"))
  end
  content = string.format("%s%s", content, (function_object.contents or ""))

  local output, open_error = io.open(scan_path, "wb")
  if not output then
    return {}
  end
  output:write(content)
  output:close()

  local command
  if language == "c" then
    command = string.format("%s -c", shell_quote(sdcc_executable))
    if sdcc_target then
      command = string.format("%s -m%s", command, sdcc_target)
    end
    for _, option in ipairs(compile_options) do
      command = string.format("%s %s", command, shell_quote(option))
    end
    for _, include_dir in ipairs(collect_include_dirs()) do
      command = string.format("%s -I%s", command, shell_quote(include_dir))
    end
    command = string.format("%s -o %s %s", command, shell_quote(rel_path), shell_quote(scan_path))
  else
    local assembler = assembler_executable()
    command = string.format("%s -l -o %s %s", shell_quote(assembler), shell_quote(rel_path), shell_quote(scan_path))
  end

  print_command(command)
  local handle = io.popen(string.format("%s 2>&1", command), "r")
  if not handle then
    return {}
  end
  handle:read("*a")
  local ok = handle:close()
  if ok ~= true then
    return {}
  end
  return { lst_path }
end

local function compute_size_from_lst(lst_path)
  local f = io.open(lst_path, "r")
  if not f then
    return nil
  end
  local min_addr, max_end
  for line in f:lines() do
    local addr, rest = line:match("^%s*(%x%x%x%x%x%x%x%x)%s+(.*)")
    if addr and rest then
      local n = 0
      local p = 1
      while true do
        local byte = rest:sub(p, p + 1)
        if not byte:match("^%x%x$") then
          break
        end
        local sep = rest:sub(p + 2, p + 2)
        if sep ~= "" and not sep:match("[%s%[]") then
          break
        end
        n = n + 1
        p = p + 3
        if sep == "" or sep == "[" then
          break
        end
      end
      if n > 0 then
        local a = tonumber(addr, 16)
        if not min_addr or a < min_addr then
          min_addr = a
        end
        local e = a + n
        if not max_end or e > max_end then
          max_end = e
        end
      end
    end
  end
  f:close()
  if min_addr and max_end and max_end >= min_addr then
    return max_end - min_addr
  end
  return nil
end

local function has_attribute(function_object, attribute)
  for _, value in ipairs(function_object.current_attributes or {}) do
    if value == attribute then
      return true
    end
  end
  return false
end

local function write_sizes_file()
  local size_functions = {}
  for _, function_object in ipairs(functions) do
    if has_attribute(function_object, ".SIZE") then
      table.insert(size_functions, function_object)
    end
  end
  if #size_functions == 0 then
    return
  end

  local lines = {}
  for _, function_object in ipairs(size_functions) do
    local lsts = compile_function_for_scan(function_object)
    local size = nil
    for _, lst in ipairs(lsts) do
      size = compute_size_from_lst(lst)
      if size then
        break
      end
    end
    if size == nil then
      error(string.format("sdcc::function %s: could not determine size", function_object.name))
    end
    table.insert(lines, string.format("%s %d", function_object.name, size))
  end

  local path = out_path("sizes.txt")
  local directories_created, directory_error =
    treecc.create_parent_directories(path)
  if not directories_created then
    error(string.format("could not create parent directories for `%s`: %s", path, directory_error))
  end
  local output, open_error = io.open(path, "wb")
  if not output then
    error(string.format("could not open `%s` for writing: %s", path, open_error))
  end
  local written, write_error = output:write(string.format("%s\n", table.concat(lines, "\n")))
  if not written then
    output:close()
    error(string.format("could not write to `%s`: %s", path, write_error))
  end
  local closed, close_error = output:close()
  if not closed then
    error(string.format("could not finish writing `%s`: %s", path, close_error))
  end
  print(string.format("sdcc::sizes: %s", path))
end

local function write_used_defs(lst_path)
  write_prototypes()
  local pending = scan_lst_for_used(lst_path)
  write_defs_files()
  local guard = 0
  while #pending > 0 and guard < 64 do
    guard = guard + 1
    write_prototypes()
      local next_pending = {}
    for _, function_object in ipairs(pending) do
      local lsts = compile_function_for_scan(function_object)
      for _, lst in ipairs(lsts) do
        for _, found in ipairs(scan_lst_for_used(lst)) do
          table.insert(next_pending, found)
        end
      end
    end
    if #next_pending > 0 then
      write_defs_files()
    end
    pending = next_pending
  end
end

local function run_external(command, description)
  print_command(command)
  local handle = io.popen(string.format("%s 2>&1", command), "r")
  if not handle then
    error(string.format("could not execute %s", description))
  end
  local output = handle:read("*a") or ""
  local ok, reason, status = handle:close()
  if ok ~= true then
    local exit_code = status or reason or "unknown"
    error(string.format("sdcc module failed (exit %s):\n%s", tostring(exit_code), output))
  end
end

local function link_source(parameter, output_name)
  if not parameter or parameter == "" then
    error("sdcc::link requires a source id, `all`, or .rel file")
  end

  local rel_path
  local base
  local inputs = {}
  local seen_inputs = {}
  if parameter == "all" then
    base = output_name or "all"
    for _, source_object in ipairs(sources) do
      if not source_object.filename then
        error(string.format("sdcc::link: source `%s` has no output file", source_object.id))
      end
      if source_object.is_target and not has_source_attribute(source_object, ".TARGET") and
         not is_append_target(source_object.filename) then
        io.stderr:write(string.format("warning: target file not used: %s\n", source_object.filename))
      end
      local rel = out_path(string.format("%s.rel", source_basename(source_object.filename)))
      if not seen_inputs[rel] then
        seen_inputs[rel] = true
        table.insert(inputs, rel)
      end
    end
    if #inputs == 0 then
      error("sdcc::link all: no sources registered")
    end
    rel_path = inputs[1]
  elseif parameter:lower():match("%.rel$") then
    rel_path = parameter:match("[/\\]") and parameter or (out_path(parameter))
    base = source_basename(parameter)
    inputs = { rel_path }
    seen_inputs = { [rel_path] = true }
  else
    local source_object
    for _, registered in ipairs(sources) do
      if registered.id == parameter then
        source_object = registered
        break
      end
    end
    if not source_object then
      error(string.format("sdcc::link: unknown sdcc::source `%s`", parameter))
    end
    if source_object.is_target and not has_source_attribute(source_object, ".TARGET") and
       not is_append_target(source_object.filename) then
      io.stderr:write(string.format("warning: target file not used: %s\n", source_object.filename))
    end
    base = source_basename(source_object.filename)
    rel_path = out_path(string.format("%s.rel", base))
    inputs = { rel_path }
    seen_inputs = { [rel_path] = true }
  end

  local ihx_path = out_path(string.format("%s.ihx", base))
  local directories_created, directory_error =
    treecc.create_parent_directories(ihx_path)
  if not directories_created then
    error(string.format("could not create parent directories for `%s`: %s", ihx_path, directory_error))
  end

  local include_dirs = {}
  local seen = {}
  for _, source_object in ipairs(sources) do
    for _, include_dir in ipairs(source_object.include_dirs) do
      if not seen[include_dir] then
        seen[include_dir] = true
        table.insert(include_dirs, include_dir)
      end
    end
  end

  local command = shell_quote(sdcc_executable)
  if sdcc_target then
    command = string.format("%s -m%s", command, sdcc_target)
  end
  for _, option in ipairs(link_options) do
    command = string.format("%s %s", command, shell_quote(option))
  end
  for _, include_dir in ipairs(include_dirs) do
    command = string.format("%s -I%s", command, shell_quote(include_dir))
  end
  command = string.format("%s -o %s", command, shell_quote(ihx_path))
  write_prototypes()
  local source_filenames = {}
  for _, source_object in ipairs(sources) do
    if source_object.filename then
      source_filenames[source_object.filename] = true
    end
  end
  for _, function_object in ipairs(functions) do
    for _, path in ipairs(function_object.append_to) do
      if source_filenames[path] then
        -- compiled as a registered source
      elseif path:lower():match("%.c$") then
        local function_base = source_basename(path)
        local function_rel = out_path(string.format("%s_c.rel", function_base))
        if not seen_inputs[function_rel] then
          seen_inputs[function_rel] = true
          local created, create_error =
            treecc.create_parent_directories(function_rel)
          if not created then
            error(string.format("could not create parent directories for `%s%s", function_rel, string.format("`: %s", create_error)))
          end
          local compile_command = string.format("%s -c", shell_quote(sdcc_executable))
          if sdcc_target then
            compile_command = string.format("%s -m%s", compile_command, sdcc_target)
          end
          for _, option in ipairs(compile_options) do
            compile_command = string.format("%s %s", compile_command, shell_quote(option))
          end
          for _, include_dir in ipairs(include_dirs) do
            compile_command = string.format("%s -I%s", compile_command, shell_quote(include_dir))
          end
          compile_command = string.format("%s -o %s %s", compile_command, shell_quote(function_rel), shell_quote(path))
          run_external(compile_command,
            string.format("SDCC compilation of `%s`", path))
          table.insert(inputs, function_rel)
        end
      elseif path:lower():match("%.asm$") then
        local function_base = source_basename(path)
        local function_rel = out_path(string.format("%s.rel", function_base))
        local created, create_error = treecc.create_parent_directories(function_rel)
        if not created then
          error(string.format("could not create parent directories for `%s`: %s", function_rel, create_error))
        end
        run_external(string.format("%s -o %s %s", shell_quote(assembler_executable()), shell_quote(function_rel), shell_quote(path)),
          string.format("SDCC assembly of `%s`", path))
        table.insert(inputs, function_rel)
      else
        table.insert(inputs, path)
      end
    end
  end
  for _, input in ipairs(inputs) do
    command = string.format("%s %s", command, shell_quote(input))
  end

  run_external(command, string.format("SDCC linking of `%s`", rel_path))
  write_sizes_file()
  print(string.format("sdcc::linked: %s", ihx_path))
end


local function write_function_output(function_object, path, mode)
  local directories_created, directory_error =
    treecc.create_parent_directories(path)
  if not directories_created then
    error(string.format("could not create parent directories for `%s`: %s", path, directory_error))
  end

  local content = function_object.contents
  local include_lines = function_object.include_lines or ""
  if mode == "ab" then
    if not appended_output_files[path] then
      appended_output_files[path] = true
      content = string.format("%s%s", include_lines, content)
    end
  else
    content = string.format("%s%s", include_lines, content)
  end
  content = normalize_eol(content)

  local output, open_error = io.open(path, mode)
  if not output then
    local action = mode == "ab" and "appending" or "writing"
    error(string.format("could not open `%s` for %s: %s", path, action, open_error))
  end
  local written, write_error = output:write(content)
  if not written then
    output:close()
    error(string.format("could not write to `%s`: %s", path, write_error))
  end
  local closed, close_error = output:close()
  if not closed then
    error(string.format("could not finish writing `%s`: %s", path, close_error))
  end
end

return {
  source = function(command)
    local context_id = command.args[1] and command.args[1].value
    local context = command.args[2]
    if not context_id or not context or context.type ~= "context" then
      error("sdcc::source requires an id and context")
    end
    local source_object = {
      id = context_id,
      filename = nil,
      include_dirs = {},
      library_dirs = {},
      includes = {},
      delimiters = {},
      trim_contents = nil,
      contents_interpolation = true,
      contents = "",
      has_contents = false,
      current_attributes = {},
      is_target = false,
    }
    local saved_variables = copy_variables()
    local succeeded, failure = pcall(function()
      variables["$sdcc::source"] = context_id
      process_context(context, context_id)
      collect_trim_contents(context, source_object)
      collect_contents_interpolation(context, source_object)
      collect_language(context, source_object)
      collect_attributes(context, source_object)
      collect_source_metadata(context, source_object)
      if not source_object.has_contents then
        local name = variables["$sdcc::source"] or context_id
        local default_path = nil
        if source_object.language_explicit then
          local ext = source_object.language == "c" and "c" or "asm"
          local path = string.format("%s.%s", name, ext)
          local f = io.open(resolve_recipe_path(path), "r")
          if f then
            f:close()
            default_path = path
          end
        else
          local c_path = string.format("%s.c", name)
          local asm_path = string.format("%s.asm", name)
          local c_file = io.open(resolve_recipe_path(c_path), "r")
          local asm_file = io.open(resolve_recipe_path(asm_path), "r")
          if c_file then
            c_file:close()
            default_path = c_path
          end
          if asm_file then
            asm_file:close()
          end
          if not default_path and asm_file then
            default_path = asm_path
          end
        end
        if default_path then
          source_object.contents, source_object.contents_include = read_contents_file(default_path)
          source_object.has_contents = true
          if source_object.filename and not source_object.filename:lower():match("%.[^./\\]+$") then
            local ext = default_path:match("(%.[^./\\]+)$")
            if ext then
              source_object.filename = source_object.filename .. ext
              print(string.format("sdcc::source output-to: inferred %s", source_object.filename))
            end
          end
          finalize_contents(source_object)
          print(string.format("sdcc::source contents: defaulted to %s", source_object.contents_include))
        else
          source_object.is_target = true
          if not source_object.filename then
            error(string.format("sdcc::source `%s` target requires output-to or append-to", context_id))
          end
          print(string.format("sdcc::source target: %s (%s)", context_id, source_object.filename))
        end
      end
      if not source_object.is_target then
        write_source_file(source_object)
      end
    end)
    restore_variables(saved_variables)
    if not succeeded then
      error(failure, 0)
    end
    table.insert(sources, source_object)
    print(string.format("sdcc::source: %s", context_id))
    local ids = {}
    for _, source in ipairs(sources) do
      table.insert(ids, source.id)
    end
    print(string.format("sdcc::sources: registered [%s]", table.concat(ids, ", ")))
  end,

  ["sdcc::function"] = function(command)
    local name = command.args[1] and command.args[1].value
    if not name then
      error("sdcc::function requires an id")
    end
    local function_object = {
      name = name,
      language = "asm",
      append_to = {},
      output_to = {},
      current_attributes = {},
      delimiters = {},
      includes = {},
      trim_contents = nil,
      contents_interpolation = true,
      contents = "",
      has_contents = false,
      signature = nil,
    }
    local context = command.args[2]
    if not context or context.type ~= "context" then
      error("sdcc::function requires a context with contents")
    end
    local variable_name = "$sdcc::function"
    local previous_value = variables[variable_name]
    variables[variable_name] = name
    local succeeded, failure = pcall(function()
      process_context(context)
      collect_signature(context, function_object)
      collect_destinations(context, function_object)
      collect_attributes(context, function_object)
      collect_delimiters(context, function_object)
      collect_includes(context, function_object)
      local key = (treecc.path and treecc.path()) or ""
      local merged = {}
      local seen = {}
      for _, value in ipairs(file_function_includes[key] or {}) do
        if not seen[value] then
          seen[value] = true
          merged[#merged + 1] = value
        end
      end
      for _, value in ipairs(function_object.includes) do
        if not seen[value] then
          seen[value] = true
          merged[#merged + 1] = value
        end
      end
      function_object.includes = {}
      for _, value in ipairs(merged) do
        function_object.includes[#function_object.includes + 1] =
          copy_function_include(value)
      end
      collect_trim_contents(context, function_object)
      collect_contents_interpolation(context, function_object)
      collect_contents(context, function_object)
      if not function_object.has_contents then
        local name = variables["$sdcc::function"] or function_object.name
        if function_object.language_explicit then
          local ext = function_object.language == "c" and "c" or "asm"
          local path = string.format("%s.%s", name, ext)
          function_object.contents, function_object.contents_include = read_contents_file(path)
        else
          local c_path = string.format("%s.c", name)
          local asm_path = string.format("%s.asm", name)
          local c_file = io.open(resolve_recipe_path(c_path), "r")
          local asm_file = io.open(resolve_recipe_path(asm_path), "r")
          if c_file then
            c_file:close()
            function_object.language = "c"
            function_object.contents, function_object.contents_include = read_contents_file(c_path)
          elseif asm_file then
            asm_file:close()
            function_object.language = "asm"
            function_object.contents, function_object.contents_include = read_contents_file(asm_path)
          else
            error(string.format("sdcc::function `%s` has no contents and no default `%s` or `%s` file", function_object.name, c_path, asm_path))
          end
        end
        function_object.has_contents = true
        finalize_contents(function_object)
        print(string.format("sdcc::function contents: defaulted to %s", function_object.contents_include))
      end
      if #function_object.append_to == 0 and #function_object.output_to == 0 then
        error("sdcc::function requires append-to or output-to")
      end
      local no_overwrite = false
      for _, attribute in ipairs(function_object.current_attributes) do
        if attribute == ".NOOVERWRITE" then
          no_overwrite = true
          break
        end
      end
      if no_overwrite then
        for _, path in ipairs(function_object.output_to) do
          local existing = io.open(path, "rb")
          if existing then
            existing:close()
            error(string.format("sdcc::function output-to destination `%s` already exists (.NOOVERWRITE)", path))
          end
        end
      end
      for _, path in ipairs(function_object.output_to) do
        write_function_output(function_object, path, "wb")
      end
      for _, path in ipairs(function_object.append_to) do
        write_function_output(function_object, path, "ab")
      end
    end)
    variables[variable_name] = previous_value
    if not succeeded then
      error(failure, 0)
    end
    table.insert(functions, function_object)
    table.insert(translations,
      string.format("#define %s _FUNCTION_%s", name, name))
    for _, attribute in ipairs(function_object.current_attributes) do
      if attribute == ".OPTIONAL" then
        has_optional_function = true
        table.insert(translations_asm,
          string.format(".define %s /__FUNCTION_%s/", name, name))
        break
      end
    end
    write_translations_header()
    if has_optional_function then
      write_translations_assembly()
    end
    current_function = function_object
    local names = {}
    for _, registered_function in ipairs(functions) do
      table.insert(names, registered_function.name)
    end
    print(string.format("sdcc::function: registered %s", name))
    print(string.format("sdcc::functions: registered [%s]", table.concat(names, ", ")))
  end,

  ["sdcc::append-to"] = function(command)
    local path = command.args[1] and command.args[1].value
    if not current_function then
      error("sdcc::append-to must be inside sdcc::function")
    end
    add_destination(current_function, "append_to", path, "append-to")
    write_function_output(current_function, prefixed_path(path), "ab")
  end,

  ["sdcc::output-to"] = function(command)
    local path = command.args[1] and command.args[1].value
    if not current_function then
      error("sdcc::output-to must be inside sdcc::function")
    end
    add_destination(current_function, "output_to", path, "output-to")
    write_function_output(current_function, prefixed_path(path), "wb")
  end,

  ["sdcc::target"] = function(command)
    local target = command.args[1] and command.args[1].value
    if not target then
      error("sdcc::target requires a target")
    end
    sdcc_target = target
    print(string.format("sdcc::target: %s", target))
  end,

  ["sdcc::output-prefix"] = function(command)
    local prefix = command.args[1] and command.args[1].value
    if not prefix then
      error("sdcc::output-prefix requires a string")
    end
    local normalized = prefix:gsub("/+$", "")
    if normalized == "." then
      error("sdcc::output-prefix must not be `.` (it would write into the source directory)")
    end
    output_prefix = prefix
    print(string.format("sdcc::output-prefix: %s", output_prefix))
  end,


  ["sdcc::function-includes"] = function(command)
    local list = command.args[1]
    if not list or list.type ~= "list" then
      error("sdcc::function-includes requires a list")
    end
    local key = (treecc.path and treecc.path()) or ""
    local values = file_function_includes[key] or {}
    for _, argument in ipairs(list.children) do
      local value = argument.children[1]
      if not value or value.type ~= "string" then
        error("sdcc::function-includes entries must be strings")
      end
      values[#values + 1] = value.value
    end
    file_function_includes[key] = values
    print(string.format("sdcc::function-includes: [%s]", table.concat(values, ", ")))
  end,

  ["sdcc::c-includes"] = function(command)
    local list = command.args[1]
    if not list or list.type ~= "list" then
      error("sdcc::c-includes requires a list")
    end
    local values = {}
    for _, argument in ipairs(list.children) do
      local value = argument.children[1]
      if not value or value.type ~= "string" then
        error("sdcc::c-includes entries must be strings")
      end
      values[#values + 1] = value.value
    end
    c_includes = values
    print(string.format("sdcc::c-includes: [%s]", table.concat(c_includes, ", ")))
  end,

  ["sdcc::clean"] = function()
    print("sdcc::clean: recognized")
  end,

  ["sdcc::compile"] = function(command)
    local source_id = command.args[1] and command.args[1].value
    if not source_id then
      error("sdcc::compile requires a source id")
    end
    local source_object
    for _, registered in ipairs(sources) do
      if registered.id == source_id then
        source_object = registered
        break
      end
    end
    if not source_object then
      error(string.format("sdcc::compile: unknown sdcc::source `%s`", source_id))
    end
    if source_object.is_target and not has_source_attribute(source_object, ".TARGET") and
       not is_append_target(source_object.filename) then
      io.stderr:write(string.format("warning: target file not used: %s\n", source_object.filename))
    end
    local lst_path = compile_source(source_object)
    write_used_defs(lst_path)
    write_sizes_file()
    print(string.format("sdcc::compile: %s", source_id))
  end,

  ["sdcc::ihx2rom"] = function()
    print("sdcc::ihx2rom: recognized")
  end,

  ["sdcc::compileopt"] = function(command)
    local values = {}
    for _, argument in ipairs(command.args) do
      local value = argument
      if argument.type == "argument" then
        value = argument.children[1]
      end
      if not value or not value.value then
        error("sdcc::compileopt requires option values")
      end
      table.insert(values, value.value)
    end
    if #values == 0 then
      error("sdcc::compileopt requires at least one option")
    end
    for _, value in ipairs(values) do
      table.insert(compile_options, value)
    end
    print(string.format("sdcc::compileopt: [%s]", table.concat(values, ", ")))
  end,
  ["sdcc::compile-opt"] = function(command)
    local values = {}
    for _, argument in ipairs(command.args) do
      local value = argument
      if argument.type == "argument" then
        value = argument.children[1]
      end
      if not value or not value.value then
        error("sdcc::compile-opt requires option values")
      end
      table.insert(values, value.value)
    end
    if #values == 0 then
      error("sdcc::compile-opt requires at least one option")
    end
    for _, value in ipairs(values) do
      table.insert(compile_options, value)
    end
    print(string.format("sdcc::compile-opt: [%s]", table.concat(values, ", ")))
  end,

  ["sdcc::link-opt"] = function(command)
    local list = command.args[1]
    if not list or list.type ~= "list" then
      error("sdcc::link-opt requires a list")
    end
    local values = {}
    for _, argument in ipairs(list.children) do
      local value = argument.children[1]
      if not value or not value.value then
        error("sdcc::link-opt entries must be values")
      end
      table.insert(values, value.value)
    end
    for _, value in ipairs(values) do
      table.insert(link_options, value)
    end
    print(string.format("sdcc::link-opt: [%s]", table.concat(values, ", ")))
  end,

  ["sdcc::link"] = function(command)
    local parameter = command.args[1] and command.args[1].value
    local output_name = command.args[2] and command.args[2].value
    link_source(parameter, output_name)
  end,

  ["sdcc::openmsx"] = function()
    print("sdcc::openmsx: recognized")
  end,

  ["sdcc::optional"] = function()
    print("sdcc::optional: recognized")
  end,
}
